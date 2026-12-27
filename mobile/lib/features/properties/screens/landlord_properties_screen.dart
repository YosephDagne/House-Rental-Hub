import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/property_controller.dart';
import '../models/property.dart';
import '../widgets/property_card.dart';
import 'add_property_screen.dart';
import 'edit_property_screen.dart';
import 'property_details_screen.dart';

class LandlordPropertiesScreen extends StatefulWidget {
  final PropertyController propertyController;
  final AuthController authController;
  final bool roomsOnly;

  const LandlordPropertiesScreen({
    super.key,
    required this.propertyController,
    required this.authController,
    this.roomsOnly = false,
  });

  @override
  State<LandlordPropertiesScreen> createState() =>
      _LandlordPropertiesScreenState();
}

class _LandlordPropertiesScreenState extends State<LandlordPropertiesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.propertyController.loadMyProperties(refresh: true);
    });
  }

  Future<void> _handleDelete(Property property) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Property Listing?'),
        content: Text(
          'Are you sure you want to delete "${property.title}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final res = await widget.propertyController.deleteProperty(property.id);
      if (res.isSuccess && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Property removed successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.propertyController.errorMessage ??
                  'Failed to delete property',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleToggleAvailability(Property property, bool val) async {
    final res = await widget.propertyController.toggleAvailability(
      property.id,
      val,
    );
    if (res.isSuccess && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            val ? 'Property marked as Available' : 'Property listing paused',
          ),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handleMarkComplete(Property property) async {
    final isRent = property.listingType == ListingType.rent;
    final status = isRent ? 'RENTED' : 'SOLD';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isRent ? 'Mark as rented?' : 'Mark as sold?'),
        content: Text('This listing will no longer appear as available.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await widget.propertyController.updateStatus(
      property.id,
      status,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.isSuccess
              ? (isRent
                    ? 'Listing marked as rented.'
                    : 'Listing marked as sold.')
              : (result.error ?? 'Could not update listing status.'),
        ),
        backgroundColor: result.isSuccess ? AppColors.success : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: widget.propertyController,
      builder: (context, _) {
        final pc = widget.propertyController;
        final myProps = widget.roomsOnly
            ? pc.myProperties
                .where(
                  (p) =>
                      p.propertyType == PropertyType.room ||
                      p.propertyType == PropertyType.studio,
                )
                .toList()
            : pc.myProperties;

        final totalCount = myProps.length;
        final availableCount = myProps.where((p) => p.isAvailable).length;
        final pausedCount = totalCount - availableCount;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.roomsOnly ? 'My Room Listings' : 'My House Listings',
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh listings',
                onPressed: () => pc.loadMyProperties(refresh: true),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'landlord_props_fab',
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add House'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddPropertyScreen(
                    propertyController: widget.propertyController,
                  ),
                ),
              );
            },
          ),
          body: pc.isLoadingMyProperties && myProps.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => pc.loadMyProperties(refresh: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 80),
                    children: [
                      // Statistics Header
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                context,
                                label: 'Total',
                                value: '$totalCount',
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatCard(
                                context,
                                label: 'Live',
                                value:
                                    '${myProps.where((p) => p.status == PropertyStatus.active && p.isAvailable).length}',
                                color: const Color(0xFF10B981),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatCard(
                                context,
                                label: 'Pending',
                                value:
                                    '${myProps.where((p) => p.status == PropertyStatus.pendingReview).length}',
                                color: const Color(0xFFF59E0B),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatCard(
                                context,
                                label: 'Drafts',
                                value:
                                    '${myProps.where((p) => p.status == PropertyStatus.draft).length}',
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildStatCard(
                                context,
                                label: 'Paused',
                                value: '$pausedCount',
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (myProps.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 60,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withAlpha(20),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.home_work_rounded,
                                    size: 40,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'No listings published yet',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Add your rental houses, villas, or apartments in Addis Ababa and regions to start receiving inquiries from verified tenants.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isDark
                                        ? Colors.white60
                                        : AppColors.textSecondaryLight,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton.icon(
                                  icon: const Icon(Icons.add_home_work_rounded),
                                  label: const Text(
                                    'Publish Your First Property',
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 14,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => AddPropertyScreen(
                                          propertyController:
                                              widget.propertyController,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ...myProps.map((prop) {
                          return PropertyCard(
                            property: prop,
                            showLandlordControls: true,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PropertyDetailsScreen(
                                    property: prop,
                                    propertyController:
                                        widget.propertyController,
                                    authController: widget.authController,
                                  ),
                                ),
                              );
                            },
                            onEdit: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => EditPropertyScreen(
                                    property: prop,
                                    propertyController:
                                        widget.propertyController,
                                  ),
                                ),
                              );
                            },
                            onDelete: () => _handleDelete(prop),
                            onToggleAvailability:
                                prop.status == PropertyStatus.active
                                ? (val) => _handleToggleAvailability(prop, val)
                                : null,
                            onMarkComplete:
                                prop.status == PropertyStatus.active &&
                                    prop.isAvailable
                                ? () => _handleMarkComplete(prop)
                                : null,
                          );
                        }),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isDark
                  ? AppColors.textMutedDark
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}
