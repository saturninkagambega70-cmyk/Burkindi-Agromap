const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const path = require('path');
const fs = require('fs');
const jwt = require('jsonwebtoken');
const { queries } = require('../database/db');
const { authenticateToken, requireAdmin } = require('../middleware/auth');
const {
  isDemo,
  normalizeMethod,
  initiatePayment,
} = require('../services/paymentProviders');

const FORMATS = ['pdf', 'video'];
const ACCESS_TYPES = ['pdf', 'video'];
const FILE_MARKER = '/api/formations/files/';
const SIGNED_URL_TTL_MS = 6 * 60 * 60 * 1000;

const privateUploadsDir = path.join(__dirname, '..', 'private_uploads');
if (!fs.existsSync(privateUploadsDir)) {
  fs.mkdirSync(privateUploadsDir, { recursive: true });
}

const fileSecret =
  process.env.FILE_SIGNING_SECRET ||
  process.env.JWT_SECRET ||
  'agromap-file-signing-secret';

const ERROR_STATUS = {
  INVALID_METHOD: 400,
  PROVIDER_NOT_CONFIGURED: 503,
  PROVIDER_ERROR: 502,
};

function handleError(res, error) {
  console.error('Formation error:', error);
  return res.status(ERROR_STATUS[error.code] || 500).json({
    error: error.message || 'Internal server error',
  });
}

function optionalUser(req) {
  const authHeader = req.headers.authorization;
  if (!authHeader) return null;
  const token = authHeader.split(' ')[1];
  if (!token) return null;
  try {
    return jwt.verify(token, process.env.JWT_SECRET);
  } catch (_) {
    return null;
  }
}

function isPrivateUrl(url) {
  return typeof url === 'string' && url.includes(FILE_MARKER);
}

function isPublicUploadUrl(url) {
  return typeof url === 'string' && url.trim().startsWith('/uploads/');
}

function filenameFromUrl(url) {
  if (!isPrivateUrl(url)) return null;
  const raw = url.slice(url.indexOf(FILE_MARKER) + FILE_MARKER.length);
  return raw.split('?')[0];
}

function signFileUrl(url) {
  if (!isPrivateUrl(url)) return url;
  const filename = filenameFromUrl(url);
  if (!filename) return url;
  const expires = Date.now() + SIGNED_URL_TTL_MS;
  const signature = crypto
    .createHmac('sha256', fileSecret)
    .update(`${filename}:${expires}`)
    .digest('hex');
  return `${FILE_MARKER}${encodeURIComponent(filename)}?exp=${expires}&sig=${signature}`;
}

function isValidFileSignature(filename, expires, signature) {
  const exp = Number(expires);
  if (!Number.isFinite(exp) || exp < Date.now()) return false;
  const expected = crypto
    .createHmac('sha256', fileSecret)
    .update(`${filename}:${exp}`)
    .digest('hex');
  const provided = String(signature || '');
  if (provided.length !== expected.length) return false;
  return crypto.timingSafeEqual(Buffer.from(provided), Buffer.from(expected));
}

function parseFormation(formation) {
  return {
    ...formation,
    coverImageUrl: formation.cover_image_url || null,
    pdfSummary: formation.pdf_summary || null,
    pdfPrice: formation.pdf_price != null ? Number(formation.pdf_price) : null,
    videoPrice:
      formation.video_price != null ? Number(formation.video_price) : null,
    videosCount:
      formation.videos_count != null ? Number(formation.videos_count) : 0,
  };
}

function publicListItem(formation) {
  return {
    id: formation.id,
    title: formation.title,
    description: formation.description,
    coverImageUrl: formation.cover_image_url || null,
    format: formation.format,
    pdfPrice:
      formation.pdf_price != null ? Number(formation.pdf_price) : null,
    videoPrice:
      formation.video_price != null ? Number(formation.video_price) : null,
    videosCount:
      formation.videos_count != null ? Number(formation.videos_count) : 0,
    pdfSummary: formation.pdf_summary || null,
    certificateSignerName: formation.certificate_signer_name || null,
  };
}

async function hasAccess(user, formationId, accessType) {
  if (!user) return false;
  if (user.isAdmin) return true;
  const purchase = await queries.getFormationAccess(
    user.id,
    formationId,
    accessType,
  );
  return !!purchase;
}

async function buildFormationDetail(formation, user) {
  const format = formation.format;
  const isAdmin = !!user?.isAdmin;
  const videos =
    format === 'video'
      ? await queries.getFormationVideos(formation.id)
      : [];
  const hasPdfAccess =
    format === 'pdf' ? await hasAccess(user, formation.id, 'pdf') : false;
  const hasVideoAccess =
    format === 'video' ? await hasAccess(user, formation.id, 'video') : false;

  return {
    ...publicListItem(formation),
    hasPdfAccess,
    hasVideoAccess,
    pdfUrl:
      format === 'pdf' && hasPdfAccess
        ? signFileUrl(formation.pdf_url)
        : null,
    videos: videos.map((video, index) => {
      const isFree = index === 0;
      const unlocked = isFree || hasVideoAccess || isAdmin;
      return {
        id: video.id,
        title: video.title,
        description: video.description || '',
        orderIndex: video.order_index,
        isFree,
        locked: !unlocked,
        videoUrl: unlocked ? signFileUrl(video.video_url) : null,
      };
    }),
  };
}

function normalizeFormation(body, existing = {}) {
  const title = String(body.title ?? existing.title ?? '').trim();
  const description = String(body.description ?? existing.description ?? '').trim();
  const format = body.format ?? existing.format;
  const coverImageUrl =
    body.coverImageUrl !== undefined
      ? body.coverImageUrl
      : existing.cover_image_url || null;

  if (!title || !description) {
    return { error: 'Title and description are required' };
  }
  if (!FORMATS.includes(format)) {
    return { error: 'Format must be pdf or video' };
  }

  let pdfSummary = null;
  let pdfUrl = null;
  let pdfPrice = null;
  let videoPrice = null;

  if (format === 'pdf') {
    pdfSummary = String(body.pdfSummary ?? existing.pdf_summary ?? '').trim();
    pdfUrl = body.pdfUrl !== undefined ? body.pdfUrl : existing.pdf_url || null;
    pdfPrice = Number(body.pdfPrice ?? existing.pdf_price ?? 0);
    if (!(pdfPrice > 0)) {
      return { error: 'A positive PDF access price is required' };
    }
    if (!pdfUrl) {
      return { error: 'The full PDF file is required' };
    }
    if (isPublicUploadUrl(pdfUrl)) {
      return { error: 'Paid PDFs must be stored in private storage, not /uploads' };
    }
  } else {
    videoPrice = Number(body.videoPrice ?? existing.video_price ?? 0);
    if (!(videoPrice > 0)) {
      return { error: 'A positive video access price is required' };
    }
  }

  const certificateSignerName = String(
    body.certificateSignerName ?? existing.certificate_signer_name ?? ''
  ).trim() || null;

  return {
    data: {
      title,
      description,
      cover_image_url: coverImageUrl || null,
      format,
      pdf_summary: pdfSummary || null,
      pdf_url: pdfUrl || null,
      pdf_price: pdfPrice,
      video_price: videoPrice,
      certificate_signer_name: certificateSignerName,
    },
  };
}

// GET /api/formations/files/:filename - signed or authorized private file
router.get('/files/:filename', async (req, res) => {
  try {
    const filename = req.params.filename;
    if (!/^[A-Za-z0-9._-]+$/.test(filename)) {
      return res.status(400).json({ error: 'Invalid filename' });
    }

    const filePath = path.join(privateUploadsDir, filename);
    if (!fs.existsSync(filePath)) {
      return res.status(404).json({ error: 'File not found' });
    }

    const signed =
      req.query.exp &&
      req.query.sig &&
      isValidFileSignature(filename, req.query.exp, req.query.sig);
    if (signed) {
      return res.sendFile(filePath);
    }

    const user = optionalUser(req);
    const video = await queries.getFormationVideoByFile(filename);
    if (video) {
      const videos = await queries.getFormationVideos(video.formation_id);
      const isFirst = videos.length > 0 && videos[0].id === video.id;
      if (isFirst || (await hasAccess(user, video.formation_id, 'video'))) {
        return res.sendFile(filePath);
      }
      return res.status(403).json({ error: 'Video access required' });
    }

    const formation = await queries.getPaidFormationByFile(filename);
    if (formation) {
      if (await hasAccess(user, formation.id, 'pdf')) {
        return res.sendFile(filePath);
      }
      return res.status(403).json({ error: 'PDF access required' });
    }

    return res.status(404).json({ error: 'File not found' });
  } catch (error) {
    return handleError(res, error);
  }
});

// GET /api/formations/my/purchases - purchases of the logged-in user
router.get('/my/purchases', authenticateToken, async (req, res) => {
  try {
    return res.json(await queries.getUserFormationPurchases(req.user.id));
  } catch (error) {
    return handleError(res, error);
  }
});

// GET /api/formations - public list, or full admin list
router.get('/', async (req, res) => {
  try {
    const user = optionalUser(req);
    const formations = await queries.getAllPaidFormations();
    if (user?.isAdmin) {
      return res.json(
        await Promise.all(
          formations.map((formation) => buildFormationDetail(formation, user)),
        ),
      );
    }
    return res.json(formations.map(publicListItem));
  } catch (error) {
    return handleError(res, error);
  }
});

// POST /api/formations (admin)
router.post('/', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const { data, error } = normalizeFormation(req.body);
    if (error) return res.status(400).json({ error });

    const id = crypto.randomUUID();
    await queries.createPaidFormation({
      id,
      ...data,
      created_by: req.user.id,
    });
    const formation = await queries.getPaidFormationById(id);
    return res.status(201).json({
      formation: await buildFormationDetail(formation, req.user),
    });
  } catch (error) {
    return handleError(res, error);
  }
});

// GET /api/formations/:id - public detail with locked/unlocked content
router.get('/:id', async (req, res) => {
  try {
    const formation = await queries.getPaidFormationById(req.params.id);
    if (!formation) {
      return res.status(404).json({ error: 'Formation not found' });
    }
    return res.json(await buildFormationDetail(formation, optionalUser(req)));
  } catch (error) {
    return handleError(res, error);
  }
});

// PUT /api/formations/:id (admin)
router.put('/:id', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getPaidFormationById(req.params.id);
    if (!existing) {
      return res.status(404).json({ error: 'Formation not found' });
    }
    const { data, error } = normalizeFormation(req.body, existing);
    if (error) return res.status(400).json({ error });

    await queries.updatePaidFormation(data, req.params.id);
    const formation = await queries.getPaidFormationById(req.params.id);
    return res.json({
      formation: await buildFormationDetail(formation, req.user),
    });
  } catch (error) {
    return handleError(res, error);
  }
});

// DELETE /api/formations/:id (admin)
router.delete('/:id', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getPaidFormationById(req.params.id);
    if (!existing) {
      return res.status(404).json({ error: 'Formation not found' });
    }
    await queries.deletePaidFormation(req.params.id);
    return res.json({ message: 'Formation deleted' });
  } catch (error) {
    return handleError(res, error);
  }
});

// POST /api/formations/:id/videos (admin)
router.post('/:id/videos', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const formation = await queries.getPaidFormationById(req.params.id);
    if (!formation) {
      return res.status(404).json({ error: 'Formation not found' });
    }
    if (formation.format !== 'video') {
      return res.status(400).json({ error: 'This formation is not a video formation' });
    }

    const title = String(req.body.title || '').trim();
    const videoUrl = String(req.body.videoUrl || '').trim();
    if (!title || !videoUrl) {
      return res.status(400).json({ error: 'Video title and URL are required' });
    }
    if (isPublicUploadUrl(videoUrl)) {
      return res.status(400).json({
        error: 'Paid videos must be stored in private storage, not /uploads',
      });
    }

    const existingVideos = await queries.getFormationVideos(formation.id);
    const id = crypto.randomUUID();
    await queries.createFormationVideo({
      id,
      formation_id: formation.id,
      title,
      description: req.body.description || null,
      video_url: videoUrl,
      order_index:
        req.body.orderIndex != null
          ? Number(req.body.orderIndex)
          : existingVideos.length,
    });
    return res.status(201).json({
      video: await queries.getFormationVideoById(id),
    });
  } catch (error) {
    return handleError(res, error);
  }
});

// PUT /api/formations/:id/videos/:videoId (admin)
router.put(
  '/:id/videos/:videoId',
  authenticateToken,
  requireAdmin,
  async (req, res) => {
    try {
      const video = await queries.getFormationVideoById(req.params.videoId);
      if (!video || video.formation_id !== req.params.id) {
        return res.status(404).json({ error: 'Video not found' });
      }
      const title = String(req.body.title ?? video.title).trim();
      const videoUrl = String(req.body.videoUrl ?? video.video_url).trim();
      if (!title || !videoUrl) {
        return res.status(400).json({ error: 'Video title and URL are required' });
      }
      if (isPublicUploadUrl(videoUrl)) {
        return res.status(400).json({
          error: 'Paid videos must be stored in private storage, not /uploads',
        });
      }
      await queries.updateFormationVideo(
        {
          title,
          description:
            req.body.description !== undefined
              ? req.body.description
              : video.description,
          video_url: videoUrl,
          order_index:
            req.body.orderIndex != null
              ? Number(req.body.orderIndex)
              : video.order_index,
        },
        video.id,
      );
      return res.json({ video: await queries.getFormationVideoById(video.id) });
    } catch (error) {
      return handleError(res, error);
    }
  },
);

// DELETE /api/formations/:id/videos/:videoId (admin)
router.delete(
  '/:id/videos/:videoId',
  authenticateToken,
  requireAdmin,
  async (req, res) => {
    try {
      const video = await queries.getFormationVideoById(req.params.videoId);
      if (!video || video.formation_id !== req.params.id) {
        return res.status(404).json({ error: 'Video not found' });
      }
      await queries.deleteFormationVideo(video.id);
      return res.json({ message: 'Video deleted' });
    } catch (error) {
      return handleError(res, error);
    }
  },
);

// POST /api/formations/:id/purchase - buy PDF or video access
router.post('/:id/purchase', authenticateToken, async (req, res) => {
  try {
    const formation = await queries.getPaidFormationById(req.params.id);
    if (!formation) {
      return res.status(404).json({ error: 'Formation not found' });
    }

    const accessType = req.body.accessType || formation.format;
    if (!ACCESS_TYPES.includes(accessType) || accessType !== formation.format) {
      return res.status(400).json({ error: 'Invalid access type for this formation' });
    }

    const existingAccess = await queries.getFormationAccess(
      req.user.id,
      formation.id,
      accessType,
    );
    if (existingAccess) {
      return res.status(400).json({
        error: 'You already purchased this access',
        code: 'ALREADY_PURCHASED',
      });
    }

    const amount = Number(
      accessType === 'pdf' ? formation.pdf_price : formation.video_price,
    );
    if (!(amount > 0)) {
      return res.status(400).json({ error: 'No price is configured for this access' });
    }

    const method = normalizeMethod(req.body.method);
    const user = await queries.getUserById(req.user.id);
    const payerPhone = req.body.phone || user?.phone;
    if (method !== 'card' && !payerPhone) {
      return res.status(400).json({
        error: 'A phone number is required for mobile money payments',
      });
    }

    const reference = `AGM-F-${Date.now().toString(36).toUpperCase()}-${crypto
      .randomBytes(3)
      .toString('hex')
      .toUpperCase()}`;
    const result = await initiatePayment({
      method,
      amount,
      reference,
      phone: payerPhone,
    });

    const id = crypto.randomUUID();
    await queries.createFormationPurchase({
      id,
      user_id: req.user.id,
      user_name: req.user.name || user?.name || 'Utilisateur',
      formation_id: formation.id,
      formation_title: formation.title,
      access_type: accessType,
      amount,
      method,
      status: result.status,
      reference,
      provider_reference: result.providerReference,
      checkout_url: result.checkoutUrl,
      phone: payerPhone || null,
    });

    let purchase = await queries.getFormationPurchaseById(id);
    if (result.status === 'completed') {
      await queries.updateFormationPurchaseStatus('completed', result.providerReference, id);
      try {
        await queries.createNotification({
          id: crypto.randomUUID(),
          user_id: purchase.user_id,
          title: 'Achat formation confirmé',
          body: `Votre achat "${purchase.formation_title}" (${String(purchase.access_type || '').toUpperCase()}) est confirmé. La formation est maintenant débloquée.`,
          type: 'formation',
          data: JSON.stringify({ kind: 'formation_purchase', purchaseId: purchase.id, formationId: purchase.formation_id }),
        });
      } catch (e) {
        console.error('Formation purchase notification error:', e);
      }
      purchase = await queries.getFormationPurchaseById(id);
    }

    return res.status(201).json({
      purchase,
      accessGranted: purchase?.status === 'completed',
      message: result.message,
      demo: result.demo,
    });
  } catch (error) {
    return handleError(res, error);
  }
});

// POST /api/formations/purchases/:id/confirm - demo confirmation
router.post(
  '/purchases/:id/confirm',
  authenticateToken,
  async (req, res) => {
    try {
      if (!isDemo()) {
        return res.status(403).json({
          error: 'Manual confirmation is only available in demo mode',
        });
      }
      const purchase = await queries.getFormationPurchaseById(req.params.id);
      if (!purchase) {
        return res.status(404).json({ error: 'Purchase not found' });
      }
      if (purchase.user_id !== req.user.id && !req.user.isAdmin) {
        return res.status(403).json({ error: 'Not allowed to confirm this purchase' });
      }
      await queries.updateFormationPurchaseStatus(
        'completed',
        purchase.provider_reference,
        purchase.id,
      );
      try {
        await queries.createNotification({
          id: crypto.randomUUID(),
          user_id: purchase.user_id,
          title: 'Achat formation confirmé',
          body: `Votre achat "${purchase.formation_title}" (${String(purchase.access_type || '').toUpperCase()}) est confirmé. La formation est maintenant débloquée.`,
          type: 'formation',
          data: JSON.stringify({ kind: 'formation_purchase', purchaseId: purchase.id, formationId: purchase.formation_id }),
        });
      } catch (e) {
        console.error('Formation purchase notification error:', e);
      }
      return res.json({
        purchase: await queries.getFormationPurchaseById(purchase.id),
        accessGranted: true,
      });
    } catch (error) {
      return handleError(res, error);
    }
  },
);

module.exports = router;
