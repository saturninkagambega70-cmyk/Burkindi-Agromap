class Application {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String opportunityId;
  final String opportunityTitle;
  final ApplicationStatus status;
  final DateTime timestamp;

  Application({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.opportunityId,
    required this.opportunityTitle,
    this.status = ApplicationStatus.pending,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'user_name': userName,
      'user_email': userEmail,
      'opportunity_id': opportunityId,
      'opportunity_title': opportunityTitle,
      'status': status.name,
      'created_at': timestamp.toIso8601String(),
    };
  }

  factory Application.fromMap(Map<String, dynamic> map) {
    return Application(
      id: map['id'] as String,
      userId: map['user_id'] as String? ?? '',
      userName: map['user_name'] as String? ?? 'Utilisateur',
      userEmail: map['user_email'] as String? ?? '',
      opportunityId: map['opportunity_id'] as String? ?? '',
      opportunityTitle: map['opportunity_title'] as String? ?? '',
      status: ApplicationStatus.values.firstWhere(
        (e) => e.name == (map['status'] as String? ?? 'pending'),
        orElse: () => ApplicationStatus.pending,
      ),
      timestamp: map['timestamp'] != null
          ? DateTime.parse(map['timestamp'] as String)
          : DateTime.now(),
    );
  }
}

enum ApplicationStatus {
  pending,
  approved,
  rejected,
}
