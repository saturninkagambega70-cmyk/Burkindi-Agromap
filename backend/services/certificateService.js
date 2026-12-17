const PDFDocument = require('pdfkit');
const fs = require('fs');
const path = require('path');

const PAGE_WIDTH = 842;  // A4 paysage
const PAGE_HEIGHT = 595;

function findLogo() {
  const candidates = [
    path.join(__dirname, '..', '..', 'assets', 'logo', 'logo_burkindi_agro_map.png'),
    path.join(__dirname, '..', '..', 'assets', 'logo', 'logo_burkindi_agro_map_light.png'),
    path.join(__dirname, '..', 'assets', 'logo', 'logo_burkindi_agro_map.png'),
    path.join(process.cwd(), 'assets', 'logo', 'logo_burkindi_agro_map.png'),
    path.join(process.cwd(), '..', 'assets', 'logo', 'logo_burkindi_agro_map.png'),
  ];
  for (const p of candidates) {
    if (fs.existsSync(p)) return p;
  }
  return null;
}

function drawDigitalSignature(doc, x, y, signerName) {
  // Signature manuscrite stylisée (personnalisée au nom du signataire)
  const name = (signerName || 'Administrateur').trim();
  doc.save();
  // trait de signature fluide
  doc.strokeColor('#1F4E79').lineWidth(1.4);
  doc.moveTo(x, y + 20)
    .bezierCurveTo(x + 12, y + 2, x + 30, y - 2, x + 48, y + 12)
    .bezierCurveTo(x + 66, y + 26, x + 82, y + 22, x + 100, y + 8)
    .bezierCurveTo(x + 120, y - 6, x + 145, y + 2, x + 170, y + 14)
    .stroke();
  // paraphe
  doc.strokeColor('#1F4E79').lineWidth(0.9);
  doc.moveTo(x + 120, y + 2).bezierCurveTo(x + 130, y + 18, x + 150, y + 24, x + 165, y + 18).stroke();
  // nom du signataire en style "signature"
  doc.fillColor('#1A3A5C').font('Times-BoldItalic').fontSize(20)
    .text(name, x, y + 2, { width: 180, align: 'center' });
  // soulignement
  doc.strokeColor('#E67E22').lineWidth(0.8);
  doc.moveTo(x + 5, y + 30).lineTo(x + 175, y + 30).stroke();
  doc.restore();
}

/** Génère le certificat PDF et retourne un Buffer prêt à être téléchargé. */
function generateCertificatePdf({
  userName,
  courseTitle,
  certificateNumber,
  issuedAt,
  organization = 'BURKINDI AGRO MAP',
  publisherName = '',
  publisherRole = 'Administrateur',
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

    // Logo
    const logoPath = findLogo();
    if (logoPath) {
      try {
        doc.image(logoPath, 48, 38, { fit: [70, 70] });
      } catch (_) {
        // ignore logo errors, certificate still generated
      }
    }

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

    // Signature numérique (visuelle, personnalisée)
    const sigX = PAGE_WIDTH / 2 - 90;
    const sigY = 440;
    const signerName = (publisherName && String(publisherName).trim()) || 'Burkindi Agro Map';
    const signerRole = (publisherRole && String(publisherRole).trim()) || 'Burkindi Agro Map';
    drawDigitalSignature(doc, sigX, sigY, signerName);

    doc.moveTo(PAGE_WIDTH / 2 - 120, 486).lineTo(PAGE_WIDTH / 2 + 120, 486)
      .lineWidth(1).stroke(orange);
    doc.fillColor(green).font('Helvetica-Bold').fontSize(12)
      .text(signerName, PAGE_WIDTH / 2 - 160, 492, { align: 'center', width: 320 });
    doc.fillColor(gray).font('Helvetica').fontSize(10)
      .text(signerRole, PAGE_WIDTH / 2 - 160, 508, { align: 'center', width: 320 });
    doc.fillColor('#1F4E79').font('Helvetica').fontSize(9)
      .text('Document signé et délivré par Burkindi Agro Map', PAGE_WIDTH / 2 - 160, 524, { align: 'center', width: 320 });
    // Référence de vérification (rend la copie/reproduction moins triviale)
    doc.fillColor('#999999').font('Helvetica').fontSize(7)
      .text(`Réf. vérification : ${certificateNumber || ''} · ${issuedAt || ''}`, 60, PAGE_HEIGHT - 52, { align: 'center', width: PAGE_WIDTH - 120 });

    // petit sceau/logo en bas à droite
    if (logoPath) {
      try {
        doc.opacity(0.12);
        doc.image(logoPath, PAGE_WIDTH - 170, PAGE_HEIGHT - 180, { fit: [120, 120] });
        doc.opacity(1);
      } catch (_) {}
    }

    doc.end();
  });
}

module.exports = { generateCertificatePdf };
