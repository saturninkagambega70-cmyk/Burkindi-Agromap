import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../models/course.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';

/// Quiz de fin de leçon : l'apprenant répond aux questions, puis passe à la leçon suivante.
class LessonQuizScreen extends StatefulWidget {
  final String enrollmentId;
  final Course course;
  final Lesson lesson;

  const LessonQuizScreen({
    super.key,
    required this.enrollmentId,
    required this.course,
    required this.lesson,
  });

  @override
  State<LessonQuizScreen> createState() => _LessonQuizScreenState();
}

class _LessonQuizScreenState extends State<LessonQuizScreen> {
  late List<Quiz> _quizzes;
  late List<int?> _answers;
  bool _submitting = false;
  bool _failed = false;
  int? _failedScore;
  int? _failedTotal;

  @override
  void initState() {
    super.initState();
    _quizzes = List<Quiz>.from(widget.lesson.quizzes)..sort(
          (a, b) => a.orderIndex.compareTo(b.orderIndex),
        );
    _answers = List<int?>.filled(_quizzes.length, null);
    _failed = false;
    _failedScore = null;
    _failedTotal = null;
  }

  void _selectAnswer(int quizIndex, int optionIndex) {
    setState(() => _answers[quizIndex] = optionIndex);
  }

  Future<void> _submit() async {
    for (final a in _answers) {
      if (a == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez répondre à toutes les questions'),
            backgroundColor: AppColors.warning,
          ),
        );
        return;
      }
    }

    setState(() => _submitting = true);
    try {
      final result = await ApiService().completeLesson(
        enrollmentId: widget.enrollmentId,
        lessonId: widget.lesson.id,
        answers: List<int>.from(_answers.map((a) => a ?? 0)),
      );
      if (!mounted) return;
      if (result.passed) {
        Navigator.pop(context, {
          'score': result.score,
          'total': result.total,
          'passed': true,
          'courseCompleted': result.courseCompleted,
          'certificateId': result.certificateId,
        });
      } else {
        setState(() {
          _submitting = false;
          _failed = true;
          _failedScore = result.score;
          _failedTotal = result.total;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de la validation du quiz'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _reset() {
    setState(() {
      _answers = List<int?>.filled(_quizzes.length, null);
      _failed = false;
      _failedScore = null;
      _failedTotal = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.lesson.title)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: CustomButton(
            text: _failed ? 'Réessayer le quiz' : 'Valider le quiz',
            onPressed: _failed ? _reset : _submit,
            isLoading: _submitting,
            isFullWidth: true,
          ),
        ),
      ),
      body: _failed
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.cancel, size: 64, color: AppColors.error),
                  const SizedBox(height: 16),
                  Text(
                    'Quiz non validé',
                    style: AppTextStyles.h3.copyWith(color: AppColors.error),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Vous avez obtenu $_failedScore sur $_failedTotal. '
                    'Essayez encore !',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < _quizzes.length; i++) ...[
                    Text(
                      'Question ${i + 1}',
                      style: AppTextStyles.h3,
                    ),
                    const SizedBox(height: 8),
                    Text(_quizzes[i].question, style: AppTextStyles.bodyBold),
                    const SizedBox(height: 12),
                    ..._quizzes[i].options.map((option) {
                      final index = _quizzes[i].options.indexOf(option);
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          title: Text(option),
                          leading: Radio<int>(
                            value: index,
                            groupValue: _answers[i],
                            onChanged: (value) => _selectAnswer(i, value!),
                          ),
                          onTap: () => _selectAnswer(i, index),
                        ),
                      );
                    }),
                    const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
    );
  }
}
