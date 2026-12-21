import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../screens/profile_screen.dart';
import '../screens/myclass_screen.dart';
import '../screens/fees_screen.dart';
import '../services/auth_service.dart';

class GlobalBottomBar extends StatelessWidget {
  final int currentIndex;

  const GlobalBottomBar({super.key, required this.currentIndex});

  int get _mappedActiveTab {
    if (currentIndex <= 1) return 0; // Home & My Classes -> My Classes
    if (currentIndex == 2) return 1; // Fees
    if (currentIndex == 3) return 2; // Profile
    return 3; // More / Drawer screens
  }

  PageRoute<T> _noSlideRoute<T>(Widget screen) {
    return PageRouteBuilder<T>(
      pageBuilder: (_, __, ___) => screen,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    );
  }

  void _navigateToTab(BuildContext context, Widget screen) {
    if (currentIndex == 0) {
      Navigator.push(context, _noSlideRoute(screen));
    } else {
      Navigator.pushReplacement(context, _noSlideRoute(screen));
    }
  }

  void _onItemTapped(BuildContext context, int tabIndex) {
    final activeTab = _mappedActiveTab;
    // Allow tapping My Classes from sub-screens (chapters/videos) even when currentIndex == 1
    if (tabIndex == activeTab && tabIndex != 3 && !(tabIndex == 0 && currentIndex == 1)) {
      return;
    }

    final studentName =
        AuthService.userNotifier.value?['student']?['student_name'] ?? 'Student';

    switch (tabIndex) {
      case 0: // My Classes (Main / Home screen)
        Navigator.pushAndRemoveUntil(
          context,
          _noSlideRoute(MyClassScreen(studentName: studentName)),
          (route) => false,
        );
        break;
      case 1: // Fees
        _navigateToTab(context, FeesScreen(studentName: studentName));
        break;
      case 2: // Profile
        _navigateToTab(context, ProfileScreen(studentName: studentName));
        break;
      case 3: // More
        Scaffold.of(context).openDrawer();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = _mappedActiveTab;

    final items = <_NavItem>[
      const _NavItem(
        icon: Icons.auto_stories_rounded,
        label: 'My Classes',
        accentGradient: [Color(0xFFFFB366), Color(0xFFFF8C00)],
      ),
      const _NavItem(
        icon: Icons.account_balance_wallet_rounded,
        label: 'Fees',
        accentGradient: [Color(0xFF34D399), Color(0xFF059669)],
      ),
      const _NavItem(
        icon: Icons.person_rounded,
        label: 'Profile',
        accentGradient: [Color(0xFFA78BFA), Color(0xFF7C3AED)],
      ),
      const _NavItem(
        icon: Icons.grid_view_rounded,
        label: 'More',
        accentGradient: [Color(0xFF60A5FA), Color(0xFF2563EB)],
      ),
    ];

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 360;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        border: Border(
          top: BorderSide(
            color: AppColors.inputBorder.withValues(alpha: 0.7),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkNavy.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
          BoxShadow(
            color: AppColors.primaryOrange.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isCompact ? 4 : 8,
            10,
            isCompact ? 4 : 8,
            bottomInset > 0 ? 4 : 10,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = index == activeIndex;
              return Expanded(
                child: _buildNavItem(
                  context: context,
                  item: item,
                  isSelected: isSelected,
                  isCompact: isCompact,
                  onTap: () => _onItemTapped(context, index),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required _NavItem item,
    required bool isSelected,
    required bool isCompact,
    required VoidCallback onTap,
  }) {
    final activeColor = item.accentGradient.last;
    final activeSize = isCompact ? 38.0 : 42.0;
    final inactiveSize = isCompact ? 32.0 : 36.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              transform: Matrix4.translationValues(0, isSelected ? -3 : 0, 0),
              width: isSelected ? activeSize : inactiveSize,
              height: isSelected ? activeSize : inactiveSize,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors:
                      isSelected
                          ? item.accentGradient
                          : [
                            const Color(0xFFF8FAFC),
                            const Color(0xFFEEF2F6),
                          ],
                ),
                borderRadius: BorderRadius.circular(isSelected ? 15 : 13),
                border: Border.all(
                  color:
                      isSelected
                          ? Colors.white.withValues(alpha: 0.55)
                          : Colors.white,
                  width: 1.4,
                ),
                boxShadow:
                    isSelected
                        ? [
                          BoxShadow(
                            color: activeColor.withValues(alpha: 0.38),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.6),
                            blurRadius: 2,
                            offset: const Offset(-1, -1),
                          ),
                        ]
                        : [
                          BoxShadow(
                            color: AppColors.darkNavy.withValues(alpha: 0.06),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Subtle 3D top-left glossy highlight
                  Positioned(
                    top: 3,
                    left: 5,
                    right: 5,
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(
                              alpha: isSelected ? 0.38 : 0.7,
                            ),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Icon(
                    item.icon,
                    size: isSelected ? 22 : 20,
                    color:
                        isSelected
                            ? Colors.white
                            : AppColors.textGray.withValues(alpha: 0.85),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: isSelected ? 11.5 : 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color:
                    isSelected
                        ? activeColor
                        : AppColors.textGray.withValues(alpha: 0.8),
                fontFamily: 'Poppins',
              ),
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final List<Color> accentGradient;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.accentGradient,
  });
}
