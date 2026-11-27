# Captures / vidéo du parcours (exigé)

Déposez ici les **captures réelles** de l’app (simulateur ou appareil), pas les maquettes Figma.

## Checklist minimale

| # | Fichier suggéré | Écran / scène |
| --- | --- | --- |
| 01 | `01-splash-ou-phone.png` | Splash → saisie téléphone |
| 02 | `02-otp-devcode.png` | OTP avec **Code de test** visible |
| 03 | `03-pin-setup.png` | Création du code d’accès (si 1ʳᵉ fois) |
| 04 | `04-home-solde.png` | Home + solde (ex. bonus 20 000 XOF) |
| 05 | `05-transfert-form.png` | Formulaire d’envoi |
| 06 | `06-transfert-result.png` | Résultat / détail après envoi |
| 07 | `07-historique-offline.png` | Historique **mode avion** |
| 08 | `08-notification-tray.png` | Notification FCM (fond / tuée) |
| 09 | `09-deep-link-detail.png` | Ouverture du transfert au tap |
| 10 | `10-lock-pin.png` | Écran verrouillage après inactivité |

## Vidéo (recommandé 60–90 s)

`parcours-demo.mp4` (ou lien Drive/Loom) :

1. OTP → home  
2. Envoi transfert  
3. Mode avion → historique encore visible  
4. Réactivation réseau → sync  
5. (Option) `npm run transfer:status -- --id … --status COMPLETED` → push → tap  

## Note

Les PNG sous `mobilleapp/docs/Screenshot …` / kit iBank sont des **maquettes design**, pas une preuve d’exécution sur appareil.
