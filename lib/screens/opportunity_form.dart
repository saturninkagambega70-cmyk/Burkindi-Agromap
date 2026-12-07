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
  late TextEditingController _quantityController;
  late TextEditingController _videoController;
  late TextEditingController _pdfController;
  late TextEditingController _pptController;
  late TextEditingController _googleFormController;
  late TextEditingController _iconController;
  late TextEditingController _latController;
  late TextEditingController _lngController;
  late TextEditingController _phoneController;
  late TextEditingController _whatsappController;
  late List<TextEditingController> _imageControllers;

  OpportunityType _selectedType = OpportunityType.emploi;
  String _selectedMaterialMode = 'both';
  String _selectedStatus = 'approved';
  bool _isUploading = false;
  String? _uploadingField;

  final Map<OpportunityType, String> _typeIcons = {
    OpportunityType.emploi: '💼',
    OpportunityType.formation: '🎓',
    OpportunityType.materiel: '🚜',
    OpportunityType.marche: '🛒',
  };

  bool get _isMarket => _selectedType == OpportunityType.marche;
  bool get _isEquipment => _selectedType == OpportunityType.materiel;
  bool get _isPurchasable => _isMarket || _isEquipment;

  static const Map<String, List<double>> _cityCoords = {
    'ouagadougou': [12.3714, -1.5197],
    'bobo-dioulasso': [11.1771, -4.2979],
    'bobo dioulasso': [11.1771, -4.2979],
    'koudougou': [12.2526, -2.3627],
    'ouahigouya': [13.5828, -2.4216],
    'kaya': [13.0917, -1.0844],
    'fada n\'gourma': [12.0616, 0.3584],
    'fada': [12.0616, 0.3584],
    'banfora': [10.6333, -4.7667],
    'dedougou': [12.4634, -3.4608],
    'dédougou': [12.4634, -3.4608],
    'tougouri': [13.3167, -0.5167],
    'ziniare': [12.5819, -1.2971],
    'ziniaré': [12.5819, -1.2971],
    'djibo': [14.0994, -1.6256],
    'dori': [14.0354, -0.0345],
    'gaoua': [10.3314, -3.1820],
    'toma': [12.7667, -2.8833],
    'tenkodogo': [11.7800, -0.3697],
    'reo': [12.3167, -2.4667],
    'réo': [12.3167, -2.4667],
    'manga': [11.6636, -1.0731],
    'kombissiri': [12.0608, -1.3381],
    'yako': [12.9591, -2.2608],
    'kongoussi': [13.3258, -1.5347],
    'diebougou': [10.9667, -3.2500],
    'diébougou': [10.9667, -3.2500],
    'pouytenga': [12.2497, -0.1203],
    'leo': [11.1000, -2.1000],
    'léo': [11.1000, -2.1000],
    'boromo': [11.7454, -2.9301],
    'nouna': [12.7294, -3.8631],
    'solenzo': [12.1733, -4.0844],
    'bogande': [12.9717, -0.1436],
    'bogandé': [12.9717, -0.1436],
  };

  void _applyCityCoords(String value) {
    final key = value.trim().toLowerCase();
    final coords = _cityCoords[key];
    if (coords != null) {
      _latController.text = coords[0].toString();
      _lngController.text = coords[1].toString();
    }
  }

  @override
  void initState() {
    super.initState();
    final opp = widget.opportunity;
    _titleController = TextEditingController(text: opp?.title);
    _orgController = TextEditingController(text: opp?.organization);
    _locController = TextEditingController(text: opp?.location);
    _descController = TextEditingController(text: opp?.description);
    _priceController = TextEditingController(
      text: opp?.price?.toStringAsFixed(0) ?? '',
    );
    _quantityController = TextEditingController(
      text: opp?.quantity?.toString() ?? '1',
    );
    _videoController = TextEditingController(text: opp?.videoUrl);
    _pdfController = TextEditingController(text: opp?.pdfUrl);
    _pptController = TextEditingController(text: opp?.pptUrl);
    _googleFormController = TextEditingController(text: opp?.googleFormUrl);
    _iconController = TextEditingController(text: opp?.icon ?? '💼');
    _latController = TextEditingController(
      text: opp?.latitude?.toString() ?? '12.35',
    );
    _lngController = TextEditingController(
      text: opp?.longitude?.toString() ?? '-1.53',
    );
    _phoneController = TextEditingController(text: opp?.phoneNumber);
    _whatsappController = TextEditingController(text: opp?.whatsappNumber);

    final existingImages = opp?.allImageUrls ?? const <String>[];
    _imageControllers = List.generate(
      3,
      (index) => TextEditingController(
        text: index < existingImages.length ? existingImages[index] : '',
      ),
    );

    if (opp != null) {
      _selectedType = opp.type;
      _selectedMaterialMode = opp.materialMode ?? 'both';
      _selectedStatus = opp.status;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _orgController.dispose();
    _locController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _videoController.dispose();
    _pdfController.dispose();
    _pptController.dispose();
    _googleFormController.dispose();
    _iconController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    for (final controller in _imageControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> get _images => _imageControllers
      .map((controller) => controller.text.trim())
      .where((value) => value.isNotEmpty)
      .toList();

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;

    if (_isPurchasable && _images.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.productImages}: 2 ${l10n.required.toLowerCase()}'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final images = _images;
    final newOpp = Opportunity(
      id: widget.opportunity?.id ?? '',
      title: _titleController.text.trim(),
      organization: _isMarket
          ? (widget.opportunity?.organization ?? 'Marché')
          : _orgController.text.trim(),
      location: _isMarket
          ? (widget.opportunity?.location ?? 'Burkina Faso')
          : _locController.text.trim(),
      description: _descController.text.trim(),
      price: _isPurchasable ? double.tryParse(_priceController.text) : null,
      quantity: _isPurchasable ? int.tryParse(_quantityController.text) : null,
      materialMode: _isEquipment ? _selectedMaterialMode : null,
      type: _selectedType,
      icon: _isPurchasable
          ? _typeIcons[_selectedType]!
          : _iconController.text.trim(),
      requirements: _isPurchasable
          ? const []
          : (widget.opportunity?.requirements ?? ['Expérience requise']),
      skills: _isPurchasable
          ? const []
          : (widget.opportunity?.skills ?? ['Gestion']),
      latitude: _isPurchasable
          ? (widget.opportunity?.latitude ?? 12.3)
          : (double.tryParse(_latController.text) ?? 12.3),
      longitude: _isPurchasable
          ? (widget.opportunity?.longitude ?? -1.5)
          : (double.tryParse(_lngController.text) ?? -1.5),
      phoneNumber: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      whatsappNumber: _whatsappController.text.trim().isEmpty
          ? null
          : _whatsappController.text.trim(),
      imageUrl: images.isEmpty ? null : images.first,
      imageUrls: images,
      videoUrl: _videoController.text.trim().isEmpty
          ? null
          : _videoController.text.trim(),
      pdfUrl: _pdfController.text.trim().isEmpty
          ? null
          : _pdfController.text.trim(),
      pptUrl: _pptController.text.trim().isEmpty
          ? null
          : _pptController.text.trim(),
      googleFormUrl: _googleFormController.text.trim().isEmpty
          ? null
          : _googleFormController.text.trim(),
      status: _selectedStatus,
    );

    try {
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
          'quantity': newOpp.quantity,
          'materialMode': newOpp.materialMode,
          'requirements': newOpp.requirements,
          'skills': newOpp.skills,
          'icon': newOpp.icon,
          'latitude': newOpp.latitude,
          'longitude': newOpp.longitude,
          'imageUrl': newOpp.imageUrl,
          'imageUrls': newOpp.imageUrls,
          'videoUrl': newOpp.videoUrl,
          'pdfUrl': newOpp.pdfUrl,
          'pptUrl': newOpp.pptUrl,
          'googleFormUrl': newOpp.googleFormUrl,
          'phoneNumber': newOpp.phoneNumber,
          'whatsappNumber': newOpp.whatsappNumber,
          'status': newOpp.status,
        });
      }
      if (mounted) Navigator.pop(context);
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
        final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: fieldType == 'pdf' ? ['pdf'] : ['ppt', 'pptx'],
        );
        if (file == null) return;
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
              if (_selectedType == OpportunityType.emploi) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedStatus,
                  decoration: InputDecoration(
                    labelText: l10n.publicationStatus,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'approved',
                      child: Text(l10n.published),
                    ),
                    DropdownMenuItem(
                      value: 'pending',
                      child: Text(l10n.pendingValidation),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedStatus = value);
                    }
                  },
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(labelText: l10n.title),
                validator: (v) => v!.trim().isEmpty ? l10n.required : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descController,
                decoration: InputDecoration(labelText: l10n.description),
                maxLines: 4,
                validator: (v) => v!.trim().isEmpty ? l10n.required : null,
              ),
              if (_isPurchasable) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.price,
                          helperText: l10n.priceAdminFixed,
                          prefixIcon: const Icon(Icons.payments),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return l10n.required;
                          }
                          final parsed = double.tryParse(value.trim());
                          if (parsed == null || parsed <= 0) {
                            return l10n.required;
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.quantity,
                          prefixIcon: const Icon(Icons.inventory_2),
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 0) {
                            return l10n.required;
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                if (_isEquipment) ...[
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
                ],
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _orgController,
                decoration: InputDecoration(labelText: l10n.organization),
                validator: (v) => v!.trim().isEmpty ? l10n.required : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _locController,
                decoration: InputDecoration(
                  labelText: l10n.location,
                  hintText: 'Ex: Koudougou (latitude/longitude auto)',
                ),
                onChanged: _applyCityCoords,
                validator: (v) => v!.trim().isEmpty ? l10n.required : null,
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
              if (!_isPurchasable) ...[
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
              const SizedBox(height: 24),
              Text(
                _isPurchasable
                    ? l10n.productImages
                    : (_selectedType == OpportunityType.emploi
                          ? l10n.productImages
                          : l10n.mediaDocuments),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (_isPurchasable) ...[
                for (var i = 0; i < _imageControllers.length; i++)
                  _buildMediaField(
                    '${l10n.addImage} ${i + 1}',
                    _imageControllers[i],
                    Icons.image,
                    fieldType: 'image-$i',
                    onPick: () => _pickAndUpload('image', _imageControllers[i]),
                  ),
              ] else if (_selectedType == OpportunityType.emploi) ...[
                for (var i = 0; i < _imageControllers.length; i++)
                  _buildMediaField(
                    '${l10n.addImage} ${i + 1}',
                    _imageControllers[i],
                    Icons.image,
                    fieldType: 'image-$i',
                    onPick: () =>
                        _pickAndUpload('image', _imageControllers[i]),
                  ),
                _buildMediaField(
                  l10n.googleFormLink,
                  _googleFormController,
                  Icons.assignment,
                  fieldType: 'googleform',
                ),
              ] else ...[
                _buildMediaField(
                  l10n.imageLink,
                  _imageControllers[0],
                  Icons.image,
                  fieldType: 'image',
                  onPick: () =>
                      _pickAndUpload('image', _imageControllers[0]),
                ),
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
                _buildMediaField(
                  l10n.pptLink,
                  _pptController,
                  Icons.present_to_all,
                  fieldType: 'ppt',
                  onPick: () => _pickAndUpload('ppt', _pptController),
                ),
              ],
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
