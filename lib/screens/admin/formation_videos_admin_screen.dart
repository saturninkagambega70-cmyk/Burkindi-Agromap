import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../l10n/app_localizations.dart';
import '../../models/paid_formation.dart';
import '../../services/api_service.dart';

/// Gestion des vidéos d'une formation premium.
class FormationVideosAdminScreen extends StatefulWidget {
  final PaidFormation formation;

  const FormationVideosAdminScreen({super.key, required this.formation});

  @override
  State<FormationVideosAdminScreen> createState() =>
      _FormationVideosAdminScreenState();
}

class _FormationVideosAdminScreenState
    extends State<FormationVideosAdminScreen> {
  List<FormationVideo> _videos = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final detail = await ApiService().getPaidFormationDetail(
        widget.formation.id,
      );
      if (!mounted) return;
      setState(() {
        _videos = detail.videos;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _openVideoForm({FormationVideo? video}) async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _VideoFormDialog(video: video),
    );
    if (data == null) return;
    try {
      if (video == null) {
        await ApiService().addFormationVideo(widget.formation.id, data);
      } else {
        await ApiService().updateFormationVideo(
          widget.formation.id,
          video.id,
          data,
        );
      }
      if (!mounted) return;
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _deleteVideo(FormationVideo video) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Supprimer la vidéo « ${video.title} » ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService().deleteFormationVideo(widget.formation.id, video.id);
      if (!mounted) return;
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text(widget.formation.title),
        backgroundColor: AppColors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openVideoForm(),
        backgroundColor: AppColors.info,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.add),
        label: Text(l10n.addVideo),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _videos.isEmpty
              ? Center(child: Text(l10n.noPremiumFormations))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _videos.length,
                  itemBuilder: (context, index) {
                    final video = _videos[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: video.isFree
                              ? AppColors.success.withAlpha(26)
                              : AppColors.info.withAlpha(26),
                          child: Icon(
                            Icons.play_arrow,
                            color: video.isFree
                                ? AppColors.success
                                : AppColors.info,
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${index + 1}. ${video.title}',
                                style: AppTextStyles.bodyBold,
                              ),
                            ),
                            if (video.isFree)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withAlpha(26),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  l10n.freePreview,
                                  style: AppTextStyles.small.copyWith(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Text(
                          video.description.isEmpty
                              ? (video.videoUrl ?? '')
                              : video.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: AppColors.info,
                              ),
                              onPressed: () =>
                                  _openVideoForm(video: video),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete,
                                color: AppColors.error,
                              ),
                              onPressed: () => _deleteVideo(video),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _VideoFormDialog extends StatefulWidget {
  final FormationVideo? video;

  const _VideoFormDialog({this.video});

  @override
  State<_VideoFormDialog> createState() => _VideoFormDialogState();
}

class _VideoFormDialogState extends State<_VideoFormDialog> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _urlController;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.video?.title);
    _descriptionController =
        TextEditingController(text: widget.video?.description);
    _urlController = TextEditingController(
      text: stripSignedQuery(widget.video?.videoUrl),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _upload() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp4', 'webm', 'mov'],
      );
      if (files.isEmpty) return;
      final file = files.single;
      setState(() => _uploading = true);
      final Uint8List bytes = await file.readAsBytes();
      final url = await ApiService().uploadPrivateFile(bytes, file.name);
      _urlController.text = url;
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
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _submit() {
    final l10n = AppLocalizations.of(context)!;
    if (_titleController.text.trim().isEmpty ||
        _urlController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.required),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    Navigator.pop(context, {
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'videoUrl': _urlController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(
        widget.video == null ? l10n.addVideo : l10n.editVideo,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(labelText: l10n.videoTitle),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.videoDescription,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                labelText: l10n.videoLink,
                prefixIcon: _uploading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.video_library),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _uploading ? null : _upload,
                icon: const Icon(Icons.upload_file),
                label: Text(l10n.uploadVideo),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.save),
        ),
        ElevatedButton(
          onPressed: _uploading ? null : _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
