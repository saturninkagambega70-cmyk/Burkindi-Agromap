import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../l10n/app_localizations.dart';

/// Bottom navigation bar with 4 main sections
class BottomNav extends StatelessWidget {
  final int currentIndex;
  final void Function(int) onTap;
  final bool showAdminTab;

  const BottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.showAdminTab = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.grayLight, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onTap,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.primaryLight,
        unselectedItemColor: AppColors.grayDark,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        elevation: 0,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: l10n.home,
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map),
            label: l10n.map,
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.school),
            label: 'Formations en ligne',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.agriculture),
            label: l10n.equipment,
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.smart_toy),
            label: 'Agro IA',
          ),
          if (showAdminTab)
            BottomNavigationBarItem(
              icon: Icon(Icons.admin_panel_settings),
              label: l10n.admin,
            ),
        ],
      ),
    );
  }
}
