import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../models/course.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';
import '../../l10n/app_localizations.dart';

/// Formulaire d'administration : création / modification du titre du cours.
class CourseFormScreen extends StatefulWidget {
  final Course? course;

  const CourseFormScreen({super.key, this.course});

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _categoryController;
  late final TextEditingController _iconController;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.course?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.course?.description ?? '',
    );
    _categoryController = TextEditingController(
      text: widget.course?.category ?? '',
    );
    _iconController = TextEditingController(text: widget.course?.icon ?? '📚');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _iconController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final category = _categoryController.text.trim();
    final icon = _iconController.text.trim().isNotEmpty ? _iconController.text.trim() : '📚';

    try {
      if (widget.course == null) {
        final created = await ApiService().createCourse(
          title: title,
          description: description.isEmpty ? null : description,
          category: category.isEmpty ? null : category,
          icon: icon,
        );
        if (mounted) {
          Navigator.pop(context, {'course': created, 'isNew': true});
        }
      } else {
        await ApiService().updateCourse(
          widget.course!.id,
          title: title,
          description: description.isEmpty ? null : description,
          category: category.isEmpty ? null : category,
          icon: icon,
        );
        if (mounted) {
          Navigator.pop(context, {'course': widget.course, 'isNew': false});
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur lors de la sauvegarde'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(widget.course == null ? 'Nouvelle formation' : 'Modifier la formation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Titre du cours *',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: const OutlineInputBorder(),
                ),
                maxLines: 4,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _categoryController,
                decoration: InputDecoration(
                  labelText: 'Catégorie (ex: Agriculture, Élevage)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _iconController,
                decoration: InputDecoration(
                  labelText: 'Icône (emoji)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 32),
              CustomButton(
                text: l10n.save,
                onPressed: _saving ? null : _save,
                isLoading: _saving,
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
