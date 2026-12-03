const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const { queries, run } = require('../database/db');
const { authenticateToken, requireAdmin } = require('../middleware/auth');
const { notifyUser } = require('../services/notificationService');

// POST /api/applications
router.post('/', authenticateToken, async (req, res) => {
  try {
    const { opportunityId, opportunityTitle } = req.body;
    const userId = req.user.id;
    const userName = req.user.name || req.body.userName;
    const userEmail = req.user.email || req.body.userEmail;

    if (!opportunityId || !opportunityTitle) {
      return res.status(400).json({ error: 'Opportunity ID and title are required' });
    }

    const opportunity = await queries.getOpportunityById(opportunityId);
    if (!opportunity) {
      return res.status(404).json({ error: 'Opportunity not found' });
    }
    if (opportunity.type === 'materiel') {
      return res.status(400).json({
        error: 'Equipment must be bought or rented (paid), not applied for',
      });
    }

    const id = crypto.randomUUID();
    await queries.createApplication({
      id, user_id: userId, user_name: userName, user_email: userEmail,
      opportunity_id: opportunityId, opportunity_title: opportunityTitle, status: 'pending'
    });

    res.status(201).json({ message: 'Application submitted', id });
  } catch (error) {
    console.error('Create application error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/applications/my
router.get('/my', authenticateToken, async (req, res) => {
  try {
    const applications = await queries.getUserApplications(req.user.id);
    res.json(applications);
  } catch (error) {
    console.error('Get user applications error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/applications (admin)
router.get('/', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const applications = await queries.getAllApplications();
    res.json(applications);
  } catch (error) {
    console.error('Get all applications error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PUT /api/applications/:id/status (admin)
router.put('/:id/status', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const { status } = req.body;
    if (!['pending', 'approved', 'rejected'].includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }

    const application = await queries.getApplicationById(req.params.id);
    if (!application) {
      return res.status(404).json({ error: 'Application not found' });
    }

    await queries.updateApplicationStatus(status, req.params.id);

    // Message envoyé à l'utilisateur lorsque sa candidature est acceptée ou refusée
    if (status !== 'pending' && application.status !== status) {
      const accepted = status === 'approved';
      await notifyUser(application.user_id, {
        title: accepted ? 'Candidature acceptée ! 🎉' : 'Candidature refusée',
        body: accepted
          ? `Félicitations ! Votre candidature pour « ${application.opportunity_title} » a été acceptée.`
          : `Votre candidature pour « ${application.opportunity_title} » n'a pas été retenue.`,
        type: 'application',
        data: {
          applicationId: application.id,
          opportunityId: application.opportunity_id,
          opportunityTitle: application.opportunity_title,
          status,
        },
      });
    }

    res.json({ message: 'Application status updated' });
  } catch (error) {
    console.error('Update application status error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
