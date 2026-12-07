const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const { queries } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');
const { chat, analyzeImage } = require('../services/aiService');

// Persiste un échange utilisateur/assistant sans faire échouer la requête.
async function persistExchange(userId, userContent, assistantContent, imageUrl = null) {
  try {
    await queries.addAiMessage({
      id: crypto.randomUUID(),
      user_id: userId,
      role: 'user',
      content: userContent,
      image_url: imageUrl,
    });
    await queries.addAiMessage({
      id: crypto.randomUUID(),
      user_id: userId,
      role: 'assistant',
      content: assistantContent,
    });
  } catch (err) {
    console.error('AI history persist error:', err);
  }
}

// Historique des conversations IA de l'utilisateur
router.get('/history', authenticateToken, async (req, res) => {
  try {
    return res.json(await queries.getAiMessages(req.user.id));
  } catch (err) {
    console.error('AI history error:', err);
    res.status(500).json({ error: 'Erreur IA' });
  }
});

// Effacer l'historique IA de l'utilisateur
router.delete('/history', authenticateToken, async (req, res) => {
  try {
    await queries.clearAiMessages(req.user.id);
    return res.json({ message: 'Historique effacé' });
  } catch (err) {
    console.error('AI history clear error:', err);
    res.status(500).json({ error: 'Erreur IA' });
  }
});

// Chatbot agricole
router.post('/chat', authenticateToken, async (req, res) => {
  try {
    const { messages } = req.body;
    if (!Array.isArray(messages) || messages.length === 0) {
      return res.status(400).json({ error: 'messages requis' });
    }
    const result = await chat(messages);

    // Persiste le dernier message utilisateur + la réponse de l'assistant.
    const lastUser = [...messages].reverse().find((m) => m && m.role === 'user');
    const reply = result.reply || result.message || '';
    if (lastUser && reply) {
      await persistExchange(req.user.id, String(lastUser.content || ''), String(reply));
    }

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

    const diagnosis = result.diagnosis || result.message || '';
    const recommendations = Array.isArray(result.recommendations)
      ? result.recommendations.join('\n')
      : (result.recommendations || '');
    const summary = `📷 Analyse d'image\n\nDiagnostic : ${diagnosis}\n\nRecommandations :\n${recommendations}`;
    await persistExchange(req.user.id, '📷 Image envoyée pour analyse', summary);

    res.json(result);
  } catch (err) {
    console.error('AI analyze error:', err);
    res.status(500).json({ error: 'Erreur IA' });
  }
});

module.exports = router;
