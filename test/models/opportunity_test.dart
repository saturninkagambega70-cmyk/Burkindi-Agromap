import 'package:flutter_test/flutter_test.dart';
import 'package:agromap_mobile/models/opportunity.dart';

void main() {
  group('Opportunity', () {
    test('should create Opportunity from Map without id', () {
      final map = <String, dynamic>{
        'id': 'test-id',
        'title': 'Test Opportunity',
        'description': 'Test Description',
        'location': 'Ouagadougou',
        'organization': 'Test Org',
        'type': 'emploi',
        'requirements': ['Requirement 1'],
        'skills': ['Skill 1'],
        'icon': '💼',
        'latitude': 12.3714,
        'longitude': -1.5197,
        'image_url': 'https://example.com/image.jpg',
      };

      final opportunity = Opportunity.fromMap(map);

      expect(opportunity.id, 'test-id');
      expect(opportunity.title, 'Test Opportunity');
      expect(opportunity.description, 'Test Description');
      expect(opportunity.location, 'Ouagadougou');
      expect(opportunity.organization, 'Test Org');
      expect(opportunity.type, OpportunityType.emploi);
      expect(opportunity.isFree, isTrue);
      expect(opportunity.requirements, ['Requirement 1']);
      expect(opportunity.skills, ['Skill 1']);
      expect(opportunity.latitude, 12.3714);
      expect(opportunity.longitude, -1.5197);
      expect(opportunity.imageUrl, 'https://example.com/image.jpg');
    });

    test('should create Opportunity from Map with type as String', () {
      final map = <String, dynamic>{
        'id': 'test-id',
        'title': 'Test Formation',
        'description': 'Desc',
        'location': 'Loc',
        'organization': 'Org',
        'type': 'formation',
        'requirements': ['Req'],
        'skills': ['Skill'],
        'icon': '🎓',
      };

      final opportunity = Opportunity.fromMap(map);
      expect(opportunity.type, OpportunityType.formation);
    });

    test('should convert Opportunity to Map', () {
      final opportunity = Opportunity(
        id: 'test-id',
        title: 'Test',
        description: 'Desc',
        location: 'Loc',
        organization: 'Org',
        type: OpportunityType.formation,
        requirements: ['Req'],
        skills: ['Skill'],
        icon: '🎓',
      );

      final map = opportunity.toMap();

      expect(map['id'], 'test-id');
      expect(map['title'], 'Test');
      expect(map['description'], 'Desc');
      expect(map['location'], 'Loc');
      expect(map['organization'], 'Org');
      expect(map['type'], 'formation');
      expect(map['requirements'], 'Req');
      expect(map['skills'], 'Skill');
    });

    test('should handle null optional fields', () {
      final map = <String, dynamic>{
        'id': 'test-id',
        'title': 'Test',
        'description': 'Desc',
        'location': 'Loc',
        'organization': 'Org',
        'type': 'emploi',
        'requirements': <String>[],
        'skills': <String>[],
        'icon': '💼',
      };

      final opportunity = Opportunity.fromMap(map);

      expect(opportunity.price, isNull);
      expect(opportunity.objective, isNull);
      expect(opportunity.latitude, isNull);
      expect(opportunity.longitude, isNull);
      expect(opportunity.imageUrl, isNull);
      expect(opportunity.videoUrl, isNull);
      expect(opportunity.pdfUrl, isNull);
      expect(opportunity.pptUrl, isNull);
      expect(opportunity.phoneNumber, isNull);
      expect(opportunity.whatsappNumber, isNull);
    });

    test('should parse requirements from List type', () {
      final map = <String, dynamic>{
        'id': 'test-id',
        'title': 'Test',
        'description': 'Desc',
        'location': 'Loc',
        'organization': 'Org',
        'type': 'emploi',
        'requirements': ['Bac+2 en agronomie', 'Permis B'],
        'skills': ['Agriculture', 'Gestion'],
        'icon': '💼',
      };

      final opportunity = Opportunity.fromMap(map);
      expect(opportunity.requirements, ['Bac+2 en agronomie', 'Permis B']);
      expect(opportunity.skills, ['Agriculture', 'Gestion']);
    });

    test('should read administrator-fixed price for paid equipment', () {
      final opportunity = Opportunity.fromMap(<String, dynamic>{
        'id': 'material-1',
        'title': 'Tracteur',
        'description': 'Location tracteur',
        'location': 'Koudougou',
        'organization': 'Matériel Agricole BF',
        'type': 'materiel',
        'price': 25000,
        'material_mode': 'both',
        'requirements': <String>[],
        'skills': <String>[],
        'icon': '🚜',
      });

      expect(opportunity.isPayable, isTrue);
      expect(opportunity.formattedPrice, '25000 FCFA');
      expect(opportunity.canBuy, isTrue);
      expect(opportunity.canRent, isTrue);
    });

    test('should read objective for NGO projects', () {
      final opportunity = Opportunity.fromMap(<String, dynamic>{
        'id': 'ngo-1',
        'title': 'Projet ONG',
        'description': 'Sécurité alimentaire',
        'location': 'Dori',
        'organization': 'ONG',
        'type': 'ong',
        'objective': 'Améliorer la sécurité alimentaire',
        'requirements': <String>[],
        'skills': <String>[],
        'icon': '🤝',
      });

      expect(opportunity.hasObjective, isTrue);
      expect(opportunity.objective, 'Améliorer la sécurité alimentaire');
      expect(opportunity.isPayable, isFalse);
    });
  });

  group('OpportunityType', () {
    test('should return correct display names', () {
      expect(OpportunityType.emploi.displayName, 'Emploi');
      expect(OpportunityType.formation.displayName, 'Formation');
      expect(OpportunityType.materiel.displayName, 'Matériel');
      expect(OpportunityType.marche.displayName, 'Marché');
      expect(OpportunityType.ong.displayName, 'Projet ONG');
    });

    test('should return correct emojis', () {
      expect(OpportunityType.emploi.emoji, '💼');
      expect(OpportunityType.formation.emoji, '🎓');
      expect(OpportunityType.materiel.emoji, '🚜');
      expect(OpportunityType.marche.emoji, '🛒');
      expect(OpportunityType.ong.emoji, '🤝');
    });
  });
}