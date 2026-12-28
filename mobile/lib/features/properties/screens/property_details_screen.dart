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

  String _formatPostedDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _formatFurnishing(String raw) {
    switch (raw.toUpperCase()) {
      case 'FURNISHED':
        return 'Furnished';
      case 'PARTIALLY_FURNISHED':
        return 'Partially Furnished';
      case 'UNFURNISHED':
        return 'Unfurnished';
      default:
        return raw.replaceAll('_', ' ');
    }
  }

  String _formatPriceHero() {
    final amount = _property.monthlyRent
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
    if (_property.listingType == ListingType.sale) {
      return 'ETB $amount';
    }
    return 'ETB $amount / ${_property.priceType == 'YEARLY' ? 'yr' : 'mo'}';
  }

  Widget _buildFloatingCircleButton({
    required IconData icon,
    required VoidCallback onPressed,
    String? tooltip,
    Color iconColor = Colors.white,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip ?? '',
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: iconColor, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Row(
      children: [
        Container(
          width: 3.5,
          height: 20,
          decoration: BoxDecoration(
            color: isDark ? AppColors.primaryLight : AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : AppColors.textPrimaryLight,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewTile({
    required IconData icon,
    required String value,
    required String label,
    required Color accentColor,
    required bool isDark,
  }) {
    final tileBg = isDark ? AppColors.cardDark : const Color(0xFFF3F6F4);
    final borderCol =
        isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.borderLight;
    final labelColor =
        isDark ? const Color(0xFF9CA3AF) : AppColors.textSecondaryLight;

    return Container(
      constraints: const BoxConstraints(minWidth: 92),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: tileBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.16 : 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: accentColor),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: accentColor,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: labelColor,
            ),
          ),
        ],
      ),
    );
  }

  void _showContactSheet(BuildContext context) {
    final phone = _property.landlordPhone;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.surfaceDark : Colors.white;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimaryLight;

    showModalBottomSheet(
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Contact ${_property.landlordDisplayName}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              if (phone.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  phone,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? const Color(0xFF9CA3AF)
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              if (phone.isNotEmpty) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.phone_rounded,
                      color: Color(0xFF1A5638)),
                  title: const Text('Call Owner'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _callLandlord(phone);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.chat_rounded,
                      color: Color(0xFF25D366)),
                  title: const Text('WhatsApp'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _whatsappLandlord(phone);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.sms_outlined, color: Color(0xFFF59E0B)),
                  title: const Text('Send SMS'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _smsLandlord(phone);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.send_rounded, color: Color(0xFF2AABEE)),
                  title: const Text('Telegram'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _telegramLandlord(phone);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.copy_rounded),
                  title: const Text('Copy Phone Number'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _copyToClipboard(phone, 'Phone number');
                  },
                ),
              ],
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.calendar_month_outlined,
                  color: Color(0xFF48C785),
                ),
                title: Text(
                  _property.listingType == ListingType.sale
                      ? 'Send Inquiry / Offer'
                      : 'Schedule Visit / Inquire',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  AuthRequiredSheet.requireAuth(
                    context,
                    authController: widget.authController,
                    title: 'Sign In for In-App Messaging',
                    description:
                        'Log in to send in-app inquiries or schedule a property visit.',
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
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? AppColors.backgroundDark : Colors.white;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? const Color(0xFF9CA3AF) : AppColors.textSecondaryLight;
    final greenAccent =
        isDark ? const Color(0xFF3FA36C) : AppColors.primary;
    final greenBadgeBg =
        isDark ? AppColors.primarySoftDark : const Color(0xFFEAF4EE);
    final greenBadgeText =
        isDark ? AppColors.primaryLight : AppColors.primary;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF8FAFC);
    final borderCol =
        isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.borderLight;

    return Scaffold(
      backgroundColor: pageBg,
      bottomNavigationBar: _buildBottomActionBar(context),
      body: CustomScrollView(
        slivers: [
          // Collapsing Hero Image + Floating Circular Action Buttons
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            elevation: 0,
            backgroundColor: pageBg,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            leadingWidth: 64,
            leading: Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Center(
                child: _buildFloatingCircleButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
            actions: [
              if (!_isOwner)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Center(
                    child: _buildFloatingCircleButton(
                      icon: _isFavorited
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      iconColor: _isFavorited ? Colors.redAccent : Colors.white,
                      tooltip:
                          _isFavorited ? 'Remove from Saved' : 'Save Property',
                      onPressed: _toggleFavorite,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Center(
                  child: _buildFloatingCircleButton(
                    icon: Icons.reply_rounded,
                    tooltip: 'Share listing',
                    onPressed: _shareListing,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: _buildFloatingCircleButton(
                    icon: Icons.more_vert_rounded,
                    tooltip: 'More actions',
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor:
                            isDark ? AppColors.surfaceDark : Colors.white,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (ctx) => SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_isOwner) ...[
                                ListTile(
                                  leading: const Icon(Icons.edit_outlined),
                                  title: const Text('Edit property'),
                                  onTap: () async {
                                    Navigator.pop(ctx);
                                    final updated = await Navigator.of(context)
                                        .push<Property>(
                                      MaterialPageRoute(
                                        builder: (_) => EditPropertyScreen(
                                          property: _property,
                                          propertyController:
                                              widget.propertyController,
                                        ),
                                      ),
                                    );
                                    if (updated != null && mounted) {
                                      setState(() => _property = updated);
                                    }
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.error,
                                  ),
                                  title: const Text(
                                    'Delete property',
                                    style: TextStyle(color: AppColors.error),
                                  ),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _confirmDelete();
                                  },
                                ),
                              ] else
                                ListTile(
                                  leading: const Icon(Icons.flag_outlined),
                                  title: const Text('Report Listing'),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _handleReportTap();
                                  },
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: PropertyImageGallery(
                images: _property.images,
                height: 360,
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    _property.title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Price + Sale/Rent Badge
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          _formatPriceHero(),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: greenAccent,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: greenBadgeBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _property.listingType == ListingType.sale
                              ? 'Sale'
                              : 'Rent',
                          style: TextStyle(
                            color: greenBadgeText,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Location Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: greenBadgeText,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _property.location.formattedLocation,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_property.location.landmark.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Padding(
                      padding: const EdgeInsets.only(left: 26),
                      child: Text(
                        'Near ${_property.location.landmark}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: textSecondary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),

                  // Views, Contacts & Posted Date Meta Row
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.visibility_outlined,
                            size: 15,
                            color: textSecondary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${_property.viewCount} views',
                            style: TextStyle(
                              fontSize: 13,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                      if (_property.contactCount > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.phone_in_talk_outlined,
                              size: 14,
                              color: textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${_property.contactCount} contacts',
                              style: TextStyle(
                                fontSize: 13,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      if (_property.createdAt != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Posted: ${_formatPostedDate(_property.createdAt!)}',
                              style: TextStyle(
                                fontSize: 13,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 26),

                  // Overview Section
                  _buildSectionHeader('Overview', isDark),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildOverviewTile(
                          icon: Icons.bed_outlined,
                          value: '${_property.bedrooms}',
                          label: 'Beds',
                          accentColor: const Color(0xFF3B82F6),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 10),
                        _buildOverviewTile(
                          icon: Icons.bathtub_outlined,
                          value: '${_property.bathrooms}',
                          label: 'Baths',
                          accentColor: const Color(0xFF2DD4BF),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 10),
                        _buildOverviewTile(
                          icon: Icons.square_foot_rounded,
                          value: _property.area.toStringAsFixed(0),
                          label: 'Square Meter',
                          accentColor: const Color(0xFF4ADE80),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 10),
                        _buildOverviewTile(
                          icon: Icons.directions_car_outlined,
                          value: _property.parkingAvailable ? 'Yes' : 'No',
                          label: 'Parking',
                          accentColor: const Color(0xFFF59E0B),
                          isDark: isDark,
                        ),
                        if (_property.floorNumber != null) ...[
                          const SizedBox(width: 10),
                          _buildOverviewTile(
                            icon: Icons.layers_outlined,
                            value: '${_property.floorNumber}',
                            label: 'Floor',
                            accentColor: const Color(0xFFA78BFA),
                            isDark: isDark,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Description Section
                  _buildSectionHeader('Description', isDark),
                  const SizedBox(height: 12),
                  Text(
                    _property.description,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.6,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.85)
                          : const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Features / Amenities Section
                  if (_property.amenities.isNotEmpty) ...[
                    _buildSectionHeader('Features', isDark),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _property.amenities.map((amenity) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderCol),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: greenBadgeText,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                amenity,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: greenBadgeText,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 26),
                  ],

                  // Furnishing / Availability Section
                  _buildSectionHeader('Furnishing & Availability', isDark),
                  const SizedBox(height: 10),
                  Text(
                    '${_formatFurnishing(_property.furnishingStatus)}  •  ${_property.isAvailable ? 'Available' : 'Not Available'}',
                    style: TextStyle(
                      fontSize: 15,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.82)
                          : const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Posted By Card
                  _buildSectionHeader('Posted By', isDark),
                  const SizedBox(height: 14),
                  _buildLandlordCard(context),
                  const SizedBox(height: 26),

                  // Location Map Section
                  if (_property.location.latitude != null &&
                      _property.location.longitude != null) ...[
                    _buildSectionHeader('Location', isDark),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        height: 210,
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
                            CircleLayer(
                              circles: [
                                CircleMarker(
                                  point: LatLng(
                                    _property.location.latitude!,
                                    _property.location.longitude!,
                                  ),
                                  radius: 160,
                                  useRadiusInMeter: true,
                                  color: AppColors.primary
                                      .withValues(alpha: 0.2),
                                  borderColor: AppColors.primaryLight
                                      .withValues(alpha: 0.75),
                                  borderStrokeWidth: 2,
                                ),
                              ],
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(
                                    _property.location.latitude!,
                                    _property.location.longitude!,
                                  ),
                                  width: 36,
                                  height: 36,
                                  child: Icon(
                                    Icons.location_on_rounded,
                                    color: greenBadgeText,
                                    size: 32,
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
                    const SizedBox(height: 26),
                  ],

                  // Similar Listings (preserved)
                  if (_isLoadingSimilar || _similarProperties.isNotEmpty) ...[
                    _buildSectionHeader('Similar Listings', isDark),
                    const SizedBox(height: 14),
                    if (_isLoadingSimilar)
                      const Center(child: CircularProgressIndicator())
                    else
                      SizedBox(
                        height: 250,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _similarProperties.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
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
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLandlordCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final landlordName = _property.landlordDisplayName;
    final landlord = _property.landlord;
    final isBroker = landlord?.role.toUpperCase() == 'AGENT';
    final isVerified =
        landlord?.isIdentityVerified == true || landlord?.isVerified == true;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF8FAFC);
    final borderCol =
        isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.borderLight;
    final badgeBg = isDark ? AppColors.primarySoftDark : const Color(0xFFEAF4EE);
    final badgeText =
        isDark ? AppColors.primaryLight : AppColors.primary;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showContactSheet(context),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderCol),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.18),
                  border: Border.all(
                    color: badgeText.withValues(alpha: 0.65),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    landlordName.isNotEmpty
                        ? landlordName[0].toUpperCase()
                        : 'O',
                    style: TextStyle(
                      color: isDark ? Colors.white : AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            landlordName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                              color: isDark
                                  ? Colors.white
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                        if (isVerified) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: badgeText,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isBroker ? 'Agent' : 'Owner',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: badgeText,
                            ),
                          ),
                        ),
                        if (isVerified)
                          Text(
                            landlord?.isIdentityVerified == true
                                ? 'Identity verified'
                                : 'Phone verified',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: badgeText,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark
                    ? const Color(0xFF9CA3AF)
                    : AppColors.textSecondaryLight,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActionBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? AppColors.backgroundDark : Colors.white;
    final borderCol =
        isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.borderLight;

    if (_isOwner) {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: barBg,
          border: Border(top: BorderSide(color: borderCol)),
        ),
        child: SafeArea(
          top: false,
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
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
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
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
                      setState(() => _property = updated);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    final phone = _property.landlordPhone;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: barBg,
        border: Border(top: BorderSide(color: borderCol)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: Tooltip(
            message: phone.isNotEmpty
                ? 'Call Owner ($phone)'
                : 'Contact Owner',
            child: ElevatedButton.icon(
              icon: Icon(
                phone.isNotEmpty
                    ? Icons.phone_rounded
                    : Icons.chat_bubble_outline_rounded,
                size: 19,
              ),
              label: Text(
                phone.isNotEmpty ? 'Call Owner' : 'Contact Owner',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              onPressed: () => phone.isNotEmpty
                  ? _callLandlord(phone)
                  : _showContactSheet(context),
            ),
          ),
        ),
      ),
    );
  }
}
