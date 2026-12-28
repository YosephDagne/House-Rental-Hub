import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/services/api_service.dart';
import '../controllers/auth_controller.dart';

class SettingsScreen extends StatelessWidget {
  final AuthController authController;

  const SettingsScreen({super.key, required this.authController});

  Future<void> _showThemePicker(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    ThemeMode selected = authController.themeMode;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final dialogBg = isDark ? AppColors.cardDark : Colors.white;
        final textColor = isDark ? Colors.white : AppColors.cardDark;
        final accent = isDark
            ? AppColors.primaryLight
            : AppColors.primary;
        final unselectedRing = isDark
            ? Colors.white.withAlpha(220)
            : const Color(0xFF6B7280);

        return StatefulBuilder(
          builder: (ctx, setDialogState) => Dialog(
            backgroundColor: dialogBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
            insetPadding: const EdgeInsets.symmetric(horizontal: 28),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose Theme',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildRadioOption(
                    label: 'Light',
                    selected: selected == ThemeMode.light,
                    accent: accent,
                    textColor: textColor,
                    unselectedRing: unselectedRing,
                    onTap: () => setDialogState(() => selected = ThemeMode.light),
                  ),
                  _buildRadioOption(
                    label: 'Dark',
                    selected: selected == ThemeMode.dark,
                    accent: accent,
                    textColor: textColor,
                    unselectedRing: unselectedRing,
                    onTap: () => setDialogState(() => selected = ThemeMode.dark),
                  ),
                  _buildRadioOption(
                    label: 'System Default',
                    selected: selected == ThemeMode.system,
                    accent: accent,
                    textColor: textColor,
                    unselectedRing: unselectedRing,
                    onTap: () => setDialogState(() => selected = ThemeMode.system),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: accent,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          authController.setThemeMode(selected);
                          Navigator.of(ctx).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: isDark
                              ? AppColors.backgroundDark
                              : Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Save',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showLanguagePicker(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String selectedCode = authController.locale.languageCode;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final dialogBg = isDark ? AppColors.cardDark : Colors.white;
        final textColor = isDark ? Colors.white : AppColors.cardDark;
        final accent = isDark
            ? AppColors.primaryLight
            : AppColors.primary;
        final unselectedRing = isDark
            ? Colors.white.withAlpha(220)
            : const Color(0xFF6B7280);

        return StatefulBuilder(
          builder: (ctx, setDialogState) => Dialog(
            backgroundColor: dialogBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
            insetPadding: const EdgeInsets.symmetric(horizontal: 28),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose Language',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildRadioOption(
                    label: 'English',
                    selected: selectedCode == 'en',
                    accent: accent,
                    textColor: textColor,
                    unselectedRing: unselectedRing,
                    onTap: () => setDialogState(() => selectedCode = 'en'),
                  ),
                  _buildRadioOption(
                    label: 'Amharic (አማርኛ)',
                    selected: selectedCode == 'am',
                    accent: accent,
                    textColor: textColor,
                    unselectedRing: unselectedRing,
                    onTap: () => setDialogState(() => selectedCode = 'am'),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: accent,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await authController.setLocale(Locale(selectedCode));
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: isDark
                              ? AppColors.backgroundDark
                              : Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Save',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRadioOption({
    required String label,
    required bool selected,
    required Color accent,
    required Color textColor,
    required Color unselectedRing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? accent : unselectedRing,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authController,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bgColor = isDark
            ? AppColors.backgroundDark
            : AppColors.backgroundLight;
        final titleColor = isDark ? Colors.white : AppColors.cardDark;
        final subtitleColor = isDark
            ? const Color(0xFFAEB5B0)
            : const Color(0xFF5D6E66);
        final iconColor = isDark
            ? const Color(0xFF52C78B)
            : AppColors.primary;
        final themeLabel = switch (authController.themeMode) {
          ThemeMode.light => 'Light',
          ThemeMode.dark => 'Dark',
          ThemeMode.system => 'System Default',
        };
        final languageLabel = authController.locale.languageCode == 'am'
            ? 'Amharic (አማርኛ)'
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
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AboutUsScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AboutUsScreen extends StatefulWidget {
  const AboutUsScreen({super.key});

  @override
  State<AboutUsScreen> createState() => _AboutUsScreenState();
}

class _AboutUsScreenState extends State<AboutUsScreen> {
  String _appName = 'BETORA';
  String _supportPhone = '';
  String _supportEmail = '';
  String _websiteUrl = '';
  String _privacyPolicy = '';
  String _termsOfService = '';

  @override
  void initState() {
    super.initState();
    _loadAbout();
  }

  Future<void> _loadAbout() async {
    final res = await ApiService().get('/api/settings/about');
    if (!mounted || !res.isSuccess || res.data == null) return;
    final raw = res.data!['data'];
    final about = raw is Map<String, dynamic> && raw['about'] is Map<String, dynamic>
        ? raw['about'] as Map<String, dynamic>
        : (res.data!['about'] is Map<String, dynamic>
            ? res.data!['about'] as Map<String, dynamic>
            : <String, dynamic>{});
    setState(() {
      _appName = (about['appName'] as String?)?.trim().isNotEmpty == true
          ? (about['appName'] as String).trim()
          : 'BETORA';
      _supportPhone = (about['supportPhone'] as String?)?.trim() ?? '';
      _supportEmail = (about['supportEmail'] as String?)?.trim() ?? '';
      _websiteUrl = (about['websiteUrl'] as String?)?.trim() ?? '';
      _privacyPolicy = (about['privacyPolicy'] as String?)?.trim() ?? '';
      _termsOfService = (about['termsOfService'] as String?)?.trim() ?? '';
    });
  }

  Future<void> _openContact(Uri uri, String fallback) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(fallback), behavior: SnackBarBehavior.floating),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(fallback), behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  void _showComingSoon(BuildContext context, String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label is not configured yet.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showLegalDialog(BuildContext context, String title, String content) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(content)),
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
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final cardBg = isDark ? AppColors.cardDark : Colors.white;
    final cardBorder = isDark
        ? AppColors.borderDark
        : AppColors.borderLight;
    final titleColor = isDark ? Colors.white : AppColors.cardDark;
    final subtitleColor = isDark
        ? const Color(0xFF9EA6A1)
        : const Color(0xFF5D6E66);
    final accent = isDark ? AppColors.primaryLight : AppColors.primary;
    final dividerColor = isDark
        ? AppColors.borderDark
        : const Color(0xFFEBF0ED);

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
          'About Us',
          style: TextStyle(
            color: titleColor,
            fontSize: 21,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // Brand / Version Card
            Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _appName,
                    style: TextStyle(
                      color: accent,
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.primarySoftDark
                          : const Color(0xFFEAF3EE),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'v1.0.0 Build 1',
                      style: TextStyle(
                        color: accent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('You are using the latest version.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.system_update_rounded,
                        color: accent,
                        size: 20,
                      ),
                      label: Text(
                        'Check for Updates',
                        style: TextStyle(
                          color: accent,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: accent, width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 10),
              child: Text(
                'GET IN TOUCH',
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                children: [
                  _buildContactTile(
                    icon: Icons.call_rounded,
                    iconBg: const Color(0xFF3E1B1B),
                    iconColor: const Color(0xFFEF4444),
                    title: 'Phone Support',
                    subtitle: _supportPhone.isNotEmpty
                        ? _supportPhone
                        : 'Not configured',
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    isDark: isDark,
                    onTap: () {
                      if (_supportPhone.isEmpty) {
                        _showComingSoon(context, 'Phone support');
                        return;
                      }
                      _openContact(
                        Uri(scheme: 'tel', path: _supportPhone),
                        _supportPhone,
                      );
                    },
                  ),
                  Divider(height: 1, indent: 18, endIndent: 18, color: dividerColor),
                  _buildContactTile(
                    icon: Icons.email_rounded,
                    iconBg: const Color(0xFF3A2B12),
                    iconColor: const Color(0xFFF59E0B),
                    title: 'Email Us',
                    subtitle: _supportEmail.isNotEmpty
                        ? _supportEmail
                        : 'Not configured',
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    isDark: isDark,
                    onTap: () {
                      if (_supportEmail.isEmpty) {
                        _showComingSoon(context, 'Support email');
                        return;
                      }
                      _openContact(
                        Uri(scheme: 'mailto', path: _supportEmail),
                        _supportEmail,
                      );
                    },
                  ),
                  Divider(height: 1, indent: 18, endIndent: 18, color: dividerColor),
                  _buildContactTile(
                    icon: Icons.language_rounded,
                    iconBg: const Color(0xFF152942),
                    iconColor: const Color(0xFF38BDF8),
                    title: 'Visit Website',
                    subtitle: _websiteUrl.isNotEmpty
                        ? _websiteUrl
                        : 'Not configured',
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    isDark: isDark,
                    onTap: () {
                      if (_websiteUrl.isEmpty) {
                        _showComingSoon(context, 'Website');
                        return;
                      }
                      final raw = _websiteUrl.startsWith('http')
                          ? _websiteUrl
                          : 'https://$_websiteUrl';
                      _openContact(Uri.parse(raw), _websiteUrl);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 10),
              child: Text(
                'LEGAL',
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                children: [
                  _buildContactTile(
                    icon: Icons.privacy_tip_rounded,
                    iconBg: const Color(0xFF2D1938),
                    iconColor: const Color(0xFFC084FC),
                    title: 'Privacy Policy',
                    subtitle: 'Read our privacy policy',
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    isDark: isDark,
                    onTap: () => _showLegalDialog(
                      context,
                      'Privacy Policy',
                      _privacyPolicy.isNotEmpty
                          ? _privacyPolicy
                          : 'Privacy policy has not been configured yet.',
                    ),
                  ),
                  Divider(height: 1, indent: 18, endIndent: 18, color: dividerColor),
                  _buildContactTile(
                    icon: Icons.description_rounded,
                    iconBg: const Color(0xFF132D22),
                    iconColor: AppColors.primaryLight,
                    title: 'Terms of Service',
                    subtitle: 'Read our terms of service',
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    isDark: isDark,
                    onTap: () => _showLegalDialog(
                      context,
                      'Terms of Service',
                      _termsOfService.isNotEmpty
                          ? _termsOfService
                          : 'Terms of service have not been configured yet.',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Color titleColor,
    required Color subtitleColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDark ? iconBg : iconColor.withAlpha(28),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: subtitleColor,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
