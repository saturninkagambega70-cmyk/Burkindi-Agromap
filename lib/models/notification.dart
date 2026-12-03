/// Modèle d'une notification interne (candidature, formation, certificat...).
class AppNotification {
  final String id;
  final String title;
  final String body;
  final String type;
  final dynamic data;
  final bool isRead;
  final String? createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.data,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      type: map['type'] as String? ?? 'info',
      data: map['data'],
      isRead: map['isRead'] as bool? ?? false,
      createdAt: map['createdAt'] as String?,
    );
  }
}
