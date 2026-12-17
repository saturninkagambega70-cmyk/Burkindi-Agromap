const crypto = require('crypto');

/**
 * Payment adapters for Orange Money, Moov Money and bank cards.
 *
 * Two modes:
 *  - "demo" (default): payments are simulated end-to-end. No real money moves
 *    and no card data is ever collected or stored by the app.
 *  - "live": the adapter performs a server-to-server call to the merchant API
 *    configured through environment variables. The PSP hosts the card form,
 *    so the app only receives a checkout URL and never handles card numbers.
 *
 * Set PAYMENT_MODE=live and fill the variables documented in .env.example to
 * switch to real providers. Each provider endpoint must accept the JSON body
 * described below and return { status, transactionId, checkoutUrl }.
 */
const PAYMENT_METHODS = ['orange_money', 'moov_money', 'wave', 'card'];

const mode = (process.env.PAYMENT_MODE || 'demo').toLowerCase();
const webhookSecret = process.env.PAYMENT_WEBHOOK_SECRET || '';

const providers = {
  orange_money: {
    name: 'Orange Money',
    prefix: 'OM',
    apiUrl: process.env.ORANGE_MONEY_API_URL || '',
    apiKey: process.env.ORANGE_MONEY_API_KEY || '',
    merchantId: process.env.ORANGE_MONEY_MERCHANT_ID || '',
  },
  moov_money: {
    name: 'Moov Money',
    prefix: 'MOOV',
    apiUrl: process.env.MOOV_MONEY_API_URL || '',
    apiKey: process.env.MOOV_MONEY_API_KEY || '',
    merchantId: process.env.MOOV_MONEY_MERCHANT_ID || '',
  },
  wave: {
    name: 'Wave',
    prefix: 'WAVE',
    apiUrl: process.env.WAVE_API_URL || '',
    apiKey: process.env.WAVE_API_KEY || '',
    merchantId: process.env.WAVE_MERCHANT_ID || '',
  },
  card: {
    name: 'Carte bancaire',
    prefix: 'CB',
    apiUrl: process.env.CARD_API_URL || '',
    apiKey: process.env.CARD_API_KEY || '',
    merchantId: process.env.CARD_MERCHANT_ID || '',
  },
};

const isDemo = () => mode !== 'live';

function normalizeMethod(value) {
  const aliases = { orangeMoney: 'orange_money', moovMoney: 'moov_money' };
  const method = aliases[String(value)] || String(value);
  if (!PAYMENT_METHODS.includes(method)) {
    const error = new Error('Unsupported payment method');
    error.code = 'INVALID_METHOD';
    throw error;
  }
  return method;
}

function assertMethod(method) {
  normalizeMethod(method);
  return providers[method];
}

function normalizeStatus(value) {
  const status = String(value || '').toLowerCase();
  if (['completed', 'success', 'succeeded', 'paid'].includes(status)) return 'completed';
  if (['processing', 'pending', 'initiated'].includes(status)) return 'processing';
  if (['failed', 'error', 'cancelled', 'canceled', 'declined'].includes(status)) return 'failed';
  return 'pending';
}

async function initiatePayment({ method, amount, reference, phone }) {
  const provider = assertMethod(method);

  if (isDemo()) {
    return {
      status: 'completed',
      providerReference: `${provider.prefix}-${crypto.randomBytes(4).toString('hex').toUpperCase()}`,
      checkoutUrl: null,
      demo: true,
      message: `Paiement ${provider.name} simulé (mode démo). Aucun débit réel.`,
    };
  }

  if (!provider.apiUrl || !provider.apiKey) {
    const error = new Error(
      `${provider.name} n'est pas configuré : définissez les variables d'environnement du fournisseur.`,
    );
    error.code = 'PROVIDER_NOT_CONFIGURED';
    throw error;
  }

  const response = await fetch(provider.apiUrl, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${provider.apiKey}`,
    },
    body: JSON.stringify({
      merchantId: provider.merchantId,
      amount,
      currency: 'XOF',
      reference,
      phone: phone || null,
      method,
    }),
  });

  if (!response.ok) {
    const error = new Error(`${provider.name} a refusé la demande (HTTP ${response.status})`);
    error.code = 'PROVIDER_ERROR';
    throw error;
  }

  const data = await response.json();
  return {
    status: normalizeStatus(data.status),
    providerReference: data.transactionId || data.id || null,
    checkoutUrl: data.checkoutUrl || data.paymentUrl || null,
    demo: false,
    message: data.message || `Demande de paiement ${provider.name} envoyée.`,
  };
}

/**
 * Verifies a provider webhook. In live mode the payload must be signed with
 * HMAC-SHA256 using PAYMENT_WEBHOOK_SECRET and sent in the X-Payment-Signature
 * header. In demo mode webhooks are disabled unless a webhook secret is
 * explicitly configured and a valid signature is provided.
 */
function verifyWebhook(method, payload, signature) {
  const provider = assertMethod(method);

  if (isDemo() && !webhookSecret) {
    const error = new Error('Webhook disabled in demo mode');
    error.code = 'INVALID_SIGNATURE';
    throw error;
  }

  if (!webhookSecret) {
    const error = new Error('PAYMENT_WEBHOOK_SECRET is not configured');
    error.code = 'PROVIDER_NOT_CONFIGURED';
    throw error;
  }
  const expected = crypto.createHmac('sha256', webhookSecret)
    .update(JSON.stringify(payload))
    .digest('hex');
  const provided = String(signature || '');
  const valid = provided.length === expected.length
    && crypto.timingSafeEqual(Buffer.from(provided), Buffer.from(expected));
  if (!valid) {
    const error = new Error('Invalid webhook signature');
    error.code = 'INVALID_SIGNATURE';
    throw error;
  }

  return {
    status: normalizeStatus(payload.status || payload.event),
    providerReference: payload.transactionId || payload.providerReference || null,
    providerName: provider.name,
  };
}

module.exports = {
  PAYMENT_METHODS,
  isDemo,
  normalizeMethod,
  initiatePayment,
  verifyWebhook,
  providerName: (method) => providers[method]?.name || method,
};
