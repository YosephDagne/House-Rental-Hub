import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../properties/controllers/property_controller.dart';
import '../../properties/models/property.dart';
import '../../properties/services/property_service.dart';
import '../../properties/screens/add_property_screen.dart';
import '../../properties/screens/edit_property_screen.dart';
import '../../properties/screens/landlord_properties_screen.dart';
import '../../properties/screens/property_details_screen.dart';
import '../../properties/screens/property_list_screen.dart';
import '../../properties/widgets/property_card.dart';
import '../../favorites/services/favorite_service.dart';
import '../../inquiries/screens/inquiries_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../controllers/auth_controller.dart';
import '../models/user_model.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'verify_phone_screen.dart';

class DashboardScreen extends StatefulWidget {
  final AuthController authController;
  final PropertyController? propertyController;
  final FavoriteService? favoriteService;
  final Function(int)? onNavigateTab;

  const DashboardScreen({
    super.key,
    required this.authController,
    this.propertyController,
    this.favoriteService,
    this.onNavigateTab,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final PropertyController _propertyController;
  final TextEditingController _searchController = TextEditingController();
  late final FavoriteService _favoriteService;
  final PageController _featuredPageController = PageController(
    viewportFraction: 0.9,
  );
  final PageController _sponsoredPageController = PageController(
    viewportFraction: 0.86,
  );

  String? _lastLoadedRoleKey;
  ListingType? _homeListingType;
  PropertyType? _homePropertyType;
  String _recentFilter = 'ALL';
  int _featuredIndex = 0;
  int _sponsoredIndex = 0;
  String? _selectedRegion;
  String? _selectedCity;
  final Set<String> _savedPropertyIds = {};
  late final PropertyService _propertyService;
  List<Property> _featuredSection = [];
  List<Property> _sponsoredSection = [];
  List<Property> _recentSection = [];

  @override
  void initState() {
    super.initState();
    _propertyController = widget.propertyController ?? PropertyController();
    _propertyService = _propertyController.propertyService;
    _favoriteService = widget.favoriteService ?? FavoriteService();
    widget.authController.addListener(_onAuthChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncInitialData();
    });
  }

  @override
  void dispose() {
    widget.authController.removeListener(_onAuthChanged);
    _searchController.dispose();
    _featuredPageController.dispose();
    _sponsoredPageController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    _syncInitialData();
  }

  void _syncInitialData() {
    final user = widget.authController.currentUser;
    final isOwner = user != null && (user.isLandlord || user.isAgent);
    final key = isOwner ? 'owner:${user.id}' : 'public:${user?.id ?? 'guest'}';
    if (_lastLoadedRoleKey == key) return;
    _lastLoadedRoleKey = key;

    if (isOwner) {
      _propertyController.loadMyProperties(refresh: true);
    } else {
      if (_propertyController.properties.isEmpty) {
        _propertyController.loadProperties(refresh: true);
      }
      _loadHomeSections();
      if (user != null) {
        _loadFavoritesSnapshot();
      } else {
        setState(() => _savedPropertyIds.clear());
      }
    }
  }

  Future<void> _loadHomeSections() async {
    final res = await _propertyService.getHomeSections();
    if (res.isSuccess && res.data != null && mounted) {
      setState(() {
        _featuredSection = res.data!['featured'] ?? [];
        _sponsoredSection = res.data!['sponsored'] ?? [];
        _recentSection = res.data!['recent'] ?? [];
      });
    }
  }

  Future<void> _loadFavoritesSnapshot() async {
    final res = await _favoriteService.getFavorites();
    if (res.isSuccess && res.data != null && mounted) {
      setState(() {
        _savedPropertyIds
          ..clear()
          ..addAll(res.data!.map((p) => p.id));
      });
    }
  }

  void _goToExplore({bool applyHomeSearch = false}) {
    if (applyHomeSearch) {
      final query = _searchController.text.trim();
      _propertyController.clearFilters();
      if (_selectedRegion != null) {
        _propertyController.setFilterRegion(_selectedRegion);
      }
      if (_selectedCity != null) {
        _propertyController.setFilterCity(_selectedCity);
      }
      if (_homeListingType != null) {
        _propertyController.setFilterListingType(_homeListingType);
      }
      if (_homePropertyType != null) {
        _propertyController.setFilterPropertyType(_homePropertyType);
      }
      if (query.isNotEmpty) {
        _propertyController.setFilterSearch(query);
      }
      _propertyController.loadProperties(refresh: true);
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PropertyListScreen(
          propertyController: _propertyController,
          authController: widget.authController,
        ),
      ),
    );
  }

  void _promptLoginForFeature(String title, String message) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          LoginScreen(authController: widget.authController),
                    ),
                  );
                },
                child: const Text('Log In'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  widget.authController.clearMessages();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => VerifyPhoneScreen(
                        authController: widget.authController,
                      ),
                    ),
                  );
                },
                child: const Text('Create Account'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatEtbHero(Property property) {
    final formatted = property.monthlyRent
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
    if (property.listingType == ListingType.sale) {
      return 'ETB $formatted';
    }
    return 'ETB $formatted / mo';
  }

  Future<void> _handleOwnerDelete(Property property) async {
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
      final res = await _propertyController.deleteProperty(property.id);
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
              _propertyController.errorMessage ?? 'Failed to delete property',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleOwnerToggleAvailability(
    Property property,
    bool val,
  ) async {
    final res = await _propertyController.toggleAvailability(property.id, val);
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final user = widget.authController.currentUser;
        final isOwnerOrAgent =
            user != null && (user.isLandlord || user.isAgent);

        if (isOwnerOrAgent) {
          return _buildOwnerScaffold(context, user, isDark);
        }

        return _buildPublicHomeScaffold(context, user, isDark);
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 1. PUBLIC / GUEST / TENANT / BUYER HOME SCREEN (BROWSE-FIRST)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildPublicHomeScaffold(
    BuildContext context,
    UserModel? user,
    bool isDark,
  ) {
    final firstName = user != null && user.fullName.trim().isNotEmpty
        ? user.fullName.trim().split(' ').first
        : 'Guest';
    final pageBg = isDark ? const Color(0xFF0E110E) : const Color(0xFFF5F7F6);
    final headingColor = isDark ? Colors.white : const Color(0xFF112A1F);
    final dividerColor = isDark
        ? const Color(0xFF2B302D)
        : const Color(0xFFD9E2DD);
    final mutedText = isDark
        ? const Color(0xFF9EA6A1)
        : const Color(0xFF5D6E66);
    final activeGreen = isDark
        ? const Color(0xFF48BB88)
        : const Color(0xFF1A5638);
    final inactiveDot = isDark
        ? const Color(0xFF2A322D)
        : const Color(0xFFC9D4CE);

    return Scaffold(
      backgroundColor: pageBg,
      body: Column(
        children: [
          // Curved Green Top Header matching reference design
          _buildNewHomeHeader(context, user, firstName),

          // Scrollable Feed
          Expanded(
            child: RefreshIndicator(
              color: activeGreen,
              onRefresh: () async {
                await Future.wait([
                  _propertyController.loadProperties(refresh: true),
                  _loadHomeSections(),
                ]);
              },
              child: ListenableBuilder(
                listenable: _propertyController,
                builder: (context, _) {
                  final allProps = _recentSection.isNotEmpty
                      ? _recentSection
                      : _propertyController.properties;
                  final featuredProps = _featuredSection;
                  final sponsoredProps = _sponsoredSection;
                  final recentProps = _getRecentFilteredProperties(allProps);

                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(0, 18, 0, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Featured Listings ──────────────────────────────
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            'Featured Listings',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: headingColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (_propertyController.isLoading && allProps.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: _buildHeroSkeleton(isDark),
                          )
                        else if (featuredProps.isNotEmpty) ...[
                          SizedBox(
                            height: 235,
                            child: PageView.builder(
                              controller: _featuredPageController,
                              itemCount: featuredProps.length,
                              onPageChanged: (index) {
                                setState(() => _featuredIndex = index);
                              },
                              itemBuilder: (context, index) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: _buildFeaturedCarouselCard(
                                    context,
                                    featuredProps[index],
                                    isDark,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildDotIndicator(
                            count: featuredProps.length,
                            activeIndex: _featuredIndex.clamp(
                              0,
                              featuredProps.length - 1,
                            ),
                            activeColor: activeGreen,
                            inactiveColor: inactiveDot,
                            pillWidth: 22,
                          ),
                        ] else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: _buildEmptyHomeState(isDark),
                          ),

                        // ── Sponsored Section ──────────────────────────────
                        if (sponsoredProps.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: dividerColor,
                                    thickness: 1,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    'Sponsored',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: mutedText,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: dividerColor,
                                    thickness: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 102,
                            child: PageView.builder(
                              controller: _sponsoredPageController,
                              itemCount: sponsoredProps.length,
                              onPageChanged: (index) {
                                setState(() => _sponsoredIndex = index);
                              },
                              itemBuilder: (context, index) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: _buildSponsoredCard(
                                    context,
                                    sponsoredProps[index],
                                    isDark,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildDotIndicator(
                            count: sponsoredProps.length,
                            activeIndex: _sponsoredIndex.clamp(
                              0,
                              sponsoredProps.length - 1,
                            ),
                            activeColor: activeGreen,
                            inactiveColor: inactiveDot,
                            pillWidth: 16,
                          ),
                        ],

                        const SizedBox(height: 20),

                        // ── Recent Listings ────────────────────────────────
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            'Recent Listings',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: headingColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildRecentFilterChips(isDark),
                        const SizedBox(height: 14),

                        if (recentProps.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              children: recentProps.take(10).map((property) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _buildRecentListingCard(
                                    context,
                                    property,
                                    isDark,
                                  ),
                                );
                              }).toList(),
                            ),
                          )
                        else if (!_propertyController.isLoading)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: _buildEmptyHomeState(isDark),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Property> _getRecentFilteredProperties(List<Property> all) {
    return all.where((p) {
      switch (_recentFilter) {
        case 'RENT':
          return p.listingType == ListingType.rent;
        case 'SALE':
          return p.listingType == ListingType.sale;
        case 'GUESTHOUSE':
          return p.propertyType == PropertyType.room ||
              p.propertyType == PropertyType.studio ||
              p.title.toLowerCase().contains('guest') ||
              p.title.toLowerCase().contains('single');
        default:
          return true;
      }
    }).toList();
  }

  Widget _buildNewHomeHeader(
    BuildContext context,
    UserModel? user,
    String firstName,
  ) {
    final topPad = MediaQuery.of(context).padding.top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Container(
        width: double.infinity,
        color: const Color(0xFF1F5D40),
        child: Stack(
          children: [
            // Subtle decorative circles matching screenshot
            Positioned(
              right: -30,
              top: -28,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withAlpha(18),
                ),
              ),
            ),
            Positioned(
              left: 90,
              bottom: -45,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withAlpha(18),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, topPad + 12, 20, 18),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (widget.onNavigateTab != null) {
                        widget.onNavigateTab!(3);
                      } else if (user != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProfileScreen(
                              authController: widget.authController,
                              propertyController: _propertyController,
                            ),
                          ),
                        );
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LoginScreen(
                              authController: widget.authController,
                            ),
                          ),
                        );
                      }
                    },
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white.withAlpha(55),
                      backgroundImage:
                          (user?.profileImage != null &&
                              user!.profileImage!.isNotEmpty)
                          ? NetworkImage(user.profileImage!)
                          : null,
                      child:
                          (user?.profileImage == null ||
                              user!.profileImage!.isEmpty)
                          ? const Icon(
                              Icons.person_rounded,
                              color: Colors.white,
                              size: 26,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Hello, $firstName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  _buildHeaderSquareButton(
                    icon: Icons.search_rounded,
                    tooltip: 'Search properties',
                    onTap: () => _goToExplore(),
                  ),
                  const SizedBox(width: 10),
                  _buildHeaderSquareButton(
                    icon: Icons.add_circle_outline_rounded,
                    tooltip: 'Post property',
                    onTap: () {
                      if (user == null) {
                        _promptLoginForFeature(
                          'Post a Property',
                          'Please sign in or create an account to list a property.',
                        );
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AddPropertyScreen(
                            propertyController: _propertyController,
                            authController: widget.authController,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderSquareButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withAlpha(55),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  Widget _buildDotIndicator({
    required int count,
    required int activeIndex,
    required Color activeColor,
    required Color inactiveColor,
    double pillWidth = 20,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: isActive ? pillWidth : 6,
          height: 6,
          decoration: BoxDecoration(
            color: isActive ? activeColor : inactiveColor,
            borderRadius: BorderRadius.circular(6),
          ),
        );
      }),
    );
  }

  Widget _buildFeaturedCarouselCard(
    BuildContext context,
    Property property,
    bool isDark,
  ) {
    final imageUrl = property.images.isNotEmpty
        ? property.images.first.url
        : '';
    final isSale = property.listingType == ListingType.sale;
    final locationText = [
      property.location.specificArea,
      property.location.city,
      'Ethiopia',
    ].where((s) => s.trim().isNotEmpty).join(', ');
    final priceText = _formatEtbHero(property);

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PropertyDetailsScreen(
              property: property,
              propertyController: _propertyController,
              authController: widget.authController,
            ),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl.isNotEmpty)
              CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) =>
                    _buildPhotoFallback(isDark, 48),
              )
            else
              _buildPhotoFallback(isDark, 48),

            // Dark readability gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withAlpha(35),
                    Colors.black.withAlpha(70),
                    Colors.black.withAlpha(205),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),

            // Top Badges
            Positioned(
              top: 14,
              left: 14,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF42B87D),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isSale ? 'Sale' : 'Rent',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(110),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withAlpha(50),
                        width: 0.8,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFACC15),
                          size: 15,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Featured',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Overlay Info
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    property.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: Colors.white70,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          locationText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.bed_outlined,
                        color: Colors.white70,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${property.bedrooms}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Icon(
                        Icons.bathtub_outlined,
                        color: Colors.white70,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${property.bathrooms}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (property.area > 0) ...[
                        const SizedBox(width: 14),
                        const Icon(
                          Icons.straighten_rounded,
                          color: Colors.white70,
                          size: 15,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${property.area.toStringAsFixed(0)}m²',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    priceText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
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

  Widget _buildSponsoredCard(
    BuildContext context,
    Property property,
    bool isDark,
  ) {
    final cardBg = isDark ? const Color(0xFF151916) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF454C47)
        : const Color(0xFFD5DFDA);
    final titleColor = isDark ? Colors.white : const Color(0xFF112A1F);
    final subtitleColor = isDark
        ? const Color(0xFF9EA6A1)
        : const Color(0xFF5D6E66);
    final priceColor = isDark
        ? const Color(0xFF39A96E)
        : const Color(0xFF1A5638);
    final imageUrl = property.images.isNotEmpty
        ? property.images.first.url
        : '';
    final locationLabel = [
      property.location.subCity,
      property.location.city,
    ].where((s) => s.trim().isNotEmpty).join(', ');

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PropertyDetailsScreen(
              property: property,
              propertyController: _propertyController,
              authController: widget.authController,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(13),
              ),
              child: SizedBox(
                width: 96,
                height: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (imageUrl.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) =>
                            _buildPhotoFallback(isDark, 26),
                      )
                    else
                      _buildPhotoFallback(isDark, 26),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5A122),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'AD',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 12, top: 10, bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      property.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      locationLabel.isNotEmpty ? locationLabel : 'Addis Ababa',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatEtbHero(property),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: priceColor,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentFilterChips(bool isDark) {
    final chips = <({String id, String label, IconData icon})>[
      (id: 'ALL', label: 'All', icon: Icons.grid_view_rounded),
      (id: 'RENT', label: 'Rent', icon: Icons.key_rounded),
      (id: 'SALE', label: 'Sale', icon: Icons.local_offer_rounded),
      (id: 'GUESTHOUSE', label: 'Guesthouse', icon: Icons.hotel_rounded),
    ];

    final activeBg = const Color(0xFF1F5D40);
    final inactiveBg = isDark ? const Color(0xFF141816) : Colors.white;
    final inactiveBorder = isDark
        ? const Color(0xFF7B857F)
        : const Color(0xFFB5C2BC);
    final inactiveText = isDark
        ? const Color(0xFFDDE3DF)
        : const Color(0xFF283A31);

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: chips.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final chip = chips[index];
          final isSelected = _recentFilter == chip.id;

          return InkWell(
            onTap: () => setState(() => _recentFilter = chip.id),
            borderRadius: BorderRadius.circular(24),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? activeBg : inactiveBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isSelected ? activeBg : inactiveBorder,
                  width: 1.1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    chip.icon,
                    size: 18,
                    color: isSelected ? Colors.white : inactiveText,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    chip.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: isSelected ? Colors.white : inactiveText,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecentListingCard(
    BuildContext context,
    Property property,
    bool isDark,
  ) {
    final cardBg = isDark ? const Color(0xFF171B18) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF2E3530)
        : const Color(0xFFE0E7E3);
    final titleColor = isDark ? Colors.white : const Color(0xFF112A1F);
    final subtitleColor = isDark
        ? const Color(0xFF9EA6A1)
        : const Color(0xFF5D6E66);
    final statBg = isDark ? const Color(0xFF262C28) : const Color(0xFFEEF3F0);
    final statText = isDark ? Colors.white70 : const Color(0xFF33473E);
    final imageUrl = property.images.isNotEmpty
        ? property.images.first.url
        : '';
    final badgeLabel = property.propertyType == PropertyType.room
        ? 'Guesthouse'
        : (property.listingType == ListingType.sale ? 'Sale' : 'Rent');
    final badgeColor = property.propertyType == PropertyType.room
        ? const Color(0xFFEC9B2E)
        : const Color(0xFF36AD73);
    final locationText = [
      property.location.specificArea,
      property.location.city,
      'Ethiopia',
    ].where((s) => s.trim().isNotEmpty).join(', ');

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PropertyDetailsScreen(
              property: property,
              propertyController: _propertyController,
              authController: widget.authController,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 112,
                height: 102,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (imageUrl.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) =>
                            _buildPhotoFallback(isDark, 28),
                      )
                    else
                      _buildPhotoFallback(isDark, 28),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          badgeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    property.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: subtitleColor,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          locationText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: subtitleColor,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildRecentStatPill(
                        Icons.bed_outlined,
                        '${property.bedrooms}',
                        statBg,
                        statText,
                      ),
                      _buildRecentStatPill(
                        Icons.bathtub_outlined,
                        '${property.bathrooms}',
                        statBg,
                        statText,
                      ),
                      if (property.area > 0)
                        _buildRecentStatPill(
                          Icons.straighten_rounded,
                          '${property.area.toStringAsFixed(0)}m²',
                          statBg,
                          statText,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentStatPill(
    IconData icon,
    String text,
    Color bg,
    Color fg,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoFallback(bool isDark, double logoSize) {
    return Container(
      color: isDark ? const Color(0xFF153447) : const Color(0xFFE2E8F0),
      child: Center(
        child: Opacity(
          opacity: 0.4,
          child: Image.asset(
            'assets/images/logo.png',
            width: logoSize,
            height: logoSize,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSkeleton(bool isDark) {
    return Container(
      height: 310,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF11221D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF1E3A31) : AppColors.borderLight,
        ),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }

  Widget _buildEmptyHomeState(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF11221D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF1E3A31) : AppColors.borderLight,
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.home_work_outlined,
            size: 44,
            color: AppColors.primary,
          ),
          const SizedBox(height: 10),
          const Text(
            'No matching homes found',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Try clearing filters or selecting All Ethiopia to view more listings.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _homeListingType = null;
                _homePropertyType = null;
                _selectedRegion = null;
                _selectedCity = null;
                _searchController.clear();
              });
              _propertyController.clearFilters();
              _propertyController.loadProperties(refresh: true);
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(160, 42)),
            child: const Text('Reset Filters'),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. OWNER / LANDLORD / AGENT DASHBOARD (STRICTLY SCOPED TO OWN HOUSES)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildOwnerScaffold(
    BuildContext context,
    UserModel user,
    bool isDark,
  ) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.home_outlined,
                color: Color(0xFF102A3A),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'BETORA',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
          IconButton(
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: isDark ? AppColors.secondaryLight : AppColors.navy,
            ),
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            onPressed: widget.authController.toggleTheme,
          ),
          InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () {
              if (widget.onNavigateTab != null) {
                widget.onNavigateTab!(3);
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ProfileScreen(authController: widget.authController),
                  ),
                );
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 6.0,
                vertical: 8.0,
              ),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primary,
                child: Text(
                  user.initials,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _propertyController.loadMyProperties(refresh: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: _buildOwnerDashboardBody(context, user, isDark),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOwnerDashboardBody(
    BuildContext context,
    UserModel user,
    bool isDark,
  ) {
    return ListenableBuilder(
      listenable: _propertyController,
      builder: (context, _) {
        final myProps = _propertyController.myProperties;
        final totalCount = myProps.length;
        final activeCount = myProps.where((p) => p.isAvailable).length;
        final pausedCount = totalCount - activeCount;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      user.role.displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Selam, ${user.fullName}!',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manage your own house listings, availability, and client inquiries.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withAlpha(220),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Owner Portfolio Stats
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    context,
                    label: 'My Houses',
                    value: '$totalCount',
                    color: AppColors.navy,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatCard(
                    context,
                    label: 'Available',
                    value: '$activeCount',
                    color: AppColors.primary,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatCard(
                    context,
                    label: 'Paused',
                    value: '$pausedCount',
                    color: AppColors.secondary,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            const Text(
              'Manage Your Properties',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    context,
                    icon: Icons.add_home_work_rounded,
                    title: 'Post Property',
                    subtitle: 'Add a house or apartment',
                    color: AppColors.primary,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AddPropertyScreen(
                            propertyController: _propertyController,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionCard(
                    context,
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Client Messages',
                    subtitle: 'Inquiries & viewings',
                    color: AppColors.navy,
                    onTap: () {
                      if (widget.onNavigateTab != null) {
                        widget.onNavigateTab!(2);
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => InquiriesScreen(
                              authController: widget.authController,
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My House Listings',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {
                    if (widget.onNavigateTab != null) {
                      widget.onNavigateTab!(1);
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LandlordPropertiesScreen(
                            propertyController: _propertyController,
                            authController: widget.authController,
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'Manage All',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_propertyController.isLoadingMyProperties && myProps.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (myProps.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? AppColors.borderDark
                        : AppColors.borderLight,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.home_work_rounded,
                        size: 32,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No properties published yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Publish your house, apartment, or villa on BetHome Ethiopia and start receiving calls and WhatsApp messages.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? Colors.white60
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add_home_work_rounded),
                      label: const Text('Publish Your First House'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AddPropertyScreen(
                              propertyController: _propertyController,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              )
            else
              ...myProps.map(
                (prop) => PropertyCard(
                  property: prop,
                  showLandlordControls: true,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PropertyDetailsScreen(
                          property: prop,
                          propertyController: _propertyController,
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
                          propertyController: _propertyController,
                        ),
                      ),
                    );
                  },
                  onDelete: () => _handleOwnerDelete(prop),
                  onToggleAvailability: (val) =>
                      _handleOwnerToggleAvailability(prop, val),
                ),
              ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
    required bool isDark,
  }) {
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

  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white54 : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
