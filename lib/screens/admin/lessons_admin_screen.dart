import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../models/course.dart';
import '../../services/api_service.dart';

/// Gestion des leçons et quiz par l'administrateur pour une formation.
class LessonsAdminScreen extends StatefulWidget {
  final Course course;

  const LessonsAdminScreen({super.key, required this.course});

  @override
  State<LessonsAdminScreen> createState() => _LessonsAdminScreenState();
}

class _LessonsAdminScreenState extends State<LessonsAdminScreen> {
  CourseDetail? _detail;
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
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _deleteLesson(Lesson lesson) async {
    try {
      await ApiService().deleteLesson(lesson.id);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur lors de la suppression'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _deleteQuiz(Quiz quiz) async {
    try {
      await ApiService().deleteQuiz(quiz.id);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur lors de la suppression'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _addLesson() async {
    final result = await showDialog<dynamic>(
      context: context,
      builder: (context) => AddLessonDialog(courseId: widget.course.id),
    );
    if (result == true) {
      await _load();
    }
  }

  Future<void> _addQuiz(Lesson lesson) async {
    final result = await showDialog<dynamic>(
      context: context,
      builder: (context) => AddQuizDialog(lesson: lesson),
    );
    if (result == true) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.course.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addLesson,
        label: const Text('Leçon'),
        icon: const Icon(Icons.add),
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_detail == null) {
      return Center(child: Text('Erreur de chargement'));
    }
    final lessons = _detail!.lessons;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: lessons.length,
      itemBuilder: (context, index) {
        final lesson = lessons[index];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primaryLight.withAlpha(51),
              child: Text('${lesson.orderIndex + 1}'),
            ),
            title: Text(lesson.title, style: AppTextStyles.bodyBold),
            subtitle: Text(
              lesson.quizzes.isNotEmpty
                  ? '${lesson.quizzes.length} quiz'
                  : 'Leçon sans quiz',
              style: AppTextStyles.caption,
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: AppColors.error),
              onPressed: () => _deleteLesson(lesson),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lesson.content, style: AppTextStyles.body),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Quiz de la leçon', style: AppTextStyles.bodyBold),
                        TextButton.icon(
                          onPressed: () => _addQuiz(lesson),
                          icon: const Icon(Icons.add),
                          label: const Text('Ajouter un quiz'),
                        ),
                      ],
                    ),
                    for (final quiz in lesson.quizzes) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(quiz.question, style: AppTextStyles.bodyBold),
                              const SizedBox(height: 8),
                              ...quiz.options.map((o) => Text('- $o')),
                              const SizedBox(height: 8),
                              Text(
                                'Bonne réponse : ${quiz.options[quiz.correctIndex ?? 0]}',
                                style: AppTextStyles.caption
                                    .copyWith(color: AppColors.success),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: AppColors.error),
                        onPressed: () => _deleteQuiz(quiz),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AddLessonDialog extends StatefulWidget {
  final String courseId;

  const AddLessonDialog({super.key, required this.courseId});

  @override
  State<AddLessonDialog> createState() => _AddLessonDialogState();
}

class _AddLessonDialogState extends State<AddLessonDialog> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajouter une leçon'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Titre *'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _contentController,
              decoration: const InputDecoration(labelText: 'Contenu *'),
              maxLines: 4,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
        ElevatedButton(
          onPressed: () async {
            if (_titleController.text.trim().isEmpty) return;
            await ApiService().createLesson(
              courseId: widget.courseId,
              title: _titleController.text.trim(),
              content: _contentController.text.trim(),
            );
            if (mounted) Navigator.pop(context, true);
          },
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}

class AddQuizDialog extends StatefulWidget {
  final Lesson lesson;

  const AddQuizDialog({super.key, required this.lesson});

  @override
  State<AddQuizDialog> createState() => _AddQuizDialogState();
}

class _AddQuizDialogState extends State<AddQuizDialog> {
  final _questionController = TextEditingController();
  final _optionsController = TextEditingController();
  final _correctController = TextEditingController(text: '0');

  @override
  void dispose() {
    _questionController.dispose();
    _optionsController.dispose();
    _correctController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajouter un quiz'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _questionController,
              decoration: const InputDecoration(labelText: 'Question *'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _optionsController,
              decoration: const InputDecoration(
                labelText: 'Options (séparées par des virgules) *',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _correctController,
              decoration: const InputDecoration(
                labelText: 'Index de la bonne réponse (0 = première option)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
        ElevatedButton(
          onPressed: () async {
            final options = _optionsController.text
                .split(',')
                .map((o) => o.trim())
                .where((o) => o.isNotEmpty)
                .toList();
            final correctIndex = int.tryParse(_correctController.text);
            if (_questionController.text.trim().isEmpty || options.length < 2) {
              return;
            }
            await ApiService().createQuiz(
              lessonId: widget.lesson.id,
              question: _questionController.text.trim(),
              options: options,
              correctIndex: correctIndex ?? 0,
            );
            if (mounted) Navigator.pop(context, true);
          },
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}
