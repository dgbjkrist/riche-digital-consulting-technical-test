# FinPay API (mobileappbackend)

API NestJS REST pour l’application mobile FinPay : authentification OTP, sessions multi-appareils, transferts idempotents, synchronisation offline et scénarios de simulation.

## Stack

- NestJS 12 (ESM)
- PostgreSQL (Neon)
- TypeORM
- JWT (access) + refresh token hashé en base
- Swagger (`/api/docs`)

## Démarrage

```bash
cp .env.example .env
# renseigner DATABASE_URL et JWT_ACCESS_SECRET (>= 32 caractères)

npm install
npm run start:dev
```

- API : `http://localhost:3000/api/v1`
- Swagger : `http://localhost:3000/api/docs`
- Health : `GET /api/v1/health`
- DB : `GET /api/v1/health/database`

## Modules

| Module | Préfixe |
| --- | --- |
| Auth OTP / JWT | `/api/v1/auth` |
| Sessions | `/api/v1/sessions` |
| Devices | `/api/v1/devices` |
| Transfers (+ Idempotency-Key) | `/api/v1/transfers` |
| Notifications / FCM | `/api/v1/notifications` |
| Sync offline | `/api/v1/sync` |
| Simulation (dev only) | `/api/v1/dev` |
| Health | `/api/v1/health` |

## Idempotence des transferts

Header obligatoire : `Idempotency-Key`

- Même clé + même payload → retourne le transfert existant
- Même clé + payload différent → `409 Conflict`
- Scénario `ACCEPT_THEN_DISCONNECT` → le transfert est persisté même si la réponse HTTP est perdue ; un retry avec la même clé retrouve le même transfert

## Auth (dev)

`POST /api/v1/auth/otp/request` renvoie `devCode` hors production.

```bash
curl -X POST http://localhost:3000/api/v1/auth/otp/request \
  -H 'Content-Type: application/json' \
  -d '{"phoneNumber":"+2250700000000"}'
```

## Simulation

Les endpoints `/api/v1/dev/*` sont ouverts si :
- `NODE_ENV` ≠ `production`, **ou**
- `SIMULATION_ENABLED=true` (à mettre sur Render pour le test technique)

```bash
curl -X POST http://localhost:3001/api/v1/dev/simulation/activate \
  -H 'Content-Type: application/json' \
  -d '{"scenario":"ACCEPT_THEN_DISCONNECT"}'
```

Scénarios : `NORMAL`, `SLOW_30S`, `TIMEOUT`, `ACCEPT_THEN_DISCONNECT`, `NETWORK_CUT`, `HTTP_500`, `HTTP_503`, `SESSION_EXPIRED`, `SESSION_REVOKED`.

Sur Render : Environment → `SIMULATION_ENABLED=true` et `OTP_EXPOSE_IN_RESPONSE=true` → Redeploy.

Sans SMS réel, `OTP_EXPOSE_IN_RESPONSE` (ou `SIMULATION_ENABLED`) fait renvoyer `{ "devCode": "123456" }` dans `POST /auth/otp/request`. Le mobile l’affiche sur l’écran OTP. Le code apparaît aussi dans les logs Render (`OTP_EXPOSE ...`).

## Wallet

À la **première** création de compte (OTP verify) :
- crédit automatique de **20 000 XOF**
- entrée `wallet_ledger` (`WELCOME_BONUS`)
- notification in-app + push FCM dès que le token FCM est enregistré

Transfert :
- création → débit immédiat (solde insuffisant → `400`)
- `CANCELLED` / `FAILED` → remboursement
- `COMPLETED` → crédit du destinataire s’il a un compte

## FCM (Firebase Cloud Messaging)

1. Firebase Console → Project settings → Service accounts → **Generate new private key**
2. Localement : sauver en `firebase-service-account.json` (gitignored)
3. Sur Render : coller le JSON en une ligne dans `FIREBASE_SERVICE_ACCOUNT_JSON`

Scripts :

```bash
# Push manuelle
npm run fcm:send -- --token DEVICE_TOKEN --title "Test" --body "Hello" \
  --type TRANSFER_STATUS_CHANGED --transferId UUID --status COMPLETED

# Changer un statut (recommandé — déclenche FCM + wallet)
npm run transfer:status -- --id TRANSFER_UUID --status COMPLETED
```

Ou via API simulation :

```bash
curl -X PATCH "$API/dev/transfers/TRANSFER_UUID/status" \
  -H 'Content-Type: application/json' \
  -d '{"status":"COMPLETED"}'
```

### Changer un statut en base (déconseillé)

```sql
UPDATE transfers
SET status = 'COMPLETED', completed_at = NOW(), updated_at = NOW()
WHERE id = 'TRANSFER_UUID';
```

⚠️ Un `UPDATE` SQL **ne** déclenche **pas** le push FCM ni les mouvements wallet. Préfère `npm run transfer:status` ou `PATCH /dev/transfers/:id/status`.

## Tests

```bash
npm test
npm run build
```
