#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
ASSETS="$ROOT/assets"
PDF="$ROOT/pdf"
mkdir -p "$ASSETS" "$PDF"

echo "==> Render Mermaid → PNG (largeur large, pas de coupe)"
npx --yes -p @mermaid-js/mermaid-cli mmdc \
  -i "$ASSETS/couches-etat.mmd" \
  -o "$ASSETS/couches-etat.png" \
  -b white -w 2200 -H 1400 -s 2

npx --yes -p @mermaid-js/mermaid-cli mmdc \
  -i "$ASSETS/sequence-envoi.mmd" \
  -o "$ASSETS/sequence-envoi.png" \
  -b white -w 2400 -H 2000 -s 2

npx --yes -p @mermaid-js/mermaid-cli mmdc \
  -i "$ASSETS/statuts-transfert.mmd" \
  -o "$ASSETS/statuts-transfert.png" \
  -b white -w 1800 -H 1400 -s 2

echo "==> Build HTML print-friendly"
cat > "$PDF/livrable.html" <<'HTML'
<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8"/>
<title>Livrable RDC — WalletApp</title>
<style>
  @page { size: A4; margin: 18mm 14mm; }
  body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Helvetica, Arial, sans-serif;
         font-size: 11pt; line-height: 1.45; color: #111; }
  h1 { font-size: 20pt; page-break-after: avoid; }
  h2 { font-size: 14pt; margin-top: 1.4em; page-break-after: avoid; border-bottom: 1px solid #ddd; padding-bottom: .2em; }
  h3 { font-size: 12pt; page-break-after: avoid; }
  table { border-collapse: collapse; width: 100%; margin: .8em 0; font-size: 10pt; page-break-inside: avoid; }
  th, td { border: 1px solid #ccc; padding: 6px 8px; vertical-align: top; }
  th { background: #f4f6f8; text-align: left; }
  pre, code { font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 9pt; }
  pre { background: #f6f8fa; padding: 10px; overflow-wrap: anywhere; white-space: pre-wrap; page-break-inside: avoid; }
  img.diagram { width: 100%; max-width: 100%; height: auto; display: block; margin: 12px 0;
                page-break-inside: avoid; break-inside: avoid; }
  .figure { page-break-inside: avoid; break-inside: avoid; margin: 1em 0 1.5em; }
  .figure .cap { font-size: 9.5pt; color: #444; margin-top: .4em; }
  ul { padding-left: 1.2em; }
  a { color: #0b57d0; text-decoration: none; }
</style>
</head>
<body>
<h1>Livrable — Test technique Rich Digital Consulting</h1>
<p><strong>Monorepo :</strong> mobilleapp (Flutter) + mobileappbackend (NestJS)<br/>
<strong>API :</strong> https://rdc-technical-test-api.onrender.com<br/>
<strong>Swagger :</strong> https://rdc-technical-test-api.onrender.com/api/docs</p>

<h2>1. Architecture &amp; état</h2>
<p>Feature-first / Clean Architecture / MVVM + Riverpod. Composition root <code>wiring.dart</code>, navigation GoRouter.</p>
<div class="figure">
  <img class="diagram" src="../assets/couches-etat.png" alt="Schéma couches et gestion d'état"/>
  <div class="cap">Figure 1 — Couches Presentation → Domain → Data et serveur NestJS</div>
</div>

<h2>2. Défense locale (téléphone perdu / volé)</h2>
<ul>
  <li>Secure Storage pour tokens et PIN hash (SHA-256)</li>
  <li>Verrouillage PIN / biométrie après inactivité</li>
  <li>Confirmation PIN/bio avant chaque transfert</li>
  <li><strong>Maximum 5 tentatives PIN</strong> : au 5<sup>e</sup> échec, purge de la session locale et retour obligatoire à l’OTP</li>
</ul>

<h2>3. Défense serveur</h2>
<ul>
  <li>Access JWT court (~15 min) + refresh opaque hashé avec rotation</li>
  <li><code>POST /auth/logout</code> et <code>POST /auth/logout-all</code></li>
  <li>Sessions multi-appareils listables / révocables</li>
  <li>OTP hashé + TTL ; Idempotency-Key UNIQUE ; throttling</li>
</ul>

<h2>4. Séquence envoi — coupure &amp; redémarrage</h2>
<div class="figure">
  <img class="diagram" src="../assets/sequence-envoi.png" alt="Séquence envoi avec coupure"/>
  <div class="cap">Figure 2 — Intent local, coupure, redémarrage, retry même Idempotency-Key, push FCM</div>
</div>

<h2>5. Statuts de transfert</h2>
<div class="figure">
  <img class="diagram" src="../assets/statuts-transfert.png" alt="Cycle de vie des statuts"/>
  <div class="cap">Figure 3 — États client (queued / submitting / unknown) et serveur (pending → completed)</div>
</div>

<h2>6. Tests clés</h2>
<table>
  <tr><th>Test</th><th>Preuve</th></tr>
  <tr><td>local_lock_pin_attempts_test.dart</td><td>Lockout après 5 PIN faux</td></tr>
  <tr><td>transfer_repository_idempotency_test.dart</td><td>Même clé après timeout</td></tr>
  <tr><td>submit_transfer_use_case_test.dart</td><td>Validation métier</td></tr>
  <tr><td>crypto.util.spec.ts</td><td>Fingerprint serveur</td></tr>
</table>

<h2>7. Limites connues</h2>
<ul>
  <li>UI « déconnecter tous les appareils » non exposée (API logout-all prête)</li>
  <li>Biométrie échouée ne consomme pas le compteur PIN</li>
  <li>Inbox notifications non persistée</li>
  <li>Free Render / FCM : démo uniquement</li>
  <li>Captures appareil à fournir dans livrable/captures/</li>
</ul>

<p style="margin-top:2em;font-size:9.5pt;color:#555">Document généré pour le dossier <code>livrable/</code> — voir aussi LIVRABLE.md</p>
</body>
</html>
HTML

cat > "$PDF/diagrammes.html" <<'HTML'
<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8"/>
<title>Diagrammes — WalletApp</title>
<style>
  @page { size: A4 landscape; margin: 12mm; }
  body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Helvetica, Arial, sans-serif; color: #111; }
  h1 { font-size: 18pt; }
  h2 { font-size: 13pt; page-break-before: always; }
  h2:first-of-type { page-break-before: avoid; }
  img { width: 100%; max-width: 100%; height: auto; page-break-inside: avoid; break-inside: avoid; }
  .cap { font-size: 10pt; color: #444; margin: .5em 0 1em; }
  .page { page-break-inside: avoid; }
</style>
</head>
<body>
<h1>Diagrammes — couches, séquence, statuts</h1>
<div class="page">
  <h2>1. Couches et gestion d’état</h2>
  <img src="../assets/couches-etat.png" alt="Couches"/>
  <div class="cap">Presentation → Domain → Data → NestJS / Postgres / FCM</div>
</div>
<div class="page">
  <h2>2. Séquence envoi (coupure + redémarrage)</h2>
  <img src="../assets/sequence-envoi.png" alt="Séquence"/>
  <div class="cap">Idempotency-Key conservée après timeout / redémarrage</div>
</div>
<div class="page">
  <h2>3. Cycle de vie des statuts</h2>
  <img src="../assets/statuts-transfert.png" alt="Statuts"/>
  <div class="cap">queued / submitting / unknown (client) · pending → completed (serveur)</div>
</div>
</body>
</html>
HTML

echo "==> Chrome headless → PDF"
CHROME=""
for c in \
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  "/Applications/Chromium.app/Contents/MacOS/Chromium" \
  "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"
do
  if [[ -x "$c" ]]; then CHROME="$c"; break; fi
done

if [[ -z "$CHROME" ]]; then
  echo "Chrome/Edge introuvable — PDF non générés (HTML prêts dans pdf/)"
  exit 0
fi

"$CHROME" --headless --disable-gpu --no-pdf-header-footer \
  --print-to-pdf="$PDF/LIVRABLE.pdf" "file://$PDF/livrable.html"

"$CHROME" --headless --disable-gpu --no-pdf-header-footer \
  --print-to-pdf="$PDF/diagrammes.pdf" "file://$PDF/diagrammes.html"

ls -lh "$ASSETS"/*.png "$PDF"/*.pdf
echo "OK"
