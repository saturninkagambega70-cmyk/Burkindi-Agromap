/// Modèle d'une Formation (cours) créée par l'administrateur.
class Course {
  final String id;
  final String title;
  final String description;
  final String? category;
  final String icon;
  final int lessonsCount;
  final int? enrollmentsCount;
  final String? createdAt;
  final String? updatedAt;

  const Course({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.lessonsCount,
    this.enrollmentsCount,
    this.createdAt,
    this.updatedAt,
  });

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? '',
      icon: map['icon'] as String? ?? '📚',
      lessonsCount: (map['lessonsCount'] as int?) ?? 0,
      enrollmentsCount: map['enrollmentsCount'] as int?,
      createdAt: map['createdAt'] as String?,
      updatedAt: map['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'icon': icon,
    };
  }
}

/// Une leçon d'une formation (le cours + quiz à la fin).
class Lesson {
  final String id;
  final String courseId;
  final String title;
  final String content;
  final int orderIndex;
  final bool completed;
  final List<Quiz> quizzes;

  const Lesson({
    required this.id,
    required this.courseId,
    required this.title,
    required this.content,
    required this.orderIndex,
    this.completed = false,
    this.quizzes = const [],
  });

  factory Lesson.fromMap(Map<String, dynamic> map) {
    final quizzesRaw = map['quizzes'];
    final quizzes = <Quiz>[];
    if (quizzesRaw is List) {
      for (final q in quizzesRaw) {
        quizzes.add(Quiz.fromMap(Map<String, dynamic>.from(q as Map)));
      }
    }
    return Lesson(
      id: map['id'] as String? ?? '',
      courseId: map['courseId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      orderIndex: (map['orderIndex'] as int?) ?? 0,
      completed: map['completed'] as bool? ?? false,
      quizzes: quizzes,
    );
  }
}

/// Détail d'une formation : cours + leçons (avec quiz) + inscription.
class CourseDetail {
  final Course course;
  final List<Lesson> lessons;
  final String? enrollmentId;

  const CourseDetail({
    required this.course,
    required this.lessons,
    required this.enrollmentId,
  });
}

/// Quiz de fin de leçon.
class Quiz {
  final String id;
  final String lessonId;
  final String question;
  final List<String> options;
  final int orderIndex;
  final int? correctIndex;

  const Quiz({
    required this.id,
    required this.lessonId,
    required this.question,
    required this.options,
    required this.orderIndex,
    this.correctIndex,
  });

  factory Quiz.fromMap(Map<String, dynamic> map) {
    final options = <String>[];
    final raw = map['options'];
    if (raw is List) {
      options.addAll(raw.map((e) => e.toString()));
    } else if (raw is String) {
      final parts = raw.split('|||');
      if (parts.isNotEmpty && parts[0].isNotEmpty) {
        options.addAll(parts);
      }
    }
    return Quiz(
      id: map['id'] as String? ?? '',
      lessonId: map['lessonId'] as String? ?? '',
      question: map['question'] as String? ?? '',
      options: options,
      orderIndex: (map['orderIndex'] as int?) ?? 0,
      correctIndex: (map['correctIndex'] as num?)?.toInt(),
    );
  }
}

/// Progression / inscription d'un utilisateur à une formation.
class Enrollment {
  final String id;
  final String userId;
  final String courseId;
  final String status;
  final String? enrolledAt;
  final String? completedAt;
  final String? courseTitle;
  final String? courseIcon;
  final String? courseCategory;
  final String? courseDescription;
  final int lessonsCount;
  final int completedLessons;
  final String? certificateId;

  const Enrollment({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.status,
    required this.enrolledAt,
    required this.completedAt,
    required this.courseTitle,
    required this.courseIcon,
    required this.courseCategory,
    required this.courseDescription,
    required this.lessonsCount,
    required this.completedLessons,
    required this.certificateId,
  });

  factory Enrollment.fromMap(Map<String, dynamic> map) {
    return Enrollment(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      courseId: map['courseId'] as String? ?? '',
      status: map['status'] as String? ?? 'enrolled',
      enrolledAt: map['enrolledAt'] as String?,
      completedAt: map['completedAt'] as String?,
      courseTitle: map['courseTitle'] as String? ?? map['course_title'] as String?,
      courseIcon: map['courseIcon'] as String? ?? map['course_icon'] as String?,
      courseCategory: map['courseCategory'] as String? ?? map['course_category'] as String?,
      courseDescription: map['courseDescription'] as String? ?? map['course_description'] as String?,
      lessonsCount: (map['lessonsCount'] as int?) ?? 0,
      completedLessons: (map['completedLessons'] as int?) ?? 0,
      certificateId: map['certificateId'] as String? ?? map['certificate_id'] as String?,
    );
  }
}

/// Résultat de la validation d'une leçon (quiz).
class CompleteLessonResult {
  final int score;
  final int total;
  final bool passed;
  final NextLesson? nextLesson;
  final bool courseCompleted;
  final String? certificateId;
  final String message;

  const CompleteLessonResult({
    required this.score,
    required this.total,
    required this.passed,
    required this.nextLesson,
    required this.courseCompleted,
    required this.certificateId,
    required this.message,
  });

  factory CompleteLessonResult.fromMap(Map<String, dynamic> map) {
    final nextMap = map['nextLesson'] as Map<String, dynamic>?;
    return CompleteLessonResult(
      score: (map['score'] as num?)?.toInt() ?? 0,
      total: (map['total'] as num?)?.toInt() ?? 0,
      passed: map['passed'] as bool? ?? false,
      nextLesson: nextMap != null
          ? NextLesson(
              id: nextMap['id'] as String? ?? '',
              title: nextMap['title'] as String? ?? '',
              orderIndex: (nextMap['orderIndex'] as num?)?.toInt() ?? 0,
            )
          : null,
      courseCompleted: map['courseCompleted'] as bool? ?? false,
      certificateId: map['certificateId'] as String?,
      message: map['message'] as String? ?? '',
    );
  }
}

class NextLesson {
  final String id;
  final String title;
  final int orderIndex;

  const NextLesson({
    required this.id,
    required this.title,
    required this.orderIndex,
  });
}

/// Certificat délivré à l'utilisateur après réussite de la formation.
class Certificate {
  final String id;
  final String enrollmentId;
  final String userId;
  final String courseId;
  final String certificateNumber;
  final String? issuedAt;
  final String? courseTitle;
  final String type; // 'course' or 'formation'
  final String? formationId;

  const Certificate({
    required this.id,
    required this.enrollmentId,
    required this.userId,
    required this.courseId,
    required this.certificateNumber,
    required this.issuedAt,
    required this.courseTitle,
    this.type = 'course',
    this.formationId,
  });

  bool get isFormation => type == 'formation';

  factory Certificate.fromMap(Map<String, dynamic> map) {
    return Certificate(
      id: map['id'] as String? ?? '',
      enrollmentId: map['enrollmentId'] as String? ?? map['enrollment_id'] as String? ?? '',
      userId: map['userId'] as String? ?? map['user_id'] as String? ?? '',
      courseId: map['courseId'] as String? ?? map['course_id'] as String? ?? '',
      certificateNumber: map['certificateNumber'] as String? ?? map['certificate_number'] as String? ?? '',
      issuedAt: map['issuedAt'] as String? ?? map['issued_at'] as String?,
      courseTitle: map['courseTitle'] as String? ?? map['course_title'] as String?,
      type: map['type'] as String? ?? 'course',
      formationId: map['formationId'] as String? ?? map['formation_id'] as String?,
    );
  }
}
