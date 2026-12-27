import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../controllers/auth_controller.dart';

class SettingsScreen extends StatelessWidget {
  final AuthController authController;

  const SettingsScreen({super.key, required this.authController});

  void _showThemePicker(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('App Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildOptionTile(
              ctx,
              label: 'Light',
              icon: Icons.light_mode_rounded,
              selected: !isDark,
              onTap: () {
                if (isDark) authController.toggleTheme();
                Navigator.of(ctx).pop();
              },
            ),
            _buildOptionTile(
              ctx,
              label: 'Dark',
              icon: Icons.dark_mode_rounded,
              selected: isDark,
              onTap: () {
                if (!isDark) authController.toggleTheme();
                Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguagePicker(BuildContext context) {
    final currentCode = authController.locale.languageCode;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildOptionTile(
              ctx,
              label: 'English',
              icon: Icons.language_rounded,
              selected: currentCode == 'en',
              onTap: () async {
                Navigator.of(ctx).pop();
                await authController.setLocale(const Locale('en'));
              },
            ),
            _buildOptionTile(
              ctx,
              label: 'አማርኛ',
              icon: Icons.translate_rounded,
              selected: currentCode == 'am',
              onTap: () async {
                Navigator.of(ctx).pop();
                await authController.setLocale(const Locale('am'));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('About Us'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'BETORA Ethiopia',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text(
              'Find your place. Make it home. BETORA connects renters, buyers, landlords, and agents across Ethiopia.',
            ),
            SizedBox(height: 12),
            Text('Version 1.0.0', style: TextStyle(color: Colors.grey)),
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

  Widget _buildOptionTile(
    BuildContext context, {
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final accent = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF48BB88)
        : const Color(0xFF1A5638);
    return ListTile(
      leading: Icon(icon, color: selected ? accent : Colors.grey),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      trailing: selected ? Icon(Icons.check_rounded, color: accent) : null,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authController,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bgColor = isDark
            ? const Color(0xFF0E110E)
            : const Color(0xFFF5F7F6);
        final titleColor = isDark ? Colors.white : const Color(0xFF112A1F);
        final subtitleColor = isDark
            ? const Color(0xFFAEB5B0)
            : const Color(0xFF5D6E66);
        final iconColor = isDark
            ? const Color(0xFF52C78B)
            : const Color(0xFF1A5638);
        final themeLabel = isDark ? 'Dark' : 'Light';
        final languageLabel = authController.locale.languageCode == 'am'
            ? 'አማርኛ'
            : 'English';

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: bgColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: titleColor),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              'Settings',
              style: TextStyle(
                color: titleColor,
                fontSize: 21,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 6,
                  ),
                  leading: Icon(
                    Icons.brightness_6_outlined,
                    color: iconColor,
                    size: 26,
                  ),
                  title: Text(
                    'App Theme',
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      themeLabel,
                      style: TextStyle(color: subtitleColor, fontSize: 14.5),
                    ),
                  ),
                  onTap: () => _showThemePicker(context),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 6,
                  ),
                  leading: Icon(
                    Icons.language_rounded,
                    color: iconColor,
                    size: 26,
                  ),
                  title: Text(
                    'Language',
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      languageLabel,
                      style: TextStyle(color: subtitleColor, fontSize: 14.5),
                    ),
                  ),
                  onTap: () => _showLanguagePicker(context),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 10,
                  ),
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: iconColor,
                    size: 26,
                  ),
                  title: Text(
                    'About Us',
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: titleColor,
                    size: 24,
                  ),
                  onTap: () => _showAboutDialog(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
