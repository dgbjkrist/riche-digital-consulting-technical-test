# Diagrammes — couches, état, séquence d’envoi

Les PNG dans `assets/` sont rendus en **grande largeur** pour éviter toute coupure dans les PDF.

| Diagramme | Mermaid | Image |
| --- | --- | --- |
| Couches + état | ci-dessous | [assets/couches-etat.png](assets/couches-etat.png) |
| Séquence envoi | ci-dessous | [assets/sequence-envoi.png](assets/sequence-envoi.png) |
| Statuts transfert | ci-dessous | [assets/statuts-transfert.png](assets/statuts-transfert.png) |

---

## 1. Schéma des couches et de la gestion d’état

![Couches et gestion d’état](assets/couches-etat.png)

```mermaid
flowchart TB
  subgraph P["Presentation"]
    W["Widgets / Pages<br/>GoRouter"]
    VM["ViewModels<br/>Riverpod Notifier"]
  end

  subgraph D["Domain"]
    UC["UseCases"]
    RP["Repository ports"]
    M["Domain models"]
  end

  subgraph A["Data / Infrastructure"]
    Dio["DioClient<br/>Bearer + refresh 401"]
    Drift["Drift SQLite"]
    SS["Secure Storage<br/>tokens, PIN hash, tentatives"]
    Push["FCM + local notifications"]
  end

  subgraph S["Serveur NestJS"]
    API["/api/v1/*"]
    PG[(Postgres)]
    Sim["Simulation"]
    FcmAdmin["Firebase Admin"]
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

---

## 2. Diagramme de séquence — envoi avec coupure et redémarrage

![Séquence envoi coupure / redémarrage](assets/sequence-envoi.png)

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
    Note over User,Local: A. Offline-first
    User->>App: Valide + PIN/bio
    App->>Local: Intent + idempotencyKey
  end

  rect rgb(255,245,238)
    Note over App,Nest: B. Coupure
    App->>Nest: POST /transfers + Idempotency-Key
    Nest->>DB: INSERT éventuel
    Nest--xApp: Timeout / cut
    App->>Local: status=unknown même clé
  end

  rect rgb(245,245,245)
    Note over User,Local: C. Redémarrage
    User->>App: Rouvre l app
    App->>Local: Relit session + intents
  end

  rect rgb(240,255,240)
    Note over App,DB: D. Retry idempotent
    App->>Nest: POST même Idempotency-Key
    Nest->>DB: UNIQUE senderId key
    Nest-->>App: Même transferId
    App->>Local: Upsert statut
  end

  rect rgb(255,250,240)
    Note over Nest,User: E. Paiement + push
    Nest->>DB: COMPLETED
    Nest->>FCM: TRANSFER_STATUS_CHANGED
    FCM-->>App: Notification
    User->>App: Tap deep link
  end
```

---

## 3. Cycle de vie des statuts transfert

![Statuts transfert](assets/statuts-transfert.png)

```mermaid
stateDiagram-v2
  [*] --> queued: Intent local
  queued --> submitting: Réseau
  submitting --> unknown: Timeout
  submitting --> failed: 4xx
  submitting --> pending: ACK serveur
  unknown --> submitting: Retry même clé
  pending --> processing: Simulation
  processing --> completed: Payé
  processing --> failed: Échec
  processing --> cancelled: Annulation
  pending --> cancelled: Annulation
  completed --> [*]
  failed --> [*]
  cancelled --> [*]
```

`queued` / `submitting` / `unknown` = client · `pending`+ = serveur
