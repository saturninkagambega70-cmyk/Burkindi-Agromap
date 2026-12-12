const express = require('express');
const router = express.Router();
const { queries } = require('../database/db');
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
  };
}

// GET /api/certificates/my
router.get('/my', authenticateToken, async (req, res) => {
  try {
    const rows = await queries.all(
      `SELECT c.*, co.title AS course_title FROM certificates c
       JOIN courses co ON co.id = c.course_id
       WHERE c.user_id = ? ORDER BY c.issued_at DESC`, [req.user.id]
    );
    res.json(rows.map(serializeCertificate));
  } catch (error) {
    console.error('Get certificates error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/certificates/:id/pdf — téléchargement du certificat en PDF
router.get('/:id/pdf', authenticateToken, async (req, res) => {
  try {
    const certificate = await queries.getCertificateById(req.params.id);
    if (!certificate) return res.status(404).json({ error: 'Certificate not found' });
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
    res.send(pdf);
  } catch (error) {
    console.error('Generate certificate PDF error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
