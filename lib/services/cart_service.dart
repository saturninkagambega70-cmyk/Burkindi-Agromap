import 'package:flutter/foundation.dart';
import '../models/opportunity.dart';

/// Article du panier : une annonce + mode (achat/location) + quantité + durée.
class CartItem {
  final Opportunity opportunity;
  final String mode; // 'achat' | 'location'
  final int quantity;
  final int durationDays; // utilisé seulement en location

  const CartItem({
    required this.opportunity,
    required this.mode,
    required this.quantity,
    this.durationDays = 1,
  });

  String get key => '${opportunity.id}|$mode';

  double get unitPrice => opportunity.price ?? 0;
  double get amount =>
      unitPrice * quantity * (mode == 'location' ? durationDays : 1);

  CartItem copyWith({int? quantity, int? durationDays, String? mode}) {
    return CartItem(
      opportunity: opportunity,
      mode: mode ?? this.mode,
      quantity: quantity ?? this.quantity,
      durationDays: durationDays ?? this.durationDays,
    );
  }

  Map<String, dynamic> toOrderItem() => {
        'opportunityId': opportunity.id,
        'mode': mode,
        'quantity': quantity,
        'durationDays': mode == 'location' ? durationDays : null,
      };
}

/// Panier en mémoire (session). Les articles sont envoyés au backend à la
/// commande via POST /api/orders.
class CartService extends ChangeNotifier {
  CartService._();
  static final CartService instance = CartService._();

  final List<CartItem> _items = [];
  List<CartItem> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get isEmpty => _items.isEmpty;
  double get total => _items.fold(0.0, (sum, i) => sum + i.amount);

  /// Ajoute une annonce au panier. Si elle y est déjà (même mode), incrémente
  /// la quantité dans la limite du stock.
  void add(Opportunity opp, {String? mode}) {
    if (!opp.isPayable || opp.isOutOfStock) return;
    final resolvedMode = mode ?? opp.defaultMaterialMode;
    final index = _items.indexWhere(
      (i) => i.opportunity.id == opp.id && i.mode == resolvedMode,
    );
    if (index >= 0) {
      final current = _items[index];
      final maxQty = opp.availableQuantity;
      if (current.quantity < maxQty) {
        _items[index] = current.copyWith(quantity: current.quantity + 1);
      }
    } else {
      _items.add(CartItem(
        opportunity: opp,
        mode: resolvedMode,
        quantity: 1,
      ));
    }
    notifyListeners();
  }

  void updateQuantity(String key, int quantity) {
    final index = _items.indexWhere((i) => i.key == key);
    if (index < 0) return;
    final item = _items[index];
    if (quantity <= 0) {
      _items.removeAt(index);
    } else {
      final maxQty = item.opportunity.availableQuantity;
      _items[index] = item.copyWith(quantity: quantity.clamp(1, maxQty));
    }
    notifyListeners();
  }

  void updateDuration(String key, int days) {
    final index = _items.indexWhere((i) => i.key == key);
    if (index < 0) return;
    _items[index] = _items[index].copyWith(durationDays: days.clamp(1, 365));
    notifyListeners();
  }

  void remove(String key) {
    _items.removeWhere((i) => i.key == key);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
