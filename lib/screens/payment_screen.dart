import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../l10n/app_localizations.dart';
import '../models/opportunity.dart';
import '../models/payment.dart';
import '../services/api_service.dart';
import '../widgets/custom_button.dart';

/// Payment screen for paid equipment (achat / location).
/// Jobs and trainings never reach this screen: they are free.
class PaymentScreen extends StatefulWidget {
  final Opportunity opportunity;
  final String? initialMode;
  final int initialQuantity;

  const PaymentScreen({
    super.key,
    required this.opportunity,
    this.initialMode,
    this.initialQuantity = 1,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  PaymentMethod _method = PaymentMethod.orangeMoney;
  late String _mode;
  late int _quantity;
  bool _isDemo = true;
  bool _isLoading = false;

  final TextEditingController _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode ?? widget.opportunity.defaultMaterialMode;
    _quantity = widget.initialQuantity.clamp(
      1,
      widget.opportunity.availableQuantity <= 0
          ? 1
          : widget.opportunity.availableQuantity,
    );
    final phone = ApiService().currentUser?.phone;
    if (phone != null && phone.isNotEmpty) {
      _phoneController.text = phone;
    }
    ApiService().isDemoPayment().then((value) {
      if (mounted) setState(() => _isDemo = value);
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final l10n = AppLocalizations.of(context)!;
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
      final payment = await ApiService().initiatePayment(
        widget.opportunity,
        method: _method,
        mode: _mode,
        phone: _phoneController.text.trim(),
        quantity: _quantity,
      );
      if (!mounted) return;
      await _showReceipt(payment, l10n);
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

  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  String _formatAmount(double amount) => '${amount.toStringAsFixed(0)} FCFA';

  double get _totalAmount =>
      (widget.opportunity.price ?? 0) * _quantity;

  Future<void> _showReceipt(Payment payment, AppLocalizations l10n) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.success),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.paymentSuccess)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _receiptRow(l10n.paymentReference, payment.reference),
              _receiptRow(l10n.amount, payment.formattedAmount),
              if (payment.quantity > 1)
                _receiptRow(l10n.quantity, '${payment.quantity}'),
              _receiptRow(l10n.paymentMethod, payment.method.displayName),
              _receiptRow(l10n.paymentStatus, payment.status.displayName),
              if (_isDemo) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.paymentDemoNotice,
                  style: AppTextStyles.caption.copyWith(color: AppColors.warning),
                ),
              ],
              if (payment.checkoutUrl != null && payment.checkoutUrl!.isNotEmpty) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(payment.checkoutUrl!);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l10n.openPaymentPage),
                ),
              ],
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

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: AppTextStyles.caption),
          ),
          Expanded(
            child: Text(value, style: AppTextStyles.bodyBold),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final opp = widget.opportunity;
    final canChooseMode = opp.canBuy && opp.canRent;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text(l10n.payment),
        backgroundColor: AppColors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _summaryCard(opp, l10n, canChooseMode),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (_isDemo ? AppColors.warning : AppColors.info).withAlpha(26),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: _isDemo ? AppColors.warning : AppColors.info,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isDemo
                          ? l10n.paymentDemoNotice
                          : l10n.paymentLiveNotice,
                      style: AppTextStyles.caption,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.paymentMethod, style: AppTextStyles.h3),
            const SizedBox(height: 8),
            for (final method in PaymentMethod.values)
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                color: AppColors.white,
                child: RadioListTile<PaymentMethod>(
                  value: method,
                  groupValue: _method,
                  activeColor: AppColors.primaryDark,
                  title: Text(
                    '${method.emoji}  ${method.displayName}',
                    style: AppTextStyles.bodyBold,
                  ),
                  onChanged: (value) {
                    if (value != null) setState(() => _method = value);
                  },
                ),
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
                  fillColor: AppColors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(l10n.cardNoData, style: AppTextStyles.caption),
            ],
            const SizedBox(height: 24),
            CustomButton(
              text: '${l10n.pay} ${_formatAmount(_totalAmount)}',
              icon: Icons.payment,
              type: ButtonType.primary,
              isFullWidth: true,
              isLoading: _isLoading,
              onPressed: _pay,
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(
    Opportunity opp,
    AppLocalizations l10n,
    bool canChooseMode,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(opp.type.emoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(opp.title, style: AppTextStyles.h3),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(opp.organization, style: AppTextStyles.caption),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.price, style: AppTextStyles.caption),
              Text(
                opp.formattedPrice ?? '',
                style: AppTextStyles.h3.copyWith(color: AppColors.success),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.quantity, style: AppTextStyles.caption),
              Row(
                children: [
                  IconButton(
                    onPressed: _quantity > 1
                        ? () => setState(() => _quantity--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$_quantity', style: AppTextStyles.h3),
                  IconButton(
                    onPressed: _quantity < opp.availableQuantity
                        ? () => setState(() => _quantity++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.total, style: AppTextStyles.bodyBold),
              Text(
                _formatAmount(_totalAmount),
                style: AppTextStyles.h2.copyWith(color: AppColors.success),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (canChooseMode)
            DropdownButtonFormField<String>(
              initialValue: _mode,
              decoration: InputDecoration(
                labelText: l10n.materialMode,
                filled: true,
                fillColor: AppColors.cream,
              ),
              items: [
                if (opp.canRent)
                  DropdownMenuItem(value: 'location', child: Text(l10n.rent)),
                if (opp.canBuy)
                  DropdownMenuItem(value: 'achat', child: Text(l10n.buy)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _mode = value);
              },
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.materialMode, style: AppTextStyles.caption),
                Text(
                  _mode == 'achat' ? l10n.buy : l10n.rent,
                  style: AppTextStyles.bodyBold,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
