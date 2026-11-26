import { describe, expect, it } from 'vitest';
import { hashTransferRequest, sha256 } from './crypto.util.js';

describe('hashTransferRequest', () => {
  it('is stable for the same payload', () => {
    const a = hashTransferRequest({
      recipientPhone: '+2250700000001',
      amount: 10000,
      currency: 'XOF',
      description: 'Familial',
    });
    const b = hashTransferRequest({
      recipientPhone: '+2250700000001',
      amount: 10000,
      currency: 'XOF',
      description: 'Familial',
    });
    expect(a).toBe(b);
    expect(a).toBe(sha256(JSON.stringify({
      recipientPhone: '+2250700000001',
      amount: 10000,
      currency: 'XOF',
      description: 'Familial',
    })));
  });

  it('changes when amount differs', () => {
    const a = hashTransferRequest({
      recipientPhone: '+2250700000001',
      amount: 10000,
      currency: 'XOF',
    });
    const b = hashTransferRequest({
      recipientPhone: '+2250700000001',
      amount: 20000,
      currency: 'XOF',
    });
    expect(a).not.toBe(b);
  });
});
