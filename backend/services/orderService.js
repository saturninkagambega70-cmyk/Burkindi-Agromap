const crypto = require('crypto');
const { queries } = require('../database/db');
const { initiatePayment, isDemo } = require('./paymentProviders');

const PURCHASABLE_TYPES = new Set(['materiel', 'marche']);
const MAX_RENTAL_DAYS = 365;

function orderError(message, status = 400) {
  const err = new Error(message);
  err.status = status;
  return err;
}

function mapOrderStatus(paymentStatus) {
  switch (paymentStatus) {
    case 'completed': return 'paid';
    case 'failed': return 'failed';
    case 'cancelled': return 'cancelled';
    default: return 'processing';
  }
}

function lineAmount(unitPrice, mode, quantity, durationDays) {
  const days = mode === 'location' ? durationDays : 1;
  return unitPrice * quantity * days;
}

/**
 * Valide chaque article demandé et calcule les montants côté serveur
 * (le prix vient toujours de la BDD, jamais du client).
 * Retourne une liste d'articles prêts à insérer dans order_items.
 */
async function validateItems(rawItems) {
  if (!Array.isArray(rawItems) || rawItems.length === 0) {
    throw orderError('items requis');
  }
  if (rawItems.length > 20) {
    throw orderError('Trop d\'articles dans une commande');
  }

  const validated = [];
  for (const raw of rawItems) {
    const opportunityId = raw.opportunityId;
    const quantity = Number(raw.quantity);
    if (!opportunityId || !Number.isInteger(quantity) || quantity < 1) {
      throw orderError('Chaque article doit avoir un opportunityId et une quantité valide');
    }

    const opp = await queries.getOpportunityById(opportunityId);
    if (!opp) throw orderError(`Annonce introuvable: ${opportunityId}`, 404);
    if (!PURCHASABLE_TYPES.has(opp.type)) {
      throw orderError(`« ${opp.title} » n'est pas achetable`);
    }
    if (opp.status && opp.status !== 'approved') {
      throw orderError(`« ${opp.title} » n'est pas disponible`);
    }

    const unitPrice = Number(opp.price);
    if (!(unitPrice > 0)) {
      throw orderError(`Pas de prix pour « ${opp.title} »`);
    }

    const available = Number(opp.quantity ?? 1);
    if (available <= 0) throw orderError(`« ${opp.title} » est en rupture de stock`);
    if (quantity > available) {
      throw orderError(`Stock insuffisant pour « ${opp.title} » (${available} dispo)`);
    }

    let mode = 'achat';
    if (opp.type === 'materiel') {
      const allowedMode = opp.material_mode || 'both';
      mode = raw.mode || (allowedMode === 'both' ? 'location' : allowedMode);
      if (!['achat', 'location'].includes(mode)) {
        throw orderError('Mode invalide (achat/location)');
      }
      if (allowedMode !== 'both' && mode !== allowedMode) {
        throw orderError(`« ${opp.title} » est seulement en ${allowedMode}`);
      }
    }

    let durationDays = null;
    if (mode === 'location') {
      durationDays = raw.durationDays == null ? 1 : Number(raw.durationDays);
      if (!Number.isInteger(durationDays) || durationDays < 1 || durationDays > MAX_RENTAL_DAYS) {
        throw orderError('La durée de location doit être un entier entre 1 et 365 jours');
      }
    }

    validated.push({
      opportunity: opp,
      mode,
      quantity,
      durationDays,
      unitPrice,
      amount: lineAmount(unitPrice, mode, quantity, durationDays || 1),
    });
  }
  return validated;
}

/** Crée une commande + ses articles (statut 'pending'). */
async function createOrder({ user, rawItems }) {
  const items = await validateItems(rawItems);
  const total = items.reduce((sum, i) => sum + i.amount, 0);

  const orderId = crypto.randomUUID();
  await queries.createOrder({
    id: orderId,
    user_id: user.id,
    user_name: user.name || 'Utilisateur',
    total_amount: total,
    item_count: items.length,
  });

  for (const item of items) {
    await queries.createOrderItem({
      id: crypto.randomUUID(),
      order_id: orderId,
      opportunity_id: item.opportunity.id,
      title: item.opportunity.title,
      type: item.opportunity.type,
      mode: item.mode,
      quantity: item.quantity,
      duration_days: item.durationDays,
      unit_price: item.unitPrice,
      amount: item.amount,
    });
  }

  return getOrderWithItems(orderId);
}

async function getOrderWithItems(orderId) {
  const order = await queries.getOrderById(orderId);
  if (!order) return null;
  const items = await queries.getOrderItems(orderId);
  return { ...order, items };
}

async function getUserOrdersWithItems(userId) {
  const orders = await queries.getUserOrders(userId);
  return Promise.all(orders.map((o) => getOrderWithItems(o.id)));
}

/**
 * Crée une commande miroir pour un achat unitaire via POST /api/payments,
 * afin que l'achat apparaisse aussi dans « Mes commandes ».
 */
async function recordPaymentAsOrder({ user, reference, paymentStatus, item }) {
  const orderId = crypto.randomUUID();
  const status = mapOrderStatus(paymentStatus);
  await queries.createOrder({
    id: orderId,
    user_id: user.id,
    user_name: user.name || 'Utilisateur',
    status,
    total_amount: item.amount,
    item_count: 1,
  });
  await queries.updateOrderPayment({
    method: item.method || null,
    phone: item.phone || null,
    reference,
    provider_reference: item.providerReference || null,
    checkout_url: item.checkoutUrl || null,
    status,
  }, orderId);
  await queries.createOrderItem({
    id: crypto.randomUUID(),
    order_id: orderId,
    opportunity_id: item.opportunityId,
    title: item.title,
    type: item.type,
    mode: item.mode || null,
    quantity: item.quantity || 1,
    duration_days: item.durationDays || null,
    unit_price: item.unitPrice,
    amount: item.amount,
  });
  return getOrderWithItems(orderId);
}

/** Démarre le paiement d'une commande existante. */
async function payOrder(order, { method, phone }) {
  if (!['pending', 'failed'].includes(order.status)) {
    throw orderError(`Commande déjà ${order.status}`, 409);
  }
  if (!method) throw orderError('Méthode de paiement requise');
  if (method !== 'card' && !phone) {
    throw orderError('Un numéro de téléphone est requis pour le mobile money');
  }

  const reference = `AGM-${Date.now().toString(36).toUpperCase()}-${crypto.randomBytes(3).toString('hex').toUpperCase()}`;
  const result = await initiatePayment({
    method,
    amount: order.total_amount,
    reference,
    phone,
  });

  const status = mapOrderStatus(result.status);
  await queries.updateOrderPayment({
    method,
    phone: phone || null,
    reference,
    provider_reference: result.providerReference || null,
    checkout_url: result.checkoutUrl || null,
    status,
  }, order.id);

  if (status === 'paid') {
    await finalizeOrderPayment(order.id);
  }

  return { order: await getOrderWithItems(order.id), result };
}

/** Marque la commande payée et décrémente le stock une seule fois. */
async function finalizeOrderPayment(orderId) {
  const order = await queries.getOrderById(orderId);
  if (!order) return null;

  // Le claim atomique garantit l'idempotence même si le statut 'paid'
  // a déjà été écrit par updateOrderPayment.
  const claimed = await queries.claimOrderStock(orderId);
  if (claimed.changes > 0) {
    const items = await queries.getOrderItems(orderId);
    for (const item of items) {
      await queries.decrementOpportunityQuantity(
        item.opportunity_id,
        item.quantity || 1,
      );
    }
  }
  await queries.updateOrderStatus('paid', orderId);
  return getOrderWithItems(orderId);
}

module.exports = {
  createOrder,
  getOrderWithItems,
  getUserOrdersWithItems,
  recordPaymentAsOrder,
  payOrder,
  finalizeOrderPayment,
  mapOrderStatus,
  isDemo,
};
