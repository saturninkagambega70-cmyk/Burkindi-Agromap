import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'profile_screen.dart';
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
                            onPressed: () => onNavigate(1),
                            child: Text(l10n.viewAll),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _StatCard(
                              icon: '💼',
                              title: l10n.employment,
                              count: jobCount.toString(),
                              color: AppColors.accentOrange,
                            ),
                            const SizedBox(width: 12),
                            _StatCard(
                              icon: '🎓',
                              title: l10n.trainings,
                              count: trainingCount.toString(),
                              color: AppColors.primaryMedium,
                            ),
                            const SizedBox(width: 12),
                            _StatCard(
                              icon: '🚜',
                              title: l10n.equipment,
                              count: equipCount.toString(),
                              color:
                                  AppColors.primaryMedium, // Coordinated color
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            // Quick Access Menu
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.quickAccess, style: AppTextStyles.h3),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            _MenuCard(
              icon: '🗺️',
              title: l10n.opportunityMap,
              subtitle: l10n.viewAllOffersOnMap,
              onTap: () => onNavigate(1),
            ),
            _MenuCard(
              icon: '💼',
              title: l10n.agriculturalJobs,
              subtitle: l10n.browseJobOffers,
              onTap: () => onNavigate(1), // Open Map but conceptually jobs
            ),
            _MenuCard(
              icon: '🎓',
              title: l10n.miniTrainings,
              subtitle: l10n.developYourSkills,
              onTap: () => onNavigate(2),
            ),
            _MenuCard(
              icon: '🚜',
              title: l10n.sharedEquipment,
              subtitle: l10n.rentOrLoanEquipment,
              onTap: () => onNavigate(3),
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

  const _StatCard({
    required this.icon,
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
        children: [
          Text(icon, style: const TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          Text(count, style: AppTextStyles.h2.copyWith(color: color)),
          const SizedBox(height: 4),
          Text(
            title,
            style: AppTextStyles.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 40)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.h3.copyWith(fontSize: 18)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: AppTextStyles.caption),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: AppColors.grayMedium,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
