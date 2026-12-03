import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../services/api_service.dart';
import '../models/notification.dart';
import '../l10n/app_localizations.dart';

/// Liste des notifications envoyées à l'utilisateur (candidature, formation, certificat).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _notifications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final notifications = await ApiService().getNotifications();
      if (!mounted) return;
      setState(() {
        _notifications = notifications;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _markRead(AppNotification notification) async {
    try {
      await ApiService().markNotificationRead(notification.id);
      await _load();
    } catch (e) {
      await _load();
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ApiService().markAllNotificationsRead();
      await _load();
    } catch (e) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myNotifications),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: l10n.markAllRead,
            onPressed: _markAllRead,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.notifications_off, size: 64, color: AppColors.grayMedium),
                    const SizedBox(height: 16),
                    Text(l10n.noNotifications),
                  ],
                ),
              )
              : RefreshIndicator(
                onRefresh: _load,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _notifications.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final n = _notifications[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          n.type == 'certificate'
                              ? Icons.verified
                              : n.type == 'formation'
                              ? Icons.school
                              : Icons.work,
                          color: n.type == 'certificate'
                              ? AppColors.success
                              : AppColors.primaryLight,
                        ),
                        title: Text(
                          n.title,
                          style: AppTextStyles.bodyBold.copyWith(
                            fontWeight: FontWeight.w600,
                            color: n.isRead ? AppColors.textPrimary : AppColors.primaryDark,
                          ),
                        ),
                        subtitle: Text(n.body, style: AppTextStyles.caption),
                        trailing: n.isRead
                            ? null
                            : Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: AppColors.accentOrange,
                                  shape: BoxShape.circle,
                                ),
                              ),
                        onTap: () => _markRead(n),
                      ),
                    );
                  },
                ),
              ),
    );
  }
}
