#!/usr/bin/env node
/**
 * Trigger an FCM push from the simulated server (Firebase Admin).
 *
 * Usage:
 *   export FIREBASE_SERVICE_ACCOUNT_PATH=./firebase-service-account.json
 *   node scripts/send-fcm.mjs --token DEVICE_FCM_TOKEN \
 *     --title "Mise à jour" --body "COMPLETED" \
 *     --transferId TRANSFER_UUID --status COMPLETED
 */
import { readFileSync, existsSync } from 'node:fs';
import { initializeApp, cert, getApps } from 'firebase-admin/app';
import { getMessaging } from 'firebase-admin/messaging';

function arg(name, fallback = '') {
  const idx = process.argv.indexOf(`--${name}`);
  if (idx === -1 || !process.argv[idx + 1]) return fallback;
  return process.argv[idx + 1];
}

function loadCredential() {
  const inline = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
  if (inline?.trim()) return JSON.parse(inline);
  const path =
    process.env.FIREBASE_SERVICE_ACCOUNT_PATH ||
    arg('credentials', './firebase-service-account.json');
  if (!existsSync(path)) {
    console.error(
      `Missing credentials. Set FIREBASE_SERVICE_ACCOUNT_JSON or place file at ${path}`,
    );
    process.exit(1);
  }
  return JSON.parse(readFileSync(path, 'utf8'));
}

const token = arg('token');
if (!token) {
  console.error('Missing --token DEVICE_FCM_TOKEN');
  process.exit(1);
}

const title = arg('title', 'FinPay');
const body = arg('body', 'Notification de test');
const type = arg('type', 'TRANSFER_STATUS_CHANGED');
const transferId = arg('transferId', '');
const status = arg('status', '');
const amount = arg('amount', '');

const app =
  getApps()[0] ??
  initializeApp({
    credential: cert(loadCredential()),
  });

const data = { type };
if (transferId) data.transferId = transferId;
if (status) data.status = status;
if (amount) data.amount = amount;
if (type === 'WELCOME_BONUS') data.currency = 'XOF';

const id = await getMessaging(app).send({
  token,
  notification: { title, body },
  data,
  android: {
    priority: 'high',
    notification: { channelId: 'transfers' },
  },
});

console.log('FCM sent:', id);
