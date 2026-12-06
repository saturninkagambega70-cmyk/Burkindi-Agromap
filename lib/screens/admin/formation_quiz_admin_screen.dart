import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../services/api_service.dart';

/// Admin : gérer chapitres > leçons > questions (quiz) d'une formation premium.
class FormationQuizAdminScreen extends StatefulWidget {
  final String formationId;
  final String formationTitle;
  const FormationQuizAdminScreen({super.key, required this.formationId, required this.formationTitle});

  @override
  State<FormationQuizAdminScreen> createState() => _FormationQuizAdminScreenState();
}

class _FormationQuizAdminScreenState extends State<FormationQuizAdminScreen> {
  bool _loading = true;
  List<dynamic> _chapters = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService().getFormationStructure(widget.formationId);
      if (!mounted) return;
      setState(() {
        _chapters = (data['chapters'] as List<dynamic>? ?? []);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _snack('Erreur: $e', AppColors.error);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  Future<void> _addChapter() async {
    final title = await _prompt('Nouveau chapitre', 'Titre du chapitre');
    if (title == null || title.trim().isEmpty) return;
    await ApiService().createFormationChapter(widget.formationId, title: title.trim(), orderIndex: _chapters.length);
    _load();
  }

  Future<void> _addLesson(String chapterId, int count) async {
    final title = await _prompt('Nouvelle leçon', 'Titre de la leçon');
    if (title == null || title.trim().isEmpty) return;
    await ApiService().createFormationLesson(widget.formationId, chapterId, title: title.trim(), orderIndex: count);
    _load();
  }

  Future<void> _addQuestion(String lessonId, int count) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => const _QuestionDialog(),
    );
    if (result == null) return;
    await ApiService().createFormationQuestion(
      widget.formationId,
      lessonId,
      question: result['question'] as String,
      options: (result['options'] as List).cast<String>(),
      correctIndex: result['correctIndex'] as int,
      explanation: result['explanation'] as String?,
      orderIndex: count,
    );
    _load();
  }

  Future<String?> _prompt(String title, String hint) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctrl, decoration: InputDecoration(hintText: hint)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Ajouter')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Quiz — ${widget.formationTitle}'),
        actions: [IconButton(onPressed: _addChapter, icon: const Icon(Icons.create_new_folder_outlined), tooltip: 'Ajouter un chapitre')],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addChapter,
        icon: const Icon(Icons.add),
        label: const Text('Chapitre'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _chapters.isEmpty
              ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Aucun chapitre. Ajoutez un chapitre, puis des leçons, puis 3 questions par leçon.')))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _chapters.length,
                  itemBuilder: (context, i) {
                    final ch = Map<String, dynamic>.from(_chapters[i] as Map);
                    final lessons = (ch['lessons'] as List<dynamic>? ?? []);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            const Icon(Icons.folder, color: AppColors.primaryDark),
                            const SizedBox(width: 8),
                            Expanded(child: Text(ch['title']?.toString() ?? '', style: AppTextStyles.h3)),
                            IconButton(icon: const Icon(Icons.add_circle_outline), tooltip: 'Ajouter une leçon', onPressed: () => _addLesson(ch['id'].toString(), lessons.length)),
                            IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () async { await ApiService().deleteFormationChapter(widget.formationId, ch['id'].toString()); _load(); }),
                          ]),
                          for (final l in lessons) _lessonBlock(ch, Map<String, dynamic>.from(l as Map)),
                          if (lessons.isEmpty)
                            const Padding(padding: EdgeInsets.only(left: 8, top: 4), child: Text('Aucune leçon. Ajoutez une leçon.', style: TextStyle(color: AppColors.grayDark))),
                        ]),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _lessonBlock(Map<String, dynamic> ch, Map<String, dynamic> lesson) {
    final questions = (lesson['questions'] as List<dynamic>? ?? []);
    return Container(
      margin: const EdgeInsets.only(top: 8, left: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppColors.grayLightest, borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.menu_book, size: 18, color: AppColors.primaryMedium),
          const SizedBox(width: 8),
          Expanded(child: Text(lesson['title']?.toString() ?? '', style: AppTextStyles.bodyBold)),
          Text('${questions.length} Q', style: AppTextStyles.caption),
          IconButton(icon: const Icon(Icons.add, size: 20), tooltip: 'Ajouter une question', onPressed: () => _addQuestion(lesson['id'].toString(), questions.length)),
          IconButton(icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red), onPressed: () async { await ApiService().deleteFormationLesson(widget.formationId, lesson['id'].toString()); _load(); }),
        ]),
        for (final q in questions) _questionRow(Map<String, dynamic>.from(q as Map)),
        if (questions.isEmpty) const Padding(padding: EdgeInsets.only(left: 4), child: Text('Ajoutez 3 questions pour cette leçon.', style: TextStyle(fontSize: 12, color: AppColors.grayDark))),
      ]),
    );
  }

  Widget _questionRow(Map<String, dynamic> q) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('• ', style: TextStyle(color: AppColors.primaryDark)),
        Expanded(child: Text(q['question']?.toString() ?? '', style: const TextStyle(fontSize: 13))),
        IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          icon: const Icon(Icons.close, size: 16, color: Colors.red),
          onPressed: () async { await ApiService().deleteFormationQuestion(widget.formationId, q['id'].toString()); _load(); },
        ),
      ]),
    );
  }
}

class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog();
  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  final _q = TextEditingController();
  final _o1 = TextEditingController();
  final _o2 = TextEditingController();
  final _o3 = TextEditingController();
  final _o4 = TextEditingController();
  final _exp = TextEditingController();
  int _correct = 0;

  @override
  void dispose() { _q.dispose(); _o1.dispose(); _o2.dispose(); _o3.dispose(); _o4.dispose(); _exp.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final opts = [_o1, _o2, _o3, _o4];
    return AlertDialog(
      title: const Text('Nouvelle question (QCM)'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: _q, decoration: const InputDecoration(labelText: 'Question')),
          const SizedBox(height: 8),
          for (int i = 0; i < opts.length; i++)
            Row(children: [
              Radio<int>(value: i, groupValue: _correct, onChanged: (v) => setState(() => _correct = v ?? 0)),
              Expanded(child: TextField(controller: opts[i], decoration: InputDecoration(labelText: 'Option ${i + 1}${i < 2 ? ' *' : ''}'))),
            ]),
          const SizedBox(height: 8),
          TextField(controller: _exp, decoration: const InputDecoration(labelText: 'Explication (optionnel)')),
          const SizedBox(height: 6),
          const Text('Cochez la bonne réponse.', style: TextStyle(fontSize: 12, color: AppColors.grayDark)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        ElevatedButton(
          onPressed: () {
            final filled = <MapEntry<int, String>>[];
            for (int i = 0; i < opts.length; i++) {
              final t = opts[i].text.trim();
              if (t.isNotEmpty) filled.add(MapEntry(i, t));
            }
            final options = filled.map((e) => e.value).toList();
            if (_q.text.trim().isEmpty || options.length < 2) return;
            final newCorrect = filled.indexWhere((e) => e.key == _correct);
            final correct = newCorrect >= 0 ? newCorrect : 0;
            Navigator.pop(context, {
              'question': _q.text.trim(),
              'options': options,
              'correctIndex': correct,
              'explanation': _exp.text.trim().isEmpty ? null : _exp.text.trim(),
            });
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
