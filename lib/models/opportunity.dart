class Opportunity {
  final String id;
  final String title;
  final String description;
  final String location;
  final String organization;
  final OpportunityType type;

  /// Administrator-fixed price in FCFA. Only used for [OpportunityType.materiel].
  /// Jobs and trainings are always free.
  final double? price;

  /// 'achat', 'location' or 'both'. Only used for [OpportunityType.materiel].
  final String? materialMode;

  /// Objective defined by the administrator for farms and NGO projects.
  final String? objective;

  final List<String> requirements;
  final List<String> skills;
  final String icon;
  final double? latitude;
  final double? longitude;
  final String? imageUrl;
  final String? videoUrl;
  final String? pdfUrl;
  final String? pptUrl;
  final String? googleFormUrl;
  final String? phoneNumber;
  final String? whatsappNumber;

  Opportunity({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.organization,
    required this.type,
    this.price,
    this.materialMode,
    this.objective,
    required this.requirements,
    required this.skills,
    required this.icon,
    this.latitude,
    this.longitude,
    this.imageUrl,
    this.videoUrl,
    this.pdfUrl,
    this.pptUrl,
    this.googleFormUrl,
    this.phoneNumber,
    this.whatsappNumber,
  });

  bool get isPayable =>
      type == OpportunityType.materiel && price != null && price! > 0;

  bool get isFree =>
      type == OpportunityType.emploi || type == OpportunityType.formation;

  bool get hasObjective =>
      objective != null &&
      objective!.isNotEmpty &&
      (type == OpportunityType.ferme || type == OpportunityType.ong);

  bool get canBuy =>
      materialMode == null || materialMode == 'both' || materialMode == 'achat';

  bool get canRent => materialMode == null ||
      materialMode == 'both' ||
      materialMode == 'location';

  String? get formattedPrice =>
      price == null ? null : '${price!.toStringAsFixed(0)} FCFA';

  String get defaultMaterialMode => canRent ? 'location' : 'achat';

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
      'material_mode': materialMode,
      'objective': objective,
      'requirements': requirements.join('|||'),
      'skills': skills.join('|||'),
      'icon': icon,
      'latitude': latitude,
      'longitude': longitude,
      'image_url': imageUrl,
      'video_url': videoUrl,
      'pdf_url': pdfUrl,
      'ppt_url': pptUrl,
      'google_form_url': googleFormUrl,
      'phone_number': phoneNumber,
      'whatsapp_number': whatsappNumber,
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
      materialMode: map['material_mode'] as String? ?? map['materialMode'] as String?,
      objective: map['objective'] as String?,
      requirements: _parseList(map['requirements']),
      skills: _parseList(map['skills']),
      icon: map['icon'] as String? ?? '💼',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      imageUrl: map['image_url'] as String?,
      videoUrl: map['video_url'] as String?,
      pdfUrl: map['pdf_url'] as String?,
      pptUrl: map['ppt_url'] as String?,
      googleFormUrl: map['google_form_url'] as String?,
      phoneNumber: map['phone_number'] as String?,
      whatsappNumber: map['whatsapp_number'] as String?,
    );
  }

  static OpportunityType _parseType(dynamic type) {
    if (type is int) return OpportunityType.values[type];
    if (type is String) {
      return OpportunityType.values.firstWhere(
        (e) => e.name == type,
        orElse: () => OpportunityType.emploi,
      );
    }
    return OpportunityType.emploi;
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
  ferme,
  ong,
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
      case OpportunityType.ferme:
        return 'Ferme';
      case OpportunityType.ong:
        return 'Projet ONG';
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
      case OpportunityType.ferme:
        return '🌾';
      case OpportunityType.ong:
        return '🤝';
    }
  }
}
