import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../l10n/app_localizations.dart';
import '../models/payment.dart';
import '../models/order.dart';
import '../models/opportunity.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import '../widgets/custom_button.dart';

/// Panier multi-articles : récapitulatif, quantités, durées de location,
/// puis création de la commande et paiement.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final CartService _cart = CartService.instance;
  PaymentMethod _method = PaymentMethod.orangeMoney;
  final TextEditingController _phoneController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final phone = ApiService().currentUser?.phone;
    if (phone != null && phone.isNotEmpty) {
      _phoneController.text = phone;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String _formatAmount(double amount) => '${amount.toStringAsFixed(0)} FCFA';

  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  Future<void> _checkout() async {
    final l10n = AppLocalizations.of(context)!;
    if (_cart.isEmpty) return;
    final user = ApiService().currentUser;
    if (user == null) {
      _showMessage(l10n.loginToPay, AppColors.error);
      return;
    }
    if (_method.isMobileMoney && _phoneController.text.trim().isEmpty) {
      _showMessage(l10n.paymentPhone, AppColors.error);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final order = await ApiService().createOrder(
        _cart.items.map((i) => i.toOrderItem()).toList(),
      );
      final paid = await ApiService().payOrder(
        order.id,
        method: _method,
        phone: _phoneController.text.trim(),
      );
      if (!mounted) return;
      _cart.clear();
      await _showReceipt(paid, l10n);
    } catch (e) {
      if (mounted) {
        _showMessage(
          '${l10n.paymentError}: ${e.toString().replaceAll('Exception: ', '')}',
          AppColors.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showReceipt(Order order, AppLocalizations l10n) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.success),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.orderConfirmed)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _row(l10n.paymentReference, order.reference ?? order.id),
              _row(l10n.amount, order.formattedTotal),
              _row(l10n.items, '${order.itemCount}'),
              _row(l10n.paymentStatus, order.status.displayName),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: AppTextStyles.caption)),
          Expanded(child: Text(value, style: AppTextStyles.bodyBold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text('${l10n.cart} (${_cart.count})'),
        backgroundColor: AppColors.white,
      ),
      body: AnimatedBuilder(
        animation: _cart,
        builder: (context, _) {
          if (_cart.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_cart_outlined,
                      size: 64, color: AppColors.grayMedium),
                  const SizedBox(height: 12),
                  Text(l10n.cartEmpty, style: AppTextStyles.caption),
                ],
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in _cart.items) _cartItemCard(item, l10n),
                const SizedBox(height: 16),
                _paymentSection(l10n),
                const SizedBox(height: 16),
                CustomButton(
                  text: '${l10n.checkout} — ${_formatAmount(_cart.total)}',
                  icon: Icons.lock,
                  type: ButtonType.primary,
                  isFullWidth: true,
                  isLoading: _isLoading,
                  onPressed: _checkout,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _cartItemCard(CartItem item, AppLocalizations l10n) {
    final opp = item.opportunity;
    final canChooseMode = opp.canBuy && opp.canRent;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(opp.type.emoji, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(opp.title, style: AppTextStyles.bodyBold,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      Text(
                        '${item.unitPrice.toStringAsFixed(0)} FCFA'
                        '${item.mode == 'location' ? ' / jour' : ''}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.error),
                  onPressed: () => _cart.remove(item.key),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                // Mode achat / location
                if (canChooseMode)
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: item.mode,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                      ),
                      items: [
                        if (opp.canRent)
                          DropdownMenuItem(
                              value: 'location', child: Text(l10n.rent)),
                        if (opp.canBuy)
                          DropdownMenuItem(
                              value: 'achat', child: Text(l10n.buy)),
                      ],
                      onChanged: (value) {
                        if (value == null || value == item.mode) return;
                        // Changer de mode = nouvel article distinct.
                        _cart.remove(item.key);
                        _cart.add(opp, mode: value);
                      },
                    ),
                  )
                else
                  Expanded(
                    child: Text(
                      item.mode == 'location' ? l10n.rent : l10n.buy,
                      style: AppTextStyles.bodyBold,
                    ),
                  ),
                // Quantité
                IconButton(
                  onPressed: item.quantity > 1
                      ? () => _cart.updateQuantity(item.key, item.quantity - 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('${item.quantity}', style: AppTextStyles.bodyBold),
                IconButton(
                  onPressed: item.quantity < opp.availableQuantity
                      ? () => _cart.updateQuantity(item.key, item.quantity + 1)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
                // Durée (location uniquement)
                if (item.mode == 'location') ...[
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 110,
                    child: TextFormField(
                      initialValue: '${item.durationDays}',
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: l10n.days,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onChanged: (v) {
                        final days = int.tryParse(v);
                        if (days != null) _cart.updateDuration(item.key, days);
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                _formatAmount(item.amount),
                style: AppTextStyles.bodyBold
                    .copyWith(color: AppColors.primaryDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentSection(AppLocalizations l10n) {
    return Card(
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.paymentMethod, style: AppTextStyles.h3),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final method in PaymentMethod.values
                    .where((m) => m.isMobileMoney))
                  ChoiceChip(
                    label: Text('${method.emoji} ${method.displayName}'),
                    selected: _method == method,
                    selectedColor: AppColors.primaryLight.withAlpha(60),
                    onSelected: (_) => setState(() => _method = method),
                  ),
              ],
            ),
            if (_method.isMobileMoney) ...[
              const SizedBox(height: 8),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.paymentPhone,
                  hintText: l10n.paymentPhoneHint,
                  prefixIcon: const Icon(Icons.phone),
                  filled: true,
                  fillColor: AppColors.cream,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.total, style: AppTextStyles.bodyBold),
                Text(
                  _formatAmount(_cart.total),
                  style: AppTextStyles.h2.copyWith(color: AppColors.success),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
