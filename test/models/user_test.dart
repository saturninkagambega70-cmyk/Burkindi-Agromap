import 'package:flutter_test/flutter_test.dart';
import 'package:agromap_mobile/models/user.dart';

void main() {
  group('User', () {
    test('should create User from Map', () {
      final map = <String, dynamic>{
        'id': 'user-123',
        'name': 'Amadou Diallo',
        'email': 'amadou@example.com',
        'phone': '+226 70 12 34 56',
        'location': 'Ouagadougou',
        'is_admin': 1,
        'avatar_url': 'https://example.com/avatar.jpg',
      };

      final user = User.fromMap(map);

      expect(user.id, 'user-123');
      expect(user.name, 'Amadou Diallo');
      expect(user.email, 'amadou@example.com');
      expect(user.phone, '+226 70 12 34 56');
      expect(user.location, 'Ouagadougou');
      expect(user.isAdmin, true);
      expect(user.avatarUrl, 'https://example.com/avatar.jpg');
    });

    test('should convert User to Map', () {
      final user = User(
        id: 'user-123',
        name: 'Test User',
        email: 'test@example.com',
        phone: '+226 70 00 00 00',
        location: 'Bobo-Dioulasso',
        isAdmin: false,
        avatarUrl: null,
      );

      final map = user.toMap();

      expect(map['id'], 'user-123');
      expect(map['name'], 'Test User');
      expect(map['email'], 'test@example.com');
      expect(map['phone'], '+226 70 00 00 00');
      expect(map['location'], 'Bobo-Dioulasso');
      expect(map['is_admin'], 0);
      expect(map['avatar_url'], isNull);
    });

    test('should handle null optional fields', () {
      final map = <String, dynamic>{
        'id': 'user-123',
        'name': 'Test User',
        'email': 'test@example.com',
        'is_admin': 0,
      };

      final user = User.fromMap(map);

      expect(user.phone, isNull);
      expect(user.location, isNull);
      expect(user.avatarUrl, isNull);
      expect(user.isAdmin, false);
    });

    test('should default isAdmin to false', () {
      final user = User(
        id: 'user-123',
        name: 'Test',
        email: 'test@test.com',
      );

      expect(user.isAdmin, false);
    });
  });
}