const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const { run, get, all, queries } = require('../database/db');
const { authenticateToken, requireAdmin } = require('../middleware/auth');
const { generateCertificatePdf } = require('../services/certificateService');

function parseOptions(value) {
  if (!value) return [];
  try { const v = JSON.parse(value); return Array.isArray(v) ? v : []; } catch { return []; }
}

function certNumber() {
  const year = new Date().getFullYear();
  return `AGM-F-${year}-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
}

async function getFormation(formationId) {
  return get('SELECT * FROM paid_formations WHERE id = ?', [formationId]);
}

async function userHasAccess(userId, formation) {
  if (!formation) return false;
  // Admin has access; otherwise needs a completed purchase for this formation (pdf or video)
  const row = await get(
    `SELECT id FROM formation_purchases
     WHERE user_id = ? AND formation_id = ? AND status = 'completed' LIMIT 1`,
    [userId, formation.id]
  );
  return !!row;
}

async function buildFormationStructure(formationId, { includeAnswers = false, userId = null } = {}) {
  const chapters = await all(
    'SELECT * FROM formation_chapters WHERE formation_id = ? ORDER BY order_index ASC, created_at ASC',
    [formationId]
  );
  const lessons = await all(
    'SELECT * FROM formation_lessons WHERE formation_id = ? ORDER BY order_index ASC, created_at ASC',
    [formationId]
  );
  const questions = await all(
    'SELECT * FROM formation_lesson_questions WHERE formation_id = ? ORDER BY order_index ASC, created_at ASC',
    [formationId]
  );
  let progressByLesson = {};
  if (userId) {
    const progress = await all(
      'SELECT * FROM formation_lesson_progress WHERE user_id = ? AND formation_id = ?',
      [userId, formationId]
    );
    progress.forEach((p) => { progressByLesson[p.lesson_id] = p; });
  }

  const questionsByLesson = {};
  for (const q of questions) {
    if (!questionsByLesson[q.lesson_id]) questionsByLesson[q.lesson_id] = [];
    questionsByLesson[q.lesson_id].push({
      id: q.id,
      lessonId: q.lesson_id,
      question: q.question,
      options: parseOptions(q.options),
      orderIndex: q.order_index,
      explanation: q.explanation || null,
      ...(includeAnswers ? { correctIndex: q.correct_index } : {}),
    });
  }

  const lessonsByChapter = {};
  for (const l of lessons) {
    if (!lessonsByChapter[l.chapter_id]) lessonsByChapter[l.chapter_id] = [];
    const p = progressByLesson[l.id];
    lessonsByChapter[l.chapter_id].push({
      id: l.id,
      chapterId: l.chapter_id,
      formationId: l.formation_id,
      title: l.title,
      description: l.description || '',
      orderIndex: l.order_index,
      completed: !!(p && p.passed === 1),
      progress: p ? { score: p.score, total: p.total, passed: p.passed === 1, completedAt: p.completed_at } : null,
      questions: questionsByLesson[l.id] || [],
    });
  }

  return chapters.map((c) => ({
    id: c.id,
    formationId: c.formation_id,
    title: c.title,
    orderIndex: c.order_index,
    lessons: lessonsByChapter[c.id] || [],
  }));
}

// ---------- ADMIN: chapitres ----------
router.post('/:formationId/chapters', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const formation = await getFormation(req.params.formationId);
    if (!formation) return res.status(404).json({ error: 'Formation not found' });
    const { title, orderIndex } = req.body;
    if (!title || !String(title).trim()) return res.status(400).json({ error: 'Title is required' });
    const id = crypto.randomUUID();
    await run(
      'INSERT INTO formation_chapters (id, formation_id, title, order_index) VALUES (?, ?, ?, ?)',
      [id, formation.id, String(title).trim(), Number(orderIndex) || 0]
    );
    res.status(201).json(await get('SELECT * FROM formation_chapters WHERE id = ?', [id]));
  } catch (e) {
    console.error('Create chapter error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.put('/:formationId/chapters/:chapterId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const { title, orderIndex } = req.body;
    await run(
      'UPDATE formation_chapters SET title = COALESCE(?, title), order_index = COALESCE(?, order_index) WHERE id = ? AND formation_id = ?',
      [title ? String(title).trim() : null, orderIndex == null ? null : Number(orderIndex), req.params.chapterId, req.params.formationId]
    );
    const row = await get('SELECT * FROM formation_chapters WHERE id = ?', [req.params.chapterId]);
    if (!row) return res.status(404).json({ error: 'Chapter not found' });
    res.json(row);
  } catch (e) {
    console.error('Update chapter error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.delete('/:formationId/chapters/:chapterId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    await run('DELETE FROM formation_chapters WHERE id = ? AND formation_id = ?', [req.params.chapterId, req.params.formationId]);
    res.json({ success: true });
  } catch (e) {
    console.error('Delete chapter error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ---------- ADMIN: leçons ----------
router.post('/:formationId/chapters/:chapterId/lessons', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const chapter = await get('SELECT * FROM formation_chapters WHERE id = ? AND formation_id = ?', [req.params.chapterId, req.params.formationId]);
    if (!chapter) return res.status(404).json({ error: 'Chapter not found' });
    const { title, description, orderIndex } = req.body;
    if (!title || !String(title).trim()) return res.status(400).json({ error: 'Title is required' });
    const id = crypto.randomUUID();
    await run(
      'INSERT INTO formation_lessons (id, chapter_id, formation_id, title, description, order_index) VALUES (?, ?, ?, ?, ?, ?)',
      [id, chapter.id, req.params.formationId, String(title).trim(), description || null, Number(orderIndex) || 0]
    );
    res.status(201).json(await get('SELECT * FROM formation_lessons WHERE id = ?', [id]));
  } catch (e) {
    console.error('Create formation lesson error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.put('/:formationId/lessons/:lessonId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const { title, description, orderIndex } = req.body;
    await run(
      `UPDATE formation_lessons SET
         title = COALESCE(?, title),
         description = COALESCE(?, description),
         order_index = COALESCE(?, order_index)
       WHERE id = ? AND formation_id = ?`,
      [title ? String(title).trim() : null, description ?? null, orderIndex == null ? null : Number(orderIndex), req.params.lessonId, req.params.formationId]
    );
    const row = await get('SELECT * FROM formation_lessons WHERE id = ?', [req.params.lessonId]);
    if (!row) return res.status(404).json({ error: 'Lesson not found' });
    res.json(row);
  } catch (e) {
    console.error('Update formation lesson error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.delete('/:formationId/lessons/:lessonId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    await run('DELETE FROM formation_lessons WHERE id = ? AND formation_id = ?', [req.params.lessonId, req.params.formationId]);
    res.json({ success: true });
  } catch (e) {
    console.error('Delete formation lesson error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ---------- ADMIN: questions ----------
router.post('/:formationId/lessons/:lessonId/questions', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const lesson = await get('SELECT * FROM formation_lessons WHERE id = ? AND formation_id = ?', [req.params.lessonId, req.params.formationId]);
    if (!lesson) return res.status(404).json({ error: 'Lesson not found' });
    const { question, options, correctIndex, explanation, orderIndex } = req.body;
    if (!question || !String(question).trim()) return res.status(400).json({ error: 'Question is required' });
    if (!Array.isArray(options) || options.length < 2) return res.status(400).json({ error: 'At least 2 options required' });
    if (correctIndex == null || correctIndex < 0 || correctIndex >= options.length) return res.status(400).json({ error: 'Invalid correctIndex' });
    const id = crypto.randomUUID();
    await run(
      `INSERT INTO formation_lesson_questions (id, lesson_id, formation_id, question, options, correct_index, explanation, order_index)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [id, lesson.id, req.params.formationId, String(question).trim(), JSON.stringify(options), Number(correctIndex), explanation || null, Number(orderIndex) || 0]
    );
    const row = await get('SELECT * FROM formation_lesson_questions WHERE id = ?', [id]);
    res.status(201).json({ ...row, options: parseOptions(row.options) });
  } catch (e) {
    console.error('Create formation question error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.put('/:formationId/questions/:questionId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await get('SELECT * FROM formation_lesson_questions WHERE id = ? AND formation_id = ?', [req.params.questionId, req.params.formationId]);
    if (!existing) return res.status(404).json({ error: 'Question not found' });
    const { question, options, correctIndex, explanation, orderIndex } = req.body;
    const nextOptions = Array.isArray(options) ? options : parseOptions(existing.options);
    const nextCorrect = correctIndex == null ? existing.correct_index : Number(correctIndex);
    if (nextCorrect < 0 || nextCorrect >= nextOptions.length) return res.status(400).json({ error: 'Invalid correctIndex' });
    await run(
      `UPDATE formation_lesson_questions
       SET question = COALESCE(?, question), options = ?, correct_index = ?, explanation = COALESCE(?, explanation), order_index = COALESCE(?, order_index)
       WHERE id = ?`,
      [question ? String(question).trim() : null, JSON.stringify(nextOptions), nextCorrect, explanation ?? existing.explanation, orderIndex == null ? null : Number(orderIndex), req.params.questionId]
    );
    const row = await get('SELECT * FROM formation_lesson_questions WHERE id = ?', [req.params.questionId]);
    res.json({ ...row, options: parseOptions(row.options) });
  } catch (e) {
    console.error('Update formation question error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.delete('/:formationId/questions/:questionId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    await run('DELETE FROM formation_lesson_questions WHERE id = ? AND formation_id = ?', [req.params.questionId, req.params.formationId]);
    res.json({ success: true });
  } catch (e) {
    console.error('Delete formation question error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ---------- LECTURE structure (admin voit réponses, user non) ----------
router.get('/:formationId/structure', authenticateToken, async (req, res) => {
  try {
    const formation = await getFormation(req.params.formationId);
    if (!formation) return res.status(404).json({ error: 'Formation not found' });
    const isAdmin = !!req.user.isAdmin;
    if (!isAdmin) {
      const hasAccess = await userHasAccess(req.user.id, formation);
      if (!hasAccess) return res.status(403).json({ error: 'Payment required' });
    }
    const chapters = await buildFormationStructure(formation.id, { includeAnswers: isAdmin, userId: req.user.id });
    const cert = await get('SELECT * FROM formation_certificates WHERE user_id = ? AND formation_id = ?', [req.user.id, formation.id]);
    res.json({
      chapters,
      certificate: cert ? { id: cert.id, certificateNumber: cert.certificate_number, issuedAt: cert.issued_at } : null,
    });
  } catch (e) {
    console.error('Get formation structure error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ---------- SOUMISSION quiz d'une leçon (user) ----------
router.post('/:formationId/lessons/:lessonId/submit', authenticateToken, async (req, res) => {
  try {
    const formation = await getFormation(req.params.formationId);
    if (!formation) return res.status(404).json({ error: 'Formation not found' });
    const hasAccess = await userHasAccess(req.user.id, formation);
    if (!hasAccess && !req.user.isAdmin) return res.status(403).json({ error: 'Payment required' });

    const lesson = await get('SELECT * FROM formation_lessons WHERE id = ? AND formation_id = ?', [req.params.lessonId, req.params.formationId]);
    if (!lesson) return res.status(404).json({ error: 'Lesson not found' });

    const questions = await all(
      'SELECT * FROM formation_lesson_questions WHERE lesson_id = ? ORDER BY order_index ASC, created_at ASC',
      [lesson.id]
    );
    const answers = req.body.answers; // {questionId: index} ou [index,...]
    let score = 0;
    const corrections = [];
    questions.forEach((q, i) => {
      let given = null;
      if (Array.isArray(answers)) given = answers[i];
      else if (answers && typeof answers === 'object') given = answers[q.id];
      const ok = Number(given) === q.correct_index;
      if (ok) score += 1;
      corrections.push({
        questionId: q.id,
        correctIndex: q.correct_index,
        given: given == null ? null : Number(given),
        passed: ok,
        explanation: q.explanation || null,
      });
    });
    const total = questions.length;
    // Règle: minimum 3 questions par leçon, et 70% de bonnes réponses.
    const hasMinQuestions = total >= 3;
    const ratio = total > 0 ? score / total : 0;
    const passed = hasMinQuestions && ratio >= 0.7;
    let message = passed
      ? 'Leçon validée.'
      : (!hasMinQuestions
          ? `Cette leçon doit contenir au moins 3 questions (actuellement ${total}). Ajoutez des questions côté admin.`
          : `Score insuffisant (${Math.round(ratio * 100)}%). Il faut au moins 70%.`);

    await run(
      `INSERT INTO formation_lesson_progress (id, user_id, formation_id, lesson_id, score, total, passed)
       VALUES (?, ?, ?, ?, ?, ?, ?)
       ON CONFLICT(user_id, lesson_id) DO UPDATE SET
         score = excluded.score, total = excluded.total, passed = excluded.passed, completed_at = CURRENT_TIMESTAMP`,
      [crypto.randomUUID(), req.user.id, formation.id, lesson.id, score, total, passed ? 1 : 0]
    );

    // Vérifier si toutes les leçons avec questions sont validées => certificat
    const allLessons = await all('SELECT id FROM formation_lessons WHERE formation_id = ?', [formation.id]);
    const passedRows = await all(
      'SELECT lesson_id FROM formation_lesson_progress WHERE user_id = ? AND formation_id = ? AND passed = 1',
      [req.user.id, formation.id]
    );
    const passedSet = new Set(passedRows.map((r) => r.lesson_id));
    // leçons qui ont des questions
    const lessonsWithQuestions = await all(
      'SELECT DISTINCT lesson_id FROM formation_lesson_questions WHERE formation_id = ?',
      [formation.id]
    );
    const requiredIds = lessonsWithQuestions.length > 0 ? lessonsWithQuestions.map(r => r.lesson_id) : allLessons.map(l => l.id);
    const allPassed = requiredIds.length > 0 && requiredIds.every((id) => passedSet.has(id));

    let certificate = await get('SELECT * FROM formation_certificates WHERE user_id = ? AND formation_id = ?', [req.user.id, formation.id]);
    if (allPassed && !certificate) {
      const id = crypto.randomUUID();
      await run(
        'INSERT OR IGNORE INTO formation_certificates (id, user_id, formation_id, certificate_number) VALUES (?, ?, ?, ?)',
        [id, req.user.id, formation.id, certNumber()]
      );
      certificate = await get('SELECT * FROM formation_certificates WHERE user_id = ? AND formation_id = ?', [req.user.id, formation.id]);
    }

    res.json({
      score,
      total,
      passed,
      threshold: 0.7,
      corrections,
      courseCompleted: allPassed,
      certificate: certificate ? { id: certificate.id, certificateNumber: certificate.certificate_number, issuedAt: certificate.issued_at } : null,
      message: !hasMinQuestions
        ? 'Cette leçon doit contenir au moins 3 questions (contactez l\'admin).'
        : (passed ? (allPassed ? 'Félicitations ! Formation validée, certificat disponible.' : 'Leçon validée !') : 'Score insuffisant (70% requis). Réessayez.'),
    });
  } catch (e) {
    console.error('Submit formation quiz error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ---------- Certificat PDF pour formation premium ----------
router.get('/:formationId/certificate/pdf', authenticateToken, async (req, res) => {
  try {
    const formation = await getFormation(req.params.formationId);
    if (!formation) return res.status(404).json({ error: 'Formation not found' });
    const cert = await get('SELECT * FROM formation_certificates WHERE user_id = ? AND formation_id = ?', [req.user.id, formation.id]);
    if (!cert && !req.user.isAdmin) return res.status(404).json({ error: 'Certificate not found' });
    const user = await queries.getUserById(req.user.id);
    const publisher = formation.created_by ? await queries.getUserById(formation.created_by) : null;
    const issuedAt = new Date((cert && cert.issued_at) || Date.now()).toLocaleDateString('fr-FR', { day: 'numeric', month: 'long', year: 'numeric' });
    const signerName = (formation.certificate_signer_name && String(formation.certificate_signer_name).trim())
      || publisher?.name
      || (publisher?.is_admin ? 'Administrateur' : '')
      || 'Administrateur';
    const pdf = await generateCertificatePdf({
      userName: user?.name || 'Apprenant',
      courseTitle: formation.title,
      certificateNumber: (cert && cert.certificate_number) || 'PREVIEW',
      issuedAt,
      publisherName: signerName,
      publisherRole: publisher?.is_admin ? 'Administrateur' : 'Formateur',
    });
    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="certificat-formation-${formation.id}.pdf"`);
    res.send(pdf);
  } catch (e) {
    console.error('Formation certificate pdf error:', e);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
