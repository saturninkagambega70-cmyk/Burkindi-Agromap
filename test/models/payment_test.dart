import 'package:flutter_test/flutter_test.dart';
import 'package:agromap_mobile/models/payment.dart';

void main() {
  group('Payment', () {
    test('should use backend values for payment methods', () {
      expect(PaymentMethod.orangeMoney.apiValue, 'orange_money');
      expect(PaymentMethod.moovMoney.apiValue, 'moov_money');
      expect(PaymentMethod.card.apiValue, 'card');
    });

    test('should parse a payment returned by the API', () {
      final payment = Payment.fromMap(<String, dynamic>{
        'id': 'pay-1',
        'user_id': 'user-1',
        'user_name': 'Ibrahim',
        'opportunity_id': 'opp-3',
        'opportunity_title': 'Tracteur',
        'amount': 25000,
        'method': 'orange_money',
        'mode': 'location',
        'status': 'completed',
        'reference': 'AGM-TEST',
        'created_at': '2026-12-01T12:00:00Z',
      });

      expect(payment.method, PaymentMethod.orangeMoney);
      expect(payment.status, PaymentStatus.completed);
      expect(payment.formattedAmount, '25000 FCFA');
      expect(payment.reference, 'AGM-TEST');
    });
  });
}
