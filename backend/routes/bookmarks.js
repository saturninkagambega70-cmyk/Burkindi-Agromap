const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const { queries } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

const parseOpp = (opp) => ({
  ...opp,
  requirements: opp.requirements ? JSON.parse(opp.requirements) : [],
  skills: opp.skills ? JSON.parse(opp.skills) : [],
});

// GET /api/bookmarks
router.get('/', authenticateToken, async (req, res) => {
  try {
    const bookmarks = await queries.getUserBookmarks(req.user.id);
    res.json(bookmarks.map(parseOpp));
  } catch (error) {
    console.error('Get bookmarks error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/bookmarks/check/:opportunityId
router.get('/check/:opportunityId', authenticateToken, async (req, res) => {
  try {
    const result = await queries.isBookmarked(req.user.id, req.params.opportunityId);
    res.json({ bookmarked: !!result });
  } catch (error) {
    console.error('Check bookmark error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/bookmarks/:opportunityId (toggle)
router.post('/:opportunityId', authenticateToken, async (req, res) => {
  try {
    const existing = await queries.isBookmarked(req.user.id, req.params.opportunityId);
    if (existing) {
      await queries.removeBookmark(req.user.id, req.params.opportunityId);
      return res.json({ message: 'Bookmark removed', bookmarked: false });
    }

    const id = crypto.randomUUID();
    await queries.addBookmark(id, req.user.id, req.params.opportunityId);
    res.json({ message: 'Bookmark added', bookmarked: true });
  } catch (error) {
    console.error('Toggle bookmark error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
