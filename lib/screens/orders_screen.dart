import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../l10n/app_localizations.dart';
import '../models/order.dart';
import '../services/api_service.dart';

/// « Mes commandes » : suivi des commandes panier et achats unitaires
/// (marché & matériel), avec leur statut de paiement.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<Order>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService().getMyOrders();
  }

  void _reload() => setState(() {
        _future = ApiService().getMyOrders();
      });

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final d = date.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Color _statusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.paid:
        return AppColors.success;
      case OrderStatus.failed:
      case OrderStatus.cancelled:
        return AppColors.error;
      case OrderStatus.processing:
        return AppColors.warning;
      case OrderStatus.pending:
        return AppColors.grayMedium;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text(l10n.myOrders),
        backgroundColor: AppColors.white,
      ),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryDark),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(l10n.noResults, style: AppTextStyles.caption),
                  TextButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retry),
                  ),
                ],
              ),
            );
          }
          final orders = snapshot.data ?? [];
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.receipt_long_outlined,
                      size: 64, color: AppColors.grayMedium),
                  const SizedBox(height: 12),
                  Text(l10n.noOrders, style: AppTextStyles.caption),
                ],
              ),
            );
          }
          return RefreshIndicator(
            color: AppColors.primaryDark,
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (context, index) =>
                  _orderCard(orders[index], l10n),
            ),
          );
        },
      ),
    );
  }

  Widget _orderCard(Order order, AppLocalizations l10n) {
    final color = _statusColor(order.status);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withAlpha(30),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.shopping_bag_outlined, color: color),
        ),
        title: Text(
          order.reference ?? order.id,
          style: AppTextStyles.bodyBold,
        ),
        subtitle: Text(
          '${_formatDate(order.createdAt)} • ${order.itemCount} ${l10n.items}',
          style: AppTextStyles.caption,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(order.formattedTotal, style: AppTextStyles.bodyBold),
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                order.status.displayName,
                style: AppTextStyles.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        children: [
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: AppTextStyles.body),
                        Text(
                          '${item.quantity} × ${item.formattedUnitPrice}'
                          '${item.mode == 'location' ? ' • ${item.durationDays ?? 1} j' : ''}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  Text(item.formattedAmount,
                      style: AppTextStyles.bodyBold),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
