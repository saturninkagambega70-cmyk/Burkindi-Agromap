const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const { queries } = require('../database/db');
const { authenticateToken } = require('../middleware/auth');
const { notifyUser } = require('../services/notificationService');

function parseJson(value, fallback) {
  if (!value) return fallback;
  try { return JSON.parse(value); } catch { return fallback; }
}

function canAccess(enrollment, user) {
  return enrollment.user_id === user.id || !!user.isAdmin;
}

function serializeEnrollment(row) {
  return {
    id: row.id,
    userId: row.user_id,
    courseId: row.course_id,
    status: row.status,
    enrolledAt: row.enrolled_at,
    completedAt: row.completed_at,
    courseTitle: row.course_title || null,
    courseIcon: row.course_icon || null,
    courseCategory: row.course_category || null,
    courseDescription: row.course_description || null,
    lessonsCount: row.lessons_count || 0,
    completedLessons: row.completed_lessons || 0,
    certificateId: row.certificate_id || null,
  };
}

function makeCertificateNumber() {
  const year = new Date().getFullYear();
  return `AGM-${year}-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
}

// POST /api/enrollments — l'utilisateur choisit la formation qu'il veut suivre
router.post('/', authenticateToken, async (req, res) => {
  try {
    const { courseId } = req.body;
    if (!courseId) return res.status(400).json({ error: 'Course ID is required' });

    const course = await queries.getCourseById(courseId);
    if (!course) return res.status(404).json({ error: 'Course not found' });

    const existing = await queries.getEnrollmentByUserAndCourse(req.user.id, courseId);
    if (existing) {
      return res.status(200).json({
        ...serializeEnrollment(existing),
        message: 'Already enrolled in this course',
      });
    }

    const id = crypto.randomUUID();
    await queries.createEnrollment({ id, user_id: req.user.id, course_id: courseId });

    await notifyUser(req.user.id, {
      title: 'Inscription confirmée',
      body: `Vous êtes inscrit à la formation « ${course.title} ». Bon apprentissage !`,
      type: 'formation',
      data: { courseId, enrollmentId: id },
    });

    const created = await queries.getEnrollmentById(id);
    res.status(201).json(serializeEnrollment(created));
  } catch (error) {
    console.error('Create enrollment error:', error);
    if (error && error.code === 'SQLITE_CONSTRAINT_UNIQUE') {
      return res.status(409).json({ error: 'Already enrolled in this course' });
    }
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/enrollments/my — mes formations + progression + certificat
router.get('/my', authenticateToken, async (req, res) => {
  try {
    const rows = await queries.getUserEnrollments(req.user.id);
    res.json(rows.map(serializeEnrollment));
  } catch (error) {
    console.error('Get enrollments error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/enrollments/:id
router.get('/:id', authenticateToken, async (req, res) => {
  try {
    const enrollment = await queries.getEnrollmentById(req.params.id);
    if (!enrollment) return res.status(404).json({ error: 'Enrollment not found' });
    if (!canAccess(enrollment, req.user)) {
      return res.status(403).json({ error: 'Access denied' });
    }

    const lessons = await queries.getLessonsByCourse(enrollment.course_id);
    const progress = await queries.getProgressByEnrollment(enrollment.id);
    const progressMap = {};
    progress.forEach((p) => { progressMap[p.lesson_id] = p; });

    const certificate = await queries.getCertificateByEnrollment(enrollment.id);

    const payload = serializeEnrollment(enrollment);
    payload.lessons = await Promise.all(lessons.map(async (lesson) => {
      const quizzes = await queries.getQuizzesByLesson(lesson.id);
      const p = progressMap[lesson.id];
      return {
        id: lesson.id,
        title: lesson.title,
        content: lesson.content,
        orderIndex: lesson.order_index,
        completed: !!(p && p.passed === 1),
        progress: p ? { score: p.score, total: p.total, passed: p.passed === 1, completedAt: p.completed_at } : null,
        quizzes: quizzes.map((q) => ({
          id: q.id,
          question: q.question,
          options: parseJson(q.options, []),
          orderIndex: q.order_index,
        })),
      };
    }));
    payload.certificate = certificate ? {
      id: certificate.id,
      certificateNumber: certificate.certificate_number,
      issuedAt: certificate.issued_at,
    } : null;

    res.json(payload);
  } catch (error) {
    console.error('Get enrollment error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/enrollments/:id/lessons/:lessonId/complete — quiz de fin de leçon
router.post('/:id/lessons/:lessonId/complete', authenticateToken, async (req, res) => {
  try {
    const enrollment = await queries.getEnrollmentById(req.params.id);
    if (!enrollment) return res.status(404).json({ error: 'Enrollment not found' });
    if (!canAccess(enrollment, req.user)) {
      return res.status(403).json({ error: 'Access denied' });
    }

    const lesson = await queries.getLessonById(req.params.lessonId);
    if (!lesson || lesson.course_id !== enrollment.course_id) {
      return res.status(404).json({ error: 'Lesson not found in this course' });
    }

    const lessons = await queries.getLessonsByCourse(enrollment.course_id);
    const lessonIndex = lessons.findIndex((l) => l.id === lesson.id);
    const progress = await queries.getProgressByEnrollment(enrollment.id);
    const passedIds = new Set(progress.filter((p) => p.passed === 1).map((p) => p.lesson_id));

    // Les leçons doivent être terminées dans l'ordre
    for (let i = 0; i < lessonIndex; i += 1) {
      if (!passedIds.has(lessons[i].id)) {
        return res.status(400).json({
          error: 'Finish the previous lessons before this one',
          nextLessonId: lessons[i].id,
          nextLessonTitle: lessons[i].title,
        });
      }
    }

    const quizzes = await queries.getQuizzesByLesson(lesson.id);
    const answers = req.body.answers;
    let score = 0;

    if (quizzes.length > 0) {
      if (answers == null) {
        return res.status(400).json({ error: 'Quiz answers are required' });
      }
      quizzes.forEach((quiz, index) => {
        let given = null;
        if (Array.isArray(answers)) given = answers[index];
        else if (typeof answers === 'object') given = answers[quiz.id];
        if (Number(given) === quiz.correct_index) score += 1;
      });
    }

    const total = quizzes.length;
    const passed = total === 0 || score * 2 >= total; // au moins 50 % de bonnes réponses

    await queries.upsertLessonProgress({
      id: crypto.randomUUID(),
      enrollment_id: enrollment.id,
      lesson_id: lesson.id,
      score,
      total,
      passed: passed ? 1 : 0,
    });

    const nextLesson = lessons[lessonIndex + 1] || null;
    const updatedProgress = await queries.getProgressByEnrollment(enrollment.id);
    const finalPassedIds = new Set(updatedProgress.filter((p) => p.passed === 1).map((p) => p.lesson_id));
    const allLessonsPassed = lessons.length > 0 && lessons.every((l) => finalPassedIds.has(l.id));

    let certificateId = null;
    if (allLessonsPassed) {
      if (enrollment.status !== 'completed') {
        await queries.completeEnrollment(enrollment.id);
        certificateId = crypto.randomUUID();
        await queries.createCertificate({
          id: certificateId,
          enrollment_id: enrollment.id,
          user_id: enrollment.user_id,
          course_id: enrollment.course_id,
          certificate_number: makeCertificateNumber(),
        });
        await notifyUser(enrollment.user_id, {
          title: 'Formation terminée !',
          body: `Félicitations ! Votre certificat pour « ${enrollment.course_title} » est disponible au téléchargement.`,
          type: 'certificate',
          data: { enrollmentId: enrollment.id, certificateId, courseId: enrollment.course_id },
        });
      } else {
        const existingCertificate = await queries.getCertificateByEnrollment(enrollment.id);
        certificateId = existingCertificate ? existingCertificate.id : null;
      }
    }

    res.json({
      score,
      total,
      passed,
      nextLesson: nextLesson
        ? { id: nextLesson.id, title: nextLesson.title, orderIndex: nextLesson.order_index }
        : null,
      courseCompleted: allLessonsPassed,
      certificateId,
      message: passed
        ? (allLessonsPassed ? 'Formation terminée, certificat délivré !' : 'Leçon validée !')
        : 'Quiz non réussi, réessayez.',
    });
  } catch (error) {
    console.error('Complete lesson error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
