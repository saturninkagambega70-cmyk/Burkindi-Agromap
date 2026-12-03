const express = require('express');
const router = express.Router();
const { authenticateToken } = require('../middleware/auth');
const { chat, analyzeImage } = require('../services/aiService');

// Chatbot agricole
router.post('/chat', authenticateToken, async (req, res) => {
  try {
    const { messages } = req.body;
    if (!Array.isArray(messages) || messages.length === 0) {
      return res.status(400).json({ error: 'messages requis' });
    }
    const result = await chat(messages);
    res.json(result);
  } catch (err) {
    console.error('AI chat error:', err);
    res.status(500).json({ error: 'Erreur IA' });
  }
});

// Analyse d'image de plante
router.post('/analyze-image', authenticateToken, async (req, res) => {
  try {
    const { image, mimeType } = req.body; // base64
    if (!image) return res.status(400).json({ error: 'image (base64) requise' });
    const result = await analyzeImage(image, mimeType || 'image/jpeg');
    res.json(result);
  } catch (err) {
    console.error('AI analyze error:', err);
    res.status(500).json({ error: 'Erreur IA' });
  }
});

module.exports = router;
