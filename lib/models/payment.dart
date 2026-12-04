enum PaymentMethod {
  orangeMoney,
  moovMoney,
  wave,
  card,
}

extension PaymentMethodExtension on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.orangeMoney:
        return 'Orange Money';
      case PaymentMethod.moovMoney:
        return 'Moov Money';
      case PaymentMethod.wave:
        return 'Wave';
      case PaymentMethod.card:
        return 'Carte bancaire';
    }
  }

  String get emoji {
    switch (this) {
      case PaymentMethod.orangeMoney:
        return '🟠';
      case PaymentMethod.moovMoney:
        return '🔵';
      case PaymentMethod.wave:
        return '🌊';
      case PaymentMethod.card:
        return '💳';
    }
  }

  bool get isMobileMoney => this != PaymentMethod.card;

  /// Value expected by the backend API.
  String get apiValue {
    switch (this) {
      case PaymentMethod.orangeMoney:
        return 'orange_money';
      case PaymentMethod.moovMoney:
        return 'moov_money';
      case PaymentMethod.wave:
        return 'wave';
      case PaymentMethod.card:
        return 'card';
    }
  }

  static PaymentMethod fromString(String? value) {
    switch (value) {
      case 'orange_money':
        return PaymentMethod.orangeMoney;
      case 'moov_money':
        return PaymentMethod.moovMoney;
      case 'wave':
        return PaymentMethod.wave;
      default:
        return PaymentMethod.values.firstWhere(
          (e) => e.name == value,
          orElse: () => PaymentMethod.orangeMoney,
        );
    }
  }
}

enum PaymentStatus {
  pending,
  processing,
  completed,
  failed,
}

extension PaymentStatusExtension on PaymentStatus {
  String get displayName {
    switch (this) {
      case PaymentStatus.pending:
        return 'En attente';
      case PaymentStatus.processing:
        return 'En cours';
      case PaymentStatus.completed:
        return 'Terminé';
      case PaymentStatus.failed:
        return 'Échoué';
    }
  }

  static PaymentStatus fromString(String? value) {
    return PaymentStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PaymentStatus.pending,
    );
  }
}

class Payment {
  final String id;
  final String userId;
  final String userName;
  final String opportunityId;
  final String opportunityTitle;
  final double amount;
  final int quantity;
  final PaymentMethod method;
  final String? mode;
  final PaymentStatus status;
  final String reference;
  final String? providerReference;
  final String? checkoutUrl;
  final String? phone;
  final DateTime createdAt;

  Payment({
    required this.id,
    required this.userId,
    required this.userName,
    required this.opportunityId,
    required this.opportunityTitle,
    required this.amount,
    this.quantity = 1,
    required this.method,
    this.mode,
    this.status = PaymentStatus.pending,
    required this.reference,
    this.providerReference,
    this.checkoutUrl,
    this.phone,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get formattedAmount => '${amount.toStringAsFixed(0)} FCFA';

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'] as String? ?? '',
      userId: map['user_id'] as String? ?? '',
      userName: map['user_name'] as String? ?? 'Utilisateur',
      opportunityId: map['opportunity_id'] as String? ?? '',
      opportunityTitle: map['opportunity_title'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      method: PaymentMethodExtension.fromString(map['method'] as String?),
      mode: map['mode'] as String?,
      status: PaymentStatusExtension.fromString(map['status'] as String?),
      reference: map['reference'] as String? ?? '',
      providerReference: map['provider_reference'] as String?,
      checkoutUrl: map['checkout_url'] as String?,
      phone: map['phone'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
    );
  }
}
