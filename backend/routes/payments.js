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

// POST /api/payments - pay for equipment (achat or location)
router.post('/', authenticateToken, async (req, res) => {
  try {
    const { opportunityId, phone, mode } = req.body;
    const method = normalizeMethod(req.body.method);

    if (!opportunityId) {
      return res.status(400).json({ error: 'Valid opportunity and payment method are required' });
    }

    const opportunity = await queries.getOpportunityById(opportunityId);
    if (!opportunity) {
      return res.status(404).json({ error: 'Opportunity not found' });
    }
    if (opportunity.type !== 'materiel') {
      return res.status(400).json({ error: 'Only equipment can be bought or rented. Jobs and trainings are free.' });
    }

    // The amount always comes from the administrator-fixed price in the DB,
    // never from the client payload.
    const amount = Number(opportunity.price);
    if (!(amount > 0)) {
      return res.status(400).json({ error: 'No administrator-fixed price is set for this equipment' });
    }

    const allowedMode = opportunity.material_mode || 'both';
    const selectedMode = mode || (allowedMode === 'both' ? 'location' : allowedMode);
    if (!['achat', 'location'].includes(selectedMode)) {
      return res.status(400).json({ error: 'Invalid payment mode' });
    }
    if (allowedMode !== 'both' && selectedMode !== allowedMode) {
      return res.status(400).json({ error: `This equipment is only available for ${allowedMode}` });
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
      method,
      mode: selectedMode,
      status: result.status,
      reference,
      provider_reference: result.providerReference,
      checkout_url: result.checkoutUrl,
      phone: payerPhone || null,
    });

    const payment = await queries.getPaymentById(id);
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
    if (!payment) {
      return res.status(404).json({ error: 'Payment reference not found' });
    }

    await queries.updatePaymentStatus(result.status, result.providerReference, payment.id);
    return res.json({ received: true, status: result.status });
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
      return res.status(404).json({ error: 'Payment not found' });
    }
    if (payment.user_id !== req.user.id && !req.user.isAdmin) {
      return res.status(403).json({ error: 'Not allowed to confirm this payment' });
    }

    await queries.updatePaymentStatus('completed', payment.provider_reference, payment.id);
    return res.json({ payment: await queries.getPaymentById(payment.id) });
  } catch (error) {
    return handleError(res, error);
  }
});

module.exports = router;
