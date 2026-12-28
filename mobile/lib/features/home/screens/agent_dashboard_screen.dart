import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../properties/controllers/property_controller.dart';
import '../../properties/models/property.dart';
import '../../properties/screens/add_property_screen.dart';
import '../../properties/screens/landlord_properties_screen.dart';
import 'agents_screen.dart';

class AgentDashboardScreen extends StatefulWidget {
  final AuthController authController;
  final PropertyController propertyController;

  const AgentDashboardScreen({
    super.key,
    required this.authController,
    required this.propertyController,
  });

  @override
  State<AgentDashboardScreen> createState() => _AgentDashboardScreenState();
}

class _AgentDashboardScreenState extends State<AgentDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.propertyController.loadMyProperties(refresh: true);
    });
  }

  void _openMyProperties() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LandlordPropertiesScreen(
          propertyController: widget.propertyController,
          authController: widget.authController,
        ),
      ),
    );
  }

  void _openAddProperty() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddPropertyScreen(
          propertyController: widget.propertyController,
        ),
      ),
    );
  }

  void _openAgents() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AgentsScreen(
          authController: widget.authController,
          propertyController: widget.propertyController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final cardBg = isDark ? AppColors.cardDark : Colors.white;
    final cardBorder = isDark
        ? AppColors.borderDark
        : AppColors.borderLight;
    final titleColor = isDark ? Colors.white : AppColors.cardDark;
    final mutedColor = isDark
        ? const Color(0xFF9EA6A1)
        : const Color(0xFF5D6E66);

    return ListenableBuilder(
      listenable: widget.propertyController,
      builder: (context, _) {
        final props = widget.propertyController.myProperties;
        final totalCount = props.length;
        final activeCount = props
            .where((p) => p.status == PropertyStatus.active)
            .length;
        final pendingCount = props
            .where((p) => p.status == PropertyStatus.pendingReview)
            .length;
        final rejectedCount = props
            .where((p) => p.status == PropertyStatus.rejected)
            .length;
        final featuredCount = props.where((p) => p.isFeatured).length;
        final sitesCount = props
            .where(
              (p) =>
                  p.propertyType == PropertyType.commercial ||
                  p.propertyType == PropertyType.land ||
                  p.propertyType == PropertyType.office ||
                  p.propertyType == PropertyType.shop,
            )
            .length;

        return Scaffold(
          backgroundColor: pageBg,
          body: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () =>
                widget.propertyController.loadMyProperties(refresh: true),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Curved Green Gradient Header
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.primaryDark, AppColors.primary],
                      ),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(30),
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Agent Dashboard',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildHeaderStat(
                                    value: '$totalCount',
                                    label: 'Total',
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 36,
                                  color: Colors.white.withAlpha(65),
                                ),
                                Expanded(
                                  child: _buildHeaderStat(
                                    value: '$activeCount',
                                    label: 'Active',
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 36,
                                  color: Colors.white.withAlpha(65),
                                ),
                                Expanded(
                                  child: _buildHeaderStat(
                                    value: '$pendingCount',
                                    label: 'Pending',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Quick Actions Section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      'Quick Actions',
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildQuickActionCard(
                            cardBg: cardBg,
                            cardBorder: cardBorder,
                            iconBg: AppColors.primarySoftDark,
                            iconColor: AppColors.primaryLight,
                            icon: Icons.add_business_outlined,
                            label: 'Post a New\nProperty',
                            titleColor: titleColor,
                            isDark: isDark,
                            onTap: _openAddProperty,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildQuickActionCard(
                            cardBg: cardBg,
                            cardBorder: cardBorder,
                            iconBg: const Color(0xFF172744),
                            iconColor: const Color(0xFF60A5FA),
                            icon: Icons.apartment_rounded,
                            label: 'View Your\nProperties',
                            titleColor: titleColor,
                            isDark: isDark,
                            onTap: _openMyProperties,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildQuickActionCard(
                            cardBg: cardBg,
                            cardBorder: cardBorder,
                            iconBg: const Color(0xFF321B3A),
                            iconColor: const Color(0xFFD946EF),
                            icon: Icons.groups_rounded,
                            label: 'View Other\nAgents',
                            titleColor: titleColor,
                            isDark: isDark,
                            onTap: _openAgents,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

                  // Your Property Stats 2x2 Grid
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      'Your Property Stats',
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatTile(
                                cardBg: cardBg,
                                cardBorder: cardBorder,
                                iconBg: const Color(0xFF172744),
                                accentColor: const Color(0xFF3B82F6),
                                icon: Icons.apartment_rounded,
                                value: '$totalCount',
                                label: 'Total',
                                mutedColor: mutedColor,
                                isDark: isDark,
                                onTap: _openMyProperties,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatTile(
                                cardBg: cardBg,
                                cardBorder: cardBorder,
                                iconBg: AppColors.primarySoftDark,
                                accentColor: const Color(0xFF22C55E),
                                icon: Icons.check_circle_rounded,
                                value: '$activeCount',
                                label: 'Approved',
                                mutedColor: mutedColor,
                                isDark: isDark,
                                onTap: _openMyProperties,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatTile(
                                cardBg: cardBg,
                                cardBorder: cardBorder,
                                iconBg: const Color(0xFF382711),
                                accentColor: const Color(0xFFF59E0B),
                                icon: Icons.pending_actions_rounded,
                                value: '$pendingCount',
                                label: 'Pending',
                                mutedColor: mutedColor,
                                isDark: isDark,
                                onTap: _openMyProperties,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatTile(
                                cardBg: cardBg,
                                cardBorder: cardBorder,
                                iconBg: const Color(0xFF3A1A1A),
                                accentColor: const Color(0xFFEF4444),
                                icon: Icons.cancel_rounded,
                                value: '$rejectedCount',
                                label: 'Rejected',
                                mutedColor: mutedColor,
                                isDark: isDark,
                                onTap: _openMyProperties,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

                  // Other Stats Section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      'Other Stats',
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        _buildOtherStatRow(
                          cardBg: cardBg,
                          cardBorder: cardBorder,
                          iconBg: const Color(0xFF382711),
                          accentColor: const Color(0xFFF59E0B),
                          icon: Icons.star_rounded,
                          label: 'Your Featured Properties',
                          count: featuredCount,
                          titleColor: titleColor,
                          isDark: isDark,
                          onTap: _openMyProperties,
                        ),
                        const SizedBox(height: 12),
                        _buildOtherStatRow(
                          cardBg: cardBg,
                          cardBorder: cardBorder,
                          iconBg: const Color(0xFF321B3A),
                          accentColor: const Color(0xFFC026D3),
                          icon: Icons.language_rounded,
                          label: 'Real Estate Sites',
                          count: sitesCount,
                          titleColor: titleColor,
                          isDark: isDark,
                          onTap: _openMyProperties,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderStat({required String value, required String label}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withAlpha(220),
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required Color cardBg,
    required Color cardBorder,
    required Color iconBg,
    required Color iconColor,
    required IconData icon,
    required String label,
    required Color titleColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 132,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cardBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? iconBg : iconColor.withAlpha(32),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatTile({
    required Color cardBg,
    required Color cardBorder,
    required Color iconBg,
    required Color accentColor,
    required IconData icon,
    required String value,
    required String label,
    required Color mutedColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDark ? iconBg : accentColor.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(height: 14),
              Text(
                value,
                style: TextStyle(
                  color: accentColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtherStatRow({
    required Color cardBg,
    required Color cardBorder,
    required Color iconBg,
    required Color accentColor,
    required IconData icon,
    required String label,
    required int count,
    required Color titleColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark ? iconBg : accentColor.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 34),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? iconBg : accentColor.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
