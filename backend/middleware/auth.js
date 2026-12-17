const jwt = require('jsonwebtoken');
const { queries } = require('../database/db');

const authenticateToken = (req, res, next) => {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];

  if (!token) {
    return res.status(401).json({ error: 'Access token required' });
  }

  jwt.verify(token, process.env.JWT_SECRET, async (err, user) => {
    if (err) {
      return res.status(403).json({ error: 'Invalid or expired token' });
    }
    try {
      const dbUser = await queries.getUserById(user.id);
      if (!dbUser) {
        return res.status(401).json({ error: 'Session invalide. Veuillez vous reconnecter.' });
      }
      req.user = { ...user, isAdmin: dbUser.is_admin === 1, name: dbUser.name, email: dbUser.email };
      next();
    } catch (e) {
      return res.status(500).json({ error: 'Internal server error' });
    }
  });
};

const requireAdmin = (req, res, next) => {
  if (!req.user.isAdmin) {
    return res.status(403).json({ error: 'Admin access required' });
  }
  next();
};

module.exports = { authenticateToken, requireAdmin };
