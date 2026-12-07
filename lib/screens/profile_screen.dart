import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../services/api_service.dart';
import '../widgets/custom_button.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'welcome_screen.dart';
import 'login_screen.dart';
import 'settings_pages.dart';
import 'help_screen.dart';
import 'notifications_screen.dart';
import 'courses/certificates_screen.dart';
import 'orders_screen.dart';
import 'cart_screen.dart';
import '../providers/auth_provider.dart';
import '../l10n/app_localizations.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isEditing = false;
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _locationController;
  late TextEditingController _avatarController;
  String? _avatarPreviewUrl;
  bool _isLoading = false;
  bool _hasCertificates = false;

  @override
  void initState() {
    super.initState();
    final user = ApiService().currentUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _locationController = TextEditingController(text: user?.location ?? '');
    _avatarController = TextEditingController(text: user?.avatarUrl ?? '');
    _loadCertificates();
  }

  Future<void> _loadCertificates() async {
    try {
      final certs = await ApiService().getMyCertificates();
      if (!mounted) return;
      setState(() => _hasCertificates = certs.isNotEmpty);
    } catch (_) {
      // Silencieux : on masque simplement l'entrée si indisponible.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _avatarController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (image != null) {
      setState(() => _isLoading = true);
      try {
        final bytes = await image.readAsBytes();
        final url = await ApiService().uploadFile(bytes, image.name);
        if (!mounted) return;

        // Sauvegarde automatique pour que la photo soit conservée
        // (évite le cas où l'utilisateur oublie "Enregistrer").
        await ref.read(authProvider.notifier).updateProfile(
              avatarUrl: url,
            );

        if (!mounted) return;
        setState(() {
          _avatarController.text = url;
          _avatarPreviewUrl = url;
          _isLoading = false;
        });
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.profileUpdated),
            backgroundColor: AppColors.success,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${l10n.uploadError}: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleSave() async {
    setState(() => _isLoading = true);
    try {
      await ref.read(authProvider.notifier).updateProfile(
        name: _nameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        location: _locationController.text,
        avatarUrl: _avatarController.text,
      );
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _isLoading = false;
        _isEditing = false;
        _avatarPreviewUrl = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.profileUpdated),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authState = ref.watch(authProvider);
    final user = authState.user.valueOrNull ?? ApiService().currentUser;

    ref.listen<AuthState>(authProvider, (previous, next) {
      final loadedUser = next.user.valueOrNull;
      if (loadedUser != null && !_isEditing) {
        _nameController.text = loadedUser.name;
        _emailController.text = loadedUser.email;
        _phoneController.text = loadedUser.phone ?? '';
        _locationController.text = loadedUser.location ?? '';
        _avatarController.text = loadedUser.avatarUrl ?? '';
      }
    });

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.profile)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.person_off_outlined,
                  size: 64,
                  color: AppColors.grayMedium,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.loginToViewProfile,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: 24),
                CustomButton(
                  text: l10n.login,
                  onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<dynamic>(
                      builder: (context) => const LoginScreen(),
                    ),
                    (route) => false,
                  ),
                  isFullWidth: true,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profile),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit),
            onPressed: () => setState(() => _isEditing = !_isEditing),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Profile Header
            Builder(
              builder: (context) {
                final avatarUrl = _avatarPreviewUrl ?? user.avatarUrl ?? '';
                return Stack(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: AppColors.primaryLight.withAlpha(51),
                      backgroundImage: avatarUrl.isNotEmpty
                          ? CachedNetworkImageProvider(
                              ApiService().absoluteUrl(avatarUrl),
                            )
                          : null,
                      child: (_isLoading)
                          ? const CircularProgressIndicator(
                              color: AppColors.primaryDark,
                            )
                          : avatarUrl.isEmpty
                              ? const Icon(
                                  Icons.person,
                                  size: 60,
                                  color: AppColors.primaryDark,
                                )
                              : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _isLoading ? null : _pickAndUploadImage,
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primaryDark,
                          child: const Icon(
                            Icons.camera_alt,
                            size: 18,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            if (_isEditing) ...[
              _buildField(
                l10n.photoUrl,
                _avatarController,
                Icons.image_outlined,
              ),
              const SizedBox(height: 16),
            ],
            Text(user.name, style: AppTextStyles.h2),
            Text(
              user.isAdmin ? l10n.administrator : l10n.farmer,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primaryLight,
              ),
            ),
            const SizedBox(height: 32),
            // Form Fields
            _buildField(l10n.fullName, _nameController, Icons.person_outline),
            const SizedBox(height: 16),
            _buildField(l10n.email, _emailController, Icons.email_outlined),
            const SizedBox(height: 16),
            _buildField(l10n.phone, _phoneController, Icons.phone_outlined),
            const SizedBox(height: 16),
            _buildField(
              l10n.location,
              _locationController,
              Icons.location_on_outlined,
            ),
            const SizedBox(height: 40),
            if (_isEditing)
              CustomButton(
                text: l10n.saveChanges,
                onPressed: _handleSave,
                isLoading: _isLoading,
                isFullWidth: true,
              )
            else
              Column(
                children: [
                  const Divider(),
                  const SizedBox(height: 20),
                  _buildSettingsTile(
                    Icons.shopping_bag_outlined,
                    l10n.myOrders,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute<dynamic>(
                        builder: (context) => const OrdersScreen(),
                      ),
                    ),
                  ),
                  _buildSettingsTile(
                    Icons.shopping_cart_outlined,
                    l10n.cart,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute<dynamic>(
                        builder: (context) => const CartScreen(),
                      ),
                    ),
                  ),
                  _buildSettingsTile(
                    Icons.notifications_outlined,
                    l10n.myNotifications,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute<dynamic>(
                        builder: (context) => const NotificationsScreen(),
                      ),
                    ),
                  ),
                  if (_hasCertificates)
                    _buildSettingsTile(
                      Icons.workspace_premium_outlined,
                      l10n.myCertificates,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute<dynamic>(
                          builder: (context) => const CertificatesScreen(),
                        ),
                      ),
                    ),
                  _buildSettingsTile(
                    Icons.language_outlined,
                    l10n.language,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute<dynamic>(
                        builder: (context) => const LanguageSettingsPage(),
                      ),
                    ),
                  ),
                  _buildSettingsTile(
                    Icons.security_outlined,
                    l10n.security,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute<dynamic>(
                        builder: (context) => const SecuritySettingsPage(),
                      ),
                    ),
                  ),
                  _buildSettingsTile(
                    Icons.help_outline,
                    l10n.helpFaq,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute<dynamic>(
                        builder: (context) => const HelpScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  CustomButton(
                    text: l10n.logout,
                    type: ButtonType.secondary,
                    icon: Icons.logout,
                    onPressed: () {
                      ref.read(authProvider.notifier).logout();
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<dynamic>(
                          builder: (context) => const WelcomeScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    isFullWidth: true,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          enabled: _isEditing,
          decoration: InputDecoration(
            prefixIcon: Icon(icon),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: _isEditing ? AppColors.white : AppColors.grayLightest,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryDark),
      title: Text(title),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}
