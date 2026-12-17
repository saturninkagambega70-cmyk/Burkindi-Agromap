const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const { queries } = require('../database/db');
const { authenticateToken, requireAdmin } = require('../middleware/auth');
const {
  isDemo,
  normalizeMethod,
  initiatePayment,
  verifyWebhook,
} = require('../services/paymentProviders');

const ERROR_STATUS = {
  INVALID_METHOD: 400,
  PROVIDER_NOT_CONFIGURED: 503,
  PROVIDER_ERROR: 502,
  INVALID_SIGNATURE: 401,
};

function handleError(res, error) {
  console.error('Payment error:', error);
  return res.status(ERROR_STATUS[error.code] || 500).json({
    error: error.message || 'Internal server error',
  });
}

/**
 * Marks a payment as completed and decrements the stock exactly once.
 * The `claimPaymentStock` update is atomic, so duplicate provider webhooks
 * cannot decrement the same order twice.
 */
async function finalizeCompletedPayment(paymentId, providerReference) {
  const payment = await queries.getPaymentById(paymentId);
  if (!payment) return null;

  const wasCompleted = payment.status === 'completed' && payment.stock_decremented;
  await queries.updatePaymentStatus('completed', providerReference, paymentId);
  if (!payment.stock_decremented) {
    const claimed = await queries.claimPaymentStock(paymentId);
    if (claimed.changes > 0) {
      await queries.decrementOpportunityQuantity(
        payment.opportunity_id,
        payment.quantity || 1,
      );
    }
  }

  if (!wasCompleted) {
    try {
      await queries.createNotification({
        id: crypto.randomUUID(),
        user_id: payment.user_id,
        title: 'Paiement confirmé',
        body: `Votre paiement pour "${payment.opportunity_title}" a été confirmé (${payment.amount} FCFA).`,
        type: 'info',
        data: JSON.stringify({ kind: 'payment', paymentId: payment.id, opportunityId: payment.opportunity_id }),
      });
    } catch (e) {
      console.error('Payment notification error:', e);
    }
  }

  return queries.getPaymentById(paymentId);
}

// POST /api/payments - pay for a market product or equipment
router.post('/', authenticateToken, async (req, res) => {
  try {
    const { opportunityId, phone, mode } = req.body;
    const method = normalizeMethod(req.body.method);
    const requestedQuantity = req.body.quantity == null ? 1 : Number(req.body.quantity);

    if (!opportunityId) {
      return res.status(400).json({ error: 'Valid opportunity and payment method are required' });
    }
    if (!Number.isInteger(requestedQuantity) || requestedQuantity < 1) {
      return res.status(400).json({ error: 'Quantity must be a positive integer' });
    }

    const opportunity = await queries.getOpportunityById(opportunityId);
    if (!opportunity) {
      return res.status(404).json({ error: 'Opportunity not found' });
    }
    if (!['materiel', 'marche'].includes(opportunity.type)) {
      return res.status(400).json({ error: 'Only market products and equipment can be purchased. Jobs and trainings are free.' });
    }

    const availableQuantity = Number(opportunity.quantity ?? 1);
    if (availableQuantity <= 0) {
      return res.status(400).json({ error: 'This item is out of stock' });
    }
    if (requestedQuantity > availableQuantity) {
      return res.status(400).json({ error: `Only ${availableQuantity} item(s) available` });
    }

    // The amount always comes from the administrator-fixed price in the DB,
    // never from the client payload.
    const unitPrice = Number(opportunity.price);
    if (!(unitPrice > 0)) {
      return res.status(400).json({ error: 'No administrator-fixed price is set for this item' });
    }
    const amount = unitPrice * requestedQuantity;

    let selectedMode = 'achat';
    if (opportunity.type === 'materiel') {
      const allowedMode = opportunity.material_mode || 'both';
      selectedMode = mode || (allowedMode === 'both' ? 'location' : allowedMode);
      if (!['achat', 'location'].includes(selectedMode)) {
        return res.status(400).json({ error: 'Invalid payment mode' });
      }
      if (allowedMode !== 'both' && selectedMode !== allowedMode) {
        return res.status(400).json({ error: `This equipment is only available for ${allowedMode}` });
      }
    }

    const user = await queries.getUserById(req.user.id);
    const payerPhone = phone || user?.phone;
    if (method !== 'card' && !payerPhone) {
      return res.status(400).json({ error: 'A phone number is required for mobile money payments' });
    }

    const reference = `AGM-${Date.now().toString(36).toUpperCase()}-${crypto.randomBytes(3).toString('hex').toUpperCase()}`;
    const result = await initiatePayment({ method, amount, reference, phone: payerPhone });

    const id = crypto.randomUUID();
    await queries.createPayment({
      id,
      user_id: req.user.id,
      user_name: req.user.name || user?.name || 'Utilisateur',
      opportunity_id: opportunity.id,
      opportunity_title: opportunity.title,
      amount,
      quantity: requestedQuantity,
      method,
      mode: selectedMode,
      status: result.status,
      reference,
      provider_reference: result.providerReference,
      checkout_url: result.checkoutUrl,
      phone: payerPhone || null,
    });

    let payment = await queries.getPaymentById(id);
    if (result.status === 'completed') {
      payment = await finalizeCompletedPayment(id, result.providerReference);
    }

    return res.status(201).json({
      payment,
      message: result.message,
      demo: result.demo,
    });
  } catch (error) {
    return handleError(res, error);
  }
});

// POST /api/payments/webhook/:provider - provider callback (no JWT)
router.post('/webhook/:provider', async (req, res) => {
  try {
    const method = normalizeMethod(
      String(req.params.provider).replace(/-/g, '_'),
    );
    const result = verifyWebhook(method, req.body, req.headers['x-payment-signature']);

    const payment = req.body.reference
      ? await queries.getPaymentByReference(req.body.reference)
      : null;
    if (payment) {
      if (result.status === 'completed') {
        await finalizeCompletedPayment(payment.id, result.providerReference);
      } else {
        await queries.updatePaymentStatus(result.status, result.providerReference, payment.id);
      }
      return res.json({ received: true, status: result.status });
    }

    const purchase = req.body.reference
      ? await queries.getFormationPurchaseByReference(req.body.reference)
      : null;
    if (!purchase) {
      return res.status(404).json({ error: 'Payment reference not found' });
    }
    await queries.updateFormationPurchaseStatus(
      result.status,
      result.providerReference,
      purchase.id,
    );
    return res.json({
      received: true,
      status: result.status,
      accessGranted: result.status === 'completed',
    });
  } catch (error) {
    return handleError(res, error);
  }
});

// GET /api/payments/config - tells the app whether payments are simulated
router.get('/config', (req, res) => {
  return res.json({ demo: isDemo() });
});

// GET /api/payments/my
router.get('/my', authenticateToken, async (req, res) => {
  try {
    return res.json(await queries.getUserPayments(req.user.id));
  } catch (error) {
    return handleError(res, error);
  }
});

// GET /api/payments (admin)
router.get('/', authenticateToken, requireAdmin, async (req, res) => {
  try {
    return res.json(await queries.getAllPayments());
  } catch (error) {
    return handleError(res, error);
  }
});

// POST /api/payments/:id/confirm - simulate provider confirmation (demo only)
router.post('/:id/confirm', authenticateToken, async (req, res) => {
  try {
    if (!isDemo()) {
      return res.status(403).json({ error: 'Manual confirmation is only available in demo mode' });
    }

    const payment = await queries.getPaymentById(req.params.id);
    if (!payment) {
      const purchase = await queries.getFormationPurchaseById(req.params.id);
      if (!purchase) {
        return res.status(404).json({ error: 'Payment not found' });
      }
      if (purchase.user_id !== req.user.id && !req.user.isAdmin) {
        return res.status(403).json({ error: 'Not allowed to confirm this payment' });
      }
      await queries.updateFormationPurchaseStatus(
        'completed',
        purchase.provider_reference,
        purchase.id,
      );
      return res.json({
        purchase: await queries.getFormationPurchaseById(purchase.id),
        accessGranted: true,
      });
    }
    if (payment.user_id !== req.user.id && !req.user.isAdmin) {
      return res.status(403).json({ error: 'Not allowed to confirm this payment' });
    }

    await finalizeCompletedPayment(payment.id, payment.provider_reference);
    return res.json({ payment: await queries.getPaymentById(payment.id) });
  } catch (error) {
    return handleError(res, error);
  }
});

module.exports = router;
