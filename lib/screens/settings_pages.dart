import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../services/api_service.dart';
import '../providers/locale_provider.dart';
import '../l10n/app_localizations.dart';

class SecuritySettingsPage extends StatefulWidget {
  const SecuritySettingsPage({super.key});

  @override
  State<SecuritySettingsPage> createState() => _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends State<SecuritySettingsPage> {
  bool _tfa = false;
  bool _fingerprint = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _tfa = prefs.getBool('security_tfa') ?? false;
        _fingerprint = prefs.getBool('security_biometric') ?? false;
      });
    }
  }

  Future<void> _saveSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _resetPassword() async {
    final l10n = AppLocalizations.of(context)!;
    final user = ApiService().currentUser;
    if (user?.email != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.contactAdminReset),
            backgroundColor: AppColors.info,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.security)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader(l10n.authentication),
          _buildSwitchTile(l10n.twoFactorAuth, _tfa, (v) {
            setState(() => _tfa = v);
            _saveSetting('security_tfa', v);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.settingsSaved)),
            );
          }),
          _buildSwitchTile(l10n.biometricLogin, _fingerprint, (v) {
            setState(() => _fingerprint = v);
            _saveSetting('security_biometric', v);
          }),
          const SizedBox(height: 12),
          _buildActionTile(
            Icons.lock_outline,
            l10n.changePassword,
            _resetPassword,
          ),
          _buildActionTile(Icons.devices, l10n.activeSessions, () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.comingSoon),
              ),
            );
          }),
          const SizedBox(height: 24),
          _buildSectionHeader(l10n.permissions),
          _buildActionTile(
            Icons.location_on_outlined,
            l10n.locationAccess,
            () => openAppSettings(),
          ),
          _buildActionTile(
            Icons.camera_alt_outlined,
            l10n.cameraAccess,
            () => openAppSettings(),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: AppTextStyles.bodyBold.copyWith(color: AppColors.primaryDark),
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: SwitchListTile(
        title: Text(title, style: AppTextStyles.body),
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppColors.primaryDark,
      ),
    );
  }

  Widget _buildActionTile(IconData icon, String title, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primaryDark),
        title: Text(title, style: AppTextStyles.body),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}

class LanguageSettingsPage extends ConsumerStatefulWidget {
  const LanguageSettingsPage({super.key});

  @override
  ConsumerState<LanguageSettingsPage> createState() =>
      _LanguageSettingsPageState();
}

class _LanguageSettingsPageState extends ConsumerState<LanguageSettingsPage> {
  String _selectedLang = 'Français';

  final _localeMap = <String, String>{
    'Français': 'fr',
    'English': 'en',
  };

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('locale') ?? ref.read(localeProvider).languageCode;
    if (mounted) {
      setState(() {
        _selectedLang = code == 'en' ? 'English' : 'Français';
      });
    }
  }

  Future<void> _setLanguage(String lang) async {
    final l10n = AppLocalizations.of(context)!;
    final prefs = await SharedPreferences.getInstance();
    final code = _localeMap[lang] ?? 'fr';
    await prefs.setString('app_language', lang);
    await prefs.setString('locale', code);
    await ref.read(localeProvider.notifier).setLocale(code);
    if (mounted) {
      setState(() => _selectedLang = lang);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${l10n.languageSet}$lang')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.languageRegion)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildLanguageTile('Français'),
          _buildLanguageTile('English'),
        ],
      ),
    );
  }

  Widget _buildLanguageTile(String lang) {
    final isSelected = _selectedLang == lang;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(lang, style: AppTextStyles.body),
        trailing: isSelected
            ? const Icon(Icons.check_circle, color: AppColors.success)
            : null,
        onTap: () => _setLanguage(lang),
        tileColor: isSelected
            ? AppColors.primaryLight.withValues(alpha: 0.1)
            : null,
      ),
    );
  }
}

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  bool _notifJobs = true;
  bool _notifTraining = true;
  bool _notifEquipment = false;
  bool _notifPush = true;
  bool _notifEmail = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _notifJobs = prefs.getBool('notif_jobs') ?? true;
        _notifTraining = prefs.getBool('notif_training') ?? true;
        _notifEquipment = prefs.getBool('notif_equipment') ?? false;
        _notifPush = prefs.getBool('notif_push') ?? true;
        _notifEmail = prefs.getBool('notif_email') ?? false;
      });
    }
  }

  Future<void> _saveSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notifications)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader(l10n.alerts),
          _buildSwitchTile(l10n.newJobOffers, _notifJobs, (v) {
            setState(() => _notifJobs = v);
            _saveSetting('notif_jobs', v);
          }),
          _buildSwitchTile(l10n.upcomingTrainings, _notifTraining, (v) {
            setState(() => _notifTraining = v);
            _saveSetting('notif_training', v);
          }),
          _buildSwitchTile(l10n.equipmentAvailability, _notifEquipment, (v) {
            setState(() => _notifEquipment = v);
            _saveSetting('notif_equipment', v);
          }),
          const Divider(),
          _buildSectionHeader(l10n.system),
          _buildSwitchTile(l10n.pushNotifications, _notifPush, (v) {
            setState(() => _notifPush = v);
            _saveSetting('notif_push', v);
          }),
          _buildSwitchTile(l10n.emailMarketing, _notifEmail, (v) {
            setState(() => _notifEmail = v);
            _saveSetting('notif_email', v);
          }),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: AppTextStyles.bodyBold.copyWith(color: AppColors.primaryDark),
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      title: Text(title),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.primaryDark,
    );
  }
}
