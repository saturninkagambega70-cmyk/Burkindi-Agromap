const express = require('express');
const router = express.Router();
const { queries } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

function serializeNotification(row) {
  let data = null;
  if (row.data) {
    try { data = JSON.parse(row.data); } catch { data = null; }
  }
  return {
    id: row.id,
    title: row.title,
    body: row.body,
    type: row.type,
    data,
    isRead: row.is_read === 1,
    createdAt: row.created_at,
  };
}

// GET /api/notifications
router.get('/', authenticateToken, async (req, res) => {
  try {
    const rows = await queries.getUserNotifications(req.user.id);
    res.json(rows.map(serializeNotification));
  } catch (error) {
    console.error('Get notifications error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/notifications/unread-count
router.get('/unread-count', authenticateToken, async (req, res) => {
  try {
    const row = await queries.countUnreadNotifications(req.user.id);
    res.json({ count: row ? row.count : 0 });
  } catch (error) {
    console.error('Count notifications error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PUT /api/notifications/read-all
router.put('/read-all', authenticateToken, async (req, res) => {
  try {
    await queries.markAllNotificationsRead(req.user.id);
    res.json({ message: 'All notifications marked as read' });
  } catch (error) {
    console.error('Mark all notifications read error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PUT /api/notifications/:id/read
router.put('/:id/read', authenticateToken, async (req, res) => {
  try {
    const notification = await queries.getNotificationById(req.params.id);
    if (!notification) {
      return res.status(404).json({ error: 'Notification not found' });
    }
    if (notification.user_id !== req.user.id && !req.user.isAdmin) {
      return res.status(403).json({ error: 'Access denied' });
    }
    await queries.markNotificationRead(req.params.id);
    res.json({ message: 'Notification marked as read' });
  } catch (error) {
    console.error('Mark notification read error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
