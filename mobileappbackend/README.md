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

## Tests

```bash
npm test
npm run build
```
