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
import 'courses/certificates_screen.dart';
import 'formations/paid_formation_detail_screen.dart';

class TrainingScreenContent extends StatefulWidget {
  final String? initialSearchQuery;
  const TrainingScreenContent({super.key, this.initialSearchQuery});

  @override
  State<TrainingScreenContent> createState() => _TrainingScreenContentState();
}

class _TrainingScreenContentState extends State<TrainingScreenContent> {
  late final TextEditingController _searchController;
  List<Course> _courses = [];
  List<PaidFormation> _premium = [];
  List<Enrollment> _enrollments = [];
  List<FormationPurchase> _purchases = [];
  bool _loading = true;
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearchQuery);
    _load();
  }

  @override
  void didUpdateWidget(covariant TrainingScreenContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final q = widget.initialSearchQuery;
    if (q != null && q != oldWidget.initialSearchQuery) {
      _searchController.text = q;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    var courses = <Course>[];
    var premium = <PaidFormation>[];
    var enrollments = <Enrollment>[];
    var purchases = <FormationPurchase>[];
    try { courses = await ApiService().getCourses(); } catch (_) {}
    try { premium = await ApiService().getPaidFormations(); } catch (_) {}
    try { enrollments = await ApiService().getMyEnrollments(); } catch (_) {}
    try { purchases = await ApiService().getMyFormationPurchases(); } catch (_) {}
    if (!mounted) return;
    setState(() {
      _courses = courses;
      _premium = premium;
      _enrollments = enrollments;
      _purchases = purchases;
      _loading = false;
    });
  }

  List<Course> get _filteredCourses {
    final q = _searchController.text.toLowerCase();
    if (q.isEmpty) return _courses;
    return _courses.where((c) =>
      c.title.toLowerCase().contains(q) ||
      c.description.toLowerCase().contains(q) ||
      (c.category ?? '').toLowerCase().contains(q)).toList();
  }

  List<PaidFormation> get _filteredPremium {
    final q = _searchController.text.toLowerCase();
    if (q.isEmpty) return _premium;
    return _premium.where((f) =>
      f.title.toLowerCase().contains(q) ||
      f.description.toLowerCase().contains(q) ||
      (f.pdfSummary ?? '').toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final filteredCourses = _filteredCourses;
    final filteredPremium = _filteredPremium;
    final total = filteredCourses.length + filteredPremium.length;
    return SafeArea(
      child: Column(
        children: [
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
                    IconButton(
                      tooltip: _showHistory ? 'Voir les formations' : 'Mon historique',
                      onPressed: () => setState(() => _showHistory = !_showHistory),
                      icon: Icon(_showHistory ? Icons.school_outlined : Icons.history, color: AppColors.primaryDark),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.searchTraining,
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: AppColors.grayLight),
                    ),
                    filled: true,
                    fillColor: AppColors.grayLightest,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
              ],
            ),
          ),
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
                _StatItem(icon: Icons.school, value: '${_courses.length + _premium.length}', label: l10n.statsBannerSessions),
                _StatItem(icon: Icons.history, value: '${_enrollments.length + _purchases.length}', label: 'Mon historique'),
                _StatItem(icon: Icons.verified, value: '100%', label: l10n.statsBannerCertified),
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
              child: const Row(
                children: [
                  Icon(Icons.workspace_premium, color: AppColors.success, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Certificat offert à la fin de chaque formation suivie (logo + signature numérique).',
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
              children: [
                Expanded(
                  child: Text(
                    _showHistory ? 'Mon historique d’apprentissage' : l10n.programsAvailable,
                    style: AppTextStyles.h3,
                  ),
                ),
                if (_showHistory)
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<dynamic>(builder: (_) => const CertificatesScreen()),
                    ),
                    icon: const Icon(Icons.workspace_premium, size: 18),
                    label: Text(l10n.myCertificates),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  )
                else
                  Text('$total', style: AppTextStyles.h3.copyWith(color: AppColors.accentOrange)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _showHistory
                        ? _buildHistory(context)
                        : (total == 0
                            ? ListView(children: [const SizedBox(height: 80), Center(child: Text(l10n.noResults))])
                            : ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.only(bottom: 20),
                                children: [
                                  if (filteredPremium.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.workspace_premium, color: AppColors.accentOrange),
                                          const SizedBox(width: 8),
                                          Expanded(child: Text(l10n.premiumFormations, style: AppTextStyles.h3)),
                                        ],
                                      ),
                                    ),
                                    ...filteredPremium.map((formation) => _PremiumFormationCard(
                                      formation: formation,
                                      onTap: () => Navigator.push(context, MaterialPageRoute<dynamic>(
                                        builder: (_) => PaidFormationDetailScreen(formation: formation),
                                      )).then((_) => _load()),
                                    )),
                                  ],
                                  if (filteredCourses.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                                      child: Text('Formations gratuites', style: AppTextStyles.h3),
                                    ),
                                    ...filteredCourses.map((course) => CourseCard(
                                      course: course,
                                      onTap: () => Navigator.push(context, MaterialPageRoute<dynamic>(
                                        builder: (_) => CourseDetailScreen(course: course),
                                      )).then((_) => _load()),
                                    )),
                                  ],
                                ],
                              )),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistory(BuildContext context) {
    if (_enrollments.isEmpty && _purchases.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 60),
          const Icon(Icons.history, size: 56, color: AppColors.grayMedium),
          const SizedBox(height: 12),
          Center(child: Text('Aucun historique pour le moment.', style: AppTextStyles.caption)),
          const SizedBox(height: 6),
          Center(child: Text('Inscrivez-vous à une formation pour commencer.', style: AppTextStyles.small)),
        ],
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        if (_enrollments.isNotEmpty) ...[
          Text('Mes inscriptions (cours)', style: AppTextStyles.bodyBold),
          const SizedBox(height: 8),
          ..._enrollments.map((e) {
            final done = e.status == 'completed';
            final progress = e.lessonsCount > 0 ? '${e.completedLessons}/${e.lessonsCount} leçons' : 'En cours';
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: (done ? AppColors.success : AppColors.primaryLight).withAlpha(30),
                  child: Icon(done ? Icons.verified : Icons.play_circle_outline, color: done ? AppColors.success : AppColors.primaryDark),
                ),
                title: Text(e.courseTitle ?? 'Formation', style: AppTextStyles.bodyBold),
                subtitle: Text(done ? 'Terminé · Certificat disponible' : 'En cours · $progress', style: AppTextStyles.caption),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute<dynamic>(
                  builder: (_) => CourseDetailScreen(course: Course(
                    id: e.courseId, title: e.courseTitle ?? 'Formation', description: e.courseDescription ?? '',
                    category: e.courseCategory, icon: e.courseIcon ?? '📚', lessonsCount: e.lessonsCount,
                  )),
                )).then((_) => _load()),
              ),
            );
          }),
          const SizedBox(height: 12),
        ],
        if (_purchases.isNotEmpty) ...[
          Text('Mes formations premium achetées', style: AppTextStyles.bodyBold),
          const SizedBox(height: 8),
          ..._purchases.map((p) {
            final ok = p.status.name == 'completed' || p.status.toString().contains('completed');
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.accentOrange.withAlpha(30),
                  child: Icon(ok ? Icons.lock_open : Icons.hourglass_bottom, color: AppColors.accentOrange),
                ),
                title: Text(p.formationTitle, style: AppTextStyles.bodyBold),
                subtitle: Text('${p.accessType.toUpperCase()} · ${p.formattedAmount} · ${ok ? "Payé" : "En attente"}', style: AppTextStyles.caption),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  try {
                    final f = await ApiService().getPaidFormationDetail(p.formationId);
                    if (!context.mounted) return;
                    Navigator.push(context, MaterialPageRoute<dynamic>(
                      builder: (_) => PaidFormationDetailScreen(formation: f),
                    )).then((_) => _load());
                  } catch (_) {}
                },
              ),
            );
          }),
        ],
      ],
    );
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
  const _PremiumFormationCard({required this.formation, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasAccess = formation.hasAccess;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.accentOrange.withAlpha(70)),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(12), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 72, height: 72, color: AppColors.cream,
                child: formation.coverImageUrl != null && formation.coverImageUrl!.isNotEmpty
                    ? CachedNetworkImage(imageUrl: ApiService().absoluteUrl(formation.coverImageUrl!), fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Icon(formation.isPdf ? Icons.picture_as_pdf : Icons.play_circle_fill, color: AppColors.primaryDark, size: 34))
                    : Icon(formation.isPdf ? Icons.picture_as_pdf : Icons.play_circle_fill, color: AppColors.primaryDark, size: 34),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(formation.title, style: AppTextStyles.bodyBold, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(
                  formation.isPdf ? 'PDF premium · résumé offert' : 'Vidéo premium · ${formation.videosCount} vidéo(s) · 1 gratuite',
                  style: AppTextStyles.small.copyWith(color: AppColors.grayMedium),
                ),
                const SizedBox(height: 6),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (hasAccess ? AppColors.success : AppColors.accentOrange).withAlpha(25),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      hasAccess ? 'Accès débloqué' : (formation.formattedPrice ?? ''),
                      style: AppTextStyles.small.copyWith(
                        color: hasAccess ? AppColors.success : AppColors.accentOrange, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Spacer(),
                  Icon(hasAccess ? Icons.lock_open : Icons.lock, size: 18, color: hasAccess ? AppColors.success : AppColors.grayMedium),
                ]),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
