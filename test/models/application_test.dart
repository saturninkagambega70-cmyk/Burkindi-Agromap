import 'package:flutter_test/flutter_test.dart';
import 'package:agromap_mobile/models/application.dart';

void main() {
  group('Application', () {
    test('should create Application from Map', () {
      final map = <String, dynamic>{
        'id': 'app-789',
        'user_id': 'user-123',
        'user_name': 'Amadou Diallo',
        'user_email': 'amadou@example.com',
        'opportunity_id': 'opp-456',
        'opportunity_title': 'Test Opportunity',
        'status': 'pending',
        'timestamp': '2024-01-01T00:00:00.000',
      };

      final application = Application.fromMap(map);

      expect(application.id, 'app-789');
      expect(application.userId, 'user-123');
      expect(application.userName, 'Amadou Diallo');
      expect(application.userEmail, 'amadou@example.com');
      expect(application.opportunityId, 'opp-456');
      expect(application.opportunityTitle, 'Test Opportunity');
      expect(application.status, ApplicationStatus.pending);
    });

    test('should convert Application to Map', () {
      final application = Application(
        id: 'app-789',
        userId: 'user-123',
        userName: 'Test User',
        userEmail: 'test@example.com',
        opportunityId: 'opp-456',
        opportunityTitle: 'Test Opp',
        status: ApplicationStatus.approved,
        timestamp: DateTime(2024, 1, 1),
      );

      final map = application.toMap();

      expect(map['id'], 'app-789');
      expect(map['user_id'], 'user-123');
      expect(map['user_name'], 'Test User');
      expect(map['user_email'], 'test@example.com');
      expect(map['opportunity_id'], 'opp-456');
      expect(map['opportunity_title'], 'Test Opp');
      expect(map['status'], 'approved');
    });

    test('should default status to pending', () {
      final application = Application(
        id: 'app-789',
        userId: 'user-123',
        userName: 'Test',
        userEmail: 'test@test.com',
        opportunityId: 'opp-456',
        opportunityTitle: 'Test',
        timestamp: DateTime.now(),
      );

      expect(application.status, ApplicationStatus.pending);
    });
  });

  group('ApplicationStatus', () {
    test('should have correct enum values', () {
      expect(ApplicationStatus.values.length, 3);
      expect(ApplicationStatus.pending.name, 'pending');
      expect(ApplicationStatus.approved.name, 'approved');
      expect(ApplicationStatus.rejected.name, 'rejected');
    });
  });
}