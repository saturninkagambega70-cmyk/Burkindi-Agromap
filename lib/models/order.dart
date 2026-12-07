/// Ligne d'une commande (produit marché ou matériel acheté/loué).
class OrderItem {
  final String id;
  final String orderId;
  final String opportunityId;
  final String title;
  final String type;
  final String? mode; // 'achat' | 'location'
  final int quantity;
  final int? durationDays; // jours de location
  final double unitPrice;
  final double amount;

  const OrderItem({
    required this.id,
    required this.orderId,
    required this.opportunityId,
    required this.title,
    required this.type,
    this.mode,
    required this.quantity,
    this.durationDays,
    required this.unitPrice,
    required this.amount,
  });

  String get formattedAmount => '${amount.toStringAsFixed(0)} FCFA';
  String get formattedUnitPrice => '${unitPrice.toStringAsFixed(0)} FCFA';

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: map['id'] as String? ?? '',
      orderId: map['order_id'] as String? ?? '',
      opportunityId: map['opportunity_id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      type: map['type'] as String? ?? '',
      mode: map['mode'] as String?,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      durationDays: (map['duration_days'] as num?)?.toInt(),
      unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 0,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

enum OrderStatus { pending, processing, paid, failed, cancelled }

extension OrderStatusExtension on OrderStatus {
  static OrderStatus fromString(String? value) {
    return OrderStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => OrderStatus.pending,
    );
  }

  String get displayName {
    switch (this) {
      case OrderStatus.pending:
        return 'En attente';
      case OrderStatus.processing:
        return 'En cours';
      case OrderStatus.paid:
        return 'Payée';
      case OrderStatus.failed:
        return 'Échouée';
      case OrderStatus.cancelled:
        return 'Annulée';
    }
  }
}

/// Commande multi-articles (panier) — marché & matériel.
class Order {
  final String id;
  final String userId;
  final String userName;
  final OrderStatus status;
  final double totalAmount;
  final int itemCount;
  final String? method;
  final String? phone;
  final String? reference;
  final String? providerReference;
  final String? checkoutUrl;
  final DateTime? createdAt;
  final List<OrderItem> items;

  const Order({
    required this.id,
    required this.userId,
    required this.userName,
    required this.status,
    required this.totalAmount,
    required this.itemCount,
    this.method,
    this.phone,
    this.reference,
    this.providerReference,
    this.checkoutUrl,
    this.createdAt,
    this.items = const [],
  });

  bool get isPayable =>
      status == OrderStatus.pending || status == OrderStatus.failed;

  String get formattedTotal => '${totalAmount.toStringAsFixed(0)} FCFA';

  factory Order.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    return Order(
      id: map['id'] as String? ?? '',
      userId: map['user_id'] as String? ?? '',
      userName: map['user_name'] as String? ?? '',
      status: OrderStatusExtension.fromString(map['status'] as String?),
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0,
      itemCount: (map['item_count'] as num?)?.toInt() ?? 0,
      method: map['method'] as String?,
      phone: map['phone'] as String?,
      reference: map['reference'] as String?,
      providerReference: map['provider_reference'] as String?,
      checkoutUrl: map['checkout_url'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
      items: rawItems is List
          ? rawItems
              .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList()
          : const [],
    );
  }
}
