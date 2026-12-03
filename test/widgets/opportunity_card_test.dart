import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agromap_mobile/widgets/opportunity_card.dart';
import 'package:agromap_mobile/models/opportunity.dart';

void main() {
  group('OpportunityCard', () {
    late Opportunity testOpportunity;

    setUp(() {
      testOpportunity = Opportunity(
        id: 'test-id',
        title: 'Agricultural Engineer',
        description: 'Test description',
        location: 'Ouagadougou',
        organization: 'AgriCorp',
        type: OpportunityType.emploi,
        requirements: ['Degree in Agriculture'],
        skills: ['Farming', 'Management'],
        icon: '💼',
      );
    });

    testWidgets('should display opportunity title', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpportunityCard(
              opportunity: testOpportunity,
            ),
          ),
        ),
      );

      expect(find.text('Agricultural Engineer'), findsOneWidget);
    });

    testWidgets('should display organization', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpportunityCard(
              opportunity: testOpportunity,
            ),
          ),
        ),
      );

      expect(find.text('AgriCorp'), findsOneWidget);
    });

    testWidgets('should display location', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpportunityCard(
              opportunity: testOpportunity,
            ),
          ),
        ),
      );

      expect(find.text('Ouagadougou'), findsOneWidget);
    });

    testWidgets('should display price for paid equipment', (tester) async {
      final equipment = Opportunity(
        id: 'material-id',
        title: 'Tracteur',
        description: 'Test',
        location: 'Koudougou',
        organization: 'Matériel Agricole BF',
        type: OpportunityType.materiel,
        price: 25000,
        materialMode: 'both',
        requirements: [],
        skills: [],
        icon: '🚜',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpportunityCard(opportunity: equipment),
          ),
        ),
      );

      expect(find.textContaining('25000 FCFA'), findsOneWidget);
    });

    testWidgets('should not display a price for free opportunities', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpportunityCard(opportunity: testOpportunity),
          ),
        ),
      );

      expect(find.textContaining('FCFA'), findsNothing);
    });

    testWidgets('should call onTap when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpportunityCard(
              opportunity: testOpportunity,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(InkWell));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('should display correct emoji for type', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpportunityCard(
              opportunity: testOpportunity,
            ),
          ),
        ),
      );

      expect(find.text('💼'), findsOneWidget);
    });
  });
}
