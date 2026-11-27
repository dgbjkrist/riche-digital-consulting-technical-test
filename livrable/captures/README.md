# Captures du parcours utilisateur

Générées depuis l’UI Flutter (harness `mobilleapp/test/parcours_screenshots_test.dart`).

**Document :** [`../parcours-utilisateur.md`](../parcours-utilisateur.md)

## Checklist

| # | Fichier | Scène |
| --- | --- | --- |
| 01 | `01-phone.png` | Saisie téléphone |
| 02 | `02-otp.png` | OTP + code de test |
| 03 | `03-pin-setup.png` | Création PIN |
| 04 | `04-home.png` | Home + solde |
| 05 | `05-transfer-form.png` | Formulaire transfert |
| 06 | `06-transfer-pin.png` | Confirmation PIN avant transfert |
| 07 | `07-transfer-result.png` | Résultat |
| 08 | `08-history.png` | Historique (mode hors ligne) |
| 09 | `09-lock.png` | Verrouillage |

## Régénérer

```bash
cd ../mobilleapp
flutter test test/parcours_screenshots_test.dart
```
