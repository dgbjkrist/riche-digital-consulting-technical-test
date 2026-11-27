# Rich Digital Consulting — Technical Test (WalletApp / FinPay)

Monorepo : **`mobilleapp/`** (Flutter) + **`mobileappbackend/`** (NestJS) + **`livrable/`** (docs & PDF).

- API prod : https://rdc-technical-test-api.onrender.com  
- Swagger : https://rdc-technical-test-api.onrender.com/api/docs  
- Livrable détaillé : [`livrable/LIVRABLE.md`](livrable/LIVRABLE.md) · PDF : [`livrable/pdf/`](livrable/pdf/)

---

## Architecture et gestion d’état

L’app mobile suit une **architecture feature-first** (vertical slices) combinée à **Clean Architecture** et **MVVM** :

| Couche | Responsabilité | Exemple (transfert) |
| --- | --- | --- |
| Presentation | Widgets + ViewModels | `TransferFormView`, `SubmitTransferViewModel` |
| Domain | UseCases, entities, ports | `SubmitTransferUseCase`, `TransferRepository` |
| Data | Implémentations IO | `TransferRepositoryImpl`, Dio, Drift |

Composition root : `mobilleapp/lib/app/wiring.dart` (`WalletScope` + overrides Riverpod).  
Navigation : GoRouter compose les routes par feature (`auth`, `transfers`, `lock`, …).

Schémas : [`livrable/assets/couches-mvvm.png`](livrable/assets/couches-mvvm.png), [`livrable/assets/gestion-etat-riverpod.png`](livrable/assets/gestion-etat-riverpod.png).

---

## Principes architecturaux

1. **Dependency rule** — Domain pur Dart ; pas d’import Flutter / Dio / Drift dans le Domain.  
2. **Dependency inversion** — les UseCases dépendent de ports ; Data implémente.  
3. **Une slice = une responsabilité** — `submit_transfer`, `list_transfer_history`, `synchronize_transfers`, etc.  
4. **UI sans métier** — les Widgets appellent le ViewModel ; le ViewModel orchestre UseCase / ports.  
5. **Offline-first pour les mutations critiques** — persister localement avant le réseau (transferts).  
6. **Idempotence bout-en-bout** — clé UUID côté client + contrainte UNIQUE côté Nest.

---

## Gestion d’état Riverpod

Riverpod 3 (`Notifier` / `NotifierProvider`) remplace un Cubit/Bloc global.

**Exemple — envoi de transfert :**

```text
TransferFormView
  → ref.read(submitTransferProvider.notifier).submit()
  → SubmitTransferViewModel (SubmitTransferState: busy / error / result)
  → SubmitTransferUseCase
  → TransferRepository.queueAndSubmit
  → Drift puis NestJS
  → ref.watch rebuild l’UI
```

Providers notables : `submitTransferProvider`, `transferHistoryProvider`, `currentSessionProvider`, `localLockProvider`, `walletBalanceProvider`.  
Signaux transverses : `transferHistoryTickProvider` / `walletBalanceTickProvider` (rafraîchir après push ou sync).

---

## Cycle de vie du transfert

1. Validation UI + **PIN/bio**  
2. Génération `idempotencyKey`  
3. Insert Drift (`queued`)  
4. `POST /transfers` + header `Idempotency-Key`  
5. Succès → statut serveur (`pending`…) ; timeout → `unknown` **sans changer la clé**  
6. `TransferSyncService` réessaie / poll  
7. Ops/simulation → `COMPLETED` → **FCM** → deep link détail  

Schéma annoté : [`livrable/LIVRABLE.md`](livrable/LIVRABLE.md) §6 · image [`sequence-envoi.png`](livrable/assets/sequence-envoi.png).

---

## Stratégie offline-first

| Store | Contenu |
| --- | --- |
| **Secure Storage** | Tokens, PIN hash, tentatives PIN, deviceId, FCM, solde cache |
| **Drift SQLite** | Intents de transfert + métadonnées de sync |

- Historique : lecture locale d’abord, refresh remote si online.  
- Sync : au login, au retour réseau, périodique (~30 s).  
- Logout : purge session ; conserve les intents non résolus (`queued` / `submitting` / `unknown`).

Schéma : [`livrable/assets/stockage.png`](livrable/assets/stockage.png).

---

## Backend et Notifications

**NestJS** (`mobileappbackend/`) : Auth OTP (+ `devCode` en démo), JWT + refresh rotatif, Transfers idempotents, Sync, Simulation réseau (`SLOW_30S`, `ACCEPT_THEN_DISCONNECT`, …), Wallet.

**FCM** : enregistrement `POST /notifications/devices/register` ; push sur changement de statut ; scripts :

```bash
npm run transfer:status -- --id <UUID> --status COMPLETED
npm run fcm:send -- --token <DEVICE_TOKEN> --title "…" --body "…" --transferId <UUID>
```

Foreground → notif locale ; background / killed → tray système ; tap → `/transfers/:id`.

---

## Alternatives écartées et justificatifs

| Sujet | Choix retenu | Alternative écartée | Pourquoi |
| --- | --- | --- | --- |
| État | Riverpod + MVVM | Bloc/Cubit global, GetX | DI fine par slice, test ViewModels, aligné vertical slices |
| Offline | Drift / SQLite | Hive / SharedPreferences seuls | Requêtes, contraintes d’unicité, sync structurée |
| Secrets | flutter_secure_storage | SQLite / prefs | Keystore OS pour tokens et PIN |
| Auth | OTP simulé + JWT court + refresh rotation | Access long lived | Moins de surface si appareil compromis |
| Anti-doublon | Idempotency-Key client **et** UNIQUE serveur | Retry naïf / serveur seul | Résiste aux timeouts et `ACCEPT_THEN_DISCONNECT` |
| Push | FCM (imposé) + Admin SDK | Polling seul | Temps réel fg/bg/killed + deep link |
| Progression statut | Pilotée (simulation / script) | Auto PENDING→COMPLETED | Contrôle démo / back-office réaliste |
| SMS | `devCode` | Gateway SMS réelle | Hors scope du test technique |

---

## Démarrage rapide

```bash
cd mobileappbackend && cp .env.example .env && npm install && npm run start:dev
cd mobilleapp && flutter pub get && flutter run -t lib/main_dev.dart
```

Tests : `cd mobilleapp && flutter test` · `cd mobileappbackend && npm test`

Limite sécurité locale : **5 PIN faux → purge session → nouvel OTP** (détail dans le livrable, une phrase aussi dans les limites).
