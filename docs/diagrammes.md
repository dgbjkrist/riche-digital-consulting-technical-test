# Diagrammes — couches, état, séquence d’envoi

À coller dans le README / livrable PDF, ou exporter via [Mermaid Live](https://mermaid.live).

---

## 1. Schéma des couches et de la gestion d’état

```mermaid
flowchart TB
  subgraph P["Presentation"]
    W["Widgets / Pages<br/>GoRouter"]
    VM["ViewModels<br/>Riverpod Notifier"]
  end

  subgraph D["Domain"]
    UC["UseCases"]
    RP["Repository ports"]
    M["Domain models<br/>Transfer, Session…"]
  end

  subgraph A["Data / Infrastructure"]
    Dio["DioClient<br/>Bearer + refresh 401"]
    Drift["Drift SQLite<br/>TransferIntents + SyncMeta"]
    SS["flutter_secure_storage<br/>tokens, PIN hash, deviceId"]
    Push["FCM + local notifications"]
  end

  subgraph S["Serveur NestJS"]
    API["/api/v1/*"]
    PG[(Postgres)]
    Sim["Simulation interceptor"]
    FcmAdmin["Firebase Admin FCM"]
  end

  W --> VM
  VM --> UC
  UC --> RP
  RP --> Dio
  RP --> Drift
  VM --> SS
  VM --> Push
  Dio --> API
  API --> PG
  API --> Sim
  API --> FcmAdmin
  FcmAdmin --> Push
```

### Légende état (Riverpod)

| Provider | Responsabilité |
| --- | --- |
| `requestOtpProvider` / `verifyOtpProvider` | Connexion |
| `currentSessionProvider` | Session courante + locked |
| `localLockProvider` | PIN / biométrie / inactivité |
| `submitTransferProvider` | Formulaire d’envoi |
| `transferHistoryProvider` | Liste offline-first |
| `walletBalanceProvider` | Solde |
| `notificationInboxProvider` | Inbox mémoire |
| `transferHistoryTickProvider` | Rafraîchir après push/sync |

---

## 2. Diagramme de séquence — envoi avec coupure et redémarrage

```mermaid
sequenceDiagram
  autonumber
  actor User as Client
  participant App as Flutter App
  participant Local as Drift SecureStorage
  participant Nest as NestJS API
  participant DB as Postgres
  participant FCM as FCM

  rect rgb(240,248,255)
    Note over User,Local: A. Préparation offline-first
    User->>App: Valide le transfert
    App->>Local: Persiste intent + idempotencyKey<br/>status=queued
  end

  rect rgb(255,245,238)
    Note over App,Nest: B. Coupure / timeout
    App->>Nest: POST /transfers<br/>Header Idempotency-Key
    Nest->>DB: INSERT transfer (éventuel)<br/>scénario ACCEPT_THEN_DISCONNECT
    Nest--xApp: Socket coupée / timeout client
    App->>Local: status=unknown<br/>clé inchangée
  end

  rect rgb(245,245,245)
    Note over User,Local: C. Redémarrage téléphone
    User->>App: Rouvre l'app
    App->>Local: Relit session + intents pending
  end

  rect rgb(240,255,240)
    Note over App,DB: D. Sync idempotente — pas de double débit
    App->>Nest: Retry POST /transfers<br/>MÊME Idempotency-Key
    Nest->>DB: UNIQUE(senderId, key)
    alt Même clé + même payload
      DB-->>Nest: Transfert déjà créé
      Nest-->>App: 200 même transferId
    else Même clé + payload différent
      Nest-->>App: 409 Conflict
    end
    App->>Local: Upsert remoteId + statut
  end

  rect rgb(255,250,240)
    Note over Nest,User: E. Suivi jusqu'au paiement
    Nest->>DB: PATCH status → PROCESSING → COMPLETED
    Nest->>FCM: TRANSFER_STATUS_CHANGED
    FCM-->>App: Push (fg / bg / killed)
    User->>App: Tap notification → /transfers/:id
  end
```

---

## 3. Cycle de vie des statuts transfert

```mermaid
stateDiagram-v2
  [*] --> queued: Intent local créé
  queued --> submitting: Appel réseau
  submitting --> unknown: Timeout / coupure
  submitting --> failed: Erreur 4xx métier
  submitting --> pending: ACK serveur PENDING
  unknown --> submitting: Sync retry (même clé)
  pending --> processing: Ops / simulation
  processing --> completed: Payé (COMPLETED/PAID)
  processing --> failed: Échec
  processing --> cancelled: Annulation
  pending --> cancelled: Annulation
  completed --> [*]
  failed --> [*]
  cancelled --> [*]
```

Légende : `queued` / `submitting` / `unknown` = **client only** ; `pending`+ = **serveur**.
