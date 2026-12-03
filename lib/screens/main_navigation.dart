import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/colors.dart';
import '../widgets/bottom_nav.dart';
import 'home_content.dart';
import 'map_content.dart';
import 'training_content.dart';
import 'equipment_content.dart';
import 'admin_dashboard.dart';
import 'ai_assistant_screen.dart';
import '../providers/auth_provider.dart';

class MainNavigation extends ConsumerStatefulWidget {
  final int initialIndex;

  const MainNavigation({
    super.key,
    this.initialIndex = 0,
    this.initialSearchQuery,
  });

  final String? initialSearchQuery;

  @override
  ConsumerState<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends ConsumerState<MainNavigation> {
  late int _currentIndex;
  late PageController _pageController;
  String? _searchQuery;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _searchQuery = widget.initialSearchQuery;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNavTap(int index, {String? query}) {
    setState(() {
      _currentIndex = index;
      if (query != null) _searchQuery = query;
    });

    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isAdmin = authState.user.valueOrNull?.isAdmin ?? false;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          HomeScreenContent(onNavigate: _onNavTap),
          MapScreenContent(initialSearchQuery: _searchQuery),
          TrainingScreenContent(initialSearchQuery: _searchQuery),
          EquipmentScreenContent(initialSearchQuery: _searchQuery),
          const AiAssistantScreen(),
          if (isAdmin) AdminDashboard(),
        ],
      ),
      bottomNavigationBar: BottomNav(
        currentIndex: _currentIndex,
        onTap: _onNavTap,
        showAdminTab: isAdmin,
      ),
    );
  }
}
