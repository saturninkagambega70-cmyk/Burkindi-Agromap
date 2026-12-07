import 'dart:convert';

class Opportunity {
  final String id;
  final String title;
  final String description;
  final String location;
  final String organization;
  final OpportunityType type;

  /// Administrator-fixed price in FCFA. Only used for market products and
  /// equipment. Jobs and trainings are always free.
  final double? price;

  /// Available stock. Only used for market products and equipment.
  final int? quantity;

  /// 'achat', 'location' or 'both'. Only used for [OpportunityType.materiel].
  final String? materialMode;

  final List<String> requirements;
  final List<String> skills;
  final String icon;
  final double? latitude;
  final double? longitude;
  final String? imageUrl;
  final List<String> imageUrls;
  final String? videoUrl;
  final String? pdfUrl;
  final String? pptUrl;
  final String? googleFormUrl;
  final String? phoneNumber;
  final String? whatsappNumber;

  /// 'pending', 'approved' or 'rejected'. Pending/rejected listings are only
  /// visible to admins.
  final String status;
  final DateTime? createdAt;

  Opportunity({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.organization,
    required this.type,
    this.price,
    this.quantity,
    this.materialMode,
    required this.requirements,
    required this.skills,
    required this.icon,
    this.latitude,
    this.longitude,
    this.imageUrl,
    this.imageUrls = const [],
    this.videoUrl,
    this.pdfUrl,
    this.pptUrl,
    this.googleFormUrl,
    this.phoneNumber,
    this.whatsappNumber,
    this.status = 'approved',
    this.createdAt,
  });

  bool get isPayable =>
      (type == OpportunityType.materiel || type == OpportunityType.marche) &&
      price != null &&
      price! > 0;

  bool get isFree =>
      type == OpportunityType.emploi || type == OpportunityType.formation;

  bool get canBuy =>
      type == OpportunityType.marche ||
      materialMode == null ||
      materialMode == 'both' ||
      materialMode == 'achat';

  bool get canRent =>
      type == OpportunityType.materiel &&
      (materialMode == null ||
          materialMode == 'both' ||
          materialMode == 'location');

  bool get isOutOfStock => isPayable && quantity != null && quantity! <= 0;

  int get availableQuantity => quantity ?? 1;

  /// All images for this listing. Falls back to [imageUrl] for older records.
  List<String> get allImageUrls {
    if (imageUrls.isNotEmpty) return imageUrls;
    if (imageUrl != null && imageUrl!.isNotEmpty) return [imageUrl!];
    return const [];
  }

  String? get formattedPrice =>
      price == null ? null : '${price!.toStringAsFixed(0)} FCFA';

  String get defaultMaterialMode =>
      type == OpportunityType.marche ? 'achat' : (canRent ? 'location' : 'achat');

  /// Google Form URL, normalized so users can open it even if the admin
  /// forgot to type "https://".
  String? get normalizedGoogleFormUrl {
    final value = googleFormUrl?.trim();
    if (value == null || value.isEmpty) return null;
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    return 'https://$value';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'location': location,
      'organization': organization,
      'type': type.name,
      'price': price,
      'quantity': quantity,
      'material_mode': materialMode,
      'requirements': requirements.join('|||'),
      'skills': skills.join('|||'),
      'icon': icon,
      'latitude': latitude,
      'longitude': longitude,
      'image_url': imageUrl,
      'image_urls': imageUrls.join('|||'),
      'video_url': videoUrl,
      'pdf_url': pdfUrl,
      'ppt_url': pptUrl,
      'google_form_url': googleFormUrl,
      'phone_number': phoneNumber,
      'whatsapp_number': whatsappNumber,
      'status': status,
      'created_at': createdAt?.toIso8601String(),
    };
  }

  factory Opportunity.fromMap(Map<String, dynamic> map) {
    return Opportunity(
      id: map['id'] as String,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      location: map['location'] as String? ?? '',
      organization: map['organization'] as String? ?? '',
      type: _parseType(map['type']),
      price: (map['price'] as num?)?.toDouble(),
      quantity: (map['quantity'] as num?)?.toInt(),
      materialMode: map['material_mode'] as String? ?? map['materialMode'] as String?,
      requirements: _parseList(map['requirements']),
      skills: _parseList(map['skills']),
      icon: map['icon'] as String? ?? '💼',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      imageUrl: map['image_url'] as String? ?? map['imageUrl'] as String?,
      imageUrls: _parseImages(map['image_urls'] ?? map['imageUrls'], map['image_url'] ?? map['imageUrl']),
      videoUrl: map['video_url'] as String?,
      pdfUrl: map['pdf_url'] as String?,
      pptUrl: map['ppt_url'] as String?,
      googleFormUrl: map['google_form_url'] as String?,
      phoneNumber: map['phone_number'] as String?,
      whatsappNumber: map['whatsapp_number'] as String?,
      status: map['status'] as String? ?? 'approved',
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
    );
  }

  static OpportunityType _parseType(dynamic type) {
    if (type is int) return OpportunityType.values[type];
    if (type is String) {
      // Older databases and cached responses used "ferme".
      if (type == 'ferme') return OpportunityType.marche;
      return OpportunityType.values.firstWhere(
        (e) => e.name == type,
        orElse: () => OpportunityType.emploi,
      );
    }
    return OpportunityType.emploi;
  }

  static List<String> _parseImages(dynamic value, dynamic fallback) {
    final images = <String>[];
    if (value is List) {
      images.addAll(
        value.map((e) => e.toString()).where((e) => e.trim().isNotEmpty),
      );
    } else if (value is String && value.trim().isNotEmpty) {
      final raw = value.trim();
      if (raw.startsWith('[')) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            images.addAll(
              decoded.map((e) => e.toString()).where((e) => e.trim().isNotEmpty),
            );
          }
        } catch (_) {
          // Ignore malformed JSON and fall back to image_url.
        }
      } else {
        images.addAll(raw.split('|||').where((e) => e.trim().isNotEmpty));
      }
    }
    if (images.isEmpty && fallback is String && fallback.trim().isNotEmpty) {
      images.add(fallback);
    }
    return images;
  }

  static List<String> _parseList(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    if (value is String) {
      return value.isEmpty ? [] : value.split('|||');
    }
    return [];
  }
}

enum OpportunityType {
  emploi,
  formation,
  materiel,
  marche,
}

extension OpportunityTypeExtension on OpportunityType {
  String get displayName {
    switch (this) {
      case OpportunityType.emploi:
        return 'Emploi';
      case OpportunityType.formation:
        return 'Formation';
      case OpportunityType.materiel:
        return 'Matériel';
      case OpportunityType.marche:
        return 'Marché';
    }
  }

  String get emoji {
    switch (this) {
      case OpportunityType.emploi:
        return '💼';
      case OpportunityType.formation:
        return '🎓';
      case OpportunityType.materiel:
        return '🚜';
      case OpportunityType.marche:
        return '🛒';
    }
  }
}
