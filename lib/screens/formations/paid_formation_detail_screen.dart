import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../l10n/app_localizations.dart';
import '../../models/paid_formation.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';
import 'formation_payment_screen.dart';
import 'formation_quiz_screen.dart';

/// Détail d'une formation premium : résumé PDF gratuit ou première vidéo
/// gratuite, puis achat séparé de l'accès complet.
class PaidFormationDetailScreen extends StatefulWidget {
  final PaidFormation formation;

  const PaidFormationDetailScreen({super.key, required this.formation});

  @override
  State<PaidFormationDetailScreen> createState() =>
      _PaidFormationDetailScreenState();
}

class _PaidFormationDetailScreenState extends State<PaidFormationDetailScreen> {
  PaidFormation? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await ApiService().getPaidFormationDetail(
        widget.formation.id,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _openUrl(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.parse(ApiService().absoluteUrl(url));
    try {
      var ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        ok = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'ouvrir le contenu'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'ouvrir le contenu'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _buy(String accessType) async {
    final l10n = AppLocalizations.of(context)!;
    if (ApiService().currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.loginToPay),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    final detail = _detail;
    if (detail == null) return;
    final purchased = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => FormationPaymentScreen(
          formation: detail,
          accessType: accessType,
        ),
      ),
    );
    if (!mounted) return;
    if (purchased == true) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.accessGranted),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  void _showLockedDialog() {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.lock, color: AppColors.warning),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.lockedContent)),
          ],
        ),
        content: Text(l10n.contentLockedHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _buy('video');
            },
            child: Text(l10n.buyVideoAccess),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final formation = _detail ?? widget.formation;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text(
          formation.isPdf ? l10n.pdfFormat : l10n.videoFormat,
        ),
        backgroundColor: AppColors.white,
        actions: [
          if (formation.hasAccess)
            IconButton(
              icon: const Icon(Icons.quiz_outlined),
              tooltip: 'Quiz / Certificat',
              onPressed: () {
                Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => FormationQuizScreen(
                      formationId: formation.id,
                      formationTitle: formation.title,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off,
                          size: 48,
                          color: AppColors.grayMedium,
                        ),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        CustomButton(
                          text: l10n.retry,
                          onPressed: _load,
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (formation.coverImageUrl != null &&
                          formation.coverImageUrl!.isNotEmpty) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: CachedNetworkImage(
                            imageUrl: ApiService().absoluteUrl(
                              formation.coverImageUrl!,
                            ),
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              height: 200,
                              color: AppColors.grayLight,
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              height: 200,
                              color: AppColors.grayLight,
                              child: const Icon(Icons.broken_image, size: 48),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: (formation.isPdf
                                      ? AppColors.accentOrange
                                      : AppColors.info)
                                  .withAlpha(26),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  formation.isPdf
                                      ? Icons.picture_as_pdf
                                      : Icons.play_circle,
                                  size: 18,
                                  color: formation.isPdf
                                      ? AppColors.accentOrange
                                      : AppColors.info,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  formation.isPdf
                                      ? l10n.pdfFormat
                                      : l10n.videoFormat,
                                  style: AppTextStyles.caption.copyWith(
                                    color: formation.isPdf
                                        ? AppColors.accentOrange
                                        : AppColors.info,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          if (formation.hasAccess)
                            Row(
                              children: [
                                const Icon(
                                  Icons.verified,
                                  color: AppColors.success,
                                  size: 20,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.unlockedContent,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (formation.hasAccess) ...[
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push<void>(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => FormationQuizScreen(
                                    formationId: formation.id,
                                    formationTitle: formation.title,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.quiz_outlined),
                            label: const Text('Quiz / Certificat'),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(formation.title, style: AppTextStyles.h2),
                      const SizedBox(height: 8),
                      Text(
                        formation.description,
                        style: AppTextStyles.body,
                      ),
                      const SizedBox(height: 20),
                      if (formation.isPdf) ...[
                        Text(l10n.pdfSummary, style: AppTextStyles.h3),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.grayLight),
                          ),
                          child: Text(
                            (formation.pdfSummary ?? '').isEmpty
                                ? '—'
                                : formation.pdfSummary!,
                            style: AppTextStyles.body,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (formation.hasPdfAccess)
                          CustomButton(
                            text: l10n.openPdf,
                            type: ButtonType.primary,
                            isFullWidth: true,
                            icon: Icons.picture_as_pdf,
                            onPressed: () => _openUrl(formation.pdfUrl),
                          )
                        else
                          _buildPurchaseCard(
                            l10n,
                            accessType: 'pdf',
                            label: l10n.buyPdfAccess,
                            price: formation.pdfPrice,
                          ),
                      ] else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.videos, style: AppTextStyles.h3),
                            Text(
                              '${formation.videos.length}',
                              style: AppTextStyles.h3.copyWith(
                                color: AppColors.info,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (formation.videos.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              l10n.noPremiumFormations,
                              style: AppTextStyles.caption,
                            ),
                          )
                        else
                          for (var i = 0; i < formation.videos.length; i++)
                            _buildVideoTile(
                              l10n,
                              formation.videos[i],
                              i + 1,
                            ),
                        const SizedBox(height: 16),
                        if (!formation.hasVideoAccess)
                          _buildPurchaseCard(
                            l10n,
                            accessType: 'video',
                            label: l10n.buyVideoAccess,
                            price: formation.videoPrice,
                          ),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildPurchaseCard(
    AppLocalizations l10n, {
    required String accessType,
    required String label,
    required double? price,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryLight.withAlpha(80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock, color: AppColors.warning, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.contentLockedHint,
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.price, style: AppTextStyles.caption),
              Text(
                price == null ? '—' : '${price.toStringAsFixed(0)} FCFA',
                style: AppTextStyles.h3.copyWith(color: AppColors.success),
              ),
            ],
          ),
          const SizedBox(height: 12),
          CustomButton(
            text: label,
            type: ButtonType.primary,
            isFullWidth: true,
            icon: Icons.shopping_cart,
            onPressed: () => _buy(accessType),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoTile(
    AppLocalizations l10n,
    FormationVideo video,
    int number,
  ) {
    final locked = video.locked;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      color: AppColors.white,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: locked
              ? AppColors.grayLight
              : AppColors.info.withAlpha(26),
          child: Icon(
            locked ? Icons.lock : Icons.play_arrow,
            color: locked ? AppColors.grayDark : AppColors.info,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                '$number. ${video.title}',
                style: AppTextStyles.bodyBold,
              ),
            ),
            if (video.isFree)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.success.withAlpha(26),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  l10n.freePreview,
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: video.description.isEmpty
            ? null
            : Text(
                video.description,
                style: AppTextStyles.caption,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
        trailing: Icon(
          locked ? Icons.lock_outline : Icons.open_in_new,
          color: locked ? AppColors.grayDark : AppColors.info,
          size: 20,
        ),
        onTap: locked
            ? _showLockedDialog
            : () => _openUrl(video.videoUrl),
      ),
    );
  }
}
