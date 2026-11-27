#!/usr/bin/env node
/**
 * Change a transfer status via the Nest simulation API (triggers FCM + wallet).
 *
 * Prefer this over raw SQL: it runs validations, refunds/credits and push.
 *
 * Usage:
 *   API_BASE_URL=https://rdc-technical-test-api.onrender.com/api/v1 \
 *   node scripts/set-transfer-status.mjs \
 *     --id TRANSFER_UUID \
 *     --status COMPLETED
 *
 * Statuses: PENDING | PROCESSING | COMPLETED | FAILED | CANCELLED
 *
 * Raw SQL alternative (NOT recommended — skips FCM/wallet):
 *   UPDATE transfers SET status = 'COMPLETED', completed_at = NOW(), updated_at = NOW()
 *   WHERE id = 'TRANSFER_UUID';
 */
const base =
  process.env.API_BASE_URL?.replace(/\/$/, '') ||
  'http://127.0.0.1:3001/api/v1';

function arg(name) {
  const idx = process.argv.indexOf(`--${name}`);
  return idx === -1 ? '' : (process.argv[idx + 1] ?? '');
}

const id = arg('id');
const status = arg('status');
if (!id || !status) {
  console.error('Usage: node scripts/set-transfer-status.mjs --id UUID --status COMPLETED');
  process.exit(1);
}

const url = `${base}/dev/transfers/${id}/status`;
const res = await fetch(url, {
  method: 'PATCH',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ status }),
});
const text = await res.text();
console.log(res.status, text);
if (!res.ok) process.exit(1);
