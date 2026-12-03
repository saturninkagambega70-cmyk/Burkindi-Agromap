const crypto = require('crypto');
const { queries } = require('../database/db');

/**
 * Crée une notification interne pour un utilisateur.
 * Elle apparaît dans l'écran « Notifications » de l'application mobile.
 */
async function notifyUser(userId, { title, body, type = 'info', data = null }) {
  if (!userId) return null;

  const id = crypto.randomUUID();
  await queries.createNotification({
    id,
    user_id: userId,
    title,
    body,
    type,
    data: data ? JSON.stringify(data) : null,
  });
  return id;
}

module.exports = { notifyUser };
