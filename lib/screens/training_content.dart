import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../models/course.dart';
import '../services/api_service.dart';
import '../widgets/course_card.dart';
import '../l10n/app_localizations.dart';
import 'courses/course_detail_screen.dart';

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
                          Text(l10n.miniTrainings, style: AppTextStyles.h2),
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.programsAvailable, style: AppTextStyles.h3),
                Text('${_filtered.length}', style: AppTextStyles.h3.copyWith(color: AppColors.accentOrange)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? Center(child: Text(l10n.noResults))
                : RefreshIndicator(
                    onRefresh: _loadCourses,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: _filtered.length,
                      itemBuilder: (context, index) {
                        final course = _filtered[index];
                        return CourseCard(
                          course: course,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute<dynamic>(
                                builder: (context) => CourseDetailScreen(course: course),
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

  List<Course> _courses = [];
  List<Course> _filtered = [];
  bool _loading = true;

  Future<void> _loadCourses() async {
    setState(() => _loading = true);
    try {
      final courses = await ApiService().getCourses();
      if (!mounted) return;
      final query = _searchController.text.toLowerCase();
      final filtered = query.isEmpty
          ? courses
          : courses
              .where((c) =>
                  c.title.toLowerCase().contains(query) ||
                  (c.category ?? '').toLowerCase().contains(query) ||
                  c.description.toLowerCase().contains(query))
              .toList();
      setState(() {
        _courses = courses;
        _filtered = filtered;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  int get _courseCount => _courses.length;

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
