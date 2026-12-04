import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../services/api_service.dart';
import '../models/opportunity.dart';
import '../models/application.dart';
import '../models/payment.dart';
import '../models/course.dart';
import 'opportunity_form.dart';
import 'detail_screen.dart';
import 'admin/course_form_screen.dart';
import 'admin/lessons_admin_screen.dart';
import 'admin/paid_formations_admin_screen.dart';
import 'settings_pages.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Administration'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.list), text: 'Annonces'),
              Tab(icon: Icon(Icons.people), text: 'Candidats'),
              Tab(icon: Icon(Icons.payment), text: 'Paiements'),
              Tab(icon: Icon(Icons.school), text: 'Formations'),
              Tab(icon: Icon(Icons.settings), text: 'Paramètres'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildAnnoncesTab(),
            _buildCandidaturesTab(),
            _buildPaymentsTab(),
            _buildFormationsTab(),
            _buildSettingsTab(context),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push<dynamic>(
              context,
              MaterialPageRoute<dynamic>(builder: (context) => const OpportunityForm()),
            );
          },
          label: const Text('Ajouter'),
          icon: const Icon(Icons.add),
          backgroundColor: AppColors.primaryDark,
          foregroundColor: AppColors.white,
        ),
      ),
    );
  }

  Widget _buildAnnoncesTab() {
    return FutureBuilder<List<Opportunity>>(
      future: ApiService().getOpportunities(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final opportunities = snapshot.data ?? [];

        if (opportunities.isEmpty) {
          return const Center(child: Text('Aucune offre disponible'));
        }

        return ListView.builder(
          itemCount: opportunities.length,
          itemBuilder: (context, index) {
            final o = opportunities[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primaryLight.withAlpha(51),
                  child: Text(o.icon),
                ),
                title: Text(
                  o.title,
                  style: AppTextStyles.bodyBold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(o.organization, maxLines: 1),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: AppColors.info),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<dynamic>(
                            builder: (context) =>
                                OpportunityForm(opportunity: o),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: AppColors.error),
                      onPressed: () => _deleteOpportunity(o.id),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _deleteOpportunity(String id) {
    showDialog<dynamic>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: const Text('Voulez-vous vraiment supprimer cette offre ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              await ApiService().deleteOpportunity(id);
              if (context.mounted) {
                Navigator.pop(context);
                _refresh();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Offre supprimée'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            child: const Text(
              'Supprimer',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCandidaturesTab() {
    return FutureBuilder<List<Application>>(
      future: ApiService().getAllApplications(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final applications = snapshot.data ?? [];

        if (applications.isEmpty) {
          return const Center(child: Text('Aucune candidature reçue'));
        }

        return ListView.builder(
          itemCount: applications.length,
          itemBuilder: (context, index) {
            final app = applications[index];
            Color statusColor;
            switch (app.status) {
              case ApplicationStatus.approved:
                statusColor = AppColors.success;
                break;
              case ApplicationStatus.rejected:
                statusColor = AppColors.error;
                break;
              default:
                statusColor = AppColors.warning;
            }

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: statusColor.withAlpha(51),
                  child: Icon(Icons.person, color: statusColor),
                ),
                title: Text(app.userName, style: AppTextStyles.bodyBold),
                subtitle: Text('${app.opportunityTitle} • ${app.status.name}'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'E-mail: ${app.userEmail}',
                          style: AppTextStyles.body,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () {
                                ApiService().getOpportunities().then((list) {
                                  final opp = list.firstWhere(
                                    (o) => o.id == app.opportunityId,
                                  );
                                  if (!context.mounted) return;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute<dynamic>(
                                      builder: (context) =>
                                          DetailScreen(opportunity: opp),
                                    ),
                                  );
                                });
                              },
                              icon: const Icon(Icons.visibility),
                              label: const Text('Voir l\'offre'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryLight,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () async {
                                await ApiService().updateApplicationStatus(
                                  app.id,
                                  ApplicationStatus.approved,
                                );
                                _refresh();
                              },
                              icon: const Icon(
                                Icons.check_circle,
                                color: AppColors.success,
                                size: 32,
                              ),
                              tooltip: 'Approuver',
                            ),
                            const SizedBox(width: 16),
                            IconButton(
                              onPressed: () async {
                                await ApiService().updateApplicationStatus(
                                  app.id,
                                  ApplicationStatus.rejected,
                                );
                                _refresh();
                              },
                              icon: const Icon(
                                Icons.cancel,
                                color: AppColors.error,
                                size: 32,
                              ),
                              tooltip: 'Rejeter',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPaymentsTab() {
    return FutureBuilder<List<Payment>>(
      future: ApiService().getAllPayments(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final payments = snapshot.data ?? [];
        if (payments.isEmpty) {
          return const Center(child: Text('Aucun paiement reçu'));
        }

        return ListView.builder(
          itemCount: payments.length,
          itemBuilder: (context, index) {
            final payment = payments[index];
            final statusColor = switch (payment.status) {
              PaymentStatus.completed => AppColors.success,
              PaymentStatus.failed => AppColors.error,
              _ => AppColors.warning,
            };
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: statusColor.withAlpha(51),
                  child: Icon(Icons.payment, color: statusColor),
                ),
                title: Text(payment.opportunityTitle, style: AppTextStyles.bodyBold),
                subtitle: Text(
                  '${payment.userName} • ${payment.method.displayName} • ${payment.reference}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      payment.formattedAmount,
                      style: AppTextStyles.bodyBold.copyWith(color: AppColors.success),
                    ),
                    const SizedBox(height: 4),
                    Text(payment.status.displayName, style: AppTextStyles.caption),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFormationsTab() {
    return FutureBuilder<List<Course>>(
      future: ApiService().getCourses(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final courses = snapshot.data ?? [];

        if (courses.isEmpty) {
          return const Center(child: Text('Aucune formation disponible'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: courses.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                children: [
                  Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Icon(Icons.add, color: AppColors.white),
                      ),
                      title: Text(
                        'Ajouter une formation',
                        style: AppTextStyles.bodyBold,
                      ),
                      onTap: _openCourseForm,
                    ),
                  ),
                  Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.accentOrange,
                        child: Icon(
                          Icons.workspace_premium,
                          color: AppColors.white,
                        ),
                      ),
                      title: Text(
                        'Formations PDF & Vidéo',
                        style: AppTextStyles.bodyBold,
                      ),
                      subtitle: Text(
                        'Gérer les contenus premium payants',
                        style: AppTextStyles.caption,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await Navigator.push<void>(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const PaidFormationsAdminScreen(),
                          ),
                        );
                        if (context.mounted) _refresh();
                      },
                    ),
                  ),
                ],
              );
            }
            final course = courses[index - 1];
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primaryLight.withAlpha(51),
                  child: Text(course.icon),
                ),
                title: Text(course.title, style: AppTextStyles.bodyBold),
                subtitle: Text(
                  '${course.lessonsCount} leçon${course.lessonsCount > 1 ? 's' : ''} • ${course.enrollmentsCount ?? 0} inscrit${course.enrollmentsCount != null && course.enrollmentsCount! > 1 ? 's' : ''}',
                  style: AppTextStyles.caption,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: AppColors.info),
                      onPressed: () async {
                        final result = await Navigator.push<dynamic>(
                          context,
                          MaterialPageRoute<dynamic>(
                            builder: (context) => CourseFormScreen(course: course),
                          ),
                        );
                        if (!context.mounted) return;
                        _refresh();
                        if (result is Map && result['isNew'] == true) {
                          final newCourse = result['course'] as Course;
                          Navigator.push(
                            context,
                            MaterialPageRoute<dynamic>(
                              builder: (context) => LessonsAdminScreen(course: newCourse),
                            ),
                          );
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: AppColors.error),
                      onPressed: () => _deleteCourse(course),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openCourseForm() async {
    await Navigator.push<dynamic>(
      context,
      MaterialPageRoute<dynamic>(
        builder: (context) => const CourseFormScreen(),
      ),
    );
    _refresh();
  }

  void _deleteCourse(Course course) {
    showDialog<dynamic>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Voulez-vous vraiment supprimer la formation « ${course.title} » ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              await ApiService().deleteCourse(course.id);
              if (context.mounted) {
                Navigator.pop(context);
                _refresh();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Formation supprimée'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            child: const Text('Supprimer', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildAdminTile(
          Icons.bar_chart,
          'Gérer les statistiques',
          'Modifier manuellement les compteurs du tableau de bord',
          () => _showStatsDialog(context),
        ),
        _buildAdminTile(
          Icons.security,
          'Sécurité & Accès',
          'Configuration des rôles et permissions',
          () => Navigator.push(
            context,
            MaterialPageRoute<dynamic>(
              builder: (context) => const SecuritySettingsPage(),
            ),
          ),
        ),
        _buildAdminTile(
          Icons.language,
          'Langue & Localisation',
          'Traductions et paramètres régionaux',
          () => Navigator.push(
            context,
            MaterialPageRoute<dynamic>(
              builder: (context) => const LanguageSettingsPage(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAdminTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primaryDark),
        title: Text(title, style: AppTextStyles.bodyBold),
        subtitle: Text(subtitle, style: AppTextStyles.caption),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }

  void _showStatsDialog(BuildContext context) {
    showDialog<dynamic>(
      context: context,
      builder: (context) => FutureBuilder<Map<String, dynamic>>(
        future: ApiService().getStats(),
        builder: (context, statsSnapshot) {
          final stats = statsSnapshot.data ?? {};

          return FutureBuilder<List<Opportunity>>(
            future: ApiService().getOpportunities(),
            builder: (context, oppSnapshot) {
              final all = oppSnapshot.data ?? [];

              final jobsCtrl = TextEditingController(
                text: ApiService.getStatValue(
                  stats,
                  'emploi',
                  all.where((o) => o.type == OpportunityType.emploi).length,
                ).toString(),
              );
              final trainCtrl = TextEditingController(
                text: ApiService.getStatValue(
                  stats,
                  'formation',
                  all.where((o) => o.type == OpportunityType.formation).length,
                ).toString(),
              );
              final equipCtrl = TextEditingController(
                text: ApiService.getStatValue(
                  stats,
                  'materiel',
                  all.where((o) => o.type == OpportunityType.materiel).length,
                ).toString(),
              );
              final marketCtrl = TextEditingController(
                text: ApiService.getStatValue(
                  stats,
                  'marche',
                  all.where((o) => o.type == OpportunityType.marche).length,
                ).toString(),
              );
              final projCtrl = TextEditingController(
                text: ApiService.getStatValue(
                  stats,
                  'ong',
                  all.where((o) => o.type == OpportunityType.ong).length,
                ).toString(),
              );

              return AlertDialog(
                title: const Text('Stats du Tableau de Bord'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildStatField('Emplois', jobsCtrl),
                      _buildStatField('Formations', trainCtrl),
                      _buildStatField('Matériel', equipCtrl),
                      _buildStatField('Marché', marketCtrl),
                      _buildStatField('Projets', projCtrl),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      // Stats are automatically calculated in LocalStorage
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Statistiques mises à jour'),
                          ),
                        );
                      }
                    },
                    child: const Text('Fermer'),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
        ),
      ),
    );
  }
}
