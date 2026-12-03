const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const { queries } = require('../database/db');
const { authenticateToken, requireAdmin } = require('../middleware/auth');

function parseJson(value, fallback) {
  if (!value) return fallback;
  try { return JSON.parse(value); } catch { return fallback; }
}

function serializeCourse(row) {
  return {
    id: row.id,
    title: row.title,
    description: row.description,
    category: row.category,
    icon: row.icon || '📚',
    lessonsCount: row.lessons_count || 0,
    enrollmentsCount: row.enrollments_count ?? null,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function serializeLesson(row) {
  return {
    id: row.id,
    courseId: row.course_id,
    title: row.title,
    content: row.content,
    orderIndex: row.order_index,
    createdAt: row.created_at,
  };
}

function serializeQuiz(row, includeAnswer = false) {
  const quiz = {
    id: row.id,
    lessonId: row.lesson_id,
    question: row.question,
    options: parseJson(row.options, []),
    orderIndex: row.order_index,
  };
  if (includeAnswer) quiz.correctIndex = row.correct_index;
  return quiz;
}

// GET /api/courses — liste des formations disponibles (définies par l'admin)
router.get('/', async (req, res) => {
  try {
    const courses = await queries.getAllCourses();
    res.json(courses.map(serializeCourse));
  } catch (error) {
    console.error('Get courses error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /api/courses/:id — détails : leçons + quiz (réponses masquées pour les apprenants)
router.get('/:id', authenticateToken, async (req, res) => {
  try {
    const course = await queries.getCourseById(req.params.id);
    if (!course) return res.status(404).json({ error: 'Course not found' });

    const lessons = await queries.getLessonsByCourse(course.id);
    const isAdmin = !!req.user.isAdmin;
    const enrollment = await queries.getEnrollmentByUserAndCourse(req.user.id, course.id);
    let progress = [];
    if (enrollment) progress = await queries.getProgressByEnrollment(enrollment.id);
    const passedLessonIds = new Set(progress.filter((p) => p.passed === 1).map((p) => p.lesson_id));

    const payload = serializeCourse(course);
    payload.enrollmentId = enrollment ? enrollment.id : null;
    payload.lessons = await Promise.all(lessons.map(async (lesson) => {
      const quizzes = await queries.getQuizzesByLesson(lesson.id);
      return {
        ...serializeLesson(lesson),
        completed: passedLessonIds.has(lesson.id),
        quizzes: quizzes.map((q) => serializeQuiz(q, isAdmin)),
      };
    }));

    res.json(payload);
  } catch (error) {
    console.error('Get course detail error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/courses (admin)
router.post('/', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const { title, description, category, icon } = req.body;
    if (!title || !String(title).trim()) {
      return res.status(400).json({ error: 'Course title is required' });
    }
    const id = crypto.randomUUID();
    await queries.createCourse({
      id,
      title: String(title).trim(),
      description: description || null,
      category: category || null,
      icon: icon || '📚',
      created_by: req.user.id,
    });
    const created = await queries.getCourseById(id);
    res.status(201).json(serializeCourse(created));
  } catch (error) {
    console.error('Create course error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PUT /api/courses/:id (admin)
router.put('/:id', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getCourseById(req.params.id);
    if (!existing) return res.status(404).json({ error: 'Course not found' });

    const { title, description, category, icon } = req.body;
    if (!title || !String(title).trim()) {
      return res.status(400).json({ error: 'Course title is required' });
    }
    await queries.updateCourse({
      title: String(title).trim(),
      description: description || null,
      category: category || null,
      icon: icon || '📚',
    }, req.params.id);

    const updated = await queries.getCourseById(req.params.id);
    res.json(serializeCourse(updated));
  } catch (error) {
    console.error('Update course error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// DELETE /api/courses/:id (admin)
router.delete('/:id', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getCourseById(req.params.id);
    if (!existing) return res.status(404).json({ error: 'Course not found' });
    await queries.deleteCourse(req.params.id);
    res.json({ message: 'Course deleted' });
  } catch (error) {
    console.error('Delete course error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/courses/:id/lessons (admin)
router.post('/:id/lessons', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const course = await queries.getCourseById(req.params.id);
    if (!course) return res.status(404).json({ error: 'Course not found' });

    const { title, content, orderIndex } = req.body;
    if (!title || !String(title).trim()) {
      return res.status(400).json({ error: 'Lesson title is required' });
    }
    if (!content || !String(content).trim()) {
      return res.status(400).json({ error: 'Lesson content is required' });
    }

    const lessons = await queries.getLessonsByCourse(course.id);
    const order = orderIndex != null ? Number(orderIndex) : lessons.length;
    const id = crypto.randomUUID();
    await queries.createLesson({
      id,
      course_id: course.id,
      title: String(title).trim(),
      content: String(content),
      order_index: Number.isFinite(order) ? order : lessons.length,
    });
    const created = await queries.getLessonById(id);
    res.status(201).json(serializeLesson(created));
  } catch (error) {
    console.error('Create lesson error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PUT /api/courses/lessons/:lessonId (admin)
router.put('/lessons/:lessonId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getLessonById(req.params.lessonId);
    if (!existing) return res.status(404).json({ error: 'Lesson not found' });

    const { title, content, orderIndex } = req.body;
    await queries.updateLesson({
      title: title != null && String(title).trim() ? String(title).trim() : existing.title,
      content: content != null && String(content).trim() ? String(content) : existing.content,
      order_index: orderIndex != null ? Number(orderIndex) : existing.order_index,
    }, req.params.lessonId);

    const updated = await queries.getLessonById(req.params.lessonId);
    res.json(serializeLesson(updated));
  } catch (error) {
    console.error('Update lesson error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// DELETE /api/courses/lessons/:lessonId (admin)
router.delete('/lessons/:lessonId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getLessonById(req.params.lessonId);
    if (!existing) return res.status(404).json({ error: 'Lesson not found' });
    await queries.deleteLesson(req.params.lessonId);
    res.json({ message: 'Lesson deleted' });
  } catch (error) {
    console.error('Delete lesson error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /api/courses/lessons/:lessonId/quizzes (admin)
router.post('/lessons/:lessonId/quizzes', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const lesson = await queries.getLessonById(req.params.lessonId);
    if (!lesson) return res.status(404).json({ error: 'Lesson not found' });

    const { question, options, correctIndex, orderIndex } = req.body;
    if (!question || !String(question).trim()) {
      return res.status(400).json({ error: 'Quiz question is required' });
    }
    if (!Array.isArray(options) || options.length < 2) {
      return res.status(400).json({ error: 'At least two options are required' });
    }
    const correct = Number(correctIndex);
    if (!Number.isInteger(correct) || correct < 0 || correct >= options.length) {
      return res.status(400).json({ error: 'Invalid correct option index' });
    }

    const quizzes = await queries.getQuizzesByLesson(lesson.id);
    const order = orderIndex != null ? Number(orderIndex) : quizzes.length;
    const id = crypto.randomUUID();
    await queries.createQuiz({
      id,
      lesson_id: lesson.id,
      question: String(question).trim(),
      options: JSON.stringify(options.map((o) => String(o))),
      correct_index: correct,
      order_index: Number.isFinite(order) ? order : quizzes.length,
    });

    const created = await queries.getQuizById(id);
    res.status(201).json(serializeQuiz(created, true));
  } catch (error) {
    console.error('Create quiz error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PUT /api/courses/quizzes/:quizId (admin)
router.put('/quizzes/:quizId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getQuizById(req.params.quizId);
    if (!existing) return res.status(404).json({ error: 'Quiz not found' });

    const options = req.body.options != null ? req.body.options : parseJson(existing.options, []);
    if (!Array.isArray(options) || options.length < 2) {
      return res.status(400).json({ error: 'At least two options are required' });
    }
    const correct = req.body.correctIndex != null ? Number(req.body.correctIndex) : existing.correct_index;
    if (!Number.isInteger(correct) || correct < 0 || correct >= options.length) {
      return res.status(400).json({ error: 'Invalid correct option index' });
    }

    await queries.updateQuiz({
      question: req.body.question != null && String(req.body.question).trim()
        ? String(req.body.question).trim() : existing.question,
      options: JSON.stringify(options.map((o) => String(o))),
      correct_index: correct,
      order_index: req.body.orderIndex != null ? Number(req.body.orderIndex) : existing.order_index,
    }, req.params.quizId);

    const updated = await queries.getQuizById(req.params.quizId);
    res.json(serializeQuiz(updated, true));
  } catch (error) {
    console.error('Update quiz error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// DELETE /api/courses/quizzes/:quizId (admin)
router.delete('/quizzes/:quizId', authenticateToken, requireAdmin, async (req, res) => {
  try {
    const existing = await queries.getQuizById(req.params.quizId);
    if (!existing) return res.status(404).json({ error: 'Quiz not found' });
    await queries.deleteQuiz(req.params.quizId);
    res.json({ message: 'Quiz deleted' });
  } catch (error) {
    console.error('Delete quiz error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
