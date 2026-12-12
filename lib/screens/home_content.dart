import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../models/opportunity.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'profile_screen.dart';
import 'opportunities_list_screen.dart';
import '../l10n/app_localizations.dart';

/// Home/Dashboard screen content for use inside MainNavigation
class HomeScreenContent extends StatelessWidget {
  final void Function(int, {String? query}) onNavigate;

  const HomeScreenContent({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final User? user = ApiService().currentUser;

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with gradient
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primaryMedium],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.hello,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.white.withAlpha(230),
                              ),
                            ),
                            Text(
                              user?.name ?? l10n.user,
                              style: AppTextStyles.h2.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute<dynamic>(
                                builder: (context) => const ProfileScreen(),
                              ),
                            );
                          },
                          child: CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.white.withAlpha(51),
                             backgroundImage:
                                 user?.avatarUrl != null &&
                                     user!.avatarUrl!.isNotEmpty
                                 ? CachedNetworkImageProvider(
                                     ApiService().absoluteUrl(
                                       user.avatarUrl!,
                                     ),
                                   )
                                 : null,
                            child:
                                user?.avatarUrl == null ||
                                    user!.avatarUrl!.isEmpty
                                ? const Icon(
                                    Icons.person,
                                    color: AppColors.white,
                                    size: 28,
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Search Bar
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        onSubmitted: (value) {
                          if (value.trim().isNotEmpty) {
                            onNavigate(1, query: value.trim());
                          }
                        },
                        decoration: InputDecoration(
                          hintText: l10n.searchOpportunity,
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: AppColors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Conteneur apprentissage / historique
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: InkWell(
                onTap: () => onNavigate(2),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primaryLight.withAlpha(60)),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.accentOrange.withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.school, color: AppColors.accentOrange),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Mes formations en ligne', style: AppTextStyles.bodyBold),
                            const SizedBox(height: 2),
                            Text(
                              'Continuez votre apprentissage et consultez votre historique.',
                              style: AppTextStyles.small.copyWith(color: AppColors.grayMedium),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.grayMedium),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Statistics Section
            FutureBuilder<Map<String, dynamic>>(
              future: ApiService().getStats(),
              builder: (context, statsSnapshot) {
                final stats = statsSnapshot.data ?? {};

                final jobCount = ApiService.getStatValue(
                  stats,
                  'emploi',
                  0,
                );
                final trainingCount = ApiService.getStatValue(
                  stats,
                  'formation',
                  0,
                );
                final equipCount = ApiService.getStatValue(
                  stats,
                  'materiel',
                  0,
                );
                final marketCount = ApiService.getStatValue(
                  stats,
                  'marche',
                  0,
                );

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(l10n.trends, style: AppTextStyles.h3),
                          TextButton(
                            onPressed: () {
                              // « Voir tout » → la liste complète des annonces
                              Navigator.push(
                                context,
                                MaterialPageRoute<dynamic>(
                                  builder: (context) =>
                                      const OpportunitiesListScreen(),
                                ),
                              );
                            },
                            child: Text(l10n.viewAll),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GridView.count(
                        crossAxisCount: 1,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 0,
                        childAspectRatio: 4.2,
                        children: [
                          _StatCard(
                            icon: '💼',
                            title: l10n.employment,
                            count: jobCount.toString(),
                            color: AppColors.accentOrange,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<dynamic>(
                                  builder: (context) =>
                                      const OpportunitiesListScreen(
                                    initialType: OpportunityType.emploi,
                                  ),
                                ),
                              );
                            },
                          ),
                          _StatCard(
                            icon: '🎓',
                            title: 'Offres formation',
                            count: trainingCount.toString(),
                            color: AppColors.primaryMedium,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<dynamic>(
                                  builder: (context) =>
                                      const OpportunitiesListScreen(
                                    initialType: OpportunityType.formation,
                                  ),
                                ),
                              );
                            },
                          ),
                          _StatCard(
                            icon: '🛒',
                            title: l10n.market,
                            count: marketCount.toString(),
                            color: AppColors.primaryLight,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<dynamic>(
                                  builder: (context) =>
                                      const OpportunitiesListScreen(
                                    initialType: OpportunityType.marche,
                                  ),
                                ),
                              );
                            },
                          ),
                          _StatCard(
                            icon: '🚜',
                            title: l10n.equipment,
                            count: equipCount.toString(),
                            color: AppColors.primaryMedium,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<dynamic>(
                                  builder: (context) =>
                                      const OpportunitiesListScreen(
                                    initialType: OpportunityType.materiel,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 100), // Bottom nav space
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String icon;
  final String title;
  final String count;
  final Color color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.count,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 1,
      shadowColor: Colors.black.withAlpha(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withAlpha(35)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(child: Text(icon, style: const TextStyle(fontSize: 22))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withAlpha(20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  count,
                  style: AppTextStyles.bodyBold.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
