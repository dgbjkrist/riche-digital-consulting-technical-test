# Livrable — Test technique Rich Digital Consulting

**Monorepo :** `mobilleapp/` (Flutter) + `mobileappbackend/` (NestJS)  
**API déployée :** https://rdc-technical-test-api.onrender.com  
**Swagger :** https://rdc-technical-test-api.onrender.com/api/docs  
**Firebase :** projet gratuit `walletapp-2517a`

Diagrammes : [diagrammes.md](diagrammes.md) · PDF : [pdf/](pdf/) · Captures : [captures/README.md](captures/README.md)

---

## 1. Lancement

### Backend

```bash
cd mobileappbackend
cp .env.example .env
npm install && npm run start:dev
```

### Mobile (dev)

```bash
cd mobilleapp
flutter pub get
flutter run -t lib/main_dev.dart
```

### Mobile (prod / Render)

```bash
flutter run -t lib/main.dart
# API : https://rdc-technical-test-api.onrender.com/api/v1
```

Démo sans SMS (Render) :

```text
SIMULATION_ENABLED=true
OTP_EXPOSE_IN_RESPONSE=true
FIREBASE_SERVICE_ACCOUNT_JSON=<json>
```

### Scripts FCM

```bash
cd mobileappbackend
npm run transfer:status -- --id <UUID> --status COMPLETED
npm run fcm:send -- --token <TOKEN> --title "…" --body "…" --transferId <UUID>
```

---

## 2. Parcours utilisateur

1. Splash → session Secure Storage ? sinon téléphone  
2. OTP simulé (`devCode`) → tokens  
3. Setup PIN → Home (solde, historique, envoi)  
4. Envoi transfert → **confirmation PIN/bio** → Drift + Idempotency-Key → API  
5. Suivi / sync ; historique offline  
6. Push FCM → tap → détail transfert  
7. Verrouillage après inactivité ; **5 PIN faux → purge session → re-OTP**  
8. Déconnexion Profil  

---

## 3. Architecture

- Feature-first / vertical slices  
- Clean Architecture : Presentation → Domain ← Data  
- MVVM + Riverpod (`Notifier`)  
- Composition root : `lib/app/wiring.dart`  
- GoRouter compose les routes par feature  
- Backend NestJS + Postgres  

Voir schéma couches : [diagrammes.md](diagrammes.md#1-schéma-des-couches-et-de-la-gestion-détat)  
Image PDF : `assets/couches-etat.png`

---

## 4. Gestion d’état

| Couche | Techno |
| --- | --- |
| UI | Widgets |
| Présentation | Riverpod ViewModels |
| Application | UseCases |
| Domaine | modèles + ports |
| Infra | Dio, Drift, Secure Storage, FCM |

---

## 5. Stockage sécurisé

| Donnée | Où | Forme |
| --- | --- | --- |
| Tokens access/refresh | Secure Storage | clair chiffré OS |
| PIN | Secure Storage | **SHA-256** |
| Compteur tentatives PIN | Secure Storage | entier |
| deviceId, FCM, solde cache | Secure Storage | texte |
| Intents transfert | Drift SQLite | + `idempotencyKey` unique |
| OTP | **jamais** local | hash serveur |

---

## 6. Défense locale (téléphone perdu / volé)

| Mesure | Détail |
| --- | --- |
| Secure Storage | Tokens / PIN hash hors SharedPreferences |
| PIN + biométrie | Verrouillage après inactivité |
| PIN avant chaque transfert | `ConfirmPinSheet` avant `submit()` |
| **Max 5 tentatives PIN** | Au 5ᵉ échec : `logout` local (tokens + PIN effacés) → retour écran téléphone / OTP obligatoire |
| Compteur reset | PIN correct ou nouveau setup PIN |
| Pas d’OTP en local | Réduit la surface si dump stockage |

**Comportement au lockout PIN :** l’app ne garde plus de session utilisable ; il faut se reconnecter avec le numéro + OTP. Un voleur qui brute-force le PIN ne conserve pas l’accès après 5 essais.

---

## 7. Défense serveur

| Mesure | Détail |
| --- | --- |
| Access JWT court (~15 min) | Fenêtre d’abus limitée |
| Refresh opaque hashé + **rotation** | Ancien refresh invalidé à chaque renouvellement |
| `POST /auth/logout` | Révoque la session courante |
| `POST /auth/logout-all` | Révoque toutes les sessions (API prête ; UI globale encore limitée) |
| `/sessions` | Lister / supprimer une session appareil |
| OTP hashé + TTL | Pas de SMS clair en base |
| Idempotency-Key UNIQUE | Empêche double débit même si retries |
| Throttling | Limite flood OTP / API |
| FCM | Tokens `fake-…` ignorés ; push lié aux devices enregistrés |

**Téléphone perdu — procédure attendue :** depuis un autre appareil, OTP → (idéal) `logout-all` → anciennes sessions mortes même si le voleur avait le PIN.

---

## 8. Mécanismes clés

### Session

OTP → JWT + refresh → Dio refresh single-flight sur 401 → lock inactivité → logout / lockout PIN.

### Transferts & idempotence

Intent local **avant** réseau ; même clé au retry ; serveur UNIQUE + fingerprint ; scénario `ACCEPT_THEN_DISCONNECT`.

### Offline & sync

Drift first ; `TransferSyncService` (login, reconnect, ~30 s).

### FCM

Foreground (local notif) / background / killed ; deep link `/transfers/:id` ; scripts `fcm:send` / `transfer:status`.

### Simulation

`SLOW_30S`, `TIMEOUT`, `NETWORK_CUT`, `ACCEPT_THEN_DISCONNECT`, `HTTP_5xx`, `SESSION_*`.

Séquence coupure / redémarrage : [diagrammes.md](diagrammes.md#2-diagramme-de-séquence--envoi-avec-coupure-et-redémarrage) · `assets/sequence-envoi.png`

---

## 9. Tests

```bash
cd mobilleapp && flutter test
cd mobileappbackend && npm test
```

| Test | Preuve |
| --- | --- |
| `local_lock_pin_attempts_test.dart` | Lockout après 5 PIN faux ; reset après succès |
| `transfer_repository_idempotency_test.dart` | Intent avant réseau ; même clé au retry |
| `submit_transfer_use_case_test.dart` | Validation E.164 / montant |
| `transfer_status_test.dart` | Mapping statuts |
| `crypto.util.spec.ts` | Fingerprint idempotence serveur |

Aussi vérifié : health Render `200`, build APK release split-ABI.

---

## 10. Choix / alternatives / risques

**Retenus :** Riverpod+MVVM, Drift, Secure Storage, JWT+refresh rotation, Idempotency-Key double bout, FCM Admin, simulation Nest.

**Écartés :** Bloc global, tokens longs sans refresh, idempotence serveur seule, SMS réel, auto-complétion PENDING→COMPLETED.

| Risque | Traitement |
| --- | --- |
| Brute-force PIN | 5 tentatives → purge session |
| Double transfert | Clé immuable + UNIQUE serveur |
| Appareil volé | PIN/bio + TTL + logout-all |
| FCM absent | fake token ignoré |
| Render sleep | cold start ; health avant démo |

---

## 11. Limites connues

- **UI « déconnecter tous les appareils »** pas encore exposée (`logout-all` API OK).  
- Après 5 PIN faux, re-auth OTP obligatoire (voulu) — pas de déblocage admin local.  
- Biométrie échouée ne consomme **pas** le compteur PIN (seul le PIN faux incrémente).  
- Inbox notifs en mémoire seulement.  
- Couverture E2E widget / Nest limitée.  
- Free Render / FCM / Postgres : démo, pas de SLA.  
- Captures appareil à ajouter dans `livrable/captures/` (maquettes Figma ≠ preuves runtime).

---

## 12. Mapping besoins → code

| Besoin | Implémentation |
| --- | --- |
| Auth OTP simulé | `auth/*`, `devCode` |
| Session rapide | Secure Storage + splash + refresh |
| Perte / vol | PIN/bio, 5 tentatives, logout, logout-all API |
| Stockage sécurisé | `SessionStore` + Drift |
| FCM + deep link | `PushMessagingBind`, scripts |
| Historique offline | Drift + sync |
| Anti-doublon | Idempotency client/serveur + tests |
| Serveur simulé | Module simulation |
