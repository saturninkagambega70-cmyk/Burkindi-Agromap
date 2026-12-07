const express = require('express');
const router = express.Router();
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const { queries } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');

const hashPassword = (password) => bcrypt.hashSync(password, 10);

const generateToken = (user) => jwt.sign(
  { id: user.id, email: user.email, isAdmin: user.is_admin === 1 },
  process.env.JWT_SECRET,
  { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
);

// POST /api/auth/signup
router.post('/signup', async (req, res) => {
  try {
    const { name, email, password, phone, location } = req.body;
    if (!name || !email || !password) {
      return res.status(400).json({ error: 'Name, email, and password are required' });
    }
    if (password.length < 8) {
      return res.status(400).json({ error: 'Password must be at least 8 characters' });
    }

    const existingUser = await queries.getUserByEmail(email.trim());
    if (existingUser) {
      return res.status(409).json({ error: 'email-already-in-use' });
    }

    const userId = crypto.randomUUID();
    const passwordHash = hashPassword(password);

    await queries.createUser(userId, name.trim(), email.trim(), phone || null, location || null, passwordHash, 0);

    const token = generateToken({ id: userId, email: email.trim(), is_admin: 0 });

    res.status(201).json({
      message: 'Account created successfully',
      token,
      user: { id: userId, name: name.trim(), email: email.trim(), isAdmin: false, phone: phone || null, location: location || null }
    });
  } catch (error) {
    console.error('Signup error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/auth/login
router.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ error: 'Email and password are required' });
    }

    const user = await queries.getUserByEmail(email.trim());
    if (!user) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    const isValidPassword = bcrypt.compareSync(password, user.password_hash);
    if (!isValidPassword) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    const token = generateToken(user);

    res.json({
      message: 'Login successful',
      token,
      user: {
        id: user.id, name: user.name, email: user.email,
        isAdmin: user.is_admin === 1, phone: user.phone,
        location: user.location, avatarUrl: user.avatar_url,
      }
    });
  } catch (error) {
    console.error('Login error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/auth/me
router.get('/me', authenticateToken, async (req, res) => {
  try {
    const user = await queries.getUserById(req.user.id);
    if (!user) return res.status(404).json({ error: 'User not found' });

    res.json({
      id: user.id, name: user.name, email: user.email,
      isAdmin: user.is_admin === 1, phone: user.phone,
      location: user.location, avatarUrl: user.avatar_url, createdAt: user.created_at,
    });
  } catch (error) {
    console.error('Get user error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PUT /api/auth/profile
router.put('/profile', authenticateToken, async (req, res) => {
  try {
    const { name, email, phone, location, avatarUrl } = req.body;
    const userId = req.user.id;

    if (email) {
      const existingUser = await queries.getUserByEmail(email.trim());
      if (existingUser && existingUser.id !== userId) {
        return res.status(409).json({ error: 'Email already in use' });
      }
    }

    const currentUser = await queries.getUserById(userId);
    await queries.updateUser(
      name || currentUser.name, email || currentUser.email,
      phone || currentUser.phone, location || currentUser.location,
      avatarUrl || currentUser.avatar_url, userId
    );

    const updatedUser = await queries.getUserById(userId);
    res.json({
      message: 'Profile updated',
      user: {
        id: updatedUser.id, name: updatedUser.name, email: updatedUser.email,
        isAdmin: updatedUser.is_admin === 1, phone: updatedUser.phone,
        location: updatedUser.location, avatarUrl: updatedUser.avatar_url,
      }
    });
  } catch (error) {
    console.error('Update profile error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
