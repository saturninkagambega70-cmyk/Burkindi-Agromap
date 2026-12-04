import 'package:flutter_test/flutter_test.dart';
import 'package:agromap_mobile/models/paid_formation.dart';

void main() {
  group('PaidFormation', () {
    test('parses a PDF formation with its free summary and price', () {
      final formation = PaidFormation.fromMap(<String, dynamic>{
        'id': 'formation-1',
        'title': 'Production du maïs',
        'description': 'Guide complet',
        'format': 'pdf',
        'pdfSummary': 'Résumé gratuit',
        'pdfPrice': 5000,
        'videosCount': 0,
        'hasPdfAccess': false,
      });

      expect(formation.isPdf, isTrue);
      expect(formation.isVideo, isFalse);
      expect(formation.pdfSummary, 'Résumé gratuit');
      expect(formation.price, 5000);
      expect(formation.formattedPrice, '5000 FCFA');
      expect(formation.hasAccess, isFalse);
    });

    test('keeps the first video free and later videos locked', () {
      final formation = PaidFormation.fromMap(<String, dynamic>{
        'id': 'formation-2',
        'title': 'Irrigation',
        'description': 'Vidéos pratiques',
        'format': 'video',
        'videoPrice': 7000,
        'hasVideoAccess': false,
        'videos': [
          {
            'id': 'video-1',
            'title': 'Introduction',
            'orderIndex': 0,
            'isFree': true,
            'locked': false,
            'videoUrl': '/api/formations/files/one.mp4',
          },
          {
            'id': 'video-2',
            'title': 'Chapitre 2',
            'orderIndex': 1,
            'isFree': false,
            'locked': true,
          },
        ],
      });

      expect(formation.isVideo, isTrue);
      expect(formation.price, 7000);
      expect(formation.videos, hasLength(2));
      expect(formation.videos.first.isFree, isTrue);
      expect(formation.videos.first.locked, isFalse);
      expect(formation.videos.last.locked, isTrue);
      expect(formation.videos.last.videoUrl, isNull);
    });

    test('removes signed query strings when editing private files', () {
      expect(
        stripSignedQuery('/api/formations/files/a.pdf?exp=1&sig=abc'),
        '/api/formations/files/a.pdf',
      );
      expect(stripSignedQuery(null), '');
    });
  });

  group('FormationPurchase', () {
    test('parses a completed Wave purchase', () {
      final purchase = FormationPurchase.fromMap(<String, dynamic>{
        'id': 'purchase-1',
        'user_id': 'user-1',
        'user_name': 'Awa',
        'formation_id': 'formation-1',
        'formation_title': 'Production du maïs',
        'access_type': 'pdf',
        'amount': 5000,
        'method': 'wave',
        'status': 'completed',
        'reference': 'AGM-F-TEST',
        'created_at': '2026-12-04T12:00:00Z',
      });

      expect(purchase.method.name, 'wave');
      expect(purchase.status.name, 'completed');
      expect(purchase.accessType, 'pdf');
      expect(purchase.formattedAmount, '5000 FCFA');
    });
  });
}
