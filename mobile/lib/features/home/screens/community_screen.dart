import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/widgets/auth_required_sheet.dart';
import '../../favorites/screens/favorites_screen.dart';
import '../../inquiries/screens/inquiries_screen.dart';
import '../../properties/controllers/property_controller.dart';
import '../../properties/models/property.dart';
import '../../properties/screens/add_property_screen.dart';
import '../../properties/screens/property_details_screen.dart';
import '../services/rental_request_service.dart';

class CommunityScreen extends StatefulWidget {
  final AuthController authController;
  final PropertyController propertyController;

  const CommunityScreen({
    super.key,
    required this.authController,
    required this.propertyController,
  });

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final TextEditingController _searchController = TextEditingController();

  int _selectedMainTab = 0; // 0 = Room Sharing, 1 = Rental Requests
  String _roomFilter = 'All'; // 'All' | 'Private Room' | 'Shared Room'
  String _requestFilter = 'All'; // 'All' | 'Room Needed' | 'Flat Needed'
  String _propertyTypeFilter = 'All'; // 'All' | 'Apartment' | 'Villa' | 'Condominium' | 'Other'
  String _furnishingFilter = 'Any'; // 'Any' | 'Furnished' | 'Partially Furnished' | 'Unfurnished'
  String _bathroomFilter = 'Any'; // 'Any' | 'Private Bathroom' | 'Shared Bathroom'
  String _searchQuery = '';
  String? _locationFilter;
  double? _minBudget;
  double? _maxBudget;

  bool get _hasActiveFilters =>
      _propertyTypeFilter != 'All' ||
      _furnishingFilter != 'Any' ||
      _bathroomFilter != 'Any' ||
      _minBudget != null ||
      _maxBudget != null ||
      (_locationFilter != null && _locationFilter!.trim().isNotEmpty);

  void _resetAllFilters() {
    setState(() {
      _roomFilter = 'All';
      _requestFilter = 'All';
      _propertyTypeFilter = 'All';
      _furnishingFilter = 'Any';
      _bathroomFilter = 'Any';
      _locationFilter = null;
      _minBudget = null;
      _maxBudget = null;
    });
  }

  final List<_RentalRequestPost> _localRequests = [];
  final RentalRequestService _rentalRequestService = RentalRequestService();

  static const Color _forestGreen = Color(0xFF1A5638);
  static const Color _softMint = Color(0xFFEAF4EE);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRentalRequests();
    });
  }

  Future<void> _loadRentalRequests() async {
    final res = await _rentalRequestService.getRequests(limit: 50);
    if (!mounted || !res.isSuccess || res.data == null) return;
    setState(() {
      _localRequests
        ..clear()
        ..addAll(
          res.data!.map(
            (r) => _RentalRequestPost(
              title: r.title,
              category: r.propertyType == 'ROOM' ? 'Room Needed' : 'Flat Needed',
              city: r.city,
              budget: r.maxBudget,
              notes: r.description,
              authorName: r.userName,
              postedAt: r.createdAt ?? DateTime.now(),
            ),
          ),
        );
    });
  }

  Future<void> _openPostRequestSheet(BuildContext context) async {
    AuthRequiredSheet.requireAuth(
      context,
      authController: widget.authController,
      title: 'Sign in to Post a Request',
      description: 'Sign in so owners and roommates can contact you directly.',
      icon: Icons.campaign_outlined,
      onAuthenticated: () async {
        final titleCtrl = TextEditingController();
        final descCtrl = TextEditingController();
        final cityCtrl = TextEditingController(text: 'Addis Ababa');
        final budgetCtrl = TextEditingController();
        final phoneCtrl = TextEditingController(
          text: widget.authController.currentUser?.phoneNumber ?? '',
        );
        String selectedType = 'ROOM';

        final submitted = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setSheetState) => Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Post Rental Request',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Title *'),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: const [
                        DropdownMenuItem(value: 'ROOM', child: Text('Room Needed')),
                        DropdownMenuItem(value: 'APARTMENT', child: Text('Flat Needed')),
                      ],
                      onChanged: (v) {
                        if (v != null) setSheetState(() => selectedType = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: cityCtrl,
                      decoration: const InputDecoration(labelText: 'City *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: budgetCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Max Budget (ETB) *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Contact Phone *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Details *'),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _forestGreen,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        final res = await _rentalRequestService.createRequest({
                          'title': titleCtrl.text.trim(),
                          'description': descCtrl.text.trim(),
                          'propertyType': selectedType,
                          'city': cityCtrl.text.trim(),
                          'maxBudget': double.tryParse(budgetCtrl.text.trim()) ?? 0,
                          'contactPhone': phoneCtrl.text.trim(),
                        });
                        if (!ctx.mounted) return;
                        if (res.isSuccess) {
                          Navigator.pop(ctx, true);
                        } else {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(res.error ?? 'Failed to post request.'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      },
                      child: const Text('Submit Request'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        titleCtrl.dispose();
        descCtrl.dispose();
        cityCtrl.dispose();
        budgetCtrl.dispose();
        phoneCtrl.dispose();

        if (submitted == true) {
          await _loadRentalRequests();
        }
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final surfaceBg = isDark ? AppColors.surfaceDark : Colors.white;
    final borderCol = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return ListenableBuilder(
      listenable:
          Listenable.merge([widget.authController, widget.propertyController]),
      builder: (context, _) {
        final filteredProperties =
            _filterProperties(widget.propertyController.properties);
        final filteredRequests = _filterRequests();

        return Scaffold(
          backgroundColor: pageBg,
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'community_fab',
            backgroundColor: _forestGreen,
            foregroundColor: Colors.white,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onPressed: () => _selectedMainTab == 0
                ? _openPostPropertyForm(context)
                : _openPostRequestSheet(context),
            icon: const Icon(Icons.add_rounded, size: 22),
            label: Text(
              _selectedMainTab == 0 ? 'List Your Room' : 'Post Request',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
          body: Column(
            children: [
              Container(
                color: surfaceBg,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Top Bar ──────────────────────────────────────────
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 14, 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Community',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Saved Listings',
                              onPressed: () => _openSavedOrLogin(context),
                              icon: Icon(
                                Icons.bookmarks_outlined,
                                color: textPrimary,
                                size: 24,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── Room Sharing / Rental Requests Switch ────────────
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.cardDark
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _SegmentTab(
                                  icon: Icons.meeting_room_outlined,
                                  label: 'Room Sharing',
                                  selected: _selectedMainTab == 0,
                                  isDark: isDark,
                                  onTap: () =>
                                      setState(() => _selectedMainTab = 0),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _SegmentTab(
                                  icon: Icons.campaign_outlined,
                                  label: 'Rental Requests',
                                  selected: _selectedMainTab == 1,
                                  isDark: isDark,
                                  onTap: () =>
                                      setState(() => _selectedMainTab = 1),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // ── Search Bar + Filter Tune Button ──────────────────
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  color: surfaceBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: borderCol),
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (val) =>
                                      setState(() => _searchQuery = val),
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Search by title, location or keywor...',
                                    hintStyle: TextStyle(
                                      fontSize: 14,
                                      color: textSecondary,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.search_rounded,
                                      color: textSecondary,
                                      size: 22,
                                    ),
                                    suffixIcon: _searchQuery.isNotEmpty
                                        ? IconButton(
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(
                                                () => _searchQuery = '',
                                              );
                                            },
                                            icon: Icon(
                                              Icons.close_rounded,
                                              color: textSecondary,
                                              size: 18,
                                            ),
                                          )
                                        : null,
                                    border: InputBorder.none,
                                    contentPadding:
                                        const EdgeInsets.symmetric(vertical: 13),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _openFilterSheet(context),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: _hasActiveFilters
                                      ? (isDark
                                          ? _forestGreen.withValues(alpha: 0.25)
                                          : _softMint)
                                      : surfaceBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _hasActiveFilters
                                        ? _forestGreen
                                        : borderCol,
                                  ),
                                ),
                                child: Icon(
                                  Icons.tune_rounded,
                                  color: _hasActiveFilters
                                      ? (isDark
                                          ? AppColors.primaryLight
                                          : _forestGreen)
                                      : textPrimary,
                                  size: 21,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // ── Sub-filter Chips ─────────────────────────────────
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: Row(
                          children: _selectedMainTab == 0
                              ? [
                                  _FilterPillChip(
                                    label: 'All',
                                    selected: _roomFilter == 'All',
                                    isDark: isDark,
                                    onTap: () =>
                                        setState(() => _roomFilter = 'All'),
                                  ),
                                  const SizedBox(width: 10),
                                  _FilterPillChip(
                                    label: 'Private Room',
                                    selected: _roomFilter == 'Private Room',
                                    isDark: isDark,
                                    onTap: () => setState(
                                      () => _roomFilter = 'Private Room',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _FilterPillChip(
                                    label: 'Shared Room',
                                    selected: _roomFilter == 'Shared Room',
                                    isDark: isDark,
                                    onTap: () => setState(
                                      () => _roomFilter = 'Shared Room',
                                    ),
                                  ),
                                ]
                              : [
                                  _FilterPillChip(
                                    label: 'All',
                                    selected: _requestFilter == 'All',
                                    isDark: isDark,
                                    onTap: () =>
                                        setState(() => _requestFilter = 'All'),
                                  ),
                                  const SizedBox(width: 10),
                                  _FilterPillChip(
                                    label: 'Room Needed',
                                    selected: _requestFilter == 'Room Needed',
                                    isDark: isDark,
                                    onTap: () => setState(
                                      () => _requestFilter = 'Room Needed',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _FilterPillChip(
                                    label: 'Flat Needed',
                                    selected: _requestFilter == 'Flat Needed',
                                    isDark: isDark,
                                    onTap: () => setState(
                                      () => _requestFilter = 'Flat Needed',
                                    ),
                                  ),
                                ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Scrollable Feed ──────────────────────────────────────────
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () =>
                      widget.propertyController.loadProperties(refresh: true),
                  child: _selectedMainTab == 0
                      ? _buildRoomSharingFeed(
                          context: context,
                          properties: filteredProperties,
                          isDark: isDark,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        )
                      : _buildRentalRequestsFeed(
                          context: context,
                          requests: filteredRequests,
                          isDark: isDark,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Property> _filterProperties(List<Property> all) {
    final query = _searchQuery.trim().toLowerCase();
    final locationQuery = _locationFilter?.trim().toLowerCase() ?? '';
    return all.where((p) {
      // Room Sharing prioritizes rental listings
      if (p.listingType != ListingType.rent) return false;

      if (_roomFilter == 'Private Room') {
        final isPrivate = p.propertyType == PropertyType.room ||
            p.propertyType == PropertyType.studio ||
            p.bedrooms <= 1;
        if (!isPrivate) return false;
      } else if (_roomFilter == 'Shared Room') {
        final isShared = p.bathrooms == 0 ||
            p.bedrooms >= 2 ||
            p.propertyType == PropertyType.room;
        if (!isShared) return false;
      }

      if (_propertyTypeFilter != 'All') {
        final matchesType = switch (_propertyTypeFilter) {
          'Apartment' => p.propertyType == PropertyType.apartment,
          'Villa' => p.propertyType == PropertyType.villa,
          'Condominium' => p.propertyType == PropertyType.condominium,
          'Other' => p.propertyType != PropertyType.apartment &&
              p.propertyType != PropertyType.villa &&
              p.propertyType != PropertyType.condominium,
          _ => true,
        };
        if (!matchesType) return false;
      }

      if (_furnishingFilter != 'Any') {
        final normalized =
            p.furnishingStatus.toUpperCase().replaceAll(' ', '_');
        final matchesFurnishing = switch (_furnishingFilter) {
          'Furnished' => normalized == 'FURNISHED',
          'Partially Furnished' => normalized == 'PARTIALLY_FURNISHED',
          'Unfurnished' => normalized == 'UNFURNISHED',
          _ => true,
        };
        if (!matchesFurnishing) return false;
      }

      if (_bathroomFilter != 'Any') {
        final descAndAmenities =
            '${p.description} ${p.amenities.join(' ')}'.toLowerCase();
        if (_bathroomFilter == 'Shared Bathroom') {
          final isSharedBath = p.bathrooms == 0 ||
              descAndAmenities.contains('shared bathroom') ||
              descAndAmenities.contains('shared bath');
          if (!isSharedBath) return false;
        } else if (_bathroomFilter == 'Private Bathroom') {
          if (p.bathrooms < 1) return false;
        }
      }

      if (locationQuery.isNotEmpty) {
        final locHaystack = [
          p.location.city,
          p.location.subCity,
          p.location.neighborhood,
          p.location.specificArea,
          p.location.landmark,
          p.location.region,
        ].join(' ').toLowerCase();
        if (!locHaystack.contains(locationQuery)) return false;
      }

      if (_minBudget != null && p.monthlyRent < _minBudget!) {
        return false;
      }

      if (_maxBudget != null && p.monthlyRent > _maxBudget!) {
        return false;
      }

      if (query.isNotEmpty) {
        final haystack = [
          p.title,
          p.description,
          p.location.city,
          p.location.subCity,
          p.location.region,
          p.propertyType.displayName,
          ...p.amenities,
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }

      return true;
    }).toList();
  }

  List<_RentalRequestPost> _filterRequests() {
    final query = _searchQuery.trim().toLowerCase();
    final locationQuery = _locationFilter?.trim().toLowerCase() ?? '';
    return _localRequests.where((req) {
      if (_requestFilter != 'All' && req.category != _requestFilter) {
        return false;
      }
      if (locationQuery.isNotEmpty &&
          !'${req.city} ${req.title} ${req.notes}'
              .toLowerCase()
              .contains(locationQuery)) {
        return false;
      }
      if (_minBudget != null && req.budget < _minBudget!) {
        return false;
      }
      if (_maxBudget != null && req.budget > _maxBudget!) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${req.title} ${req.city} ${req.notes} ${req.category}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
  }

  Widget _buildRoomSharingFeed({
    required BuildContext context,
    required List<Property> properties,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    if (widget.propertyController.isLoading && properties.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _forestGreen),
      );
    }

    if (properties.isEmpty) {
      final hasFilters =
          _searchQuery.isNotEmpty || _hasActiveFilters || _roomFilter != 'All';
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 100),
        children: [
          _EmptyCommunityCard(
            icon: Icons.meeting_room_outlined,
            title: hasFilters
                ? 'No matching rooms found'
                : 'No Room Shares Posted Yet',
            subtitle: hasFilters
                ? 'Try clearing your search or adjusting your filters.'
                : 'Share a spare room, studio, or apartment with trusted renters across Ethiopia.',
            primaryLabel: hasFilters ? 'Clear Filters' : null,
            onPrimaryTap: hasFilters
                ? () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                    _resetAllFilters();
                  }
                : null,
            isDark: isDark,
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      itemCount: properties.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final property = properties[index];
        return _CommunityRoomCard(
          property: property,
          roomBadgeLabel: _roomBadgeFor(property),
          isDark: isDark,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PropertyDetailsScreen(
                property: property,
                authController: widget.authController,
                propertyController: widget.propertyController,
              ),
            ),
          ),
        );
      },
    );
  }

  String _roomBadgeFor(Property property) {
    if (_roomFilter == 'Shared Room' || property.bathrooms == 0) {
      return 'Shared Room';
    }
    return 'Private Room';
  }

  Widget _buildRentalRequestsFeed({
    required BuildContext context,
    required List<_RentalRequestPost> requests,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final user = widget.authController.currentUser;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        if (user != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      InquiriesScreen(authController: widget.authController),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primary.withValues(alpha: 0.14)
                      : _softMint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _forestGreen.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: _forestGreen,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Direct Property Inquiries',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            'Check replies from landlords and agents',
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: _forestGreen,
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (requests.isEmpty)
          _EmptyCommunityCard(
            icon: Icons.campaign_outlined,
            title: 'No Rental Requests Yet',
            subtitle:
                'Looking for a roommate or room in Bole, CMC, Sarbet, or Adama? Post a property or listing request so owners & renters can connect.',
            isDark: isDark,
          )
        else
          ...requests.map(
            (req) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _RentalRequestCard(request: req, isDark: isDark),
            ),
          ),
      ],
    );
  }

  void _openPostPropertyForm(BuildContext context) {
    final navigator = Navigator.of(context);
    AuthRequiredSheet.requireAuth(
      context,
      authController: widget.authController,
      title: 'Sign in to Post a Property',
      description:
          'Create a free account or sign in so renters and buyers can trust your listing and reach you directly. You will be taken straight to the Post Property form.',
      icon: Icons.add_home_work_outlined,
      onAuthenticated: () async {
        await navigator.push(
          MaterialPageRoute(
            builder: (_) => AddPropertyScreen(
              propertyController: widget.propertyController,
              authController: widget.authController,
            ),
          ),
        );
      },
    );
  }

  void _openSavedOrLogin(BuildContext context) {
    final navigator = Navigator.of(context);
    AuthRequiredSheet.requireAuth(
      context,
      authController: widget.authController,
      title: 'View Saved Properties',
      description:
          'Sign in or create a free account to sync and view your favorite properties across devices.',
      icon: Icons.bookmarks_outlined,
      onAuthenticated: () async {
        await navigator.push(
          MaterialPageRoute(
            builder: (_) => FavoritesScreen(
              authController: widget.authController,
              propertyController: widget.propertyController,
            ),
          ),
        );
      },
    );
  }

  void _openFilterSheet(BuildContext context) {
    String tempRoomType = _roomFilter;
    String tempPropertyType = _propertyTypeFilter;
    String tempFurnishing = _furnishingFilter;
    String tempBathroom = _bathroomFilter;
    final minPriceCtrl = TextEditingController(
      text: _minBudget != null ? _minBudget!.toStringAsFixed(0) : '',
    );
    final maxPriceCtrl = TextEditingController(
      text: _maxBudget != null ? _maxBudget!.toStringAsFixed(0) : '',
    );
    final locationCtrl = TextEditingController(text: _locationFilter ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final sheetBg = isDark ? AppColors.surfaceDark : Colors.white;
          final textPrimary =
              isDark ? Colors.white : AppColors.textPrimaryLight;
          final textSecondary =
              isDark ? const Color(0xFF9CA3AF) : AppColors.textSecondaryLight;
          final borderCol =
              isDark ? AppColors.borderDark : const Color(0xFFD1D5DB);
          final inputFill =
              isDark ? AppColors.cardDark : const Color(0xFFF8FAFC);
          final accentText =
              isDark ? AppColors.primaryLight : _forestGreen;

          Widget buildChipRow(
            List<String> options,
            String selectedValue,
            ValueChanged<String> onSelected,
          ) {
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: options.map((option) {
                final selected = selectedValue == option;
                return GestureDetector(
                  onTap: () => onSelected(option),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? _forestGreen : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: selected ? _forestGreen : borderCol,
                      ),
                    ),
                    child: Text(
                      option,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected ? Colors.white : textPrimary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          }

          InputDecoration fieldDecoration({
            required String hint,
            Widget? prefixIcon,
          }) {
            return InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: textSecondary, fontSize: 14),
              prefixIcon: prefixIcon,
              filled: true,
              fillColor: inputFill,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: borderCol),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _forestGreen, width: 1.4),
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.84,
              ),
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.25)
                            : Colors.grey.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),

                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Filters',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setSheetState(() {
                                tempRoomType = 'All';
                                tempPropertyType = 'All';
                                tempFurnishing = 'Any';
                                tempBathroom = 'Any';
                                minPriceCtrl.clear();
                                maxPriceCtrl.clear();
                                locationCtrl.clear();
                              });
                            },
                            child: Text(
                              'Clear All',
                              style: TextStyle(
                                color: accentText,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFE5E7EB),
                    ),

                    // Scrollable Filter Sections
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Room Type',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            buildChipRow(
                              const ['All', 'Private Room', 'Shared Room'],
                              tempRoomType,
                              (val) => setSheetState(() => tempRoomType = val),
                            ),
                            const SizedBox(height: 22),

                            Text(
                              'Property Type',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            buildChipRow(
                              const [
                                'All',
                                'Apartment',
                                'Villa',
                                'Condominium',
                                'Other',
                              ],
                              tempPropertyType,
                              (val) =>
                                  setSheetState(() => tempPropertyType = val),
                            ),
                            const SizedBox(height: 22),

                            Text(
                              'Furnishing Status',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            buildChipRow(
                              const [
                                'Any',
                                'Furnished',
                                'Partially Furnished',
                                'Unfurnished',
                              ],
                              tempFurnishing,
                              (val) =>
                                  setSheetState(() => tempFurnishing = val),
                            ),
                            const SizedBox(height: 22),

                            Text(
                              'Bathroom Type',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            buildChipRow(
                              const [
                                'Any',
                                'Private Bathroom',
                                'Shared Bathroom',
                              ],
                              tempBathroom,
                              (val) => setSheetState(() => tempBathroom = val),
                            ),
                            const SizedBox(height: 22),

                            Text(
                              'Price Range (ETB)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: minPriceCtrl,
                                    keyboardType: TextInputType.number,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 14,
                                    ),
                                    decoration:
                                        fieldDecoration(hint: 'Min Price'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    controller: maxPriceCtrl,
                                    keyboardType: TextInputType.number,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 14,
                                    ),
                                    decoration:
                                        fieldDecoration(hint: 'Max Price'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),

                            Text(
                              'Location',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: locationCtrl,
                              textInputAction: TextInputAction.done,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 14,
                              ),
                              decoration: fieldDecoration(
                                hint: 'Enter city, area, or subcity...',
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  color: textSecondary,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Sticky Bottom Apply Button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _forestGreen,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          onPressed: () {
                            final parsedMin =
                                double.tryParse(minPriceCtrl.text.trim());
                            final parsedMax =
                                double.tryParse(maxPriceCtrl.text.trim());
                            final loc = locationCtrl.text.trim();
                            setState(() {
                              _roomFilter = tempRoomType;
                              _propertyTypeFilter = tempPropertyType;
                              _furnishingFilter = tempFurnishing;
                              _bathroomFilter = tempBathroom;
                              _minBudget = parsedMin;
                              _maxBudget = parsedMax;
                              _locationFilter = loc.isEmpty ? null : loc;
                            });
                            Navigator.pop(ctx);
                          },
                          child: const Text(
                            'Apply Filters',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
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
    ).whenComplete(() {
      minPriceCtrl.dispose();
      maxPriceCtrl.dispose();
      locationCtrl.dispose();
    });
  }
}

class _SegmentTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textCol = selected
        ? Colors.white
        : (isDark ? AppColors.textPrimaryDark : const Color(0xFF1E293B));

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: textCol),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textCol,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPillChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _FilterPillChip({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark ? AppColors.cardDark : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected
                ? Colors.white
                : (isDark ? AppColors.textPrimaryDark : const Color(0xFF334155)),
          ),
        ),
      ),
    );
  }
}

class _CommunityRoomCard extends StatelessWidget {
  final Property property;
  final String roomBadgeLabel;
  final bool isDark;
  final VoidCallback onTap;

  const _CommunityRoomCard({
    required this.property,
    required this.roomBadgeLabel,
    required this.isDark,
    required this.onTap,
  });

  String _formatShortDate(DateTime? date) {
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
    final d = date ?? DateTime.now();
    return '${months[d.month - 1]} ${d.day}';
  }

  String _formatMonthDayDigits(DateTime? date) {
    final d = date ?? DateTime.now();
    return '${d.month}/${d.day}';
  }

  String _furnishingLabel() {
    if (property.amenities.contains('Fully Furnished')) return 'Furnished';
    if (property.amenities.contains('Semi-Furnished')) return 'Semi-Furn.';
    return 'Unfurnished';
  }

  IconData _amenityIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('wifi')) return Icons.wifi_rounded;
    if (lower.contains('laundry')) return Icons.local_laundry_service_outlined;
    if (lower.contains('kitchen')) return Icons.soup_kitchen_outlined;
    if (lower.contains('park')) return Icons.local_parking_rounded;
    if (lower.contains('living')) return Icons.living_outlined;
    return Icons.check_circle_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? AppColors.cardDark : Colors.white;
    final borderCol = isDark ? AppColors.borderDark : AppColors.borderLight;
    final specsBg = isDark ? AppColors.surfaceDark : const Color(0xFFF3F6F5);
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderCol),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Photo Header ─────────────────────────────────────────
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 186,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (property.primaryImageUrl.isNotEmpty)
                        Image.network(
                          property.primaryImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _RoomPhotoPlaceholder(
                            propertyType: property.propertyType,
                          ),
                        )
                      else
                        _RoomPhotoPlaceholder(
                          propertyType: property.propertyType,
                        ),
                      // Top-left category pills
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                roomBadgeLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                property.propertyType.displayName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Bottom-left price pill
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                property.formattedRent,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Text(
                                '/month',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Bottom-right size pill
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.square_foot_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${property.area.toStringAsFixed(0)} m²',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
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
              ),
              const SizedBox(height: 12),

              // ── Title & Location ─────────────────────────────────────
              Text(
                property.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 15,
                    color: Color(0xFF1A5638),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      property.location.shortLocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── 4-Column Specs Box ───────────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                decoration: BoxDecoration(
                  color: specsBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      _SpecColumn(
                        icon: Icons.meeting_room_outlined,
                        value: '${property.bedrooms}',
                        label: 'Rooms',
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      _SpecDivider(borderCol: borderCol),
                      _SpecColumn(
                        icon: Icons.bathtub_outlined,
                        value:
                            property.bathrooms == 0 ? 'Shared' : 'Private',
                        label: 'Bathroom',
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      _SpecDivider(borderCol: borderCol),
                      _SpecColumn(
                        icon: Icons.weekend_outlined,
                        value: _furnishingLabel(),
                        label: 'Furnishing',
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      _SpecDivider(borderCol: borderCol),
                      _SpecColumn(
                        icon: Icons.calendar_today_outlined,
                        value: _formatMonthDayDigits(property.createdAt),
                        label: 'From',
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                    ],
                  ),
                ),
              ),

              if (property.amenities.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: property.amenities.take(3).map((amenity) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderCol),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _amenityIcon(amenity),
                            size: 13.5,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            amenity,
                            style: TextStyle(
                              fontSize: 12,
                              color: textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 12),

              // ── Footer Row ───────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatShortDate(property.createdAt),
                    style: TextStyle(
                      fontSize: 12,
                      color: textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View Details',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A5638),
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: Color(0xFF1A5638),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpecColumn extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color textPrimary;
  final Color textSecondary;

  const _SpecColumn({
    required this.icon,
    required this.value,
    required this.label,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13.5, color: textPrimary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecDivider extends StatelessWidget {
  final Color borderCol;
  const _SpecDivider({required this.borderCol});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(vertical: 2),
      color: borderCol,
    );
  }
}

class _RoomPhotoPlaceholder extends StatelessWidget {
  final PropertyType propertyType;
  const _RoomPhotoPlaceholder({required this.propertyType});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFD9EAE1), Color(0xFFBBD7C8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.bed_outlined,
          size: 56,
          color: AppColors.primary.withValues(alpha: 0.65),
        ),
      ),
    );
  }
}

class _EmptyCommunityCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? primaryLabel;
  final VoidCallback? onPrimaryTap;
  final bool isDark;

  const _EmptyCommunityCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.primaryLabel,
    this.onPrimaryTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF4EE),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: textSecondary,
              height: 1.45,
            ),
          ),
          if (primaryLabel != null && onPrimaryTap != null) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onPrimaryTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  primaryLabel!,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RentalRequestCard extends StatelessWidget {
  final _RentalRequestPost request;
  final bool isDark;

  const _RentalRequestCard({required this.request, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4EE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  request.category,
                  style: const TextStyle(
                    color: Color(0xFF1A5638),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'ETB ${request.budget.toStringAsFixed(0)}/mo',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            request.title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: Color(0xFF1A5638),
              ),
              const SizedBox(width: 4),
              Text(
                '${request.city} • by ${request.authorName}',
                style: TextStyle(fontSize: 12.5, color: textSecondary),
              ),
            ],
          ),
          if (request.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              request.notes,
              style: TextStyle(
                fontSize: 13,
                color: textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RentalRequestPost {
  final String title;
  final String category;
  final String city;
  final double budget;
  final String notes;
  final DateTime postedAt;
  final String authorName;

  const _RentalRequestPost({
    required this.title,
    required this.category,
    required this.city,
    required this.budget,
    required this.notes,
    required this.postedAt,
    required this.authorName,
  });
}
