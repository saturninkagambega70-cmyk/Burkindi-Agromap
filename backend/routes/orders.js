const express = require('express');
const router = express.Router();
const { queries } = require('../database/db');
const { authenticateToken, requireAdmin } = require('../middleware/auth');
const orderService = require('../services/orderService');
const { isDemo, normalizeMethod } = require('../services/paymentProviders');

function handleError(res, error) {
  console.error('Order error:', error);
  const status = error.status || (error.code && [400, 401, 502, 503].includes(error.code)
    ? ({ INVALID_METHOD: 400, PROVIDER_NOT_CONFIGURED: 503, PROVIDER_ERROR: 502, INVALID_SIGNATURE: 401 }[error.code] || 500)
    : 500);
  return res.status(status).json({ error: error.message || 'Internal server error' });
}

// POST /api/orders - créer une commande multi-articles (panier)
router.post('/', authenticateToken, async (req, res) => {
  try {
    const order = await orderService.createOrder({
      user: req.user,
      rawItems: req.body.items,
    });
    return res.status(201).json({ order });
  } catch (error) {
    return handleError(res, error);
  }
});

// GET /api/orders/my - commandes de l'utilisateur connecté
router.get('/my', authenticateToken, async (req, res) => {
  try {
    return res.json(await orderService.getUserOrdersWithItems(req.user.id));
  } catch (error) {
    return handleError(res, error);
  }
});

// GET /api/orders (admin)
router.get('/', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const orders = await queries.getAllOrders();
    return res.json(await Promise.all(orders.map((o) => orderService.getOrderWithItems(o.id))));
  } catch (error) {
    return handleError(res, error);
  }
});

// GET /api/orders/:id
router.get('/:id', authenticateToken, async (req, res) => {
  try {
    const order = await orderService.getOrderWithItems(req.params.id);
    if (!order) return res.status(404).json({ error: 'Order not found' });
    if (order.user_id !== req.user.id && !req.user.isAdmin) {
      return res.status(403).json({ error: 'Not allowed' });
    }
    return res.json(order);
  } catch (error) {
    return handleError(res, error);
  }
});

// POST /api/orders/:id/pay - payer une commande
router.post('/:id/pay', authenticateToken, async (req, res) => {
  try {
    const order = await queries.getOrderById(req.params.id);
    if (!order) return res.status(404).json({ error: 'Order not found' });
    if (order.user_id !== req.user.id && !req.user.isAdmin) {
      return res.status(403).json({ error: 'Not allowed' });
    }

    const method = normalizeMethod(req.body.method);
    const user = await queries.getUserById(req.user.id);
    const phone = req.body.phone || user?.phone || null;

    const { order: updated, result } = await orderService.payOrder(order, {
      method,
      phone,
    });

    return res.json({ order: updated, message: result.message, demo: result.demo });
  } catch (error) {
    return handleError(res, error);
  }
});

// POST /api/orders/:id/confirm - confirmation manuelle (demo uniquement)
router.post('/:id/confirm', authenticateToken, async (req, res) => {
  try {
    if (!isDemo()) {
      return res.status(403).json({ error: 'Manual confirmation is only available in demo mode' });
    }
    const order = await queries.getOrderById(req.params.id);
    if (!order) return res.status(404).json({ error: 'Order not found' });
    if (order.user_id !== req.user.id && !req.user.isAdmin) {
      return res.status(403).json({ error: 'Not allowed to confirm this order' });
    }
    const updated = await orderService.finalizeOrderPayment(order.id);
    return res.json({ order: updated });
  } catch (error) {
    return handleError(res, error);
  }
});

module.exports = router;
