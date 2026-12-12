import 'payment.dart';

enum FormationFormat {
  pdf,
  video,
}

/// Removes the signed-URL query string so an admin edit form stores the raw
/// private file path instead of a temporary signature.
String stripSignedQuery(String? url) {
  if (url == null) return '';
  if (!url.contains('/api/formations/files/')) return url;
  final index = url.indexOf('?');
  return index >= 0 ? url.substring(0, index) : url;
}

extension FormationFormatExtension on FormationFormat {
  String get label => this == FormationFormat.pdf ? 'PDF' : 'Vidéo';

  static FormationFormat fromString(String? value) {
    return value == 'video' ? FormationFormat.video : FormationFormat.pdf;
  }
}

/// Une formation premium (PDF ou vidéo) vendue séparément des cours.
class PaidFormation {
  final String id;
  final String title;
  final String description;
  final String? coverImageUrl;
  final FormationFormat format;
  final String? pdfSummary;
  final double? pdfPrice;
  final double? videoPrice;
  final int videosCount;
  final bool hasPdfAccess;
  final bool hasVideoAccess;
  final String? pdfUrl;
  final String? certificateSignerName;
  final List<FormationVideo> videos;
  final String? createdAt;

  const PaidFormation({
    required this.id,
    required this.title,
    required this.description,
    this.coverImageUrl,
    required this.format,
    this.pdfSummary,
    this.pdfPrice,
    this.videoPrice,
    this.videosCount = 0,
    this.hasPdfAccess = false,
    this.hasVideoAccess = false,
    this.pdfUrl,
    this.certificateSignerName,
    this.videos = const [],
    this.createdAt,
  });

  bool get isPdf => format == FormationFormat.pdf;
  bool get isVideo => format == FormationFormat.video;

  bool get hasAccess => isPdf ? hasPdfAccess : hasVideoAccess;

  double? get price => isPdf ? pdfPrice : videoPrice;

  String? get formattedPrice =>
      price == null ? null : '${price!.toStringAsFixed(0)} FCFA';

  factory PaidFormation.fromMap(Map<String, dynamic> map) {
    final rawVideos = map['videos'];
    final videos = <FormationVideo>[];
    if (rawVideos is List) {
      for (final video in rawVideos) {
        if (video is Map) {
          videos.add(
            FormationVideo.fromMap(Map<String, dynamic>.from(video)),
          );
        }
      }
    }
    return PaidFormation(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      coverImageUrl:
          map['coverImageUrl'] as String? ?? map['cover_image_url'] as String?,
      format: FormationFormatExtension.fromString(map['format'] as String?),
      pdfSummary: map['pdfSummary'] as String? ?? map['pdf_summary'] as String?,
      pdfPrice: (map['pdfPrice'] as num?)?.toDouble() ??
          (map['pdf_price'] as num?)?.toDouble(),
      videoPrice: (map['videoPrice'] as num?)?.toDouble() ??
          (map['video_price'] as num?)?.toDouble(),
      videosCount: (map['videosCount'] as num?)?.toInt() ??
          (map['videos_count'] as num?)?.toInt() ??
          videos.length,
      hasPdfAccess: map['hasPdfAccess'] as bool? ?? false,
      hasVideoAccess: map['hasVideoAccess'] as bool? ?? false,
      pdfUrl: map['pdfUrl'] as String? ?? map['pdf_url'] as String?,
      certificateSignerName: map['certificateSignerName'] as String? ??
          map['certificate_signer_name'] as String?,
      videos: videos,
      createdAt: map['created_at'] as String? ?? map['createdAt'] as String?,
    );
  }
}

/// Une vidéo d'une formation premium. La première vidéo est toujours gratuite.
class FormationVideo {
  final String id;
  final String title;
  final String description;
  final int orderIndex;
  final bool isFree;
  final bool locked;
  final String? videoUrl;

  const FormationVideo({
    required this.id,
    required this.title,
    required this.description,
    required this.orderIndex,
    this.isFree = false,
    this.locked = true,
    this.videoUrl,
  });

  factory FormationVideo.fromMap(Map<String, dynamic> map) {
    return FormationVideo(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      orderIndex: (map['orderIndex'] as num?)?.toInt() ??
          (map['order_index'] as num?)?.toInt() ??
          0,
      isFree: map['isFree'] as bool? ?? false,
      locked: map['locked'] as bool? ?? true,
      videoUrl: map['videoUrl'] as String? ?? map['video_url'] as String?,
    );
  }
}

/// Achat d'un accès PDF ou vidéo à une formation premium.
class FormationPurchase {
  final String id;
  final String userId;
  final String userName;
  final String formationId;
  final String formationTitle;
  final String accessType;
  final double amount;
  final PaymentMethod method;
  final PaymentStatus status;
  final String reference;
  final String? providerReference;
  final String? checkoutUrl;
  final String? phone;
  final DateTime createdAt;

  const FormationPurchase({
    required this.id,
    required this.userId,
    required this.userName,
    required this.formationId,
    required this.formationTitle,
    required this.accessType,
    required this.amount,
    required this.method,
    required this.status,
    required this.reference,
    this.providerReference,
    this.checkoutUrl,
    this.phone,
    required this.createdAt,
  });

  String get formattedAmount => '${amount.toStringAsFixed(0)} FCFA';

  factory FormationPurchase.fromMap(Map<String, dynamic> map) {
    return FormationPurchase(
      id: map['id'] as String? ?? '',
      userId: map['user_id'] as String? ?? '',
      userName: map['user_name'] as String? ?? 'Utilisateur',
      formationId: map['formation_id'] as String? ?? '',
      formationTitle: map['formation_title'] as String? ?? '',
      accessType: map['access_type'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      method: PaymentMethodExtension.fromString(map['method'] as String?),
      status: PaymentStatusExtension.fromString(map['status'] as String?),
      reference: map['reference'] as String? ?? '',
      providerReference: map['provider_reference'] as String?,
      checkoutUrl: map['checkout_url'] as String?,
      phone: map['phone'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
