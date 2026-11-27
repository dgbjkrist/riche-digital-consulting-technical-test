# Dossier livrable

| Fichier | Rôle |
| --- | --- |
| [`pdf/LIVRABLE.pdf`](pdf/LIVRABLE.pdf) | **PDF à livrer** (ordre ci-dessous) |
| [`LIVRABLE.md`](LIVRABLE.md) | Même contenu en Markdown |
| [`pdf/ancien pdf.pdf`](pdf/ancien%20pdf.pdf) | Référence ancienne version |
| [`exemple/`](exemple/) | Modèles de schémas |

## Ordre du PDF

1. Parcours utilisateur (compact, titre + schéma ensemble, ≤ 2 pages)  
2. Architecture et gestion d’état *(ancien)*  
3. Couches Clean Architecture MVVM *(nouveau)*  
4. Gestion d’état Riverpod — transfert *(nouveau)*  
5. Statuts de transfert *(ancien)*  
6. Stockage Secure Storage + Drift *(nouveau, 1 page)*  
7. Séquence envoi + explications détaillées 1–16 *(nouveau enrichi)*  
8. Limites *(ancien + nouveau)*  

```bash
./generate-pdfs.sh
```
