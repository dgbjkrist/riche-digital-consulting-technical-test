# Parcours utilisateur — WalletApp

Document de démonstration du flux **création de compte → transfert**, avec captures générées depuis l’UI Flutter (`flutter test test/parcours_screenshots_test.dart`).

**PDF :** [`../mobilleapp/docs/parcours-utilisateur.pdf`](../mobilleapp/docs/parcours-utilisateur.pdf) · **API :** https://rdc-technical-test-api.onrender.com  
**Captures :** [`captures/`](captures/)

---

## Vue d’ensemble

```mermaid
flowchart LR
  A[Téléphone] --> B[OTP]
  B --> C[PIN setup]
  C --> D[Home]
  D --> E[Formulaire transfert]
  E --> F[Confirm PIN]
  F --> G[Résultat]
  G --> H[Historique]
  D -.-> I[Verrouillage]
```

| Étape | Écran | Fichier |
| --- | --- | --- |
| 1 | Saisie téléphone | [`01-phone.png`](captures/01-phone.png) |
| 2 | Vérification OTP | [`02-otp.png`](captures/02-otp.png) |
| 3 | Création PIN | [`03-pin-setup.png`](captures/03-pin-setup.png) |
| 4 | Home + solde | [`04-home.png`](captures/04-home.png) |
| 5 | Nouveau transfert | [`05-transfer-form.png`](captures/05-transfer-form.png) |
| 6 | Confirmation PIN | [`06-transfer-pin.png`](captures/06-transfer-pin.png) |
| 7 | Résultat transfert | [`07-transfer-result.png`](captures/07-transfer-result.png) |
| 8 | Historique (offline) | [`08-history.png`](captures/08-history.png) |
| 9 | Verrouillage app | [`09-lock.png`](captures/09-lock.png) |

---

## 1. Inscription / connexion — téléphone

L’utilisateur ouvre l’app sans session. Il saisit son numéro (format `+225…` ou `07…`).

![01 — Téléphone](captures/01-phone.png)

- Header indigo arrondi (`IndigoRoundedScaffold`)
- Envoi OTP via `RequestOtpUseCase` → Nest `POST /auth/otp/request`

---

## 2. Vérification OTP

Le code reçu (ou le **code de test** en environnement de démo) valide l’identité.

![02 — OTP](captures/02-otp.png)

- `VerifyOtpUseCase` adopte la session (JWT access + refresh)
- Si aucun PIN local → navigation vers setup PIN

---

## 3. Création du code PIN

Premier verrouillage local après inscription.

![03 — PIN setup](captures/03-pin-setup.png)

- Même AppBar indigo que l’auth
- PIN hashé en Secure Storage (max 5 tentatives ensuite)

---

## 4. Home

Solde, actions rapides, activité récente (5 derniers transferts).

![04 — Home](captures/04-home.png)

- Solde : `GetWalletBalanceUseCase` (cache local + `auth/me`)
- Liste : composant partagé `TransferListTile`
- Bottom nav : label visible sur l’onglet sélectionné

---

## 5. Formulaire de transfert

Depuis **Transfer** (hors bottom tabs).

![05 — Transfert](captures/05-transfer-form.png)

- Destinataire, montant, confirmation, motif
- Avant envoi : confirmation PIN / biométrie

---

## 6. Confirmation PIN (avant débit)

Écran / sheet de sécurité financière.

![06 — Confirm PIN](captures/06-transfer-pin.png)

- 5 échecs → purge session → retour OTP

---

## 7. Résultat du transfert

![07 — Résultat](captures/07-transfer-result.png)

- Intent Drift + `Idempotency-Key` avant l’appel Nest
- Suivi live du statut via `GetTransferDetailsUseCase` / polling
- Deep link détail : `/transfers/{id}`

---

## 8. Historique

Même composant de ligne que le Home ; bandeau hors-ligne si besoin.

![08 — Historique](captures/08-history.png)

- Offline-first : lecture locale Drift, sync retryable
- Pull-to-refresh → `GetTransferHistoryUseCase`

---

## 9. Verrouillage

Après mise en arrière-plan (~10 s) ou kill, l’app demande le PIN / biométrie.

![09 — Lock](captures/09-lock.png)

---

## Points techniques illustrés par le parcours

| Besoin brief | Où ça se voit |
| --- | --- |
| Auth OTP + session JWT | Étapes 1–2 |
| PIN local + lockout | Étapes 3, 6, 9 |
| Transfert + idempotence | Étapes 5–7 |
| Offline / sync | Étape 8 |
| Push FCM → statut | (hors capture UI : inbox + deep link détail) |
| Clean Archi + MVVM | Views fines → ViewModels → UseCases → ports |

---

## Régénérer les captures

```bash
cd mobilleapp
flutter test test/parcours_screenshots_test.dart
```

Les PNG sont écrits dans `livrable/captures/`.
