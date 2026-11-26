import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';

export function sha256(value: string): string {
  return createHash('sha256').update(value).digest('hex');
}

export function generateOtpCode(length: number): string {
  const max = 10 ** length;
  const num = randomBytes(4).readUInt32BE(0) % max;
  return num.toString().padStart(length, '0');
}

export function generateRefreshToken(): string {
  return randomBytes(48).toString('base64url');
}

export function safeEqual(a: string, b: string): boolean {
  const bufA = Buffer.from(a);
  const bufB = Buffer.from(b);
  if (bufA.length !== bufB.length) {
    return false;
  }
  return timingSafeEqual(bufA, bufB);
}

export function hashTransferRequest(payload: {
  recipientPhone: string;
  amount: number;
  currency: string;
  description?: string | null;
}): string {
  const normalized = JSON.stringify({
    recipientPhone: payload.recipientPhone,
    amount: payload.amount,
    currency: payload.currency,
    description: payload.description ?? null,
  });
  return sha256(normalized);
}
