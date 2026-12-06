import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../models/course.dart';
import '../models/paid_formation.dart';
import '../services/api_service.dart';
import '../widgets/course_card.dart';
import '../l10n/app_localizations.dart';
import 'courses/course_detail_screen.dart';
import 'formations/paid_formation_detail_screen.dart';

class TrainingScreenContent extends StatefulWidget {
  final String? initialSearchQuery;
  const TrainingScreenContent({super.key, this.initialSearchQuery});

  @override
  State<TrainingScreenContent> createState() => _TrainingScreenContentState();
}

class _TrainingScreenContentState extends State<TrainingScreenContent> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Column(
        children: [
          // Header
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🎓', style: TextStyle(fontSize: 32)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Formations en ligne', style: AppTextStyles.h2),
                          Text(l10n.developYourSkills, style: AppTextStyles.caption),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.searchTraining,
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: AppColors.grayLight),
                    ),
                    filled: true,
                    fillColor: AppColors.grayLightest,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
              ],
            ),
          ),
          // Stats Banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.accentOrange, Color(0xFFD35400)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatItem(
                  icon: Icons.school,
                  value: '${_courseCount}',
                  label: l10n.statsBannerSessions,
                ),
                _StatItem(
                  icon: Icons.people,
                  value: '500+',
                  label: l10n.statsBannerRegistered,
                ),
                _StatItem(
                  icon: Icons.verified,
                  value: '100%',
                  label: l10n.statsBannerCertified,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.success.withAlpha(18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: const [
                  Icon(Icons.workspace_premium, color: AppColors.success, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Certificat offert à la fin de chaque formation suivie.',
                      style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.programsAvailable, style: AppTextStyles.h3),
                Text(
                  '${_filtered.length + _premiumFiltered.length}',
                  style: AppTextStyles.h3.copyWith(color: AppColors.accentOrange),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : (_filtered.isEmpty && _premiumFiltered.isEmpty)
                ? Center(child: Text(l10n.noResults))
                : RefreshIndicator(
                    onRefresh: _loadCourses,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: _filtered.length +
                          _premiumFiltered.length +
                          (_premiumFiltered.isEmpty ? 0 : 1),
                      itemBuilder: (context, index) {
                        if (_premiumFiltered.isNotEmpty) {
                          if (index == 0) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.workspace_premium,
                                        color: AppColors.accentOrange,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          l10n.premiumFormations,
                                          style: AppTextStyles.h3,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.premiumFormationsSubtitle,
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            );
                          }
                          final premiumIndex = index - 1;
                          if (premiumIndex < _premiumFiltered.length) {
                            final formation = _premiumFiltered[premiumIndex];
                            return _PremiumFormationCard(
                              formation: formation,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<dynamic>(
                                    builder: (context) =>
                                        PaidFormationDetailScreen(
                                      formation: formation,
                                    ),
                                  ),
                                );
                              },
                            );
                          }
                        }

                        final courseIndex = index -
                            (_premiumFiltered.isEmpty
                                ? 0
                                : _premiumFiltered.length + 1);
                        if (courseIndex < 0 || courseIndex >= _filtered.length) {
                          return const SizedBox.shrink();
                        }
                        final course = _filtered[courseIndex];
                        return CourseCard(
                          course: course,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute<dynamic>(
                                builder: (context) =>
                                    CourseDetailScreen(course: course),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  List<Course> _filtered = [];
  List<PaidFormation> _premiumFiltered = [];
  bool _loading = true;

  Future<void> _loadCourses() async {
    setState(() => _loading = true);
    try {
      var premium = <PaidFormation>[];
      try {
        premium = await ApiService().getPaidFormations();
      } catch (_) {}
      if (!mounted) return;
      final query = _searchController.text.toLowerCase();
      final premiumFiltered = query.isEmpty
          ? premium
          : premium
              .where((f) =>
                  f.title.toLowerCase().contains(query) ||
                  f.description.toLowerCase().contains(query) ||
                  (f.pdfSummary ?? '').toLowerCase().contains(query))
              .toList();
      setState(() {
        _filtered = [];
        _premiumFiltered = premiumFiltered;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  int get _courseCount => _premiumFiltered.length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadCourses();
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatItem({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.white, size: 24),
        const SizedBox(height: 4),
        Text(value, style: AppTextStyles.bodyBold.copyWith(color: AppColors.white)),
        Text(label, style: AppTextStyles.small.copyWith(color: AppColors.white)),
      ],
    );
  }
}

class _PremiumFormationCard extends StatelessWidget {
  final PaidFormation formation;
  final VoidCallback onTap;

  const _PremiumFormationCard({
    required this.formation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isPdf = formation.isPdf;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (formation.coverImageUrl != null &&
                formation.coverImageUrl!.isNotEmpty)
              CachedNetworkImage(
                imageUrl: ApiService().absoluteUrl(formation.coverImageUrl!),
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  height: 140,
                  color: AppColors.grayLight,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => Container(
                  height: 140,
                  color: AppColors.grayLight,
                  child: const Icon(Icons.broken_image, size: 40),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (isPdf
                                  ? AppColors.accentOrange
                                  : AppColors.info)
                              .withAlpha(26),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isPdf
                                  ? Icons.picture_as_pdf
                                  : Icons.play_circle,
                              size: 14,
                              color: isPdf
                                  ? AppColors.accentOrange
                                  : AppColors.info,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isPdf ? l10n.pdfFormat : l10n.videoFormat,
                              style: AppTextStyles.small.copyWith(
                                color: isPdf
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
                        const Icon(
                          Icons.verified,
                          color: AppColors.success,
                          size: 18,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    formation.title,
                    style: AppTextStyles.bodyBold,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formation.description,
                    style: AppTextStyles.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        formation.formattedPrice ?? '',
                        style: AppTextStyles.bodyBold.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        isPdf
                            ? l10n.freePreview
                            : '${formation.videosCount} ${l10n.videos.toLowerCase()}',
                        style: AppTextStyles.small.copyWith(
                          color: AppColors.primaryMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
