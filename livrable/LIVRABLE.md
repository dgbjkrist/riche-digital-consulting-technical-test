# Livrable — Test technique Rich Digital Consulting

**PDF :** [`pdf/LIVRABLE.pdf`](pdf/LIVRABLE.pdf) · **Diagrammes :** [`diagrammes.md`](diagrammes.md)  
**API :** https://rdc-technical-test-api.onrender.com

---

## 1. Parcours utilisateur

**Document illustré (captures UI) :** [`parcours-utilisateur.md`](parcours-utilisateur.md) · **PDF :** [`../mobilleapp/docs/parcours-utilisateur.pdf`](../mobilleapp/docs/parcours-utilisateur.pdf) · **dossier images :** [`captures/`](captures/)

![Parcours](assets/parcours-utilisateur.png)

Auth OTP → session → PIN → home → transfert (PIN, UUID, Drift, API) → retry même clé si coupure → FCM → statut final.  
5 PIN faux → nouvel OTP.

---

## 2. Architecture et gestion d’état

![Architecture](assets/couches-etat.png)

Presentation (Widgets + ViewModels Riverpod) → Domain → Data (Dio, Drift, Secure Storage, FCM) → NestJS / Postgres.

---

## 3. Couches Clean Architecture MVVM

![Couches MVVM](assets/couches-mvvm.png)

Feature transfert : `TransferFormView` + `SubmitTransferViewModel` → `SubmitTransferUseCase` → port `TransferRepository` → `TransferRepositoryImpl` (Dio + Drift).

---

## 4. Gestion d’état Riverpod (transfert)

![Riverpod](assets/gestion-etat-riverpod.png)

`ref.read(submitTransferProvider.notifier).submit()` → ViewModel → UseCase → Repository (Drift puis Nest + Idempotency-Key) → `ref.watch` rebuild.

---

## 5. Statuts de transfert

![Statuts](assets/statuts-transfert.png)

Client : `queued` → `submitting` → `unknown`. Serveur : `pending` → `processing` → `completed` / `failed` / `cancelled`.

---

## 6. Stockage (Secure Storage + Drift)

![Stockage](assets/stockage.png)

| Store | Contenu |
| --- | --- |
| Secure Storage | Tokens, PIN hash + tentatives, deviceId, FCM, solde cache |
| Drift SQLite | TransferIntents + idempotencyKey, SyncMeta |

---

## 7. Séquence envoi — coupure & redémarrage

![Séquence](assets/sequence-envoi.png)

| # | Explication |
| --- | --- |
| 1 | PIN/bio avant envoi |
| 2 | Intent Drift + Idempotency-Key |
| 3–5 | POST Nest ; INSERT possible ; coupure / timeout |
| 6 | Statut `unknown`, **même clé** |
| 7–8 | Redémarrage ; relecture session + intents |
| 9–12 | Retry même clé → UNIQUE serveur → même transferId |
| 13–16 | COMPLETED → FCM → tap deep link |

**Idée clé :** pas de double transfert malgré coupure + retry.

---

## 8. Limites connues

- Pas d’UI logout-all ; téléphone perdu/volé : PIN (5 essais → purge), TTL JWT, rotation refresh, révocation API.
- Biométrie échouée n’incrémente pas le compteur PIN.
- Inbox non persistée · E2E limités · free Render/FCM démo · captures appareil à fournir.
