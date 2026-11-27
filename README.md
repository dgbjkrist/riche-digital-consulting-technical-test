# Rich Digital Consulting — Technical Test

Monorepo FinPay / WalletApp : client Flutter offline-first + API NestJS simulée.

## Livrable

→ **[`livrable/`](livrable/)** (Markdown + PDF + diagrammes)

| Fichier | Contenu |
| --- | --- |
| [livrable/LIVRABLE.md](livrable/LIVRABLE.md) | Architecture, défenses locale/serveur, limites, tests |
| [livrable/diagrammes.md](livrable/diagrammes.md) | Couches, séquence coupure/redémarrage, statuts |
| [livrable/pdf/LIVRABLE.pdf](livrable/pdf/LIVRABLE.pdf) | PDF principal |
| [livrable/pdf/diagrammes.pdf](livrable/pdf/diagrammes.pdf) | PDF diagrammes (plein format) |

## Structure

- `mobilleapp/` — Flutter  
- `mobileappbackend/` — NestJS  
- `livrable/` — documentation de livraison  
- `render.yaml` — Blueprint Render  

## Démarrage

```bash
cd mobileappbackend && cp .env.example .env && npm install && npm run start:dev
cd mobilleapp && flutter pub get && flutter run -t lib/main_dev.dart
```

API prod : https://rdc-technical-test-api.onrender.com/api/docs  

## Tests

```bash
cd mobilleapp && flutter test
cd mobileappbackend && npm test
```
