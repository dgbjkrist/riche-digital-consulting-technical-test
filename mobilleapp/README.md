# WalletApp (mobilleapp)

Flutter wallet client — Clean Architecture / MVVM / Riverpod / vertical slices, offline-first transfers with Drift + idempotency keys, Dio refresh, fake-safe FCM.

## Livrable (architecture, risques, diagrammes, captures)

Voir le dossier monorepo **[`../livrable/`](../livrable/)** :

- [`../livrable/LIVRABLE.md`](../livrable/LIVRABLE.md) — défenses locale/serveur, **limite 5 PIN**, limites
- [`../livrable/diagrammes.md`](../livrable/diagrammes.md) + PDF dans `../livrable/pdf/`
- [`../livrable/captures/README.md`](../livrable/captures/README.md)

### Sécurité locale (extrait)

- PIN / biométrie après inactivité et **avant chaque transfert**
- **5 tentatives PIN max** → session purgée → reconnexion OTP obligatoire

## Run (dev)

```bash
# Terminal 1 — NestJS backend (port 3001: Colima often owns IPv4 :3000)
cd ../mobileappbackend && npm run start:dev

# Terminal 2 — Flutter
flutter pub get
dart run build_runner build
flutter run -t lib/main_dev.dart
# Android emulator:
#   --dart-define=API_BASE_URL=http://10.0.2.2:3001/api/v1
# Physical device:
#   --dart-define=API_BASE_URL=http://<LAN-IP>:3001/api/v1
```

Nest base path is **`/api/v1`** (global prefix + versioning). Default port **3001**.

- iOS simulator → `http://127.0.0.1:3001/api/v1` (default in `main_dev`)
- Android emulator → `http://10.0.2.2:3001/api/v1`
- Physical device → `http://<LAN-IP>:3001/api/v1`
- Swagger → http://127.0.0.1:3001/api/docs

## Production / demo API (Render)

Prod entrypoint (`lib/main.dart`) uses:

`https://rdc-technical-test-api.onrender.com/api/v1`

```bash
flutter run -t lib/main.dart
# or override:
# flutter run -t lib/main.dart --dart-define=API_BASE_URL=https://rdc-technical-test-api.onrender.com/api/v1
```

### Tester contre Render (OTP + simulation) — APK pour testeurs

Sur Render → Environment, ajoute puis **Redeploy** :

```text
SIMULATION_ENABLED=true
OTP_EXPOSE_IN_RESPONSE=true
```

Sans `OTP_EXPOSE_IN_RESPONSE` (ou `SIMULATION_ENABLED`), l’API prod ne renvoie **pas** le code OTP (pas de SMS) → les testeurs ne peuvent pas se connecter.

Build APK démo (Render) :

```bash
flutter build apk \
  -t lib/main.dart \
  --dart-define=API_BASE_URL=https://rdc-technical-test-api.onrender.com/api/v1
```

Fichier : `build/app/outputs/flutter-apk/app-release.apk`

Dans l’app : après “Continuer”, l’écran OTP affiche **Code de test : 123456**.

Simulation réseau / timeouts : uniquement via Swagger  
`POST /api/v1/dev/simulation/activate` (ex. `{"scenario":"SLOW_30S"}`), puis refaire l’action dans l’app.  
Reset : `POST /api/v1/dev/simulation/reset`.

Sans `SIMULATION_ENABLED=true` sur Render, `/api/v1/dev/*` répond `403`.

Swagger (prod): https://rdc-technical-test-api.onrender.com/api/docs

If OTP still 404, check `lsof -nP -iTCP:3000,3001 -sTCP:LISTEN` — Flutter must not hit Colima’s SSH on `:3000`.

## Architecture

See `lib/main_dev.dart` → `bootstrap.dart` → `WalletScope` (`app/wiring.dart`) → `WalletApp`.

Feature slices live under `lib/features/` (auth, session, transfers, lock, notifications, wallet, home, gate).

## Push FCM

- `android/app/google-services.json` (projet Firebase `walletapp-2517a`)
- Plugin Gradle `com.google.gms.google-services`
- Foreground → notification locale ; background / killed → tray système
- Tap → ouverture `/transfers/:id`
- Après login, le token est enregistré sur `POST /notifications/devices/register` ; le serveur envoie alors le push **bonus 20 000 XOF** si pas encore envoyé

Côté serveur, configurer `FIREBASE_SERVICE_ACCOUNT_JSON` (voir `mobileappbackend/README.md`).
