const express = require('express');
const router = express.Router();
const { queries, all, get } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');
const { generateCertificatePdf } = require('../services/certificateService');

function serializeCertificate(row) {
  return {
    id: row.id,
    enrollmentId: row.enrollment_id,
    userId: row.user_id,
    courseId: row.course_id,
    certificateNumber: row.certificate_number,
    issuedAt: row.issued_at,
    courseTitle: row.course_title || null,
    type: 'course',
  };
}

function serializeFormationCertificate(row) {
  return {
    id: row.id,
    enrollmentId: null,
    userId: row.user_id,
    courseId: row.formation_id,
    formationId: row.formation_id,
    certificateNumber: row.certificate_number,
    issuedAt: row.issued_at,
    courseTitle: row.formation_title || null,
    type: 'formation',
  };
}

// GET /api/certificates/my
router.get('/my', authenticateToken, async (req, res) => {
  try {
    const rows = await all(
      `SELECT c.*, co.title AS course_title FROM certificates c
       JOIN courses co ON co.id = c.course_id
       WHERE c.user_id = ? ORDER BY c.issued_at DESC`, [req.user.id]
    );

    let formationRows = [];
    try {
      formationRows = await all(
        `SELECT fc.*, f.title AS formation_title
         FROM formation_certificates fc
         JOIN paid_formations f ON f.id = fc.formation_id
         WHERE fc.user_id = ? ORDER BY fc.issued_at DESC`, [req.user.id]
      );
    } catch (_) {
      // table may not exist on old DB
    }

    const merged = [
      ...rows.map(serializeCertificate),
      ...formationRows.map(serializeFormationCertificate),
    ].sort((a, b) => new Date(b.issuedAt || 0) - new Date(a.issuedAt || 0));

    res.json(merged);
  } catch (error) {
    console.error('Get certificates error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/certificates/:id/pdf — téléchargement du certificat en PDF
router.get('/:id/pdf', authenticateToken, async (req, res) => {
  try {
    const certificate = await queries.getCertificateById(req.params.id);
    if (certificate) {
      if (certificate.user_id !== req.user.id && !req.user.isAdmin) {
        return res.status(403).json({ error: 'Access denied' });
      }

      const [user, course] = await Promise.all([
        queries.getUserById(certificate.user_id),
        queries.getCourseById(certificate.course_id),
      ]);
      if (!user || !course) return res.status(404).json({ error: 'Certificate data not found' });
      const publisher = course.created_by ? await queries.getUserById(course.created_by) : null;

      const issuedAt = new Date(certificate.issued_at).toLocaleDateString('fr-FR', {
        day: 'numeric', month: 'long', year: 'numeric',
      });

      const pdf = await generateCertificatePdf({
        userName: user.name,
        courseTitle: course.title,
        certificateNumber: certificate.certificate_number,
        issuedAt,
        publisherName: publisher?.name || (publisher?.is_admin ? 'Administrateur' : ''),
        publisherRole: publisher?.is_admin ? 'Administrateur' : 'Formateur',
      });

      res.setHeader('Content-Type', 'application/pdf');
      res.setHeader('Content-Disposition', `attachment; filename="certificat-${certificate.certificate_number}.pdf"`);
      res.setHeader('Content-Length', pdf.length);
      return res.send(pdf);
    }

    // Compat: certificat de formation premium (ancienne app / id formation_certificates)
    const formationCert = await get(
      'SELECT * FROM formation_certificates WHERE id = ? OR (user_id = ? AND formation_id = ?)',
      [req.params.id, req.user.id, req.params.id]
    );
    if (!formationCert) return res.status(404).json({ error: 'Certificate not found' });
    if (formationCert.user_id !== req.user.id && !req.user.isAdmin) {
      return res.status(403).json({ error: 'Access denied' });
    }
    const [user, formation] = await Promise.all([
      queries.getUserById(formationCert.user_id),
      queries.getPaidFormationById(formationCert.formation_id),
    ]);
    if (!user || !formation) return res.status(404).json({ error: 'Certificate data not found' });
    const publisher = formation.created_by ? await queries.getUserById(formation.created_by) : null;
    const issuedAt = new Date(formationCert.issued_at).toLocaleDateString('fr-FR', {
      day: 'numeric', month: 'long', year: 'numeric',
    });
    const signerName = (formation.certificate_signer_name && String(formation.certificate_signer_name).trim())
      || publisher?.name
      || (publisher?.is_admin ? 'Administrateur' : '')
      || 'Administrateur';
    const pdf = await generateCertificatePdf({
      userName: user.name,
      courseTitle: formation.title,
      certificateNumber: formationCert.certificate_number,
      issuedAt,
      publisherName: signerName,
      publisherRole: publisher?.is_admin ? 'Administrateur' : 'Formateur',
    });
    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="certificat-${formationCert.certificate_number}.pdf"`);
    res.setHeader('Content-Length', pdf.length);
    return res.send(pdf);
  } catch (error) {
    console.error('Generate certificate PDF error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
