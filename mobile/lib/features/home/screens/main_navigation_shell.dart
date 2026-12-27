import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/screens/dashboard_screen.dart';
import '../../auth/screens/login_screen.dart';
import '../../auth/screens/profile_screen.dart';
import '../../inquiries/screens/inquiries_screen.dart';
import '../../properties/controllers/property_controller.dart';
import '../../properties/screens/landlord_properties_screen.dart';
import 'agents_screen.dart';
import 'community_screen.dart';

class MainNavigationShell extends StatefulWidget {
  final AuthController authController;
  final PropertyController? propertyController;
  final int initialIndex;

  const MainNavigationShell({
    super.key,
    required this.authController,
    this.propertyController,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  late int _currentIndex;
  late final PropertyController _propertyController;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 3);
    _propertyController = widget.propertyController ?? PropertyController();
  }

  void _onTabSelected(int index) {
    final safeIndex = index.clamp(0, 3);
    if (_currentIndex == safeIndex) return;
    setState(() => _currentIndex = safeIndex);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final user = widget.authController.currentUser;
        final l10n = AppLocalizations.of(context)!;
        final isAuthenticated = user != null;
        final isOwnerOrAgent =
            user != null && (user.isLandlord || user.isAgent);

        // Matches the 4-tab bottom navigation layout:
        // Guest:        Home | Community | Agents | Login
        // Tenant/Buyer: Home | Community | Agents | Profile
        // Owner/Agent:  Home | Properties | Messages | Profile (scoped to own houses)
        final List<Widget> pages = isOwnerOrAgent
            ? <Widget>[
                DashboardScreen(
                  authController: widget.authController,
                  propertyController: _propertyController,
                  onNavigateTab: _onTabSelected,
                ),
                LandlordPropertiesScreen(
                  propertyController: _propertyController,
                  authController: widget.authController,
                ),
                InquiriesScreen(authController: widget.authController),
                ProfileScreen(
                  authController: widget.authController,
                  propertyController: _propertyController,
                ),
              ]
            : <Widget>[
                DashboardScreen(
                  authController: widget.authController,
                  propertyController: _propertyController,
                  onNavigateTab: _onTabSelected,
                ),
                CommunityScreen(
                  authController: widget.authController,
                  propertyController: _propertyController,
                ),
                AgentsScreen(
                  authController: widget.authController,
                  propertyController: _propertyController,
                ),
                isAuthenticated
                    ? ProfileScreen(
                        authController: widget.authController,
                        propertyController: _propertyController,
                      )
                    : LoginScreen(
                        authController: widget.authController,
                        embeddedInTab: true,
                        onAuthSuccess: () => _onTabSelected(0),
                      ),
              ];

        final navBg = isDark ? const Color(0xFF0E1F19) : Colors.white;
        final navBorder = isDark
            ? const Color(0xFF1A352B)
            : AppColors.borderLight;

        return Scaffold(
          body: IndexedStack(index: _currentIndex, children: pages),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: navBg,
              border: Border(top: BorderSide(color: navBorder, width: 1)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(isDark ? 65 : 14),
                  blurRadius: 12,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 66,
                child: Row(
                  children: isOwnerOrAgent
                      ? [
                          _buildNavItem(
                            index: 0,
                            icon: Icons.home_outlined,
                            activeIcon: Icons.home_rounded,
                            label: l10n.navHome,
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 1,
                            icon: Icons.home_work_outlined,
                            activeIcon: Icons.home_work_rounded,
                            label: l10n.navProperties,
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 2,
                            icon: Icons.chat_bubble_outline_rounded,
                            activeIcon: Icons.chat_bubble_rounded,
                            label: l10n.navMessages,
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 3,
                            icon: Icons.person_outline_rounded,
                            activeIcon: Icons.person_rounded,
                            label: l10n.navProfile,
                            isDark: isDark,
                          ),
                        ]
                      : [
                          _buildNavItem(
                            index: 0,
                            icon: Icons.home_outlined,
                            activeIcon: Icons.home_rounded,
                            label: l10n.navHome,
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 1,
                            icon: Icons.groups_outlined,
                            activeIcon: Icons.groups_rounded,
                            label: l10n.navCommunity,
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 2,
                            icon: Icons.manage_accounts_outlined,
                            activeIcon: Icons.manage_accounts_rounded,
                            label: l10n.navAgents,
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 3,
                            icon: isAuthenticated
                                ? Icons.person_outline_rounded
                                : Icons.login_rounded,
                            activeIcon: isAuthenticated
                                ? Icons.person_rounded
                                : Icons.login_rounded,
                            label: isAuthenticated
                                ? l10n.navProfile
                                : l10n.navLogin,
                            isDark: isDark,
                          ),
                        ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isDark,
  }) {
    final isSelected = _currentIndex == index;
    final activePillBg = isDark
        ? const Color(0xFF1A3D30)
        : const Color(0xFFDCEEE4);
    final activeColor = isDark
        ? const Color(0xFF6EE7B7)
        : const Color(0xFF1A5638);
    final inactiveColor = isDark ? Colors.white60 : const Color(0xFF3E4C46);

    return Expanded(
      child: InkWell(
        onTap: () => _onTabSelected(index),
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected ? activePillBg : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                isSelected ? activeIcon : icon,
                size: 22,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
