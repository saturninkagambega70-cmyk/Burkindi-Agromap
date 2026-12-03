const PDFDocument = require('pdfkit');

const PAGE_WIDTH = 842;  // A4 paysage
const PAGE_HEIGHT = 595;

/** Génère le certificat PDF et retourne un Buffer prêt à être téléchargé. */
function generateCertificatePdf({
  userName,
  courseTitle,
  certificateNumber,
  issuedAt,
  organization = 'BURKINDI AGRO MAP',
}) {
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({
      size: 'A4',
      layout: 'landscape',
      margin: 0,
      info: {
        Title: `Certificat de formation - ${courseTitle}`,
        Author: organization,
        Subject: 'Certificat de fin de formation',
      },
    });

    const chunks = [];
    doc.on('data', (chunk) => chunks.push(chunk));
    doc.on('end', () => resolve(Buffer.concat(chunks)));
    doc.on('error', reject);

    const green = '#2D5016';
    const medium = '#4A7C2C';
    const orange = '#E67E22';
    const gray = '#666666';

    // Fond crème
    doc.rect(0, 0, PAGE_WIDTH, PAGE_HEIGHT).fill('#FBF9F3');

    // Double cadre
    doc.lineWidth(3).rect(20, 20, PAGE_WIDTH - 40, PAGE_HEIGHT - 40).stroke(green);
    doc.lineWidth(1).rect(30, 30, PAGE_WIDTH - 60, PAGE_HEIGHT - 60).stroke(medium);

    // Bandeau supérieur
    doc.rect(30, 30, PAGE_WIDTH - 60, 86).fill(green);
    doc.fillColor('#FFFFFF').font('Helvetica-Bold').fontSize(25)
      .text(organization, 30, 52, { align: 'center', width: PAGE_WIDTH - 60 });
    doc.fillColor('#F5C896').font('Helvetica').fontSize(12)
      .text('CERTIFICAT DE FORMATION', 30, 86, { align: 'center', width: PAGE_WIDTH - 60 });

    // Corps du certificat
    doc.fillColor(gray).font('Helvetica').fontSize(14)
      .text('Certifie que', 60, 158, { align: 'center', width: PAGE_WIDTH - 120 });

    doc.fillColor(green).font('Helvetica-Bold').fontSize(32)
      .text(userName || '', 60, 190, { align: 'center', width: PAGE_WIDTH - 120 });

    doc.fillColor(gray).font('Helvetica').fontSize(14)
      .text('a suivi et validé avec succès la formation', 60, 242, { align: 'center', width: PAGE_WIDTH - 120 });

    doc.fillColor(medium).font('Helvetica-Bold').fontSize(24)
      .text(courseTitle || '', 70, 274, { align: 'center', width: PAGE_WIDTH - 140 });

    doc.fillColor(gray).font('Helvetica').fontSize(13)
      .text('ainsi que l’ensemble de ses leçons et quiz. Le présent certificat est délivré pour attester de son achèvement.',
        100, 322, { align: 'center', width: PAGE_WIDTH - 200 });

    // Ligne de séparation
    doc.moveTo(140, 388).lineTo(PAGE_WIDTH - 140, 388).lineWidth(1).stroke('#D8D8D8');

    // Date et numéro
    doc.fillColor(gray).font('Helvetica').fontSize(12)
      .text(`Délivré le ${issuedAt}`, 60, 410, { align: 'left', width: 330 });
    doc.fillColor(gray).font('Helvetica').fontSize(12)
      .text(`N° ${certificateNumber}`, PAGE_WIDTH - 390, 410, { align: 'right', width: 330 });

    // Signature
    doc.moveTo(PAGE_WIDTH / 2 - 110, 480).lineTo(PAGE_WIDTH / 2 + 110, 480)
      .lineWidth(1).stroke(orange);
    doc.fillColor(green).font('Helvetica-Bold').fontSize(12)
      .text('L’administrateur', PAGE_WIDTH / 2 - 140, 488, { align: 'center', width: 280 });
    doc.fillColor(gray).font('Helvetica').fontSize(9)
      .text('Burkindi Agro Map — Burkina Faso', PAGE_WIDTH / 2 - 140, 520, { align: 'center', width: 280 });

    doc.end();
  });
}

module.exports = { generateCertificatePdf };
