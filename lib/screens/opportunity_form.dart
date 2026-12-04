import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../services/api_service.dart';
import '../models/opportunity.dart';
import '../widgets/custom_button.dart';
import '../l10n/app_localizations.dart';

class OpportunityForm extends StatefulWidget {
  final Opportunity? opportunity;

  const OpportunityForm({super.key, this.opportunity});

  @override
  State<OpportunityForm> createState() => _OpportunityFormState();
}

class _OpportunityFormState extends State<OpportunityForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _orgController;
  late TextEditingController _locController;
  late TextEditingController _descController;
  late TextEditingController _priceController;
  late TextEditingController _objectiveController;
  late TextEditingController _imageController;
  late TextEditingController _videoController;
  late TextEditingController _pdfController;
  late TextEditingController _pptController;
  late TextEditingController _googleFormController;
  late TextEditingController _iconController;
  late TextEditingController _latController;
  late TextEditingController _lngController;
  late TextEditingController _phoneController;
  late TextEditingController _whatsappController;
  OpportunityType _selectedType = OpportunityType.emploi;
  String _selectedMaterialMode = 'both';
  // Removed unused _selectedIcon
  bool _isUploading = false;
  String? _uploadingField;

  final Map<OpportunityType, String> _typeIcons = {
    OpportunityType.emploi: '💼',
    OpportunityType.formation: '🎓',
    OpportunityType.materiel: '🚜',
    OpportunityType.ferme: '🌾',
    OpportunityType.ong: '🤝',
  };

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.opportunity?.title);
    _orgController = TextEditingController(
      text: widget.opportunity?.organization,
    );
    _locController = TextEditingController(text: widget.opportunity?.location);
    _descController = TextEditingController(
      text: widget.opportunity?.description,
    );
    _priceController = TextEditingController(
      text: widget.opportunity?.price?.toStringAsFixed(0) ?? '',
    );
    _objectiveController = TextEditingController(
      text: widget.opportunity?.objective ?? '',
    );
    _imageController = TextEditingController(
      text: widget.opportunity?.imageUrl,
    );
    _videoController = TextEditingController(
      text: widget.opportunity?.videoUrl,
    );
    _pdfController = TextEditingController(text: widget.opportunity?.pdfUrl);
    _pptController = TextEditingController(text: widget.opportunity?.pptUrl);
    _googleFormController = TextEditingController(
      text: widget.opportunity?.googleFormUrl,
    );
    _iconController = TextEditingController(
      text: widget.opportunity?.icon ?? '💼',
    );
    _latController = TextEditingController(
      text: widget.opportunity?.latitude?.toString() ?? '12.35',
    );
    _lngController = TextEditingController(
      text: widget.opportunity?.longitude?.toString() ?? '-1.53',
    );
    _phoneController = TextEditingController(
      text: widget.opportunity?.phoneNumber,
    );
    _whatsappController = TextEditingController(
      text: widget.opportunity?.whatsappNumber,
    );
    if (widget.opportunity != null) {
      _selectedType = widget.opportunity!.type;
      _selectedMaterialMode = widget.opportunity!.materialMode ?? 'both';
      // Removed unused _selectedIcon assignment
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _orgController.dispose();
    _locController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _objectiveController.dispose();
    _imageController.dispose();
    _videoController.dispose();
    _pdfController.dispose();
    _pptController.dispose();
    _googleFormController.dispose();
    _iconController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_formKey.currentState!.validate()) {
      final newOpp = Opportunity(
        id: widget.opportunity?.id ?? '',
        title: _titleController.text,
        organization: _orgController.text,
        location: _locController.text,
        description: _descController.text,
        price: _selectedType == OpportunityType.materiel
            ? double.tryParse(_priceController.text)
            : null,
        materialMode: _selectedType == OpportunityType.materiel
            ? _selectedMaterialMode
            : null,
        objective: (_selectedType == OpportunityType.ferme ||
                _selectedType == OpportunityType.ong)
            ? _objectiveController.text
            : null,
        type: _selectedType,
        icon: _iconController.text,
        requirements:
            widget.opportunity?.requirements ?? ['Expérience requise'],
        skills: widget.opportunity?.skills ?? ['Gestion'],
        latitude: double.tryParse(_latController.text) ?? 12.3,
        longitude: double.tryParse(_lngController.text) ?? -1.5,
        phoneNumber: _phoneController.text,
        whatsappNumber: _whatsappController.text,
        imageUrl: _imageController.text,
        videoUrl: _videoController.text,
        pdfUrl: _pdfController.text,
        pptUrl: _pptController.text,
        googleFormUrl: _googleFormController.text,
      );

      if (widget.opportunity == null) {
        await ApiService().createOpportunity(newOpp);
      } else {
        await ApiService().updateOpportunity(newOpp.id, {
          'title': newOpp.title,
          'description': newOpp.description,
          'location': newOpp.location,
          'organization': newOpp.organization,
          'type': newOpp.type.name,
          'price': newOpp.price,
          'materialMode': newOpp.materialMode,
          'objective': newOpp.objective,
          'requirements': newOpp.requirements,
          'skills': newOpp.skills,
          'icon': newOpp.icon,
          'latitude': newOpp.latitude,
          'longitude': newOpp.longitude,
          'imageUrl': newOpp.imageUrl,
          'videoUrl': newOpp.videoUrl,
          'pdfUrl': newOpp.pdfUrl,
          'pptUrl': newOpp.pptUrl,
          'googleFormUrl': newOpp.googleFormUrl,
          'phoneNumber': newOpp.phoneNumber,
          'whatsappNumber': newOpp.whatsappNumber,
        });
      }

      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  Future<void> _pickAndUpload(
    String fieldType,
    TextEditingController controller,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final picker = ImagePicker();
    Uint8List? bytes;
    String? filename;

    try {
      if (fieldType == 'image') {
        final file = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 70,
        );
        if (file == null) return;
        bytes = await file.readAsBytes();
        filename = file.name;
      } else if (fieldType == 'video') {
        final file = await picker.pickVideo(source: ImageSource.gallery);
        if (file == null) return;
        bytes = await file.readAsBytes();
        filename = file.name;
      } else if (fieldType == 'pdf' || fieldType == 'ppt') {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: fieldType == 'pdf' ? ['pdf'] : ['ppt', 'pptx'],
        );
        if (files.isEmpty) return;
        final file = files.single;
        bytes = await file.readAsBytes();
        filename = file.name;
      }

      if (bytes == null || filename == null) return;

      setState(() {
        _isUploading = true;
        _uploadingField = fieldType;
      });

      final url = await ApiService().uploadFile(bytes, filename);
      controller.text = url;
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
      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadingField = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.opportunity == null ? l10n.newOpportunity : l10n.editOpportunity,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<OpportunityType>(
                initialValue: _selectedType,
                decoration: InputDecoration(labelText: l10n.type),
                items: OpportunityType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type.displayName),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedType = val;
                      _iconController.text = _typeIcons[val]!;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _latController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.latitude,
                        hintText: l10n.latitudeHint,
                      ),
                      validator: (v) => v!.isEmpty ? l10n.required : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _lngController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.longitude,
                        hintText: l10n.longitudeHint,
                      ),
                      validator: (v) => v!.isEmpty ? l10n.required : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _iconController,
                decoration: InputDecoration(
                  labelText: l10n.iconEmoji,
                  hintText: l10n.iconHint,
                  prefixIcon: const Icon(Icons.emoji_emotions_outlined),
                ),
                validator: (v) => v!.isEmpty ? l10n.required : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(labelText: l10n.title),
                validator: (v) => v!.isEmpty ? l10n.required : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _orgController,
                decoration: InputDecoration(labelText: l10n.organization),
                validator: (v) => v!.isEmpty ? l10n.required : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _locController,
                decoration: InputDecoration(labelText: l10n.location),
                validator: (v) => v!.isEmpty ? l10n.required : null,
              ),
              if (_selectedType == OpportunityType.materiel) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.price,
                    helperText: l10n.priceAdminFixed,
                    prefixIcon: const Icon(Icons.payments),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return l10n.required;
                    final parsed = double.tryParse(value.trim());
                    if (parsed == null || parsed <= 0) return l10n.required;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedMaterialMode,
                  decoration: InputDecoration(labelText: l10n.materialMode),
                  items: [
                    DropdownMenuItem(value: 'both', child: Text(l10n.both)),
                    DropdownMenuItem(value: 'achat', child: Text(l10n.buy)),
                    DropdownMenuItem(value: 'location', child: Text(l10n.rent)),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedMaterialMode = value);
                    }
                  },
                ),
              ] else if (_selectedType == OpportunityType.ferme ||
                  _selectedType == OpportunityType.ong) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _objectiveController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.objective,
                    hintText: l10n.objectiveHint,
                    prefixIcon: const Icon(Icons.flag_outlined),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppColors.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.freeAnnouncement,
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: l10n.phone,
                        prefixIcon: const Icon(Icons.phone),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _whatsappController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: l10n.whatsapp,
                        prefixIcon: const Icon(Icons.chat),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descController,
                decoration: InputDecoration(labelText: l10n.description),
                maxLines: 4,
                validator: (v) => v!.isEmpty ? l10n.required : null,
              ),
              const SizedBox(height: 24),
              Text(
                l10n.mediaDocuments,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildMediaField(
                l10n.imageLink,
                _imageController,
                Icons.image,
                fieldType: 'image',
                onPick: () => _pickAndUpload('image', _imageController),
              ),
              if (_selectedType != OpportunityType.emploi)
                _buildMediaField(
                  l10n.videoLink,
                  _videoController,
                  Icons.video_library,
                  fieldType: 'video',
                  onPick: () => _pickAndUpload('video', _videoController),
                ),
              _buildMediaField(
                l10n.pdfLink,
                _pdfController,
                Icons.picture_as_pdf,
                fieldType: 'pdf',
                onPick: () => _pickAndUpload('pdf', _pdfController),
              ),
              if (_selectedType != OpportunityType.emploi)
                _buildMediaField(
                  l10n.pptLink,
                  _pptController,
                  Icons.present_to_all,
                  fieldType: 'ppt',
                  onPick: () => _pickAndUpload('ppt', _pptController),
                ),
              if (_selectedType == OpportunityType.emploi)
                _buildMediaField(
                  l10n.googleFormLink,
                  _googleFormController,
                  Icons.assignment,
                  fieldType: 'googleform',
                ),
              const SizedBox(height: 32),
              CustomButton(
                text: l10n.save,
                onPressed: _save,
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMediaField(
    String label,
    TextEditingController controller,
    IconData icon, {
    String? fieldType,
    VoidCallback? onPick,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final isThisFieldUploading =
        _isUploading && fieldType != null && _uploadingField == fieldType;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: controller,
              decoration: InputDecoration(
                labelText: label,
                prefixIcon: isThisFieldUploading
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
          if (onPick != null) ...[
            const SizedBox(width: 8),
            IconButton(
              onPressed: _isUploading ? null : onPick,
              icon: const Icon(Icons.upload_file, color: Colors.blue),
              tooltip: l10n.uploadFile,
            ),
          ],
        ],
      ),
    );
  }
}
