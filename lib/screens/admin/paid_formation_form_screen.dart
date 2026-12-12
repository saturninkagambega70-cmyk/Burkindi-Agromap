import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../l10n/app_localizations.dart';
import '../../models/paid_formation.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';
import 'formation_videos_admin_screen.dart';
import 'formation_quiz_admin_screen.dart';

/// Création / modification d'une formation premium PDF ou vidéo.
class PaidFormationFormScreen extends StatefulWidget {
  final PaidFormation? formation;

  const PaidFormationFormScreen({super.key, this.formation});

  @override
  State<PaidFormationFormScreen> createState() =>
      _PaidFormationFormScreenState();
}

class _PaidFormationFormScreenState extends State<PaidFormationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _coverController;
  late TextEditingController _pdfSummaryController;
  late TextEditingController _pdfUrlController;
  late TextEditingController _pdfPriceController;
  late TextEditingController _videoPriceController;
  late TextEditingController _certificateSignerController;

  FormationFormat _format = FormationFormat.pdf;
  bool _saving = false;
  bool _uploadingCover = false;
  bool _uploadingPdf = false;

  @override
  void initState() {
    super.initState();
    final formation = widget.formation;
    _titleController = TextEditingController(text: formation?.title);
    _descriptionController =
        TextEditingController(text: formation?.description);
    _coverController =
        TextEditingController(text: formation?.coverImageUrl);
    _pdfSummaryController =
        TextEditingController(text: formation?.pdfSummary);
    _pdfUrlController = TextEditingController(
      text: stripSignedQuery(formation?.pdfUrl),
    );
    _pdfPriceController = TextEditingController(
      text: formation?.pdfPrice?.toStringAsFixed(0) ?? '',
    );
    _videoPriceController = TextEditingController(
      text: formation?.videoPrice?.toStringAsFixed(0) ?? '',
    );
    _certificateSignerController = TextEditingController(
      text: formation?.certificateSignerName ?? '',
    );
    if (formation != null) {
      _format = formation.format;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _coverController.dispose();
    _pdfSummaryController.dispose();
    _pdfUrlController.dispose();
    _pdfPriceController.dispose();
    _videoPriceController.dispose();
    _certificateSignerController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    if (_format == FormationFormat.pdf &&
        _pdfUrlController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.pdfLink),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final data = <String, dynamic>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'format': _format.name,
      'coverImageUrl': _coverController.text.trim().isEmpty
          ? null
          : _coverController.text.trim(),
      'certificateSignerName': _certificateSignerController.text.trim().isEmpty
          ? null
          : _certificateSignerController.text.trim(),
    };
    if (_format == FormationFormat.pdf) {
      data['pdfSummary'] = _pdfSummaryController.text.trim();
      data['pdfUrl'] = _pdfUrlController.text.trim();
      data['pdfPrice'] = double.tryParse(_pdfPriceController.text.trim());
    } else {
      data['videoPrice'] = double.tryParse(_videoPriceController.text.trim());
    }

    try {
      if (widget.formation == null) {
        await ApiService().createPaidFormation(data);
      } else {
        await ApiService().updatePaidFormation(widget.formation!.id, data);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _uploadCover() async {
    final l10n = AppLocalizations.of(context)!;
    final picker = ImagePicker();
    try {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );
      if (file == null) return;
      setState(() => _uploadingCover = true);
      final bytes = await file.readAsBytes();
      final url = await ApiService().uploadFile(bytes, file.name);
      _coverController.text = url;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.uploadFile} ✓'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.uploadFile}: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingCover = false);
    }
  }

  Future<void> _uploadPdf() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (file == null) return;
      setState(() => _uploadingPdf = true);
      final Uint8List bytes = await file.readAsBytes();
      final url = await ApiService().uploadPrivateFile(bytes, file.name);
      _pdfUrlController.text = url;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.uploadFile} ✓'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.uploadFile}: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingPdf = false);
    }
  }

  Future<void> _openVideos() async {
    final formation = widget.formation;
    if (formation == null) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => FormationVideosAdminScreen(formation: formation),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text(
          widget.formation == null
              ? l10n.premiumFormations
              : l10n.editVideo,
        ),
        backgroundColor: AppColors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(labelText: l10n.title),
                validator: (v) => v!.trim().isEmpty ? l10n.required : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(labelText: l10n.description),
                maxLines: 4,
                validator: (v) => v!.trim().isEmpty ? l10n.required : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _certificateSignerController,
                decoration: const InputDecoration(
                  labelText: 'Nom du formateur / signataire (sur le certificat)',
                  hintText: 'Ex: Dr Ouédraogo, Formateur',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<FormationFormat>(
                initialValue: _format,
                decoration: InputDecoration(labelText: l10n.format),
                items: [
                  DropdownMenuItem(
                    value: FormationFormat.pdf,
                    child: Text(l10n.pdfFormat),
                  ),
                  DropdownMenuItem(
                    value: FormationFormat.video,
                    child: Text(l10n.videoFormat),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _format = value);
                },
              ),
              const SizedBox(height: 16),
              _buildUploadField(
                label: l10n.coverImage,
                controller: _coverController,
                icon: Icons.image,
                uploading: _uploadingCover,
                onUpload: _uploadCover,
              ),
              if (_format == FormationFormat.pdf) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _pdfSummaryController,
                  decoration: InputDecoration(
                    labelText: l10n.pdfSummary,
                    alignLabelWithHint: true,
                  ),
                  maxLines: 5,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _pdfPriceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.pricePdfAccess,
                    prefixIcon: const Icon(Icons.payments),
                  ),
                  validator: (value) {
                    final parsed = double.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed <= 0) return l10n.required;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildUploadField(
                  label: l10n.pdfLink,
                  controller: _pdfUrlController,
                  icon: Icons.picture_as_pdf,
                  uploading: _uploadingPdf,
                  onUpload: _uploadPdf,
                ),
              ] else ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _videoPriceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.priceVideoAccess,
                    prefixIcon: const Icon(Icons.payments),
                  ),
                  validator: (value) {
                    final parsed = double.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed <= 0) return l10n.required;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.info.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppColors.info),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'La première vidéo est gratuite. Ajoutez les vidéos après enregistrement (rouvrir la formation).',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (widget.formation != null) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (_format == FormationFormat.video)
                      OutlinedButton.icon(
                        onPressed: _openVideos,
                        icon: const Icon(Icons.video_library),
                        label: Text(l10n.videos),
                      ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push<void>(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => FormationQuizAdminScreen(
                              formationId: widget.formation!.id,
                              formationTitle: widget.formation!.title,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.quiz_outlined),
                      label: const Text('Quiz / Certificat'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 28),
              CustomButton(
                text: l10n.save,
                isFullWidth: true,
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required bool uploading,
    required VoidCallback onUpload,
  }) {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: uploading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(icon),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: uploading ? null : onUpload,
          icon: const Icon(Icons.upload_file, color: Colors.blue),
        ),
      ],
    );
  }
}
