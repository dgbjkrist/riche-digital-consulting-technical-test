#!/usr/bin/env bash
# Régénère les PNG Mermaid puis le PDF à partir de pdf/livrable.html (ne pas écraser le HTML).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
ASSETS="$ROOT/assets"
PDF="$ROOT/pdf"
mkdir -p "$ASSETS" "$PDF"

render() {
  local name="$1"
  local size="${2:-2000}"
  echo "  - $name (size=$size)"
  npx --yes -p @mermaid-js/mermaid-cli mmdc \
    -i "$ASSETS/${name}.mmd" \
    -o "$ASSETS/${name}.png" \
    -b white --size "$size" -s 2
}

echo "==> Mermaid → PNG"
render parcours-utilisateur 2000
render couches-mvvm 2200
render gestion-etat-riverpod 2000
render stockage 1600
render sequence-envoi 2400
render statuts-transfert 1800
[[ -f "$ASSETS/couches-etat.mmd" ]] && render couches-etat 2200

echo "==> Chrome → PDF (utilise pdf/livrable.html existant)"
CHROME=""
for c in \
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  "/Applications/Chromium.app/Contents/MacOS/Chromium" \
  "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"
do
  [[ -x "$c" ]] && CHROME="$c" && break
done

if [[ -z "$CHROME" ]]; then
  echo "Chrome introuvable"
  exit 1
fi

"$CHROME" --headless --disable-gpu --no-pdf-header-footer \
  --print-to-pdf="$PDF/LIVRABLE.pdf" "file://$PDF/livrable.html"

cp "$PDF/LIVRABLE.pdf" "$PDF/nouveau pdf.pdf"
ls -lh "$PDF/LIVRABLE.pdf"
echo "OK — ouvrir livrable/pdf/LIVRABLE.pdf"
