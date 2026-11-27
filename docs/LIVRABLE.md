# Livrable — Test technique Rich Digital Consulting

**Monorepo :** `mobilleapp/` (Flutter) + `mobileappbackend/` (NestJS)  
**API déployée :** https://rdc-technical-test-api.onrender.com  
**Swagger :** https://rdc-technical-test-api.onrender.com/api/docs  
**Firebase :** projet gratuit `walletapp-2517a` (`google-services.json`)

Ce document répond aux exigences de livraison : parcours, architecture, gestion d’état, stockage, mécanismes, tests, README (choix / alternatives / risques / limites), schémas et diagrammes.

Les diagrammes Mermaid sont aussi dans [diagrammes.md](diagrammes.md).  
Les captures / vidéo : [captures/README.md](captures/README.md).

---

## 1. Lancement

### Backend (local)

```bash
cd mobileappbackend
cp .env.example .env
# DATABASE_URL (Postgres) + JWT_ACCESS_SECRET (>= 32 chars)
npm install
npm run start:dev
```

- API : `http://127.0.0.1:3001/api/v1` (port typique du projet)
- Swagger : `http://127.0.0.1:3001/api/docs`

### Mobile (dev)

```bash
cd mobilleapp
flutter pub get
dart run build_runner build   # si Drift généré manquant
flutter run -t lib/main_dev.dart
```

| Cible | `API_BASE_URL` |
| --- | --- |
| iOS Simulator | `http://127.0.0.1:3001/api/v1` (défaut) |
| Android Emulator | `http://10.0.2.2:3001/api/v1` |
| Appareil physique | `http://<IP-LAN>:3001/api/v1` |

### Mobile (prod / démo Render)

```bash
flutter run -t lib/main.dart
# défaut : https://rdc-technical-test-api.onrender.com/api/v1
```

Variables Render recommandées pour la démo sans SMS :

```text
SIMULATION_ENABLED=true
OTP_EXPOSE_IN_RESPONSE=true
FIREBASE_SERVICE_ACCOUNT_JSON=<json service account>
```

APK démo :

```bash
flutter build apk --split-per-abi -t lib/main.dart
# → build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

### Scripts FCM (serveur simulé)

```bash
cd mobileappbackend

# Changer le statut d’un transfert → push FCM + effets wallet (recommandé)
npm run transfer:status -- --id <TRANSFER_UUID> --status COMPLETED

# Push manuelle via Admin SDK
npm run fcm:send -- \
  --token <FCM_DEVICE_TOKEN> \
  --title "Transfert payé" \
  --body "Votre transfert a été complété" \
  --type TRANSFER_STATUS_CHANGED \
  --transferId <TRANSFER_UUID> \
  --status COMPLETED
```

---

## 2. Parcours utilisateur (conçu et implémenté)

1. **Splash / gate** — session Secure Storage ? sinon téléphone ; sinon PIN / biometrie.
2. **OTP** — numéro → `POST /auth/otp/request` → code SMS **simulé** (`devCode` affiché) → `POST /auth/otp/verify` → tokens.
3. **Setup PIN** (première fois) puis **Home** (solde, historique, envoyer).
4. **Envoi transfert** — montant + destinataire → file locale (Drift) + `Idempotency-Key` → API.
5. **Suivi** — statuts locaux / serveur ; sync périodique + au retour réseau.
6. **Push FCM** — changement de statut (app ouverte / fond / tuée) ; tap → `/transfers/:id`.
7. **Historique offline** — lecture Drift sans réseau.
8. **Verrouillage** — inactivité 30 min ; PIN (SHA-256) ou biométrie.
9. **Déconnexion** — `POST /auth/logout` + purge session locale (intents non résolus conservés).

---

## 3. Architecture

### Principes

- **Feature-first / vertical slices** (auth, session, lock, transfers, notifications, wallet, home, gate).
- **Clean Architecture** : Presentation → Domain ← Data.
- **MVVM** : Pages / Widgets + ViewModels (`Notifier` Riverpod) + UseCases + Repository contracts.
- **Composition root** : `lib/app/wiring.dart` (`WalletScope`) injecte les ports (`lib/app/ports.dart`).
- **Navigation** : GoRouter (`lib/router/app_router.dart`) compose les routes par feature.
- **Backend** : NestJS modules (auth, sessions, devices, transfers, notifications, sync, simulation, health) + Postgres.

Schéma des couches et de la gestion d’état : voir [§ Diagrammes](#8-schémas-exigés) et [diagrammes.md](diagrammes.md).

### Structure mobile (extrait)

```text
lib/
  app/                 # wiring + ports (DI)
  core/                # config, Dio, Drift, Firebase, thème
  features/
    auth/              # request_otp, verify_otp
    session/           # SessionStore, SessionManager, ledger
    lock/              # PIN / biometrie / inactivité
    transfers/         # submit, history, details, sync, shared
    notifications/     # FCM bind + register device + inbox
    wallet/            # solde
    home/              # shell, profil
    gate/              # splash
  router/
```

---

## 4. Gestion d’état

| Couche | Techno | Rôle |
| --- | --- | --- |
| UI | Flutter Widgets | Rendu uniquement |
| Présentation | Riverpod `Notifier` / `NotifierProvider` | État écran + actions |
| Application | UseCases | Règles métier ciblées |
| Domaine | modèles + ports repository | Indépendant Flutter/HTTP |
| Infra | Dio, Drift, Secure Storage, FCM | Implémentations |

ViewModels notables : `RequestOtp`, `VerifyOtp`, `CurrentSession`, `LocalLock`, `SubmitTransfer`, `TransferHistory`, `WalletBalance`, `NotificationInbox`.

Signaux transverses : `transferHistoryTickProvider`, `walletBalanceTickProvider` (rafraîchir après push / sync).

---

## 5. Stockage sécurisé — quoi, où, pourquoi

| Donnée | Où | Forme | Pourquoi |
| --- | --- | --- | --- |
| Access / refresh tokens | `flutter_secure_storage` | Chaînes | Keychain / EncryptedSharedPreferences |
| userId, phone, displayName | Secure Storage | Texte | Identité session |
| PIN | Secure Storage | **SHA-256** (jamais le PIN clair) | Verrouillage local |
| `deviceId` | Secure Storage | UUID stable | Corrélation sessions / appareils |
| Token FCM | Secure Storage | Texte | Ré-enregistrement |
| Solde cache | Secure Storage | montant + devise + ts | Affichage rapide / offline court |
| Intents de transfert | Drift SQLite (`wallet_app.sqlite`) | Lignes + `idempotencyKey` unique | Offline-first + anti-doublon |
| Métadonnées sync | Drift `SyncMeta` | `last_synced_at` | Sync incrémentale |
| OTP | **Jamais** stocké localement | — | Éphémère, serveur hashé |
| Inbox notifs | Mémoire (Riverpod) | Liste | Pas de persistance locale requise |

**Téléphone perdu / volé**

- Tokens et PIN sont sur l’appareil (Secure Storage) : un voleur avec appareil déverrouillé peut utiliser la session jusqu’à expiration / révocation.
- Mitigation côté serveur : refresh TTL, `POST /auth/logout-all`, liste `/sessions`, révocation.
- Côté app : déconnexion, verrouillage PIN/biométrie après inactivité, nouveau `deviceId` à réinstall.
- Limite connue : l’UI n’expose pas encore « déconnecter tous les appareils » (`logout-all` existe côté API).

---

## 6. Mécanismes clés

### Session

1. Connexion OTP → access JWT (~15 min) + refresh opaque (~30 j, hash en base).
2. Dio attache Bearer ; **401** → refresh single-flight → retry une fois.
3. Refresh = **rotation** (ancienne session révoquée).
4. Splash + Secure Storage = « rester connecté » sans ressaisir le téléphone.
5. Lock local (PIN/bio) après 30 min d’inactivité.
6. Logout : révoque session serveur + purge locale (garde intents `queued` / `submitting` / `unknown`).

### Transferts & idempotence

1. Création d’un intent local (UUID + **Idempotency-Key** UUID) **avant** l’appel réseau.
2. Header `Idempotency-Key` sur `POST /transfers`.
3. Timeout / coupure → statut local `unknown` ; **même clé** au retry.
4. Serveur : contrainte UNIQUE `(senderId, idempotencyKey)` + fingerprint payload ; même clé + même payload → même transfert ; payload différent → `409`.
5. Scénario `ACCEPT_THEN_DISCONNECT` : persisté côté serveur même si la réponse HTTP est perdue.

### Offline & sync

- Historique : lecture Drift d’abord ; refresh remote si online.
- `TransferSyncService` : au login, au retour réseau, toutes les ~30 s.
- Sync pending + `GET /sync/changes?since=`.

### FCM

- Firebase gratuit + `google-services.json`.
- Foreground → notification locale ; background / killed → tray système.
- Tap → deep link `/transfers/:id`.
- Enregistrement `POST /notifications/devices/register` après login.
- Serveur : `FcmPushService` + scripts `fcm:send` / `transfer:status`.

### Serveur simulé (réalisme)

Scénarios `/api/v1/dev/simulation/*` : `SLOW_30S`, `TIMEOUT`, `NETWORK_CUT`, `ACCEPT_THEN_DISCONNECT`, `HTTP_500/503`, `SESSION_EXPIRED/REVOKED`.  
OTP SMS simulé via `devCode`. Pas de progression automatique PENDING→COMPLETED : pilotée par simulation / script (comme un back-office ops).

---

## 7. Tests qui prouvent les besoins

### Mobile (`cd mobilleapp && flutter test`)

| Fichier | Besoin prouvé |
| --- | --- |
| `test/transfer_repository_idempotency_test.dart` | Intent persisté **avant** l’appel ; timeout → `unknown` ; retry **conserve la même** `idempotencyKey` |
| `test/submit_transfer_use_case_test.dart` | Validation métier (E.164, montant > 0) avant envoi |
| `test/transfer_status_test.dart` | Mapping statuts (`PAID`/`COMPLETED` → « Payé », flags client-only) |
| `test/dio_base_url_test.dart` | Base URL `/api/v1` normalisée (évite 404 de préfixe) |
| `test/widget_test.dart` | Résolution config / flavor |

### Backend (`cd mobileappbackend && npm test`)

| Fichier | Besoin prouvé |
| --- | --- |
| `src/common/utils/crypto.util.spec.ts` | Stabilité du fingerprint d’idempotence (`hashTransferRequest`) |

### Ce qui a été réellement testé hors unitaires

| Scénario | Où | Résultat |
| --- | --- | --- |
| Health API Render | `GET …/api/v1/health` | `200` |
| Build APK release split-ABI | Android Gradle | OK (`armeabi-v7a`, `arm64-v8a`, `x86_64`) |
| OTP + `devCode` | API + écran OTP (dev / Render avec flags) | Connexion sans SMS |
| Simulation lenteur | `SLOW_30S` + timeout Dio 45 s | Observable |
| Idempotence offline | test unitaire + design ACCEPT_THEN_DISCONNECT | Couvert en test + scénario serveur |

**Limites de couverture :** pas (encore) de tests widget E2E auth/FCM/lock ; e2e Nest scaffold obsolète. Les preuves critiques (idempotence, validation transfert, fingerprint) sont unitaires.

---

## 8. Schémas exigés

### 8.1 Couches + gestion d’état

```mermaid
flowchart TB
  subgraph Presentation
    UI[Pages / Widgets]
    VM[ViewModels Riverpod Notifier]
  end
  subgraph Domain
    UC[UseCases]
    PORT[Repository ports]
    MODEL[Domain models]
  end
  subgraph Data
    REM[Remote: Dio → Nest]
    LOC[Local: Drift SQLite]
    SEC[Secure Storage]
    FCM[FCM + Local notifications]
  end
  UI --> VM
  VM --> UC
  UC --> PORT
  PORT --> REM
  PORT --> LOC
  VM --> SEC
  VM --> FCM
  REM --> API[NestJS / Postgres]
```

### 8.2 Séquence envoi — coupure réseau + redémarrage

```mermaid
sequenceDiagram
  actor U as Client
  participant UI as App UI
  participant Repo as TransferRepository
  participant DB as Drift local
  participant API as Nest API
  participant PG as Postgres

  U->>UI: Confirme envoi
  UI->>Repo: queueAndSubmit(montant, destinataire)
  Repo->>DB: INSERT intent + idempotencyKey (queued)
  Repo->>API: POST /transfers + Idempotency-Key
  Note over API: Coupure / timeout / ACCEPT_THEN_DISCONNECT
  API--xRepo: Pas de réponse HTTP utile
  Repo->>DB: status = unknown (même clé conservée)
  Note over U,DB: App tuée / redémarrage téléphone
  U->>UI: Relance l'app (session Secure Storage)
  UI->>Repo: TransferSyncService.syncPending
  Repo->>DB: Lit intents unknown/queued
  Repo->>API: POST /transfers (MÊME Idempotency-Key)
  API->>PG: UNIQUE (senderId, key) → retourne le même transfert
  API-->>Repo: 200 + transfer existant
  Repo->>DB: Upsert remoteId + statut serveur
  UI-->>U: Historique à jour (pas de double envoi)
```

Versions exportables / commentaires : [diagrammes.md](diagrammes.md).

---

## 9. Choix, alternatives écartées, risques

### Choix retenus

| Sujet | Choix | Pourquoi |
| --- | --- | --- |
| État | Riverpod + MVVM | DI + testabilité ViewModels, slices indépendantes |
| Offline | Drift / SQLite | Intentions de transfert queryables + sync |
| Secrets | flutter_secure_storage | Standard plateforme |
| Auth | OTP simulé + JWT + refresh rotation | Aligné mobile money (session longue, access court) |
| Anti-doublon | Idempotency-Key client **et** contrainte serveur | Résiste aux retries / coupures |
| Push | FCM imposé + Admin SDK serveur | Gratuit + deep link |
| Simulation | Intercepteur Nest scénarios | Lenteurs / coupures réalistes sans chaos tooling |

### Alternatives écartées

| Alternative | Pourquoi non |
| --- | --- |
| Bloc / GetX comme state global | Moins adapté au découpage ports / slices voulu |
| Hive / SharedPreferences pour transferts | Moins adapté aux requêtes / sync structurée |
| Token access long sans refresh | Moins sûr ; pas de rotation |
| Idempotence uniquement serveur | Perte de réponse HTTP → risque de double POST client |
| SMS gateway réel | Hors scope ; `devCode` suffit pour le test |
| Progression auto PENDING→COMPLETED | Moins contrôlable pour la démo ; back-office simulé préféré |

### Risques et traitements

| Risque | Traitement |
| --- | --- |
| Double transfert | Clé locale immuable + UNIQUE serveur + fingerprint |
| Token volé sur appareil | PIN/bio, TTL access, logout-all API, refresh rotation |
| FCM non configuré | Token `fake-…` ignoré serveur ; app reste utilisable |
| Free Render sleep | Cold start ; health check avant démo |
| Postgres free expire ~30 j | Recréer DB / Blueprint si besoin |
| OTP exposé en démo | Uniquement flags simulation ; jamais en prod réelle |
| Sync conflictuelle | last-write via remoteId + sync since ; intents locaux non résolus conservés au logout |

---

## 10. Limites connues

- Pas d’UI « révoquer toutes les sessions » (API `logout-all` prête).
- Inbox notifications non persistée (mémoire).
- `shared_preferences` dans pubspec mais inutilisé.
- E2E Nest / tests widget parcours incomplets.
- Confirmation PIN avant chaque transfert : API ViewModel présente, non branchée sur le formulaire.
- Free FCM / Render : pas de SLA ; adapté démo uniquement.
- Captures Figma dans `mobilleapp/docs/` = maquettes ; **captures appareil** à déposer dans `docs/captures/` (voir checklist).

---

## 11. Correspondance besoins métier → implémentation

| Besoin | Où |
| --- | --- |
| Auth téléphone + OTP SMS simulé | `auth/*`, `AuthService.requestOtp` + `devCode` |
| Accès rapide suivants | Secure Storage + splash + refresh Dio |
| Session complète | JWT, refresh rotation, lock, logout, devices/sessions API |
| Stockage sécurisé | §5 + `SessionStore` |
| FCM temps réel + deep link | `PushMessagingBind`, `PushDeviceHost`, `FcmPushService`, scripts |
| Historique offline | Drift + `GetTransferHistoryUseCase` |
| Envoi + suivi jusqu’au paiement | Submit + sync + `PATCH …/status` → `COMPLETED` |
| Jamais deux fois le même transfert | Idempotency client/serveur + tests |
| Serveur simulé réaliste | Module simulation Nest |

---

## 12. Fichiers de référence rapide

```text
docs/LIVRABLE.md                          ← ce document
docs/diagrammes.md
docs/captures/README.md
mobilleapp/README.md
mobileappbackend/README.md
mobilleapp/lib/app/wiring.dart
mobilleapp/lib/features/transfers/shared/data/transfer_repository_impl.dart
mobilleapp/test/transfer_repository_idempotency_test.dart
mobileappbackend/scripts/send-fcm.mjs
mobileappbackend/scripts/set-transfer-status.mjs
```
