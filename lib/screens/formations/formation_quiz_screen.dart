import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../services/api_service.dart';

/// Côté utilisateur : quiz par leçon pour une formation premium, + certificat.
class FormationQuizScreen extends StatefulWidget {
  final String formationId;
  final String formationTitle;
  const FormationQuizScreen({super.key, required this.formationId, required this.formationTitle});

  @override
  State<FormationQuizScreen> createState() => _FormationQuizScreenState();
}

class _FormationQuizScreenState extends State<FormationQuizScreen> {
  bool _loading = true;
  List<dynamic> _chapters = [];
  Map<String, dynamic>? _certificate;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService().getFormationStructure(widget.formationId);
      if (!mounted) return;
      setState(() {
        _chapters = (data['chapters'] as List<dynamic>? ?? []);
        _certificate = data['certificate'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = e.toString(); });
    }
  }

  Future<void> _takeQuiz(Map<String, dynamic> lesson) async {
    final questions = (lesson['questions'] as List<dynamic>? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    if (questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aucune question pour cette leçon.')));
      return;
    }
    final answers = <String, int>{};
    final passed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _TakeQuizDialog(title: lesson['title']?.toString() ?? 'Quiz', questions: questions, onSubmit: (a) => answers.addAll(a)),
    );
    if (passed == null) return; // cancelled
    // submit
    try {
      final res = await ApiService().submitFormationLessonQuiz(widget.formationId, lesson['id'].toString(), answers);
      if (!mounted) return;
      final ok = res['passed'] == true;
      final allDone = res['courseCompleted'] == true;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ok ? '✅ Réussi' : '❌ Échoué'),
          content: Text('Score: ${res['score']}/${res['total']}\n\n${res['message'] ?? ''}'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
        ),
      );
      await _load();
      if (allDone && _certificate != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Certificat disponible !'), backgroundColor: AppColors.success));
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error));
    }
  }

  Future<void> _downloadCert() async {
    try {
      final bytes = await ApiService().downloadFormationCertificate(widget.formationId);
      if (kIsWeb) return;
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/certificat-formation-${widget.formationId}.pdf');
      await file.writeAsBytes(bytes, flush: true);
      await OpenFilex.open(file.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Quiz — ${widget.formationTitle}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.success.withAlpha(20), borderRadius: BorderRadius.circular(10)),
                      child: const Text('Validez chaque leçon (quiz ≥ 70%) pour obtenir votre certificat à la fin.'),
                    ),
                    const SizedBox(height: 12),
                    if (_certificate != null)
                      Card(
                        color: AppColors.success.withAlpha(20),
                        child: ListTile(
                          leading: const Icon(Icons.workspace_premium, color: AppColors.success),
                          title: const Text('Certificat obtenu !', style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('N° ${_certificate!['certificateNumber'] ?? ''}'),
                          trailing: ElevatedButton(onPressed: _downloadCert, child: const Text('Télécharger')),
                        ),
                      ),
                    const SizedBox(height: 8),
                    for (final ch in _chapters) _chapterCard(Map<String, dynamic>.from(ch as Map)),
                    if (_chapters.isEmpty)
                      const Padding(padding: EdgeInsets.all(24), child: Text('Aucun quiz disponible pour cette formation pour le moment.', textAlign: TextAlign.center)),
                  ],
                ),
    );
  }

  Widget _chapterCard(Map<String, dynamic> ch) {
    final lessons = (ch['lessons'] as List<dynamic>? ?? []);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ch['title']?.toString() ?? '', style: AppTextStyles.h3),
          const SizedBox(height: 8),
          for (final l in lessons) _lessonRow(Map<String, dynamic>.from(l as Map)),
          if (lessons.isEmpty) const Text('Aucune leçon dans ce chapitre.', style: TextStyle(color: AppColors.grayDark)),
        ]),
      ),
    );
  }

  Widget _lessonRow(Map<String, dynamic> lesson) {
    final completed = lesson['completed'] == true;
    final questions = (lesson['questions'] as List<dynamic>? ?? []);
    final progress = lesson['progress'] as Map<String, dynamic>?;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(completed ? Icons.check_circle : Icons.quiz_outlined, color: completed ? AppColors.success : AppColors.primaryDark),
      title: Text(lesson['title']?.toString() ?? ''),
      subtitle: Text(completed ? 'Validée (${progress?['score'] ?? 0}/${progress?['total'] ?? 0})' : '${questions.length} question(s)'),
      trailing: ElevatedButton(
        onPressed: () => _takeQuiz(lesson),
        child: Text(completed ? 'Refaire' : 'Quiz'),
      ),
    );
  }
}

class _TakeQuizDialog extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> questions;
  final void Function(Map<String, int> answers) onSubmit;
  const _TakeQuizDialog({required this.title, required this.questions, required this.onSubmit});
  @override
  State<_TakeQuizDialog> createState() => _TakeQuizDialogState();
}

class _TakeQuizDialogState extends State<_TakeQuizDialog> {
  final Map<String, int> _answers = {};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: widget.questions.length,
          itemBuilder: (context, i) {
            final q = widget.questions[i];
            final qid = q['id'].toString();
            final options = (q['options'] as List<dynamic>? ?? []).cast<String>();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Q${i + 1}. ${q['question']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                for (int j = 0; j < options.length; j++)
                  RadioListTile<int>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(options[j]),
                    value: j,
                    groupValue: _answers[qid],
                    onChanged: (v) => setState(() => _answers[qid] = v ?? 0),
                  ),
              ]),
            );
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, null), child: const Text('Annuler')),
        ElevatedButton(
          onPressed: () {
            if (_answers.length < widget.questions.length) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Répondez à toutes les questions.')));
              return;
            }
            widget.onSubmit(_answers);
            Navigator.pop(context, true);
          },
          child: const Text('Valider'),
        ),
      ],
    );
  }
}
