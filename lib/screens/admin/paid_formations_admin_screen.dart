import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../constants/text_styles.dart';
import '../../l10n/app_localizations.dart';
import '../../models/paid_formation.dart';
import '../../services/api_service.dart';
import 'paid_formation_form_screen.dart';
import 'formation_videos_admin_screen.dart';

/// Gestion admin des formations premium (PDF / vidéo).
class PaidFormationsAdminScreen extends StatefulWidget {
  const PaidFormationsAdminScreen({super.key});

  @override
  State<PaidFormationsAdminScreen> createState() =>
      _PaidFormationsAdminScreenState();
}

class _PaidFormationsAdminScreenState extends State<PaidFormationsAdminScreen> {
  List<PaidFormation> _formations = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final formations = await ApiService().getPaidFormations();
      if (!mounted) return;
      setState(() {
        _formations = formations;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _openForm({PaidFormation? formation}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => PaidFormationFormScreen(formation: formation),
      ),
    );
    if (!mounted) return;
    if (changed == true) await _load();
  }

  Future<void> _openVideos(PaidFormation formation) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => FormationVideosAdminScreen(formation: formation),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _delete(PaidFormation formation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text(
          'Voulez-vous vraiment supprimer « ${formation.title} » ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService().deletePaidFormation(formation.id);
      if (!mounted) return;
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text(l10n.premiumFormations),
        backgroundColor: AppColors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primaryLight,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.add),
        label: Text(l10n.newOpportunity),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _formations.isEmpty
              ? Center(child: Text(l10n.noPremiumFormations))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _formations.length,
                    itemBuilder: (context, index) {
                      final formation = _formations[index];
                      final isPdf = formation.isPdf;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            if (formation.coverImageUrl != null &&
                                formation.coverImageUrl!.isNotEmpty)
                              CachedNetworkImage(
                                imageUrl: ApiService().absoluteUrl(
                                  formation.coverImageUrl!,
                                ),
                                height: 120,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorWidget: (context, url, error) =>
                                    Container(
                                  height: 120,
                                  color: AppColors.grayLight,
                                ),
                              ),
                            ListTile(
                              leading: CircleAvatar(
                                backgroundColor: (isPdf
                                        ? AppColors.accentOrange
                                        : AppColors.info)
                                    .withAlpha(26),
                                child: Icon(
                                  isPdf
                                      ? Icons.picture_as_pdf
                                      : Icons.play_circle,
                                  color: isPdf
                                      ? AppColors.accentOrange
                                      : AppColors.info,
                                ),
                              ),
                              title: Text(
                                formation.title,
                                style: AppTextStyles.bodyBold,
                              ),
                              subtitle: Text(
                                isPdf
                                    ? '${l10n.pdfFormat} • ${formation.formattedPrice ?? ''}'
                                    : '${l10n.videoFormat} • ${formation.videosCount} ${l10n.videos.toLowerCase()} • ${formation.formattedPrice ?? ''}',
                                style: AppTextStyles.caption,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (formation.isVideo)
                                    IconButton(
                                      icon: const Icon(
                                        Icons.video_library,
                                        color: AppColors.info,
                                      ),
                                      tooltip: l10n.videos,
                                      onPressed: () => _openVideos(formation),
                                    ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit,
                                      color: AppColors.info,
                                    ),
                                    onPressed: () =>
                                        _openForm(formation: formation),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      color: AppColors.error,
                                    ),
                                    onPressed: () => _delete(formation),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
