import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../l10n/app_localizations.dart';
import '../../models/paid_formation.dart';
import '../../models/payment.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';

/// Paiement d'un accès PDF ou vidéo à une formation premium.
class FormationPaymentScreen extends StatefulWidget {
  final PaidFormation formation;
  final String accessType;

  const FormationPaymentScreen({
    super.key,
    required this.formation,
    required this.accessType,
  });

  @override
  State<FormationPaymentScreen> createState() => _FormationPaymentScreenState();
}

class _FormationPaymentScreenState extends State<FormationPaymentScreen> {
  PaymentMethod _method = PaymentMethod.orangeMoney;
  bool _isDemo = true;
  bool _isLoading = false;
  final TextEditingController _phoneController = TextEditingController();

  bool get _isPdf => widget.accessType == 'pdf';

  double get _amount =>
      (_isPdf ? widget.formation.pdfPrice : widget.formation.videoPrice) ?? 0;

  String get _accessLabel =>
      _isPdf ? 'PDF' : 'Vidéo';

  @override
  void initState() {
    super.initState();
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
    if (ApiService().currentUser == null) {
      _showMessage(l10n.loginToPay, AppColors.error);
      return;
    }
    if (_method.isMobileMoney && _phoneController.text.trim().isEmpty) {
      _showMessage(l10n.paymentPhone, AppColors.error);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final purchase = await ApiService().purchaseFormation(
        widget.formation,
        accessType: widget.accessType,
        method: _method,
        phone: _phoneController.text.trim(),
      );
      if (!mounted) return;
      await _showReceipt(purchase, l10n);
      if (!mounted) return;
      if (purchase.status == PaymentStatus.completed) {
        Navigator.pop(context, true);
      }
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

  Future<void> _showReceipt(
    FormationPurchase purchase,
    AppLocalizations l10n,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              purchase.status == PaymentStatus.completed
                  ? Icons.check_circle
                  : Icons.schedule,
              color: purchase.status == PaymentStatus.completed
                  ? AppColors.success
                  : AppColors.warning,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.paymentSuccess)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _receiptRow(l10n.paymentReference, purchase.reference),
              _receiptRow(l10n.amount, purchase.formattedAmount),
              _receiptRow(l10n.paymentMethod, purchase.method.displayName),
              _receiptRow(l10n.paymentStatus, purchase.status.displayName),
              if (_isDemo) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.paymentDemoNotice,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ],
              if (purchase.checkoutUrl != null &&
                  purchase.checkoutUrl!.isNotEmpty) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(purchase.checkoutUrl!);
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
        title: Text(l10n.payment),
        backgroundColor: AppColors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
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
                      Text(
                        widget.formation.isPdf ? '📄' : '🎬',
                        style: const TextStyle(fontSize: 32),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.formation.title,
                          style: AppTextStyles.h3,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.content, style: AppTextStyles.caption),
                      Text(
                        _accessLabel,
                        style: AppTextStyles.bodyBold,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.total, style: AppTextStyles.bodyBold),
                      Text(
                        '${_amount.toStringAsFixed(0)} FCFA',
                        style: AppTextStyles.h2.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (_isDemo ? AppColors.warning : AppColors.info)
                    .withAlpha(26),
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
              text: '${l10n.pay} ${_amount.toStringAsFixed(0)} FCFA',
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
}
