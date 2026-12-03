import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../widgets/custom_button.dart';
import 'login_screen.dart';
import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -100,
            child: CircleAvatar(
              radius: 150,
              backgroundColor: AppColors.primaryLight.withAlpha(26),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Language toggle
                  Align(
                    alignment: Alignment.topRight,
                    child: TextButton.icon(
                      onPressed: () => ref.read(localeProvider.notifier).toggleLanguage(),
                      icon: const Icon(Icons.language, size: 18),
                      label: Text(
                        ref.watch(localeProvider).languageCode == 'fr' ? 'EN' : 'FR',
                      ),
                    ),
                  ),
                  const Spacer(),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryDark.withAlpha(51),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Text('\u{1F33E}', style: TextStyle(fontSize: 80)),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Text(
                    l10n.appName,
                    style: AppTextStyles.h1.copyWith(
                      color: AppColors.primaryDark,
                      fontSize: 32,
                      height: 1.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.appTagline,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.grayDark,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(),
                  CustomButton(
                    text: l10n.getStarted,
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute<dynamic>(
                          builder: (context) => const LoginScreen(),
                        ),
                      );
                    },
                    isFullWidth: true,
                    icon: Icons.arrow_forward,
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
