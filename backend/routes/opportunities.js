const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const { queries, run } = require('../database/db');
const { authenticateToken, optionalAuth, requireAdmin } = require('../middleware/auth');

const TYPES = ['emploi', 'formation', 'materiel', 'marche'];
const MODES = ['achat', 'location', 'both'];
const STATUSES = ['pending', 'approved', 'rejected'];
const PURCHASABLE_TYPES = new Set(['materiel', 'marche']);

function parseImageUrls(opp) {
  if (opp.image_urls) {
    try {
      const parsed = JSON.parse(opp.image_urls);
      if (Array.isArray(parsed) && parsed.length) {
        return parsed.filter((url) => typeof url === 'string' && url.trim());
      }
    } catch (_) {
      // Ignore malformed JSON and fall back to image_url.
    }
  }
  return opp.image_url ? [opp.image_url] : [];
}

const parseOpp = (opp) => {
  const imageUrls = parseImageUrls(opp);
  return {
    ...opp,
    price: opp.price != null ? Number(opp.price) : null,
    quantity: opp.quantity != null ? Number(opp.quantity) : null,
    materialMode: opp.material_mode || 'both',
    imageUrl: opp.image_url || imageUrls[0] || null,
    imageUrls,
    requirements: opp.requirements ? JSON.parse(opp.requirements) : [],
    skills: opp.skills ? JSON.parse(opp.skills) : [],
  };
};

/**
 * Business rules:
 *  - jobs and trainings are free (no salary, no price)
 *  - market products and equipment have an administrator-fixed price and stock
 */
function normalizeOpportunity(body, existing = {}) {
  const type = body.type || existing.type;
  if (!TYPES.includes(type)) return { error: 'Invalid opportunity type' };

  const isPurchasable = PURCHASABLE_TYPES.has(type);
  const price = isPurchasable ? Number(body.price ?? existing.price ?? 0) : null;
  if (isPurchasable && !(price > 0)) {
    return { error: 'A price fixed by the administrator is required for market/equipment listings' };
  }

  const quantityRaw = body.quantity ?? existing.quantity ?? 1;
  const quantity = isPurchasable ? Number(quantityRaw) : null;
  if (isPurchasable && (!Number.isInteger(quantity) || quantity < 0)) {
    return { error: 'Quantity must be a non-negative integer' };
  }

  let materialMode = null;
  if (type === 'materiel') {
    materialMode = body.materialMode ?? existing.material_mode ?? 'both';
    if (!MODES.includes(materialMode)) return { error: 'Invalid material mode' };
  } else if (type === 'marche') {
    materialMode = 'achat';
  }

  // Validation avant publication : 'pending' masque l'annonce aux non-admins.
  let status = existing.status || 'approved';
  if (body.status !== undefined) {
    if (!STATUSES.includes(body.status)) return { error: 'Invalid status' };
    status = body.status;
  }

  return {
    data: {
      type,
      price,
      quantity,
      material_mode: materialMode,
      status,
    },
  };
}

// GET /api/opportunities
// Public : uniquement les annonces approuvées. Les admins voient aussi les
// annonces en attente de validation (pending) ou rejetées (rejected).
router.get('/', optionalAuth, async (req, res) => {
  try {
    const { type, search } = req.query;
    const approvedOnly = !(req.user && req.user.isAdmin);
    let opportunities;

    if (search) {
      const term = `%${search}%`;
      opportunities = await queries.searchOpportunities(term, approvedOnly);
    } else if (type) {
      opportunities = await queries.getOpportunitiesByType(type, approvedOnly);
    } else {
      opportunities = await queries.getAllOpportunities(approvedOnly);
    }

    res.json(opportunities.map(parseOpp));
  } catch (error) {
    console.error('Get opportunities error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/opportunities/:id
router.get('/:id', async (req, res) => {
  try {
    const opportunity = await queries.getOpportunityById(req.params.id);
    if (!opportunity) return res.status(404).json({ error: 'Opportunity not found' });
    res.json(parseOpp(opportunity));
  } catch (error) {
    console.error('Get opportunity error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/opportunities (admin)
router.post('/', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const {
      title, description, location, organization,
      requirements, skills, icon, latitude, longitude, imageUrl, imageUrls,
      videoUrl, pdfUrl, pptUrl, googleFormUrl, phoneNumber, whatsappNumber
    } = req.body;

    if (!title || !description || !req.body.type) {
      return res.status(400).json({ error: 'Title, description, and type are required' });
    }
    if (req.body.type !== 'marche' && (!location || !organization)) {
      return res.status(400).json({ error: 'Location and organization are required for this type' });
    }

    const { data, error } = normalizeOpportunity(req.body);
    if (error) return res.status(400).json({ error });

    const normalizedImages = Array.isArray(imageUrls)
      ? imageUrls.filter((url) => typeof url === 'string' && url.trim()).slice(0, 3)
      : [];
    const primaryImage = normalizedImages[0] || imageUrl || null;

    const id = crypto.randomUUID();
    await queries.createOpportunity({
      id,
      title,
      description,
      location: location || 'Burkina Faso',
      organization: organization || 'Marché',
      type: data.type,
      price: data.price,
      material_mode: data.material_mode,
      quantity: data.quantity,
      requirements: JSON.stringify(requirements || []),
      skills: JSON.stringify(skills || []),
      icon: icon || (data.type === 'marche' ? '🛒' : '💼'),
      latitude: latitude || null,
      longitude: longitude || null,
      image_url: primaryImage,
      image_urls: normalizedImages.length ? JSON.stringify(normalizedImages) : null,
      video_url: videoUrl || null,
      pdf_url: pdfUrl || null,
      ppt_url: pptUrl || null,
      google_form_url: googleFormUrl || null,
      phone_number: phoneNumber || null,
      whatsapp_number: whatsappNumber || null,
      status: data.status,
      created_by: req.user.id
    });

    res.status(201).json({ message: 'Opportunity created', id });
  } catch (error) {
    console.error('Create opportunity error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PUT /api/opportunities/:id (admin)
router.put('/:id', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getOpportunityById(req.params.id);
    if (!existing) return res.status(404).json({ error: 'Opportunity not found' });

    const {
      title, description, location, organization,
      requirements, skills, icon, latitude, longitude, imageUrl, imageUrls,
      videoUrl, pdfUrl, pptUrl, googleFormUrl, phoneNumber, whatsappNumber
    } = req.body;

    const { data, error } = normalizeOpportunity(req.body, existing);
    if (error) return res.status(400).json({ error });

    const normalizedImages = imageUrls !== undefined
      ? (Array.isArray(imageUrls)
          ? imageUrls.filter((url) => typeof url === 'string' && url.trim()).slice(0, 3)
          : [])
      : null;
    const primaryImage = normalizedImages !== null
      ? (normalizedImages[0] || null)
      : (imageUrl !== undefined ? imageUrl : existing.image_url);

    await queries.updateOpportunity({
      title: title || existing.title,
      description: description || existing.description,
      location: location !== undefined ? location : existing.location,
      organization: organization !== undefined ? organization : existing.organization,
      type: data.type,
      price: data.price,
      material_mode: data.material_mode,
      quantity: data.quantity,
      requirements: requirements ? JSON.stringify(requirements) : existing.requirements,
      skills: skills ? JSON.stringify(skills) : existing.skills,
      icon: icon || existing.icon,
      latitude: latitude !== undefined ? latitude : existing.latitude,
      longitude: longitude !== undefined ? longitude : existing.longitude,
      image_url: primaryImage,
      image_urls: normalizedImages !== null
        ? (normalizedImages.length ? JSON.stringify(normalizedImages) : null)
        : existing.image_urls,
      video_url: videoUrl !== undefined ? videoUrl : existing.video_url,
      pdf_url: pdfUrl !== undefined ? pdfUrl : existing.pdf_url,
      ppt_url: pptUrl !== undefined ? pptUrl : existing.ppt_url,
      google_form_url: googleFormUrl !== undefined ? googleFormUrl : existing.google_form_url,
      phone_number: phoneNumber !== undefined ? phoneNumber : existing.phone_number,
      whatsapp_number: whatsappNumber !== undefined ? whatsappNumber : existing.whatsapp_number,
      status: data.status,
    }, req.params.id);

    res.json({ message: 'Opportunity updated' });
  } catch (error) {
    console.error('Update opportunity error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PATCH /api/opportunities/:id/status (admin) - validation avant publication
router.patch('/:id/status', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const { status } = req.body;
    if (!STATUSES.includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }
    const existing = await queries.getOpportunityById(req.params.id);
    if (!existing) return res.status(404).json({ error: 'Opportunity not found' });

    await queries.updateOpportunityStatus(status, req.params.id);
    res.json({ message: 'Status updated', status });
  } catch (error) {
    console.error('Update opportunity status error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// DELETE /api/opportunities/:id (admin)
router.delete('/:id', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getOpportunityById(req.params.id);
    if (!existing) return res.status(404).json({ error: 'Opportunity not found' });

    // Delete related records
    await run(`DELETE FROM bookmarks WHERE opportunity_id = ?`, [req.params.id]);
    await run(`DELETE FROM applications WHERE opportunity_id = ?`, [req.params.id]);
    await run(`DELETE FROM payments WHERE opportunity_id = ?`, [req.params.id]);

    await queries.deleteOpportunity(req.params.id);
    res.json({ message: 'Opportunity deleted' });
  } catch (error) {
    console.error('Delete opportunity error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
