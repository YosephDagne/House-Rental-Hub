import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'package:flutter/services.dart';
import '../models/property.dart';

class PropertyFilterCriteria {
  final ListingType? listingType;
  final String? location;
  final PropertyType? propertyType;
  final double minPrice;
  final double maxPrice;
  final int minYearBuilt;
  final int maxYearBuilt;
  final int? minBeds;
  final int? minBaths;
  final int? minGarage;

  static const double defaultMinPrice = 0;
  static const double defaultMaxPrice = 1000000000;
  static const int defaultMinYear = 0;
  static const int defaultMaxYear = 2027;

  const PropertyFilterCriteria({
    this.listingType,
    this.location,
    this.propertyType,
    this.minPrice = defaultMinPrice,
    this.maxPrice = defaultMaxPrice,
    this.minYearBuilt = defaultMinYear,
    this.maxYearBuilt = defaultMaxYear,
    this.minBeds,
    this.minBaths,
    this.minGarage,
  });

  bool get hasAnyFilter =>
      listingType != null ||
      (location != null && location!.isNotEmpty) ||
      propertyType != null ||
      minPrice > defaultMinPrice ||
      maxPrice < defaultMaxPrice ||
      minYearBuilt > defaultMinYear ||
      maxYearBuilt < defaultMaxYear ||
      (minBeds != null && minBeds! > 0) ||
      (minBaths != null && minBaths! > 0) ||
      (minGarage != null && minGarage! > 0);
}

class PropertyFiltersScreen extends StatefulWidget {
  final PropertyFilterCriteria initialFilters;

  const PropertyFiltersScreen({
    super.key,
    required this.initialFilters,
  });

  @override
  State<PropertyFiltersScreen> createState() => _PropertyFiltersScreenState();
}

class _PropertyFiltersScreenState extends State<PropertyFiltersScreen> {
  static const List<String> _locations = [
    'Addis Ababa',
    'Bole',
    'CMC',
    'Sarbet',
    'Piassa',
    'Kazanchis',
    'Hawassa',
    'Bahir Dar',
    'Adama',
    'Dire Dawa',
    'Mekelle',
    'Gondar',
  ];

  ListingType? _listingType;
  String? _location;
  PropertyType? _propertyType;
  late RangeValues _priceRange;
  late RangeValues _yearRange;
  late TextEditingController _minBedsController;
  late TextEditingController _minBathsController;
  late TextEditingController _minGarageController;

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilters;
    _listingType = f.listingType;
    _location = (f.location != null && f.location!.isNotEmpty)
        ? f.location
        : null;
    _propertyType = f.propertyType;
    _priceRange = RangeValues(
      f.minPrice.clamp(
        PropertyFilterCriteria.defaultMinPrice,
        PropertyFilterCriteria.defaultMaxPrice,
      ),
      f.maxPrice.clamp(
        PropertyFilterCriteria.defaultMinPrice,
        PropertyFilterCriteria.defaultMaxPrice,
      ),
    );
    _yearRange = RangeValues(
      f.minYearBuilt.toDouble().clamp(
        PropertyFilterCriteria.defaultMinYear.toDouble(),
        PropertyFilterCriteria.defaultMaxYear.toDouble(),
      ),
      f.maxYearBuilt.toDouble().clamp(
        PropertyFilterCriteria.defaultMinYear.toDouble(),
        PropertyFilterCriteria.defaultMaxYear.toDouble(),
      ),
    );
    _minBedsController = TextEditingController(
      text: f.minBeds != null && f.minBeds! > 0 ? '${f.minBeds}' : '',
    );
    _minBathsController = TextEditingController(
      text: f.minBaths != null && f.minBaths! > 0 ? '${f.minBaths}' : '',
    );
    _minGarageController = TextEditingController(
      text: f.minGarage != null && f.minGarage! > 0 ? '${f.minGarage}' : '',
    );
  }

  @override
  void dispose() {
    _minBedsController.dispose();
    _minBathsController.dispose();
    _minGarageController.dispose();
    super.dispose();
  }

  void _resetAll() {
    setState(() {
      _listingType = null;
      _location = null;
      _propertyType = null;
      _priceRange = const RangeValues(
        PropertyFilterCriteria.defaultMinPrice,
        PropertyFilterCriteria.defaultMaxPrice,
      );
      _yearRange = RangeValues(
        PropertyFilterCriteria.defaultMinYear.toDouble(),
        PropertyFilterCriteria.defaultMaxYear.toDouble(),
      );
      _minBedsController.clear();
      _minBathsController.clear();
      _minGarageController.clear();
    });
  }

  void _apply() {
    final minBeds = int.tryParse(_minBedsController.text.trim());
    final minBaths = int.tryParse(_minBathsController.text.trim());
    final minGarage = int.tryParse(_minGarageController.text.trim());

    Navigator.of(context).pop(
      PropertyFilterCriteria(
        listingType: _listingType,
        location: _location,
        propertyType: _propertyType,
        minPrice: _priceRange.start,
        maxPrice: _priceRange.end,
        minYearBuilt: _yearRange.start.round(),
        maxYearBuilt: _yearRange.end.round(),
        minBeds: minBeds,
        minBaths: minBaths,
        minGarage: minGarage,
      ),
    );
  }

  String _formatBirr(double amount) {
    final str = amount.round().toString();
    return str.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  InputDecoration _dropdownDecoration({
    required String label,
    required Color fieldBg,
    required Color borderColor,
    required Color labelColor,
  }) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: TextStyle(color: labelColor, fontSize: 13.5),
      filled: true,
      fillColor: fieldBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: borderColor, width: 1.1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.4),
      ),
    );
  }

  Widget _buildMinInput({
    required TextEditingController controller,
    required String hint,
    required Color fieldBg,
    required Color borderColor,
    required Color textColor,
    required Color hintColor,
  }) {
    return Expanded(
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: TextStyle(color: textColor, fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: hintColor, fontSize: 14.5),
          filled: true,
          fillColor: fieldBg,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: borderColor, width: 1.1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.4),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : const Color(0xFFF5F7F6);
    final fieldBg = isDark ? AppColors.cardDark : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF454C47)
        : const Color(0xFFD0DBD5);
    final textColor = isDark ? Colors.white : AppColors.cardDark;
    final labelColor = isDark
        ? const Color(0xFF9EA6A1)
        : const Color(0xFF5D6E66);
    final hintColor = isDark
        ? const Color(0xFF7D8580)
        : const Color(0xFF7A8B83);
    final accentGreen = isDark
        ? AppColors.primaryLight
        : AppColors.primary;
    final dropdownBg = isDark ? AppColors.cardDark : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: textColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Filters',
          style: TextStyle(
            color: textColor,
            fontSize: 21,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _resetAll,
            child: Text(
              'Reset',
              style: TextStyle(
                color: accentGreen,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                children: [
                  // Listing Type
                  DropdownButtonFormField<ListingType?>(
                    initialValue: _listingType,
                    isExpanded: true,
                    dropdownColor: dropdownBg,
                    icon: Icon(Icons.arrow_drop_down_rounded, color: textColor),
                    style: TextStyle(color: textColor, fontSize: 16),
                    decoration: _dropdownDecoration(
                      label: 'Listing Type',
                      fieldBg: fieldBg,
                      borderColor: borderColor,
                      labelColor: labelColor,
                    ),
                    items: const [
                      DropdownMenuItem<ListingType?>(
                        value: null,
                        child: Text('Any'),
                      ),
                      DropdownMenuItem<ListingType?>(
                        value: ListingType.rent,
                        child: Text('Rent'),
                      ),
                      DropdownMenuItem<ListingType?>(
                        value: ListingType.sale,
                        child: Text('Sale'),
                      ),
                    ],
                    onChanged: (val) => setState(() => _listingType = val),
                  ),
                  const SizedBox(height: 18),

                  // Location
                  DropdownButtonFormField<String?>(
                    initialValue:
                        _locations.contains(_location) ? _location : null,
                    isExpanded: true,
                    dropdownColor: dropdownBg,
                    icon: Icon(Icons.arrow_drop_down_rounded, color: textColor),
                    style: TextStyle(color: textColor, fontSize: 16),
                    decoration: _dropdownDecoration(
                      label: 'Location',
                      fieldBg: fieldBg,
                      borderColor: borderColor,
                      labelColor: labelColor,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Any'),
                      ),
                      ..._locations.map(
                        (loc) => DropdownMenuItem<String?>(
                          value: loc,
                          child: Text(loc),
                        ),
                      ),
                    ],
                    onChanged: (val) => setState(() => _location = val),
                  ),
                  const SizedBox(height: 18),

                  // Property Type
                  DropdownButtonFormField<PropertyType?>(
                    initialValue: _propertyType,
                    isExpanded: true,
                    dropdownColor: dropdownBg,
                    icon: Icon(Icons.arrow_drop_down_rounded, color: textColor),
                    style: TextStyle(color: textColor, fontSize: 16),
                    decoration: _dropdownDecoration(
                      label: 'Property Type',
                      fieldBg: fieldBg,
                      borderColor: borderColor,
                      labelColor: labelColor,
                    ),
                    items: [
                      const DropdownMenuItem<PropertyType?>(
                        value: null,
                        child: Text('Any'),
                      ),
                      ...PropertyType.values.map(
                        (type) => DropdownMenuItem<PropertyType?>(
                          value: type,
                          child: Text(type.displayName),
                        ),
                      ),
                    ],
                    onChanged: (val) => setState(() => _propertyType = val),
                  ),
                  const SizedBox(height: 28),

                  // Price Range
                  Text(
                    'Price Range',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_formatBirr(_priceRange.start)} Birr - ${_formatBirr(_priceRange.end)} Birr',
                    style: TextStyle(color: labelColor, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: accentGreen,
                      inactiveTrackColor: accentGreen.withAlpha(65),
                      thumbColor: accentGreen,
                      overlayColor: accentGreen.withAlpha(35),
                      trackHeight: 4,
                    ),
                    child: RangeSlider(
                      values: _priceRange,
                      min: PropertyFilterCriteria.defaultMinPrice,
                      max: PropertyFilterCriteria.defaultMaxPrice,
                      divisions: 100,
                      onChanged: (vals) => setState(() => _priceRange = vals),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Year Built
                  Text(
                    'Year Built (${_yearRange.start.round()} - ${_yearRange.end.round()})',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: accentGreen,
                      inactiveTrackColor: accentGreen.withAlpha(65),
                      thumbColor: accentGreen,
                      overlayColor: accentGreen.withAlpha(35),
                      trackHeight: 4,
                    ),
                    child: RangeSlider(
                      values: _yearRange,
                      min: PropertyFilterCriteria.defaultMinYear.toDouble(),
                      max: PropertyFilterCriteria.defaultMaxYear.toDouble(),
                      onChanged: (vals) => setState(() => _yearRange = vals),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Min Beds / Min Baths / Min Garage
                  Row(
                    children: [
                      _buildMinInput(
                        controller: _minBedsController,
                        hint: 'Min Beds',
                        fieldBg: fieldBg,
                        borderColor: borderColor,
                        textColor: textColor,
                        hintColor: hintColor,
                      ),
                      const SizedBox(width: 10),
                      _buildMinInput(
                        controller: _minBathsController,
                        hint: 'Min Baths',
                        fieldBg: fieldBg,
                        borderColor: borderColor,
                        textColor: textColor,
                        hintColor: hintColor,
                      ),
                      const SizedBox(width: 10),
                      _buildMinInput(
                        controller: _minGarageController,
                        hint: 'Min Garage',
                        fieldBg: fieldBg,
                        borderColor: borderColor,
                        textColor: textColor,
                        hintColor: hintColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Bottom Apply Filters pill button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _apply,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentGreen,
                    foregroundColor: isDark
                        ? AppColors.backgroundDark
                        : Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'Apply Filters',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
