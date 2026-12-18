const path = require('path');
const fs = require('fs');
const express = require('express');
const multer = require('multer');
const { authenticateToken, requireAdmin } = require('../middleware/auth');

const router = express.Router();

const uploadsDir = process.env.UPLOADS_DIR || path.join(__dirname, '..', 'uploads');
if (!fs.existsSync(uploadsDir)) {
  fs.mkdirSync(uploadsDir, { recursive: true });
}

const privateUploadsDir = process.env.PRIVATE_UPLOADS_DIR || path.join(__dirname, '..', 'private_uploads');
if (!fs.existsSync(privateUploadsDir)) {
  fs.mkdirSync(privateUploadsDir, { recursive: true });
}

const allowedMimes = new Set([
  'image/jpeg', 'image/png', 'image/webp', 'image/gif',
  'video/mp4', 'video/webm', 'video/quicktime',
  'application/pdf',
  'application/vnd.ms-powerpoint',
  'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'application/octet-stream',
]);

const allowedExtensions = new Set([
  '.jpg', '.jpeg', '.png', '.webp', '.gif',
  '.mp4', '.webm', '.mov',
  '.pdf', '.ppt', '.pptx',
]);

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, uploadsDir),
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    const safe = Date.now() + '-' + Math.round(Math.random() * 1e9);
    cb(null, `${safe}${ext}`);
  },
});

const privateStorage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, privateUploadsDir),
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    const safe = Date.now() + '-' + Math.round(Math.random() * 1e9);
    cb(null, `${safe}${ext}`);
  },
});

const imageMimes = new Set(['image/jpeg', 'image/png', 'image/webp', 'image/gif']);
const imageExtensions = new Set(['.jpg', '.jpeg', '.png', '.webp', '.gif']);

const upload = multer({
  storage,
  limits: { fileSize: 25 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    const mime = (file.mimetype || '').toLowerCase();
    const isImage = imageMimes.has(mime) || imageExtensions.has(ext);
    const isAllowed = (allowedMimes.has(mime) && allowedExtensions.has(ext)) || isImage;
    if (!isAllowed) return cb(new Error('Type de fichier non autorisé'));
    // Les utilisateurs connectés peuvent uploader une image (photo profil).
    // Les autres types (PDF/vidéo/docs) sont réservés à l'admin.
    if (!req.user?.isAdmin && !isImage) {
      return cb(new Error('Seules les images sont autorisées'));
    }
    cb(null, true);
  },
});

const privateUpload = multer({
  storage: privateStorage,
  limits: { fileSize: 200 * 1024 * 1024 },
  fileFilter: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    if (allowedMimes.has(file.mimetype) && allowedExtensions.has(ext)) {
      return cb(null, true);
    }
    cb(new Error('Type de fichier non autorisé'));
  },
});

router.post('/private', authenticateToken, requireAdmin, privateUpload.single('file'), (req, res) => {
  if (!req.file) {
    return res.status(400).json({ error: 'Aucun fichier reçu' });
  }
  return res.status(201).json({
    url: `/api/formations/files/${req.file.filename}`,
    filename: req.file.filename,
    mimetype: req.file.mimetype,
    size: req.file.size,
    private: true,
  });
});

router.post('/', authenticateToken, upload.single('file'), (req, res) => {
  if (!req.file) {
    return res.status(400).json({ error: 'Aucun fichier reçu' });
  }
  const url = `/uploads/${req.file.filename}`;
  return res.status(201).json({
    url,
    filename: req.file.filename,
    mimetype: req.file.mimetype,
    size: req.file.size,
  });
});

module.exports = router;
