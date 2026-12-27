import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/widgets/auth_required_sheet.dart';
import '../controllers/property_controller.dart';
import '../models/property.dart';
import '../services/property_service.dart';
import '../widgets/property_image_gallery.dart';
import '../widgets/property_card.dart';
import '../../favorites/services/favorite_service.dart';
import '../../inquiries/widgets/inquiry_bottom_sheet.dart';
import 'edit_property_screen.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final Property property;
  final PropertyController propertyController;
  final AuthController authController;

  const PropertyDetailsScreen({
    super.key,
    required this.property,
    required this.propertyController,
    required this.authController,
  });

  @override
  State<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends State<PropertyDetailsScreen> {
  late Property _property;
  final FavoriteService _favoriteService = FavoriteService();
  final PropertyService _propertyService = PropertyService();
  List<Property> _similarProperties = [];
  bool _isLoadingSimilar = true;
  bool _isFavorited = false;
  bool _isLoadingFavorite = false;

  @override
  void initState() {
    super.initState();
    _property = widget.property;
    if (widget.authController.currentUser != null) {
      _checkFavorite();
    }

    // Fetch freshest details from backend (public endpoint)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.propertyController.loadPropertyDetails(_property.id);
      if (mounted && widget.propertyController.selectedProperty != null) {
        setState(() {
          _property = widget.propertyController.selectedProperty!;
        });
      }
      _loadSimilarProperties();
    });
  }

  Future<void> _loadSimilarProperties() async {
    final result = await _propertyService.getSimilarProperties(_property.id);
    if (!mounted) return;
    setState(() {
      _similarProperties = result.isSuccess ? result.data ?? [] : [];
      _isLoadingSimilar = false;
    });
  }

  void _trackContact(String channel) {
    unawaited(_propertyService.recordContact(_property.id, channel));
  }

  String get _shareUrl =>
      'https://betora.et/property/${Uri.encodeComponent(_property.id)}';

  Future<void> _shareListing() async {
    final shareText = '${_property.title} • ${_property.formattedRent}\n$_shareUrl';
    try {
      await SharePlus.instance.share(
        ShareParams(
          subject: _property.title,
          text: shareText,
        ),
      );
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: shareText));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listing link copied to clipboard.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _checkFavorite() async {
    if (widget.authController.currentUser == null) return;
    final res = await _favoriteService.isFavorited(_property.id);
    if (res.isSuccess && mounted) {
      setState(() => _isFavorited = res.data ?? false);
    }
  }

  Future<void> _toggleFavorite() async {
    await AuthRequiredSheet.requireAuth(
      context,
      authController: widget.authController,
      title: 'Save Favorite Properties',
      description:
          'Log in or create a free account to save properties to your favorites list.',
      icon: Icons.favorite_border_rounded,
      onAuthenticated: _performToggleFavorite,
    );
  }

  Future<void> _performToggleFavorite() async {
    if (_isLoadingFavorite) return;
    setState(() => _isLoadingFavorite = true);
    final res = await _favoriteService.toggleFavorite(
      _property.id,
      _isFavorited,
    );
    if (!mounted) return;
    setState(() => _isLoadingFavorite = false);

    if (res.isSuccess) {
      setState(() => _isFavorited = res.data ?? !_isFavorited);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isFavorited
                ? 'Property saved to favorites'
                : 'Removed from favorites',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handleReportTap() async {
    await AuthRequiredSheet.requireAuth(
      context,
      authController: widget.authController,
      title: 'Report Listing',
      description:
          'Sign in to report misleading, duplicate, or suspicious listings to our moderation team.',
      icon: Icons.flag_outlined,
      onAuthenticated: _showReportDialog,
    );
  }

  Future<void> _showReportDialog() async {
    String selectedReason = 'INCORRECT_INFO';
    final notesController = TextEditingController();
    final propertyService = PropertyService();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Report Property'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedReason,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Reason'),
                items: const [
                  DropdownMenuItem(
                    value: 'INCORRECT_INFO',
                    child: Text('Incorrect information'),
                  ),
                  DropdownMenuItem(
                    value: 'WRONG_PRICE',
                    child: Text('Wrong price'),
                  ),
                  DropdownMenuItem(
                    value: 'ALREADY_SOLD_RENTED',
                    child: Text('Already sold or rented'),
                  ),
                  DropdownMenuItem(
                    value: 'DUPLICATE_LISTING',
                    child: Text('Duplicate listing'),
                  ),
                  DropdownMenuItem(
                    value: 'FAKE_PROPERTY',
                    child: Text('Fake or unavailable property'),
                  ),
                  DropdownMenuItem(
                    value: 'FRAUD',
                    child: Text('Suspected scam / fraud'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => selectedReason = val);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Additional details (optional)',
                  hintText: 'Share why this listing needs review...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true && mounted) {
      final res = await propertyService.reportProperty(
        propertyId: _property.id,
        reason: selectedReason,
        description: notesController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.isSuccess
                ? (res.data ?? 'Report submitted. Thank you!')
                : (res.error ?? 'Could not submit report'),
          ),
          backgroundColor: res.isSuccess ? AppColors.success : AppColors.error,
        ),
      );
    }
    notesController.dispose();
  }

  bool get _isOwner {
    final currentUser = widget.authController.currentUser;
    if (currentUser == null) return false;
    if (currentUser.isAdmin) return true;
    return currentUser.id == _property.landlordId;
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _callLandlord(String phone) async {
    _trackContact('CALL');
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _copyToClipboard(cleanPhone, 'Phone number');
      }
    } catch (_) {
      _copyToClipboard(cleanPhone, 'Phone number');
    }
  }

  Future<void> _smsLandlord(String phone) async {
    _trackContact('SMS');
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final message =
        'Selam, I am interested in your property on BetHome Ethiopia: "${_property.title}" (${_property.formattedRent})';
    final uri = Uri.parse(
      'sms:$cleanPhone?body=${Uri.encodeComponent(message)}',
    );
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _copyToClipboard(cleanPhone, 'Phone number');
      }
    } catch (_) {
      _copyToClipboard(cleanPhone, 'Phone number');
    }
  }

  String _normalizeWhatsAppPhone(String phone) {
    var digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0') && digits.length >= 10) {
      digits = '251${digits.substring(1)}';
    } else if (!digits.startsWith('251') && digits.length == 9) {
      digits = '251$digits';
    }
    return digits;
  }

  Future<void> _whatsappLandlord(String phone) async {
    _trackContact('WHATSAPP');
    final waPhone = _normalizeWhatsAppPhone(phone);
    final message =
        'Selam! I saw your property on BetHome Ethiopia: "${_property.title}" (${_property.formattedRent}). Is it still available?';
    final uri = Uri.parse(
      'https://wa.me/$waPhone?text=${Uri.encodeComponent(message)}',
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _copyToClipboard(phone, 'Phone number');
      }
    } catch (_) {
      _copyToClipboard(phone, 'Phone number');
    }
  }

  Future<void> _telegramLandlord(String phone) async {
    _trackContact('TELEGRAM');
    final username = (_property.landlord?.telegramUsername ?? '')
        .replaceFirst('@', '')
        .trim();
    final uri = username.isNotEmpty
        ? Uri.https('t.me', username, {
            'text': 'I am interested in ${_property.title} ($_shareUrl)',
          })
        : Uri.https('t.me', 'share/url', {
            'url': _shareUrl,
            'text':
                'Please contact ${_property.landlordDisplayName} about ${_property.title} at $phone',
          });
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      await SharePlus.instance.share(
        ShareParams(
          text:
              'Contact ${_property.landlordDisplayName} about ${_property.title}: $phone\n$_shareUrl',
        ),
      );
    }
  }

  Future<void> _toggleAvailability() async {
    final newStatus = !_property.isAvailable;
    final result = await widget.propertyController.toggleAvailability(
      _property.id,
      newStatus,
    );
    if (result.isSuccess && result.data != null && mounted) {
      setState(() {
        _property = result.data!;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _property.isAvailable
                ? 'Property is now listed as Available'
                : 'Property is now listed as Unavailable',
          ),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Property'),
        content: const Text(
          'Are you sure you want to permanently delete this property listing? This action cannot be undone.',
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
            child: const Text('Delete Listing'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final res = await widget.propertyController.deleteProperty(_property.id);
      if (res.isSuccess && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Property deleted successfully'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_property.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Share listing',
            onPressed: _shareListing,
          ),
          if (_isOwner) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit property',
              onPressed: () async {
                final updated = await Navigator.of(context).push<Property>(
                  MaterialPageRoute(
                    builder: (_) => EditPropertyScreen(
                      property: _property,
                      propertyController: widget.propertyController,
                    ),
                  ),
                );
                if (updated != null && mounted) {
                  setState(() {
                    _property = updated;
                  });
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: 'Delete property',
              color: AppColors.error,
              onPressed: _confirmDelete,
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.flag_outlined),
              tooltip: 'Report Listing',
              onPressed: _handleReportTap,
            ),
            IconButton(
              icon: Icon(
                _isFavorited
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: _isFavorited ? Colors.red : null,
              ),
              tooltip: _isFavorited ? 'Remove from Saved' : 'Save Property',
              onPressed: _toggleFavorite,
            ),
          ],
        ],
      ),
      bottomNavigationBar: _buildBottomActionBar(context),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Gallery
            PropertyImageGallery(images: _property.images, height: 280),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badges Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _property.listingType == ListingType.sale
                              ? const Color(0xFF7C3AED)
                              : AppColors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _property.listingType.displayName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primary.withAlpha(50),
                          ),
                        ),
                        child: Text(
                          _property.propertyType.displayName,
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _property.isAvailable
                              ? AppColors.primary.withAlpha(30)
                              : Colors.grey.withAlpha(40),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _property.isAvailable
                                    ? AppColors.primary
                                    : Colors.grey,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _property.isAvailable
                                  ? 'Available Now'
                                  : 'Not Available',
                              style: TextStyle(
                                color: _property.isAvailable
                                    ? (isDark
                                          ? AppColors.primaryLight
                                          : AppColors.primary)
                                    : (isDark
                                          ? Colors.white60
                                          : Colors.black54),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Rent Price
                  Text(
                    _property.formattedRent,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: isDark
                          ? AppColors.primaryLight
                          : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Title
                  Text(
                    _property.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Location
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 18,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _property.location.formattedLocation,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_property.location.landmark.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: Text(
                        'Near ${_property.location.landmark}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.textMutedDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),

                  if (_property.location.latitude != null &&
                      _property.location.longitude != null) ...[
                    const Text(
                      'Map location',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        height: 190,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(
                              _property.location.latitude!,
                              _property.location.longitude!,
                            ),
                            initialZoom: 15,
                            interactionOptions: const InteractionOptions(
                              flags:
                                  InteractiveFlag.all & ~InteractiveFlag.rotate,
                            ),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'et.betora.app',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(
                                    _property.location.latitude!,
                                    _property.location.longitude!,
                                  ),
                                  width: 40,
                                  height: 44,
                                  child: const Icon(
                                    Icons.location_pin,
                                    color: AppColors.error,
                                    size: 40,
                                  ),
                                ),
                              ],
                            ),
                            RichAttributionWidget(
                              attributions: [
                                TextSourceAttribution(
                                  'OpenStreetMap contributors',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Key Specifications Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildSpecTile(
                          context,
                          icon: Icons.king_bed_outlined,
                          title: 'Bedrooms',
                          value: '${_property.bedrooms}',
                        ),
                        Container(
                          width: 1,
                          height: 36,
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                        _buildSpecTile(
                          context,
                          icon: Icons.bathtub_outlined,
                          title: 'Bathrooms',
                          value: '${_property.bathrooms}',
                        ),
                        Container(
                          width: 1,
                          height: 36,
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                        _buildSpecTile(
                          context,
                          icon: Icons.square_foot_rounded,
                          title: 'Total Area',
                          value: '${_property.area.toStringAsFixed(0)} m²',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.visibility_outlined,
                        size: 16,
                        color: AppColors.textSecondaryLight,
                      ),
                      const SizedBox(width: 5),
                      Text('${_property.viewCount} views'),
                      const SizedBox(width: 16),
                      const Icon(
                        Icons.phone_in_talk_outlined,
                        size: 16,
                        color: AppColors.textSecondaryLight,
                      ),
                      const SizedBox(width: 5),
                      Text('${_property.contactCount} contacts'),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Description
                  const Text(
                    'Description',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _property.description,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: isDark ? Colors.white70 : const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Amenities
                  if (_property.amenities.isNotEmpty) ...[
                    const Text(
                      'Amenities & Features',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _property.amenities.map((amenity) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surfaceDark
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                amenity,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                  ],

                  if (_isLoadingSimilar || _similarProperties.isNotEmpty) ...[
                    Text(
                      'Similar listings',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_isLoadingSimilar)
                      const Center(child: CircularProgressIndicator())
                    else
                      SizedBox(
                        height: 250,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _similarProperties.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final similar = _similarProperties[index];
                            return SizedBox(
                              width: 280,
                              child: PropertyCard(
                                property: similar,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PropertyDetailsScreen(
                                      property: similar,
                                      propertyController:
                                          widget.propertyController,
                                      authController: widget.authController,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 24),
                  ],

                  // Landlord Information Card
                  const Text(
                    'Landlord Information',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildLandlordCard(context),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Icon(icon, size: 22, color: AppColors.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            color: isDark
                ? AppColors.textMutedDark
                : AppColors.textSecondaryLight,
          ),
        ),
      ],
    );
  }

  Widget _buildLandlordCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final landlordName = _property.landlordDisplayName;
    final phone = _property.landlordPhone;
    final landlord = _property.landlord;
    final isBroker = landlord?.role.toUpperCase() == 'AGENT';
    final isIdentityVerified = landlord?.isIdentityVerified == true;
    final isPhoneVerified = landlord?.isVerified == true;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary,
                child: Text(
                  landlordName.isNotEmpty ? landlordName[0].toUpperCase() : 'L',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      landlordName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          isBroker ? 'Broker' : 'Property owner',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.white70
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                        if (isIdentityVerified || isPhoneVerified) ...[
                          const SizedBox(width: 7),
                          Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: isDark
                                ? AppColors.primaryLight
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            isIdentityVerified
                                ? 'Identity verified'
                                : 'Phone verified',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? AppColors.primaryLight
                                  : AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (phone.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        phone,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.textMutedDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                IconButton.filledTonal(
                  icon: const Icon(
                    Icons.phone_rounded,
                    size: 20,
                    color: AppColors.navy,
                  ),
                  tooltip: 'Call owner',
                  onPressed: () => _callLandlord(phone),
                ),
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primarySoft,
                  ),
                  icon: const Icon(
                    Icons.chat_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  tooltip: 'WhatsApp owner',
                  onPressed: () => _whatsappLandlord(phone),
                ),
                IconButton.filledTonal(
                  icon: const Icon(
                    Icons.sms_outlined,
                    size: 20,
                    color: AppColors.secondary,
                  ),
                  tooltip: 'Send SMS',
                  onPressed: () => _smsLandlord(phone),
                ),
                IconButton.filledTonal(
                  icon: const Icon(
                    Icons.send_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  tooltip: 'Contact with Telegram',
                  onPressed: () => _telegramLandlord(phone),
                ),
                IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  tooltip: 'Copy phone number',
                  onPressed: () => _copyToClipboard(phone, 'Phone number'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomActionBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isOwner) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: Icon(
                    _property.isAvailable
                        ? Icons.pause_circle_outline
                        : Icons.play_circle_outline,
                  ),
                  label: Text(
                    _property.isAvailable ? 'Pause Listing' : 'Make Available',
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _toggleAvailability,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Listing'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    final updated = await Navigator.of(context).push<Property>(
                      MaterialPageRoute(
                        builder: (_) => EditPropertyScreen(
                          property: _property,
                          propertyController: widget.propertyController,
                        ),
                      ),
                    );
                    if (updated != null && mounted) {
                      setState(() {
                        _property = updated;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Tenant / Buyer action bar
    final phone = _property.landlordPhone;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _property.listingType == ListingType.sale
                            ? 'Sale Price'
                            : 'Monthly Rent',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        _property.formattedRent,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.primaryLight
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (phone.isNotEmpty) ...[
                  IconButton.filledTonal(
                    icon: const Icon(
                      Icons.phone_rounded,
                      color: AppColors.navy,
                    ),
                    tooltip: 'Call Owner ($phone)',
                    onPressed: () => _callLandlord(phone),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primarySoft,
                    ),
                    icon: const Icon(
                      Icons.chat_rounded,
                      color: AppColors.primary,
                    ),
                    tooltip: 'WhatsApp Owner',
                    onPressed: () => _whatsappLandlord(phone),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: Text(
                      _property.listingType == ListingType.sale
                          ? 'Inquire / Offer'
                          : 'Inquire / Visit',
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      AuthRequiredSheet.requireAuth(
                        context,
                        authController: widget.authController,
                        title: 'Sign In for In-App Messaging',
                        description:
                            'Log in to send in-app inquiries or schedule a property visit — or tap Call / WhatsApp right now without logging in!',
                        icon: Icons.chat_bubble_outline_rounded,
                        onAuthenticated: () async {
                          final authedUser = widget.authController.currentUser;
                          if (authedUser == null || !mounted) return;
                          InquiryBottomSheet.show(
                            context,
                            property: _property,
                            currentUser: authedUser,
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
