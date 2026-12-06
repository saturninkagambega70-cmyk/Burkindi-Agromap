import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../models/course.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';
import '../../l10n/app_localizations.dart';
import 'lesson_quiz_screen.dart';
import 'certificate_screen.dart';
import 'certificates_screen.dart';

/// Détail d'une formation : informations, leçons avec quiz, inscription et certificat.
class CourseDetailScreen extends StatefulWidget {
  final Course course;

  const CourseDetailScreen({super.key, required this.course});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  CourseDetail? _detail;
  Enrollment? _enrollment;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final detail = await ApiService().getCourseDetail(widget.course.id);
      final enrollments = await ApiService().getMyEnrollments();
      Enrollment? enrollment;
      for (final e in enrollments) {
        if (e.courseId == widget.course.id) {
          enrollment = e;
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _enrollment = enrollment;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _detail = null);
      setState(() => _loading = false);
    }
  }

  Future<void> _enroll() async {
    try {
      await ApiService().enrollCourse(widget.course.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inscription confirmée !'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de l\'inscription'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _startLesson(Lesson lesson) async {
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute<dynamic>(
        builder: (context) => LessonQuizScreen(
          enrollmentId: _enrollment?.id ?? _detail?.enrollmentId ?? '',
          course: widget.course,
          lesson: lesson,
        ),
      ),
    );
    if (!mounted) return;
    if (result is Map && result['courseCompleted'] == true) {
      final certificateId = result['certificateId'] as String?;
      if (certificateId != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute<dynamic>(
            builder: (context) => CertificateScreen(
              certificateId: certificateId,
              courseTitle: widget.course.title,
              userName: _enrollment?.courseTitle ?? '',
            ),
          ),
        );
        return;
      }
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(widget.course.title)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _enrollment == null
              ? CustomButton(
                  text: l10n.courseEnrollFree,
                  onPressed: _enroll,
                  isFullWidth: true,
                )
              : CustomButton(
                  text: _enrollment!.status == 'completed'
                      ? l10n.certificateDownload
                      : (widget.course.lessonsCount > 1 ||
                              _enrollment!.lessonsCount > 1 ||
                              _enrollment!.completedLessons > 0)
                      ? l10n.courseContinue
                      : l10n.courseStart,
                  onPressed: () async {
                    if (_enrollment!.status == 'completed') {
                      final certId = _enrollment!.certificateId;
                      if (certId != null && certId.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute<dynamic>(
                            builder: (context) => CertificateScreen(
                              certificateId: certId,
                              courseTitle: widget.course.title,
                              userName: '',
                            ),
                          ),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute<dynamic>(
                            builder: (context) => const CertificatesScreen(),
                          ),
                        );
                      }
                      return;
                    }
                    if (_detail == null) return;
                    final next = _detail!.lessons.firstWhere(
                      (l) => !l.completed,
                      orElse: () => _detail!.lessons.first,
                    );
                    await _startLesson(next);
                  },
                  isFullWidth: true,
                ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_detail == null
              ? Center(
                  child: Text('Erreur de chargement'),
                )
              : _buildContent(context, l10n)),
    );
  }

  Widget _buildContent(BuildContext context, AppLocalizations l10n) {
    final course = _detail!.course;
    final lessons = _detail!.lessons;
    final isEnrolled = _enrollment != null;
    final hasLessons = lessons.isNotEmpty;

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withAlpha(51),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(course.icon, style: const TextStyle(fontSize: 36)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(course.title, style: AppTextStyles.h3),
                      if ((course.category ?? '').isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          course.category!,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primaryMedium,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        '${course.lessonsCount} leçon${course.lessonsCount > 1 ? 's' : ''}',
                        style: AppTextStyles.small,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(course.description, style: AppTextStyles.body),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.success.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.success.withAlpha(60)),
            ),
            child: Row(
              children: const [
                Icon(Icons.workspace_premium, color: AppColors.success),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Un certificat est délivré à la fin de la formation (leçons + quiz validés).',
                    style: TextStyle(color: AppColors.primaryDark),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_enrollment != null) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Progression', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
                    Text(
                      '${_enrollment!.completedLessons}/${_enrollment!.lessonsCount} leçons',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _enrollment!.lessonsCount == 0
                        ? 0
                        : _enrollment!.completedLessons / _enrollment!.lessonsCount,
                    minHeight: 8,
                    backgroundColor: AppColors.grayLight,
                    color: _enrollment!.status == 'completed'
                        ? AppColors.success
                        : AppColors.primaryMedium,
                  ),
                ),
                if (_enrollment!.status == 'completed')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: const [
                        Icon(Icons.verified, color: AppColors.success, size: 18),
                        SizedBox(width: 6),
                        Expanded(child: Text('Formation terminée — certificat disponible.', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Text(l10n.programsAvailable, style: AppTextStyles.h3),
        const SizedBox(height: 8),
        if (!hasLessons)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Cette formation n\'a pas encore de leçons.'),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 20),
            itemCount: lessons.length,
            itemBuilder: (context, index) {
              final lesson = lessons[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: lesson.completed
                        ? AppColors.success.withAlpha(51)
                        : AppColors.primaryLight.withAlpha(51),
                    child: Icon(
                      lesson.completed
                          ? Icons.check_circle
                          : Icons.play_circle,
                      color: lesson.completed
                          ? AppColors.success
                          : AppColors.primaryLight,
                    ),
                  ),
                  title: Text(
                    lesson.title,
                    style: AppTextStyles.bodyBold.copyWith(
                      color: lesson.completed
                          ? AppColors.grayMedium
                          : AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    lesson.quizzes.isNotEmpty
                        ? '${lesson.quizzes.length} quiz'
                        : 'Leçon sans quiz',
                    style: AppTextStyles.caption,
                  ),
                  trailing: lesson.completed
                      ? Icon(Icons.check, color: AppColors.success)
                      : Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.grayMedium),
                  onTap: () async {
                    if (!isEnrolled) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Inscrivez-vous d\'abord à cette formation'),
                          backgroundColor: AppColors.warning,
                        ),
                      );
                      return;
                    }
                    if (lesson.completed) return;
                    if (!mounted) return;
                    await _startLesson(lesson);
                  },
                ),
              );
            },
          ),
        const SizedBox(height: 100),
      ],
    );

    return content;
  }
}
