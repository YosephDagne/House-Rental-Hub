import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../home/screens/community_screen.dart';
import '../../home/screens/main_navigation_shell.dart';
import '../../properties/controllers/property_controller.dart';
import '../../properties/screens/add_property_screen.dart';
import '../../properties/screens/landlord_properties_screen.dart';
import '../controllers/auth_controller.dart';
import 'become_agent_screen.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  final AuthController authController;
  final PropertyController? propertyController;

  const ProfileScreen({
    super.key,
    required this.authController,
    this.propertyController,
  });

  PropertyController _resolvePropertyController() =>
      propertyController ?? PropertyController();

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Text('Confirm Logout'),
          ],
        ),
        content: const Text('Are you sure you want to log out of BETORA?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await authController.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) =>
                        MainNavigationShell(authController: authController),
                  ),
                  (route) => false,
                );
              }
            },
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.help_outline_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Help & Support'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Need help with BETORA?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text('• Email: support@betora.et'),
            SizedBox(height: 6),
            Text('• Phone: +251 911 00 00 00'),
            SizedBox(height: 6),
            Text('• Hours: Mon–Sat, 8:30 AM – 6:00 PM'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0E110E) : const Color(0xFFF5F7F6);
    final cardBg = isDark ? const Color(0xFF1A1D1B) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF2B302D)
        : const Color(0xFFE2E8E5);
    final dividerColor = isDark
        ? const Color(0xFF2B302D)
        : const Color(0xFFEAEFED);
    final titleColor = isDark ? Colors.white : const Color(0xFF112A1F);
    final subtitleColor = isDark
        ? const Color(0xFF9EA6A1)
        : const Color(0xFF5D6E66);
    final sectionLabelColor = isDark
        ? const Color(0xFFB5BCB8)
        : const Color(0xFF476054);
    final iconColor = isDark
        ? const Color(0xFF54C78F)
        : const Color(0xFF1A5638);
    final avatarColor = isDark
        ? const Color(0xFF48BB88)
        : const Color(0xFF1A5638);
    final chevronColor = isDark
        ? const Color(0xFF7D8580)
        : const Color(0xFF8C9A93);
    final logoutBg = isDark ? const Color(0xFFFF8A8A) : const Color(0xFFE55B5B);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'My Profile',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: titleColor,
          ),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: authController,
          builder: (context, _) {
            final user = authController.currentUser;
            if (user == null) {
              return const Center(
                child: Text('No active profile found. Please log in.'),
              );
            }

            final contactSubtitle = user.email.isNotEmpty
                ? user.email
                : user.phoneNumber;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Centered Avatar & Identity
                      Center(
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: avatarColor,
                          backgroundImage:
                              (user.profileImage != null &&
                                  user.profileImage!.isNotEmpty)
                              ? NetworkImage(user.profileImage!)
                              : null,
                          child:
                              (user.profileImage == null ||
                                  user.profileImage!.isEmpty)
                              ? Text(
                                  user.initials,
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        user.fullName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      if (contactSubtitle.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          contactSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            color: subtitleColor,
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),

                      // My Account section
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 10),
                        child: Text(
                          'My Account',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: sectionLabelColor,
                          ),
                        ),
                      ),
                      _buildGroupedCard(
                        cardBg: cardBg,
                        borderColor: cardBorder,
                        dividerColor: dividerColor,
                        children: [
                          _buildRow(
                            icon: Icons.edit_outlined,
                            label: 'Edit Profile',
                            iconColor: iconColor,
                            textColor: titleColor,
                            chevronColor: chevronColor,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => EditProfileScreen(
                                    authController: authController,
                                  ),
                                ),
                              );
                            },
                          ),
                          _buildRow(
                            icon: Icons.add_home_work_outlined,
                            label: 'Post Property',
                            iconColor: iconColor,
                            textColor: titleColor,
                            chevronColor: chevronColor,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AddPropertyScreen(
                                    propertyController:
                                        _resolvePropertyController(),
                                    authController: authController,
                                  ),
                                ),
                              );
                            },
                          ),
                          _buildRow(
                            icon: Icons.location_on_outlined,
                            label: 'My Listings',
                            iconColor: iconColor,
                            textColor: titleColor,
                            chevronColor: chevronColor,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => LandlordPropertiesScreen(
                                    propertyController:
                                        _resolvePropertyController(),
                                    authController: authController,
                                  ),
                                ),
                              );
                            },
                          ),
                          _buildRow(
                            icon: Icons.meeting_room_outlined,
                            label: 'Room Sharing',
                            iconColor: iconColor,
                            textColor: titleColor,
                            chevronColor: chevronColor,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CommunityScreen(
                                    authController: authController,
                                    propertyController:
                                        _resolvePropertyController(),
                                  ),
                                ),
                              );
                            },
                          ),
                          _buildRow(
                            icon: Icons.bookmark_border_rounded,
                            label: 'My Room Listings',
                            iconColor: iconColor,
                            textColor: titleColor,
                            chevronColor: chevronColor,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => LandlordPropertiesScreen(
                                    propertyController:
                                        _resolvePropertyController(),
                                    authController: authController,
                                    roomsOnly: true,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Settings section
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 10),
                        child: Text(
                          'Settings',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: sectionLabelColor,
                          ),
                        ),
                      ),
                      _buildGroupedCard(
                        cardBg: cardBg,
                        borderColor: cardBorder,
                        dividerColor: dividerColor,
                        children: [
                          _buildRow(
                            icon: Icons.settings_outlined,
                            label: 'App Settings',
                            iconColor: iconColor,
                            textColor: titleColor,
                            chevronColor: chevronColor,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => SettingsScreen(
                                    authController: authController,
                                  ),
                                ),
                              );
                            },
                          ),
                          _buildRow(
                            icon: Icons.help_outline_rounded,
                            label: 'Help & Support',
                            iconColor: iconColor,
                            textColor: titleColor,
                            chevronColor: chevronColor,
                            onTap: () => _showHelpDialog(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),

                      // Become an Agent button
                      SizedBox(
                        height: 54,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => BecomeAgentScreen(
                                  authController: authController,
                                ),
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.work_outline_rounded,
                            color: iconColor,
                            size: 21,
                          ),
                          label: Text(
                            'Become an Agent',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: iconColor,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isDark
                                ? const Color(0xFF141816)
                                : Colors.white,
                            side: BorderSide(color: iconColor, width: 1.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Logout button
                      SizedBox(
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: () => _showLogoutConfirmation(context),
                          icon: const Icon(
                            Icons.logout_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                          label: const Text(
                            'Logout',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: logoutBg,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGroupedCard({
    required Color cardBg,
    required Color borderColor,
    required Color dividerColor,
    required List<Widget> children,
  }) {
    final separated = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      separated.add(children[i]);
      if (i < children.length - 1) {
        separated.add(Divider(height: 1, thickness: 1, color: dividerColor));
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(children: separated),
      ),
    );
  }

  Widget _buildRow({
    required IconData icon,
    required String label,
    required Color iconColor,
    required Color textColor,
    required Color chevronColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 22, color: iconColor),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: chevronColor,
            ),
          ],
        ),
      ),
    );
  }
}
