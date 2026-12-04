const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const { queries, run } = require('../database/db');
const { authenticateToken, requireAdmin } = require('../middleware/auth');

const TYPES = ['emploi', 'formation', 'materiel', 'ferme', 'ong'];
const MODES = ['achat', 'location', 'both'];

const parseOpp = (opp) => ({
  ...opp,
  price: opp.price != null ? Number(opp.price) : null,
  materialMode: opp.material_mode || 'both',
  requirements: opp.requirements ? JSON.parse(opp.requirements) : [],
  skills: opp.skills ? JSON.parse(opp.skills) : [],
});

/**
 * Business rules:
 *  - jobs and trainings are free (no salary, no price)
 *  - only equipment has an administrator-fixed price in FCFA
 *  - farms and NGO projects carry an objective defined by the administrator
 */
function normalizeOpportunity(body, existing = {}) {
  const type = body.type || existing.type;
  if (!TYPES.includes(type)) return { error: 'Invalid opportunity type' };

  const isEquipment = type === 'materiel';
  const price = isEquipment ? Number(body.price ?? existing.price ?? 0) : null;
  if (isEquipment && !(price > 0)) {
    return { error: 'A price fixed by the administrator is required for equipment' };
  }

  const materialMode = isEquipment
    ? (body.materialMode ?? existing.material_mode ?? 'both')
    : null;
  if (materialMode && !MODES.includes(materialMode)) {
    return { error: 'Invalid material mode' };
  }

  const objective = ['ferme', 'ong'].includes(type)
    ? (body.objective ?? existing.objective ?? null)
    : null;

  return {
    data: {
      type,
      price,
      material_mode: materialMode,
      objective: objective || null,
    },
  };
}

// GET /api/opportunities
router.get('/', async (req, res) => {
  try {
    const { type, search } = req.query;
    let opportunities;

    if (search) {
      const term = `%${search}%`;
      opportunities = await queries.searchOpportunities(term);
    } else if (type) {
      opportunities = await queries.getOpportunitiesByType(type);
    } else {
      opportunities = await queries.getAllOpportunities();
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
      requirements, skills, icon, latitude, longitude, imageUrl,
      videoUrl, pdfUrl, pptUrl, googleFormUrl, phoneNumber, whatsappNumber
    } = req.body;

    if (!title || !description || !location || !organization || !req.body.type) {
      return res.status(400).json({ error: 'Title, description, location, organization, and type are required' });
    }

    const { data, error } = normalizeOpportunity(req.body);
    if (error) return res.status(400).json({ error });

    const id = crypto.randomUUID();
    await queries.createOpportunity({
      id, title, description, location, organization,
      type: data.type,
      price: data.price,
      material_mode: data.material_mode,
      objective: data.objective,
      requirements: JSON.stringify(requirements || []),
      skills: JSON.stringify(skills || []),
      icon: icon || '💼', latitude: latitude || null, longitude: longitude || null,
      image_url: imageUrl || null, video_url: videoUrl || null,
      pdf_url: pdfUrl || null, ppt_url: pptUrl || null,
      google_form_url: googleFormUrl || null,
      phone_number: phoneNumber || null, whatsapp_number: whatsappNumber || null,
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
      requirements, skills, icon, latitude, longitude, imageUrl,
      videoUrl, pdfUrl, pptUrl, googleFormUrl, phoneNumber, whatsappNumber
    } = req.body;

    const { data, error } = normalizeOpportunity(req.body, existing);
    if (error) return res.status(400).json({ error });

    await queries.updateOpportunity({
      title: title || existing.title,
      description: description || existing.description,
      location: location || existing.location,
      organization: organization || existing.organization,
      type: data.type,
      price: data.price,
      material_mode: data.material_mode,
      objective: data.objective,
      requirements: requirements ? JSON.stringify(requirements) : existing.requirements,
      skills: skills ? JSON.stringify(skills) : existing.skills,
      icon: icon || existing.icon,
      latitude: latitude !== undefined ? latitude : existing.latitude,
      longitude: longitude !== undefined ? longitude : existing.longitude,
      image_url: imageUrl !== undefined ? imageUrl : existing.image_url,
      video_url: videoUrl !== undefined ? videoUrl : existing.video_url,
      pdf_url: pdfUrl !== undefined ? pdfUrl : existing.pdf_url,
      ppt_url: pptUrl !== undefined ? pptUrl : existing.ppt_url,
      google_form_url: googleFormUrl !== undefined ? googleFormUrl : existing.google_form_url,
      phone_number: phoneNumber !== undefined ? phoneNumber : existing.phone_number,
      whatsapp_number: whatsappNumber !== undefined ? whatsappNumber : existing.whatsapp_number,
    }, req.params.id);

    res.json({ message: 'Opportunity updated' });
  } catch (error) {
    console.error('Update opportunity error:', error);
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
