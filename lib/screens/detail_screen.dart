import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../models/opportunity.dart';
import '../widgets/custom_button.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import '../l10n/app_localizations.dart';
import 'payment_screen.dart';

class DetailScreen extends StatefulWidget {
  final Opportunity opportunity;

  const DetailScreen({super.key, required this.opportunity});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  bool _isBookmarked = false;
  int _quantity = 1;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadBookmarkStatus();
  }

  Future<void> _openGoogleForm(String url) async {
    final uri = Uri.parse(url);
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Impossible d\'ouvrir le formulaire: $url'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible d\'ouvrir le formulaire: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Widget _buildApplicationAction(Opportunity opp, AppLocalizations l10n) {
    final formUrl = opp.type == OpportunityType.emploi
        ? opp.normalizedGoogleFormUrl
        : null;

    if (formUrl != null) {
      return CustomButton(
        text: 'Remplir le formulaire',
        type: ButtonType.primary,
        isFullWidth: true,
        icon: Icons.assignment,
        onPressed: () => _openGoogleForm(formUrl),
      );
    }

    return CustomButton(
      text: opp.type == OpportunityType.formation
          ? l10n.registerFree
          : l10n.apply,
      type: ButtonType.primary,
      isFullWidth: true,
      icon: Icons.send,
      onPressed: () async {
        final user = ApiService().currentUser;
        if (user == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.loginToApply),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        try {
          await ApiService().applyToTraining(user, opp);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.applySuccess),
                backgroundColor: AppColors.success,
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.applyError),
                backgroundColor: AppColors.error,
              ),
            );
          }
        }
      },
    );
  }

  void _openPayment(
    Opportunity opp,
    String mode,
    AppLocalizations l10n, {
    int quantity = 1,
  }) {
    final user = ApiService().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.loginToPay),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PaymentScreen(
          opportunity: opp,
          initialMode: mode,
          initialQuantity: quantity,
        ),
      ),
    );
  }

  String _formatAmount(double amount) => '${amount.toStringAsFixed(0)} FCFA';

  double get _totalPrice =>
      (widget.opportunity.price ?? 0) * _quantity;

  Future<void> _loadBookmarkStatus() async {
    final userId = ApiService().currentUser?.id;
    if (userId != null) {
      final bookmarked = await ApiService().isBookmarked(
        widget.opportunity.id,
      );
      if (mounted) {
        setState(() => _isBookmarked = bookmarked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final opp = widget.opportunity;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      l10n.opportunityDetails,
                      style: AppTextStyles.h3,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: _isBookmarked ? AppColors.accentOrange : null,
                    ),
                    onPressed: () async {
                      final user = ApiService().currentUser;
                      if (user == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.loginToFavorites),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }
                      await ApiService().toggleBookmark(
                        opp.id,
                      );
                      await _loadBookmarkStatus();
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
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
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: AppColors.cream,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: Text(
                                opp.type.emoji,
                                style: const TextStyle(fontSize: 48),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            opp.title,
                            style: AppTextStyles.h2,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            opp.organization,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.primaryLight,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _InfoRow(
                      icon: Icons.location_on,
                      label: l10n.location,
                      value: opp.location,
                    ),
                    if (opp.isPayable)
                      _InfoRow(
                        icon: Icons.payments,
                        label: l10n.price,
                        value: opp.canBuy && opp.canRent
                            ? '${opp.formattedPrice} · ${l10n.both}'
                            : '${opp.formattedPrice} · ${opp.canBuy ? l10n.buy : l10n.rent}',
                      ),
                    if (opp.isPayable)
                      _InfoRow(
                        icon: Icons.inventory_2,
                        label: l10n.availableStock,
                        value: '${opp.availableQuantity}',
                      ),
                    if (opp.type == OpportunityType.marche && !opp.isPayable)
                      _InfoRow(
                        icon: Icons.payments,
                        label: l10n.price,
                        value: l10n.priceUnavailable,
                      ),
                    if (opp.type == OpportunityType.formation)
                      _InfoRow(
                        icon: Icons.card_giftcard,
                        label: l10n.price,
                        value: l10n.free,
                      ),
                    _InfoRow(
                      icon: Icons.category,
                      label: l10n.type,
                      value: opp.type.displayName,
                    ),
                    const SizedBox(height: 16),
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
                          Text(l10n.contactDirect, style: AppTextStyles.bodyBold),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    final phone = opp.phoneNumber ?? '70123456';
                                    final url = Uri.parse('tel:$phone');
                                    if (await canLaunchUrl(url)) {
                                      await launchUrl(url);
                                    }
                                  },
                                  icon: const Icon(Icons.phone),
                                  label: Text(l10n.call),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryDark,
                                    foregroundColor: AppColors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    final whatsapp = opp.whatsappNumber ?? '70123456';
                                    final url = Uri.parse('https://wa.me/226$whatsapp');
                                    if (await canLaunchUrl(url)) {
                                      await launchUrl(url, mode: LaunchMode.externalApplication);
                                    }
                                  },
                                  icon: const Icon(Icons.chat),
                                  label: Text(l10n.whatsapp),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF25D366),
                                    foregroundColor: AppColors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(l10n.description, style: AppTextStyles.h3),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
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
                      child: Text(opp.description, style: AppTextStyles.body),
                    ),
                    if (opp.isPayable) ...[
                      const SizedBox(height: 16),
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
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.quantity,
                                    style: AppTextStyles.bodyBold,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${l10n.stock}: ${opp.availableQuantity}',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: _quantity > 1
                                  ? () => setState(() => _quantity--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text(
                              '$_quantity',
                              style: AppTextStyles.h3,
                            ),
                            IconButton(
                              onPressed: _quantity < opp.availableQuantity
                                  ? () => setState(() => _quantity++)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (opp.requirements.isNotEmpty) ...[
                      Text(l10n.requirements, style: AppTextStyles.h3),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(20),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: opp.requirements
                              .map((req) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('• ', style: TextStyle(fontSize: 18)),
                                        Expanded(child: Text(req, style: AppTextStyles.body)),
                                      ],
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (opp.skills.isNotEmpty) ...[
                      Text(l10n.skills, style: AppTextStyles.h3),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: opp.skills
                            .map((skill) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight.withAlpha(26),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.primaryLight, width: 1),
                                  ),
                                  child: Text(
                                    skill,
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (opp.allImageUrls.isNotEmpty) ...[
                      Text(l10n.illustrativeImage, style: AppTextStyles.h3),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 220,
                        child: PageView.builder(
                          itemCount: opp.allImageUrls.length,
                          onPageChanged: (index) {
                            setState(() => _currentImageIndex = index);
                          },
                          itemBuilder: (context, index) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: CachedNetworkImage(
                                imageUrl: ApiService().absoluteUrl(
                                  opp.allImageUrls[index],
                                ),
                                height: 220,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  height: 220,
                                  color: AppColors.grayLight,
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  height: 220,
                                  color: AppColors.grayLight,
                                  child: const Icon(Icons.broken_image, size: 50),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      if (opp.allImageUrls.length > 1) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            opp.allImageUrls.length,
                            (index) => Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: index == _currentImageIndex
                                    ? AppColors.primaryLight
                                    : AppColors.grayLight,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                    if ((opp.type != OpportunityType.emploi &&
                            opp.videoUrl != null &&
                            opp.videoUrl!.isNotEmpty) ||
                        (opp.pdfUrl != null && opp.pdfUrl!.isNotEmpty) ||
                        (opp.type != OpportunityType.emploi &&
                            opp.pptUrl != null &&
                            opp.pptUrl!.isNotEmpty)) ...[
                      Text(l10n.documentsTutorials, style: AppTextStyles.h3),
                      const SizedBox(height: 12),
                      if (opp.type != OpportunityType.emploi &&
                          opp.videoUrl != null &&
                          opp.videoUrl!.isNotEmpty)
                        _buildAttachmentTile(Icons.play_circle_fill, l10n.watchVideo, AppColors.error, opp.videoUrl),
                      if (opp.pdfUrl != null && opp.pdfUrl!.isNotEmpty)
                        _buildAttachmentTile(Icons.picture_as_pdf, l10n.openPdf, AppColors.primaryDark, opp.pdfUrl),
                      if (opp.type != OpportunityType.emploi &&
                          opp.pptUrl != null &&
                          opp.pptUrl!.isNotEmpty)
                        _buildAttachmentTile(Icons.present_to_all, l10n.viewPresentation, AppColors.info, opp.pptUrl),
                      const SizedBox(height: 24),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: opp.type == OpportunityType.marche && !opp.isPayable
                ? CustomButton(
                    text: l10n.priceUnavailable,
                    type: ButtonType.primary,
                    isFullWidth: true,
                    icon: Icons.hourglass_empty,
                    onPressed: null,
                  )
                : opp.isPayable
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (opp.isOutOfStock)
                        CustomButton(
                          text: l10n.outOfStock,
                          type: ButtonType.primary,
                          isFullWidth: true,
                          icon: Icons.remove_shopping_cart,
                          onPressed: null,
                        )
                      else ...[
                        if (opp.canBuy)
                          CustomButton(
                            text:
                                '${l10n.buy} · ${_formatAmount(_totalPrice)}${_quantity > 1 ? ' ($_quantity)' : ''}',
                            type: ButtonType.primary,
                            isFullWidth: true,
                            icon: Icons.shopping_cart,
                            onPressed: () => _openPayment(
                              opp,
                              'achat',
                              l10n,
                              quantity: _quantity,
                            ),
                          ),
                        if (opp.canBuy && opp.canRent) const SizedBox(height: 8),
                        if (opp.canRent)
                          CustomButton(
                            text:
                                '${l10n.rent} · ${_formatAmount(_totalPrice)}',
                            type: opp.canBuy
                                ? ButtonType.secondary
                                : ButtonType.primary,
                            isFullWidth: true,
                            icon: Icons.calendar_month,
                            onPressed: () => _openPayment(
                              opp,
                              'location',
                              l10n,
                              quantity: _quantity,
                            ),
                          ),
                        const SizedBox(height: 8),
                        CustomButton(
                          text: l10n.addToCart,
                          type: ButtonType.secondary,
                          isFullWidth: true,
                          icon: Icons.add_shopping_cart,
                          onPressed: () {
                            CartService.instance.add(opp);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.addedToCart),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  )
              : _buildApplicationAction(opp, l10n),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentTile(IconData icon, String title, Color color, String? url) {
    return Card(
      elevation: 0,
      color: color.withAlpha(26),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        trailing: Icon(Icons.open_in_new, color: color, size: 18),
        onTap: () async {
          if (url != null && url.isNotEmpty) {
            final uri = Uri.parse(ApiService().absoluteUrl(url));
            try {
              final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
              if (!ok && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Impossible d\'ouvrir: $url'), backgroundColor: AppColors.error),
                );
              }
            } catch (e) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Impossible d\'ouvrir: $e'), backgroundColor: AppColors.error),
              );
            }
          }
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryLight, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.small.copyWith(color: AppColors.grayDark)),
                const SizedBox(height: 4),
                Text(value, style: AppTextStyles.bodyBold),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
