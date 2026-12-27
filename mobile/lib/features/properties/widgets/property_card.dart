import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../models/property.dart';

class PropertyCard extends StatelessWidget {
  final Property property;
  final VoidCallback? onTap;
  final bool showLandlordControls;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onMarkComplete;
  final ValueChanged<bool>? onToggleAvailability;

  const PropertyCard({
    super.key,
    required this.property,
    this.onTap,
    this.showLandlordControls = false,
    this.onEdit,
    this.onDelete,
    this.onMarkComplete,
    this.onToggleAvailability,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: isDark ? 1 : 2,
      shadowColor: Colors.black.withAlpha(25),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Stack
            Stack(
              children: [
                _buildPropertyImage(context),
                // Property Badges
                Positioned(
                  top: 12,
                  left: 12,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: property.listingType == ListingType.sale
                              ? const Color(0xFF7C3AED)
                              : AppColors.primary,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(50),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          property.listingType.displayName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(160),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          property.propertyType.displayName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      if (property.videoUrl.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(160),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.videocam_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Video',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Availability / Lifecycle Status Badge
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: property.status == PropertyStatus.draft
                          ? const Color(0xFFD97706)
                          : property.status == PropertyStatus.pendingReview
                          ? const Color(0xFF0284C7)
                          : property.isAvailable
                          ? AppColors.primary
                          : const Color(0xFF64748B),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: property.isAvailable
                                ? Colors.white
                                : Colors.white70,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          property.status == PropertyStatus.draft
                              ? 'Draft'
                              : property.status == PropertyStatus.pendingReview
                              ? 'Pending Review'
                              : property.status == PropertyStatus.rented
                              ? 'Rented'
                              : property.status == PropertyStatus.sold
                              ? 'Sold'
                              : property.status == PropertyStatus.expired
                              ? 'Expired'
                              : (property.isAvailable
                                    ? 'Available'
                                    : 'Unavailable'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Property Info
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rent Price
                  Text(
                    property.formattedRent,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? AppColors.primaryLight
                          : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Title
                  Text(
                    property.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Location
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: isDark
                            ? AppColors.textMutedDark
                            : AppColors.textSecondaryLight,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          property.location.formattedLocation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.textMutedDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Divider
                  Divider(
                    height: 1,
                    color: isDark
                        ? AppColors.borderDark
                        : AppColors.borderLight,
                  ),
                  const SizedBox(height: 10),

                  // Specifications Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSpecItem(
                        context,
                        icon: Icons.king_bed_outlined,
                        label: property.bedrooms == 1
                            ? '1 Bed'
                            : '${property.bedrooms} Beds',
                      ),
                      _buildSpecItem(
                        context,
                        icon: Icons.bathtub_outlined,
                        label: property.bathrooms == 1
                            ? '1 Bath'
                            : '${property.bathrooms} Baths',
                      ),
                      _buildSpecItem(
                        context,
                        icon: Icons.square_foot_rounded,
                        label: '${property.area.toStringAsFixed(0)} m²',
                      ),
                    ],
                  ),

                  if (showLandlordControls) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.visibility_outlined,
                          size: 14,
                          color: AppColors.textSecondaryLight,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${property.viewCount} views',
                          style: const TextStyle(fontSize: 11),
                        ),
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.phone_in_talk_outlined,
                          size: 14,
                          color: AppColors.textSecondaryLight,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${property.contactCount} contacts',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ],

                  // Landlord Controls
                  if (showLandlordControls) ...[
                    const SizedBox(height: 12),
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        // Availability Toggle Switch
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Transform.scale(
                              scale: 0.8,
                              child: Switch(
                                value: property.isAvailable,
                                activeThumbColor: AppColors.primary,
                                onChanged: onToggleAvailability != null
                                    ? (val) => onToggleAvailability!(val)
                                    : null,
                              ),
                            ),
                            Text(
                              property.isAvailable ? 'Active' : 'Paused',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: property.isAvailable
                                    ? (isDark
                                          ? AppColors.primaryLight
                                          : AppColors.primary)
                                    : (isDark
                                          ? Colors.white60
                                          : Colors.black45),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        if (onMarkComplete != null)
                          IconButton(
                            icon: const Icon(Icons.task_alt_rounded, size: 20),
                            tooltip: property.listingType == ListingType.rent
                                ? 'Mark as rented'
                                : 'Mark as sold',
                            color: AppColors.primary,
                            onPressed: onMarkComplete,
                          ),
                        // Edit button
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          tooltip: 'Edit property',
                          color: AppColors.secondary,
                          onPressed: onEdit,
                        ),
                        // Delete button
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                          ),
                          tooltip: 'Delete property',
                          color: AppColors.error,
                          onPressed: onDelete,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertyImage(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imageUrl = property.primaryImageUrl;

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        child: imageUrl.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFE2E8F0),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary.withAlpha(120),
                      ),
                    ),
                  ),
                ),
                errorWidget: (context, url, error) =>
                    _buildPlaceholder(context),
              )
            : _buildPlaceholder(context),
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(
            opacity: isDark ? 0.35 : 0.45,
            child: Image.asset(
              'assets/images/logo.png',
              width: 46,
              height: 46,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'BETORA Ethiopia',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white38 : Colors.black38,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecItem(
    BuildContext context, {
    required IconData icon,
    required String label,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: isDark
              ? AppColors.textMutedDark
              : AppColors.textSecondaryLight,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
          ),
        ),
      ],
    );
  }
}
