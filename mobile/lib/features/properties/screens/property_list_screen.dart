import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/property_controller.dart';
import '../widgets/property_card.dart';
import 'property_details_screen.dart';
import 'property_filters_screen.dart';

class PropertyListScreen extends StatefulWidget {
  final PropertyController propertyController;
  final AuthController authController;

  const PropertyListScreen({
    super.key,
    required this.propertyController,
    required this.authController,
  });

  @override
  State<PropertyListScreen> createState() => _PropertyListScreenState();
}

class _PropertyListScreenState extends State<PropertyListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  PropertyFilterCriteria _filters = const PropertyFilterCriteria();
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    final pc = widget.propertyController;
    final initialQuery = (pc.filterSearch ?? '').trim();
    if (initialQuery.isNotEmpty) {
      _searchController.text = initialQuery;
      _hasSearched = true;
    }

    _filters = PropertyFilterCriteria(
      listingType: pc.filterListingType,
      location: pc.filterCity ?? pc.filterRegion,
      propertyType: pc.filterPropertyType,
      minPrice:
          pc.filterMinRent?.toDouble() ??
          PropertyFilterCriteria.defaultMinPrice,
      maxPrice:
          pc.filterMaxRent?.toDouble() ??
          PropertyFilterCriteria.defaultMaxPrice,
      minBeds: pc.filterBedrooms,
    );

    if (_filters.hasAnyFilter) {
      _hasSearched = true;
    }

    if (_hasSearched) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.propertyController.loadProperties(refresh: true);
      });
    }

    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasSearched) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      widget.propertyController.loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _executeSearch();
    });
  }

  void _executeSearch() {
    final query = _searchController.text.trim();
    final active = query.isNotEmpty || _filters.hasAnyFilter;
    setState(() => _hasSearched = active);

    final pc = widget.propertyController;
    pc.setFilterSearch(query.isNotEmpty ? query : null);

    if (active) {
      pc.loadProperties(refresh: true);
    }
  }

  Future<void> _openFilters() async {
    final result = await Navigator.of(context).push<PropertyFilterCriteria>(
      MaterialPageRoute(
        builder: (_) => PropertyFiltersScreen(initialFilters: _filters),
      ),
    );

    if (result == null || !mounted) return;

    setState(() {
      _filters = result;
      _hasSearched =
          _searchController.text.trim().isNotEmpty || result.hasAnyFilter;
    });

    final pc = widget.propertyController;
    pc.setFilterListingType(result.listingType);
    pc.setFilterPropertyType(result.propertyType);

    if (result.location != null && result.location!.isNotEmpty) {
      if (result.location == 'Addis Ababa') {
        pc.setFilterRegion('Addis Ababa');
        pc.setFilterCity(null);
      } else {
        pc.setFilterRegion(null);
        pc.setFilterCity(result.location);
      }
    } else {
      pc.setFilterRegion(null);
      pc.setFilterCity(null);
    }

    final minRent =
        result.minPrice > PropertyFilterCriteria.defaultMinPrice
        ? result.minPrice
        : null;
    final maxRent =
        result.maxPrice < PropertyFilterCriteria.defaultMaxPrice
        ? result.maxPrice
        : null;
    pc.setFilterRentRange(minRent, maxRent);
    pc.setFilterBedrooms(null);
    pc.setFilterMinBedrooms(
      result.minBeds != null && result.minBeds! > 0 ? result.minBeds : null,
    );
    pc.setFilterMinBathrooms(
      result.minBaths != null && result.minBaths! > 0 ? result.minBaths : null,
    );
    pc.setFilterYearBuiltRange(
      result.minYearBuilt > PropertyFilterCriteria.defaultMinYear
          ? result.minYearBuilt
          : null,
      result.maxYearBuilt < PropertyFilterCriteria.defaultMaxYear
          ? result.maxYearBuilt
          : null,
    );
    pc.setFilterParkingAvailable(
      result.minGarage != null && result.minGarage! > 0 ? true : null,
    );

    if (_hasSearched) {
      pc.loadProperties(refresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : const Color(0xFFF5F7F6);
    final textColor = isDark ? Colors.white : const Color(0xFF112A1F);
    final mutedColor = isDark
        ? const Color(0xFF9EA6A1)
        : const Color(0xFF5D6E66);
    final filterBorderColor = isDark
        ? Colors.white.withAlpha(200)
        : AppColors.primary;
    final accentGreen = isDark
        ? AppColors.primaryLight
        : AppColors.primary;
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: bgColor,
      body: Column(
        children: [
          // ── Curved Green Search Header ──────────────────────────────────
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(28),
            ),
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1C5A3E), Color(0xFF287D55)],
                ),
              ),
              padding: EdgeInsets.fromLTRB(18, topPad + 12, 18, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Material(
                        color: Colors.white.withAlpha(65),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).pop(),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.chevron_left_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Text(
                        'Search',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // White Search Pill Input
                  Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onChanged: _onSearchChanged,
                      onSubmitted: (_) {
                        _debounce?.cancel();
                        _executeSearch();
                      },
                      style: const TextStyle(
                        color: Color(0xFF112A1F),
                        fontSize: 16,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter keyword (e.g., "villa")',
                        hintStyle: const TextStyle(
                          color: Color(0xFF7D8B84),
                          fontSize: 15.5,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF3E4E46),
                          size: 24,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Color(0xFF5D6E66),
                                  size: 20,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  _executeSearch();
                                },
                              )
                            : null,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Results Header + Filter Button ──────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Results',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                InkWell(
                  onTap: _openFilters,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _filters.hasAnyFilter
                          ? accentGreen.withAlpha(35)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _filters.hasAnyFilter
                            ? accentGreen
                            : filterBorderColor,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 18,
                          color: _filters.hasAnyFilter
                              ? accentGreen
                              : textColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Filter',
                          style: TextStyle(
                            color: _filters.hasAnyFilter
                                ? accentGreen
                                : textColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Body ────────────────────────────────────────────────────────
          Expanded(
            child: ListenableBuilder(
              listenable: widget.propertyController,
              builder: (context, _) {
                if (!_hasSearched) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 36),
                      child: Text(
                        'Type a keyword to search or tap the icon to filter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 17,
                          height: 1.45,
                        ),
                      ),
                    ),
                  );
                }

                if (widget.propertyController.isLoading) {
                  return Center(
                    child: CircularProgressIndicator(color: accentGreen),
                  );
                }

                final results = widget.propertyController.properties;

                if (results.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 36),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 48,
                            color: mutedColor,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No matching properties found.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Try a different keyword or adjust your filters.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: mutedColor, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  color: accentGreen,
                  onRefresh: () =>
                      widget.propertyController.loadProperties(refresh: true),
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount:
                        results.length +
                        (widget.propertyController.isLoadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index >= results.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final property = results[index];
                      return PropertyCard(
                        property: property,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PropertyDetailsScreen(
                              property: property,
                              propertyController: widget.propertyController,
                              authController: widget.authController,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
