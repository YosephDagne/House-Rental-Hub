import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/validators.dart';
import '../../auth/widgets/ethiopian_phone_field.dart';
import '../models/property.dart';

/// Complete, responsive Post Property form supporting Rent and Sale listings
/// across Ethiopia, live listing preview, accuracy confirmation, Cover image
/// selection, Draft saving, and immediate Publish.
class PropertyForm extends StatefulWidget {
  final Property? initialProperty;
  final bool isEditing;
  final bool isSubmitting;
  final String? initialContactName;
  final String? initialContactPhone;
  final Future<void> Function(Map<String, dynamic> data) onSubmit;

  const PropertyForm({
    super.key,
    this.initialProperty,
    this.isEditing = false,
    this.isSubmitting = false,
    this.initialContactName,
    this.initialContactPhone,
    required this.onSubmit,
  });

  @override
  State<PropertyForm> createState() => _PropertyFormState();
}

class _PropertyFormState extends State<PropertyForm> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _fullNameController;
  late TextEditingController _phoneController;
  late TextEditingController _altPhoneController;
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _rentController;
  late TextEditingController _additionalCostController;
  late TextEditingController _additionalCostNoteController;
  late TextEditingController _areaController;
  late TextEditingController _floorsController;
  late TextEditingController _floorNumberController;
  late TextEditingController _cityController;
  late TextEditingController _subCityController;
  late TextEditingController _woredaController;
  late TextEditingController _neighborhoodController;
  late TextEditingController _specificAreaController;
  late TextEditingController _landmarkController;
  late TextEditingController _additionalNotesController;
  late TextEditingController _imageUrlInputController;

  late String _selectedListingType; // 'RENT' | 'SALE'
  late PropertyType _selectedPropertyType;
  late String _selectedRegion;
  late String
  _furnishingStatus; // 'UNFURNISHED' | 'SEMI_FURNISHED' | 'FULLY_FURNISHED'
  late String _preferredContact; // 'PHONE' | 'TELEGRAM'
  late String _listedByRole; // 'OWNER' | 'AGENT'
  late int _bedrooms;
  late int _bathrooms;
  late bool _parkingAvailable;
  late bool _isNegotiable;
  late bool _isAvailable;
  late bool _confirmAccuracy;
  late String _priceType;
  late int _advanceMonths;
  double? _latitude;
  double? _longitude;
  int _currentStep = 0;
  late List<String> _selectedAmenities;
  late List<String> _imageUrls;
  int _coverIndex = 0;
  String _videoUrl = '';

  bool _isUploadingImage = false;
  bool _isUploadingVideo = false;
  bool _showAdvancedMedia = false;

  final _apiService = ApiService();
  final _imagePicker = ImagePicker();

  static const Color _forestGreen = Color(0xFF1A5638);
  static const Color _softMintBg = Color(0xFFEEF5F1);
  static const Color _softMintBorder = Color(0xFFCFE0D6);

  static const List<String> _regions = [
    'Addis Ababa',
    'Oromia',
    'Amhara',
    'Sidama',
    'Tigray',
    'Dire Dawa',
    'Somali',
    'Benishangul-Gumuz',
    'Afar',
    'Gambella',
    'Harari',
    'South West Ethiopia',
    'Central Ethiopia',
    'Southern Ethiopia',
  ];

  static const List<_AmenityOption> _amenityOptions = [
    _AmenityOption('Water', 'Water Supply', Icons.water_drop_outlined),
    _AmenityOption('Electricity', 'Electricity', Icons.bolt_rounded),
    _AmenityOption('Wifi', 'WiFi Internet', Icons.wifi_rounded),
    _AmenityOption('Kitchen', 'Modern Kitchen', Icons.soup_kitchen_outlined),
    _AmenityOption('Laundry', 'Laundry', Icons.local_laundry_service_outlined),
    _AmenityOption('Balcony', 'Balcony / Veranda', Icons.balcony_rounded),
    _AmenityOption(
      'Water Tank',
      'Water Tank / Roto',
      Icons.water_drop_outlined,
    ),
    _AmenityOption('Generator', 'Backup Generator', Icons.bolt_rounded),
    _AmenityOption('Security Guard', '24/7 Security', Icons.security_rounded),
    _AmenityOption('CCTV', 'CCTV Cameras', Icons.videocam_outlined),
    _AmenityOption('Elevator', 'Elevator', Icons.elevator_outlined),
    _AmenityOption('Garden', 'Garden Compound', Icons.yard_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _initFromProperty(widget.initialProperty);
  }

  void _initFromProperty(Property? p) {
    final rawName = p?.contactName.isNotEmpty == true
        ? p!.contactName
        : (p?.landlord?.fullName.isNotEmpty == true &&
                  p!.landlord!.fullName != 'Landlord'
              ? p.landlord!.fullName
              : (widget.initialContactName ?? ''));
    final rawPhone = p?.contactPhone.isNotEmpty == true
        ? p!.contactPhone
        : (p?.landlord?.phoneNumber.isNotEmpty == true
              ? p!.landlord!.phoneNumber
              : (widget.initialContactPhone ?? ''));

    _fullNameController = TextEditingController(text: rawName);
    _phoneController = TextEditingController(text: _stripPhonePrefix(rawPhone));
    _altPhoneController = TextEditingController(
      text: _stripPhonePrefix(p?.alternativePhone ?? ''),
    );
    _titleController = TextEditingController(text: p?.title ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _rentController = TextEditingController(
      text: p != null && p.monthlyRent > 0
          ? p.monthlyRent.toStringAsFixed(0)
          : '',
    );
    _additionalCostController = TextEditingController(
      text: p?.additionalCosts != null && p!.additionalCosts! > 0
          ? p.additionalCosts!.toStringAsFixed(0)
          : '',
    );
    _additionalCostNoteController = TextEditingController(
      text: p?.additionalCostsNote ?? '',
    );
    _areaController = TextEditingController(
      text: p != null && p.area > 0 ? p.area.toStringAsFixed(0) : '120',
    );
    _floorsController = TextEditingController(
      text: p?.totalFloors != null ? p!.totalFloors.toString() : '1',
    );
    _floorNumberController = TextEditingController(
      text: p?.floorNumber?.toString() ?? '0',
    );
    _cityController = TextEditingController(
      text: p?.location.city ?? 'Addis Ababa',
    );
    _subCityController = TextEditingController(text: p?.location.subCity ?? '');
    _woredaController = TextEditingController(text: p?.location.woreda ?? '');
    _neighborhoodController = TextEditingController(
      text: p?.location.neighborhood ?? '',
    );
    _specificAreaController = TextEditingController(
      text: p?.location.specificArea ?? '',
    );
    _landmarkController = TextEditingController(
      text: p?.location.landmark ?? '',
    );
    _additionalNotesController = TextEditingController(
      text: p?.additionalNotes ?? '',
    );
    _imageUrlInputController = TextEditingController();

    _selectedListingType = p?.listingType.toApiString() ?? 'RENT';
    _selectedPropertyType = p?.propertyType ?? PropertyType.apartment;
    _selectedRegion =
        (p?.location.region != null && _regions.contains(p!.location.region))
        ? p.location.region
        : _regions.first;
    _furnishingStatus = p?.furnishingStatus ?? 'UNFURNISHED';
    _preferredContact = p?.preferredContact ?? 'PHONE';
    _listedByRole = p?.listedByRole ?? 'OWNER';
    _bedrooms = p?.bedrooms ?? 2;
    _bathrooms = p?.bathrooms ?? 1;
    _parkingAvailable = p?.parkingAvailable ?? false;
    _isNegotiable = p?.isNegotiable ?? false;
    _isAvailable = p?.isAvailable ?? true;
    _priceType = p?.priceType == 'YEARLY' ? 'YEARLY' : 'MONTHLY';
    _advanceMonths = p?.advanceMonths ?? 1;
    _latitude = p?.location.latitude;
    _longitude = p?.location.longitude;
    _confirmAccuracy = widget.isEditing;
    _selectedAmenities = List<String>.from(p?.amenities ?? []);
    _imageUrls = p != null
        ? p.images.map((img) => img.url).where((u) => u.isNotEmpty).toList()
        : [];
    final coverIdx = p?.images.indexWhere((img) => img.isCover) ?? -1;
    _coverIndex = coverIdx >= 0 ? coverIdx : 0;
    _videoUrl = p?.videoUrl ?? '';
  }

  String _stripPhonePrefix(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('251') && digits.length >= 12) {
      return digits.substring(3, 12);
    }
    if (digits.startsWith('0') && digits.length >= 10) {
      return digits.substring(1, 10);
    }
    return digits.length > 9 ? digits.substring(digits.length - 9) : digits;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _altPhoneController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _rentController.dispose();
    _additionalCostController.dispose();
    _additionalCostNoteController.dispose();
    _areaController.dispose();
    _floorsController.dispose();
    _floorNumberController.dispose();
    _cityController.dispose();
    _subCityController.dispose();
    _woredaController.dispose();
    _neighborhoodController.dispose();
    _specificAreaController.dispose();
    _landmarkController.dispose();
    _additionalNotesController.dispose();
    _imageUrlInputController.dispose();
    super.dispose();
  }

  void _addImageUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty || _imageUrls.contains(trimmed)) return;
    if (_imageUrls.length >= 10) {
      _showError('A listing can include at most 10 photos.');
      return;
    }
    setState(() => _imageUrls.add(trimmed));
    _imageUrlInputController.clear();
  }

  void _removeImage(int index) {
    setState(() {
      _imageUrls.removeAt(index);
      if (_coverIndex >= _imageUrls.length) {
        _coverIndex = _imageUrls.isEmpty ? 0 : _imageUrls.length - 1;
      }
    });
  }

  void _setCoverImage(int index) {
    if (index < 0 || index >= _imageUrls.length) return;
    setState(() {
      if (index != 0) {
        final chosen = _imageUrls.removeAt(index);
        _imageUrls.insert(0, chosen);
      }
      _coverIndex = 0;
    });
  }

  Future<void> _pickAndUploadImages() async {
    final remaining = 10 - _imageUrls.length;
    if (remaining <= 0) {
      _showError('A listing can include at most 10 photos.');
      return;
    }
    final pickedFiles = await _imagePicker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 1920,
    );
    if (pickedFiles.isEmpty) return;

    setState(() => _isUploadingImage = true);
    try {
      for (final file in pickedFiles.take(remaining)) {
        final result = await _apiService.uploadImage(file.path);
        if (!mounted) return;
        if (result.isSuccess) {
          final url =
              (result.data is Map ? result.data['url'] as String? : null) ??
              (result.data is Map && result.data['data'] is Map
                  ? (result.data['data']['url'] as String?)
                  : null) ??
              '';
          if (url.isNotEmpty) {
            setState(() => _imageUrls.add(url));
          }
        } else {
          _showError('Upload failed: ${result.error}');
        }
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _selectMapPin() async {
    final initialCenter = LatLng(_latitude ?? 9.03, _longitude ?? 38.75);
    LatLng? selectedPoint = _latitude != null && _longitude != null
        ? LatLng(_latitude!, _longitude!)
        : null;

    final result = await showDialog<LatLng>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Choose property location'),
          content: SizedBox(
            width: 520,
            height: 360,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: 13,
                onTap: (_, point) =>
                    setDialogState(() => selectedPoint = point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'et.betora.app',
                ),
                if (selectedPoint != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: selectedPoint!,
                        width: 42,
                        height: 42,
                        child: const Icon(
                          Icons.location_pin,
                          color: AppColors.error,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selectedPoint == null
                  ? null
                  : () => Navigator.pop(dialogContext, selectedPoint),
              child: const Text('Use this pin'),
            ),
          ],
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _latitude = result.latitude;
        _longitude = result.longitude;
      });
    }
  }

  Future<void> _pickAndUploadVideo() async {
    final picked = await _imagePicker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 5),
    );
    if (picked == null) return;

    setState(() => _isUploadingVideo = true);
    try {
      final result = await _apiService.uploadVideo(picked.path);
      if (!mounted) return;
      if (result.isSuccess) {
        final url =
            (result.data is Map ? result.data['url'] as String? : null) ?? '';
        if (url.isNotEmpty) setState(() => _videoUrl = url);
      } else {
        _showError('Video upload failed: ${result.error}');
      }
    } finally {
      if (mounted) setState(() => _isUploadingVideo = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.error),
    );
  }

  Map<String, dynamic> _buildPayload({required bool asDraft}) {
    final amount = double.tryParse(_rentController.text.trim()) ?? 0;
    final additionalCost =
        double.tryParse(_additionalCostController.text.trim()) ?? 0;
    final floors = int.tryParse(_floorsController.text.trim());
    final floorNumber = int.tryParse(_floorNumberController.text.trim());
    final areaVal = double.tryParse(_areaController.text.trim()) ?? 0;

    final rawPhone = _phoneController.text.trim();
    final rawAltPhone = _altPhoneController.text.trim();
    final normalizedPhone = rawPhone.isNotEmpty
        ? Validators.normalizeEthiopianPhone(rawPhone)
        : '';
    final normalizedAlt = rawAltPhone.isNotEmpty
        ? Validators.normalizeEthiopianPhone(rawAltPhone)
        : '';

    final amenitiesPayload = List<String>.from(_selectedAmenities);
    if (_parkingAvailable && !amenitiesPayload.contains('Parking')) {
      amenitiesPayload.add('Parking');
    }

    return <String, dynamic>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'propertyType': _selectedPropertyType.toApiString(),
      'listingType': _selectedListingType,
      'monthlyRent': amount,
      'price': {
        'amount': amount,
        'currency': 'ETB',
        'priceType': _selectedListingType == 'SALE' ? 'TOTAL' : _priceType,
        'isNegotiable': _isNegotiable,
        'advanceMonths': _advanceMonths,
        if (_selectedListingType == 'RENT') 'deposit': additionalCost,
        'additionalCosts': additionalCost,
        'additionalCostsNote': _additionalCostNoteController.text.trim(),
      },
      'location': {
        'region': _selectedRegion,
        'city': _cityController.text.trim(),
        'subCity': _subCityController.text.trim(),
        'woreda': _woredaController.text.trim(),
        'neighborhood': _neighborhoodController.text.trim(),
        'specificArea': _specificAreaController.text.trim(),
        'landmark': _landmarkController.text.trim(),
        'latitude': ?_latitude,
        'longitude': ?_longitude,
      },
      'bedrooms': _bedrooms,
      'bathrooms': _bathrooms,
      'floorNumber': ?floorNumber,
      if (floors != null && floors > 0) 'totalFloors': floors,
      'area': areaVal > 0 ? areaVal : (asDraft ? 0 : 85),
      'isFurnished': _furnishingStatus != 'UNFURNISHED',
      'furnishingStatus': _furnishingStatus,
      'parkingAvailable': _parkingAvailable,
      'amenities': amenitiesPayload,
      'images': _imageUrls.asMap().entries.map((entry) {
        return {
          'url': entry.value,
          'isCover': entry.key == _coverIndex,
          'order': entry.key,
        };
      }).toList(),
      if (_videoUrl.isNotEmpty) 'videoUrl': _videoUrl,
      'contactInfo': {
        'fullName': _fullNameController.text.trim(),
        if (normalizedPhone.isNotEmpty) 'phoneNumber': normalizedPhone,
        if (normalizedAlt.isNotEmpty) 'alternativePhone': normalizedAlt,
        'preferredContact': _preferredContact,
      },
      'listedByRole': _listedByRole,
      'additionalNotes': _additionalNotesController.text.trim(),
      'isAvailable': _isAvailable,
      'status': asDraft ? 'DRAFT' : 'PENDING_REVIEW',
    };
  }

  void _handleSubmit({required bool asDraft}) {
    if (widget.isSubmitting) return;

    if (!asDraft) {
      final valid = _formKey.currentState?.validate() ?? false;
      if (!valid) {
        _showError('Please fill in all required property fields.');
        return;
      }
      if (!_confirmAccuracy) {
        _showError(
          'Please confirm that your property information and photos are accurate.',
        );
        return;
      }
    } else {
      if (_titleController.text.trim().length < 3) {
        _showError('Enter at least a 3-character title before saving a draft.');
        return;
      }
    }

    widget.onSubmit(_buildPayload(asDraft: asDraft));
  }

  void _advanceStep() {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _currentStep = (_currentStep + 1).clamp(0, 5));
    }
  }

  void _openLivePreview() {
    final amount = double.tryParse(_rentController.text.trim()) ?? 0;
    final formattedAmount = amount
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    final isSale = _selectedListingType == 'SALE';
    final locationSummary = [
      _specificAreaController.text.trim(),
      _neighborhoodController.text.trim(),
      _subCityController.text.trim(),
      _cityController.text.trim(),
      _selectedRegion,
    ].where((s) => s.isNotEmpty).join(', ');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Live Listing Preview',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _softMintBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isSale ? 'For Sale' : 'For Rent',
                        style: const TextStyle(
                          color: _forestGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 190,
                    width: double.infinity,
                    child: _imageUrls.isNotEmpty
                        ? Image.network(
                            _imageUrls[_coverIndex.clamp(
                              0,
                              _imageUrls.length - 1,
                            )],
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _PreviewPlaceholder(),
                          )
                        : _PreviewPlaceholder(),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  amount > 0
                      ? 'ETB $formattedAmount${isSale ? '' : ' / month'}'
                      : 'Price not entered yet',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _forestGreen,
                  ),
                ),
                if (_isNegotiable)
                  const Text(
                    'Negotiable',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  _titleController.text.trim().isEmpty
                      ? 'Untitled ${_selectedPropertyType.displayName}'
                      : _titleController.text.trim(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  locationSummary.isEmpty ? 'Ethiopia' : locationSummary,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _PreviewChip(_selectedPropertyType.displayName),
                    _PreviewChip('$_bedrooms Beds'),
                    _PreviewChip('$_bathrooms Baths'),
                    _PreviewChip('${_areaController.text.trim()} m²'),
                    _PreviewChip('${_floorsController.text.trim()} Floors'),
                    _PreviewChip(
                      _parkingAvailable ? 'Parking Included' : 'No Parking',
                    ),
                  ],
                ),
                if (_descriptionController.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Description',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _descriptionController.text.trim(),
                    style: const TextStyle(fontSize: 13.5, height: 1.45),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Contact: ${_fullNameController.text.trim().isEmpty ? 'Owner' : _fullNameController.text.trim()} • Preferred: $_preferredContact • Role: $_listedByRole',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.backgroundDark : const Color(0xFFF6F8FA);
    final cardBg = isDark ? AppColors.cardDark : Colors.white;
    final border = isDark ? AppColors.borderDark : const Color(0xFFE2E8F0);
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final isRent = _selectedListingType == 'RENT';
    const stepLabels = [
      'Type',
      'Details',
      'Location',
      'Price',
      'Photos',
      'Contact',
    ];

    return Container(
      color: bg,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
              children: [
                _InfoBanner(
                  isEditing: widget.isEditing,
                  isDark: isDark,
                  onPreviewTap: _openLivePreview,
                ),
                const SizedBox(height: 18),
                LinearProgressIndicator(
                  value: (_currentStep + 1) / stepLabels.length,
                  color: _forestGreen,
                  backgroundColor: _softMintBorder,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Step ${_currentStep + 1} of ${stepLabels.length}',
                      style: TextStyle(color: textSecondary, fontSize: 12),
                    ),
                    Text(
                      stepLabels[_currentStep],
                      style: TextStyle(
                        color: textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // ── 1. Listing Type ─────────────────────────────────────────
                if (_currentStep == 0) ...[
                  _SectionCard(
                    cardBg: cardBg,
                    border: border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeading(
                          title: '1. Listing Type',
                          subtitle:
                              'Choose Rent or Sale and your property category',
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _PurposeChoiceButton(
                                label: 'For Rent',
                                icon: Icons.key_outlined,
                                selected: isRent,
                                onTap: () => setState(
                                  () => _selectedListingType = 'RENT',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _PurposeChoiceButton(
                                label: 'For Sale',
                                icon: Icons.sell_outlined,
                                selected: !isRent,
                                onTap: () => setState(
                                  () => _selectedListingType = 'SALE',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<PropertyType>(
                          initialValue: _selectedPropertyType,
                          isExpanded: true,
                          decoration: _dropdownDecoration(
                            label: 'Property Type *',
                            cardBg: cardBg,
                            border: border,
                          ),
                          items: PropertyType.values
                              .map(
                                (type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type.displayName),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedPropertyType = val);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── 2. Property Information ─────────────────────────────────
                if (_currentStep == 1) ...[
                  _SectionCard(
                    cardBg: cardBg,
                    border: border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeading(
                          title: '2. Property Information',
                          textPrimary: textPrimary,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _titleController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: _fieldDecoration(
                            label: 'Property Title *',
                            hint: 'e.g. Modern 2BR Apartment in Bole',
                            prefixIcon: Icons.apartment_outlined,
                            cardBg: cardBg,
                            border: border,
                            textSecondary: textSecondary,
                          ),
                          validator: (val) {
                            if (val == null || val.trim().length < 5) {
                              return 'Title must be at least 5 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _StepperBox(
                                label: 'Bedrooms *',
                                value: _bedrooms,
                                min: 0,
                                max: 20,
                                cardBg: cardBg,
                                border: border,
                                textPrimary: textPrimary,
                                textSecondary: textSecondary,
                                onChanged: (v) => setState(() => _bedrooms = v),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StepperBox(
                                label: 'Bathrooms *',
                                value: _bathrooms,
                                min: 0,
                                max: 20,
                                cardBg: cardBg,
                                border: border,
                                textPrimary: textPrimary,
                                textSecondary: textSecondary,
                                onChanged: (v) =>
                                    setState(() => _bathrooms = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _floorNumberController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _fieldDecoration(
                            label: 'Floor Number',
                            hint: '0',
                            prefixIcon: Icons.stairs_outlined,
                            cardBg: cardBg,
                            border: border,
                            textSecondary: textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _floorsController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: _fieldDecoration(
                                  label: 'Number of Floors',
                                  hint: '1',
                                  prefixIcon: Icons.layers_outlined,
                                  cardBg: cardBg,
                                  border: border,
                                  textSecondary: textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _areaController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: _fieldDecoration(
                                  label: 'Property Size (m²) *',
                                  hint: '120',
                                  suffixText: 'm²',
                                  cardBg: cardBg,
                                  border: border,
                                  textSecondary: textSecondary,
                                ),
                                validator: (val) {
                                  final area = double.tryParse(
                                    (val ?? '').trim(),
                                  );
                                  if (area == null || area <= 0) {
                                    return 'Enter size > 0 m²';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: _furnishingStatus,
                          isExpanded: true,
                          decoration: _dropdownDecoration(
                            label: 'Furnishing Status *',
                            cardBg: cardBg,
                            border: border,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'UNFURNISHED',
                              child: Text('Unfurnished'),
                            ),
                            DropdownMenuItem(
                              value: 'SEMI_FURNISHED',
                              child: Text('Semi-Furnished'),
                            ),
                            DropdownMenuItem(
                              value: 'FULLY_FURNISHED',
                              child: Text('Fully Furnished'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _furnishingStatus = val);
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: _forestGreen,
                          activeTrackColor: _softMintBorder,
                          title: Text(
                            'Parking Availability',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            _parkingAvailable
                                ? 'Dedicated / compound parking included'
                                : 'No dedicated parking space',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: textSecondary,
                            ),
                          ),
                          value: _parkingAvailable,
                          onChanged: (v) =>
                              setState(() => _parkingAvailable = v),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Additional Amenities & Features',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _amenityOptions.map((item) {
                            final isSelected =
                                _selectedAmenities.contains(item.value) ||
                                _selectedAmenities.contains(item.label);
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                setState(() {
                                  if (isSelected) {
                                    _selectedAmenities.remove(item.value);
                                    _selectedAmenities.remove(item.label);
                                  } else {
                                    _selectedAmenities.add(item.value);
                                  }
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? (isDark
                                            ? AppColors.primary.withValues(
                                                alpha: 0.22,
                                              )
                                            : _softMintBg)
                                      : cardBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : border,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 17,
                                      color: isSelected
                                          ? _forestGreen
                                          : textSecondary,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      item.label,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? _forestGreen
                                            : textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _descriptionController,
                          minLines: 4,
                          maxLines: 7,
                          maxLength: 2500,
                          onChanged: (_) => setState(() {}),
                          buildCounter:
                              (
                                _, {
                                required currentLength,
                                required isFocused,
                                maxLength,
                              }) => const SizedBox.shrink(),
                          decoration: _fieldDecoration(
                            label: 'Detailed Description *',
                            hint:
                                'Describe the rooms, sunlight, nearby services, transport access, and lease/sale terms...',
                            cardBg: cardBg,
                            border: border,
                            textSecondary: textSecondary,
                          ),
                          validator: (val) {
                            if (val == null || val.trim().length < 10) {
                              return 'Description must be at least 10 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${_descriptionController.text.length}/2500',
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── 3. Location Details (Ethiopia) ──────────────────────────
                if (_currentStep == 2) ...[
                  _SectionCard(
                    cardBg: cardBg,
                    border: border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeading(
                          title: '3. Location Details (Ethiopia)',
                          textPrimary: textPrimary,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _selectedRegion,
                                isExpanded: true,
                                decoration: _dropdownDecoration(
                                  label: 'Region *',
                                  cardBg: cardBg,
                                  border: border,
                                ),
                                items: _regions
                                    .map(
                                      (region) => DropdownMenuItem(
                                        value: region,
                                        child: Text(
                                          region,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedRegion = val);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _cityController,
                                textCapitalization: TextCapitalization.words,
                                decoration: _fieldDecoration(
                                  label: 'City *',
                                  hint: 'Addis Ababa',
                                  prefixIcon: Icons.location_city_outlined,
                                  cardBg: cardBg,
                                  border: border,
                                  textSecondary: textSecondary,
                                ),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'City is required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _subCityController,
                                textCapitalization: TextCapitalization.words,
                                decoration: _fieldDecoration(
                                  label: 'Sub-city',
                                  hint: 'e.g. Bole, Yeka',
                                  cardBg: cardBg,
                                  border: border,
                                  textSecondary: textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _woredaController,
                                decoration: _fieldDecoration(
                                  label: 'Woreda',
                                  hint: 'e.g. 03',
                                  cardBg: cardBg,
                                  border: border,
                                  textSecondary: textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _neighborhoodController,
                          textCapitalization: TextCapitalization.words,
                          decoration: _fieldDecoration(
                            label: 'Neighborhood / Kebele',
                            hint: 'e.g. Ayat, CMC, Kazanchis, Sarbet',
                            prefixIcon: Icons.map_outlined,
                            cardBg: cardBg,
                            border: border,
                            textSecondary: textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _specificAreaController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: _fieldDecoration(
                            label: 'Specific Location / Nearby Landmark',
                            hint: 'e.g. 200m from Edna Mall / Friendship Hotel',
                            prefixIcon: Icons.place_outlined,
                            cardBg: cardBg,
                            border: border,
                            textSecondary: textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _landmarkController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: _fieldDecoration(
                            label: 'Nearby Landmark',
                            hint: 'e.g. across from the main market',
                            prefixIcon: Icons.flag_outlined,
                            cardBg: cardBg,
                            border: border,
                            textSecondary: textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _selectMapPin,
                          icon: const Icon(Icons.map_outlined),
                          label: Text(
                            _latitude == null || _longitude == null
                                ? 'Choose map pin'
                                : 'Pin: ${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── 4. Pricing Information (Dynamic Rent/Sale) ──────────────
                if (_currentStep == 3) ...[
                  _SectionCard(
                    cardBg: cardBg,
                    border: border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeading(
                          title: '4. Pricing Information',
                          subtitle: isRent
                              ? 'Rental pricing in Ethiopian Birr (ETB)'
                              : 'Total selling price in Ethiopian Birr (ETB)',
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _rentController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _fieldDecoration(
                            label: isRent
                                ? '${_priceType == 'YEARLY' ? 'Yearly' : 'Monthly'} Rental Price (ETB) *'
                                : 'Selling Price (ETB) *',
                            hint: isRent
                                ? (_priceType == 'YEARLY' ? '300000' : '25000')
                                : '12500000',
                            prefixIcon: Icons.payments_outlined,
                            suffixText: isRent
                                ? 'ETB / ${_priceType == 'YEARLY' ? 'year' : 'month'}'
                                : 'ETB',
                            cardBg: cardBg,
                            border: border,
                            textSecondary: textSecondary,
                          ),
                          validator: (val) {
                            final amount = double.tryParse((val ?? '').trim());
                            if (amount == null || amount <= 0) {
                              return 'Please enter a valid positive price in ETB';
                            }
                            return null;
                          },
                        ),
                        if (isRent) ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _priceType,
                            decoration: _dropdownDecoration(
                              label: 'Rent Period',
                              cardBg: cardBg,
                              border: border,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'MONTHLY',
                                child: Text('Monthly'),
                              ),
                              DropdownMenuItem(
                                value: 'YEARLY',
                                child: Text('Yearly'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _priceType = value);
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          _StepperBox(
                            label: 'Advance Months Required',
                            value: _advanceMonths,
                            min: 1,
                            max: 24,
                            cardBg: cardBg,
                            border: border,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onChanged: (value) =>
                                setState(() => _advanceMonths = value),
                          ),
                        ],
                        const SizedBox(height: 8),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: _forestGreen,
                          activeTrackColor: _softMintBorder,
                          title: Text(
                            'Price is Negotiable',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                          value: _isNegotiable,
                          onChanged: (v) => setState(() => _isNegotiable = v),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _additionalCostController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: _fieldDecoration(
                                  label: isRent
                                      ? 'Deposit Amount (ETB)'
                                      : 'Transfer / Additional Costs (ETB)',
                                  hint: 'Optional',
                                  suffixText: 'ETB',
                                  cardBg: cardBg,
                                  border: border,
                                  textSecondary: textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _additionalCostNoteController,
                                decoration: _fieldDecoration(
                                  label: 'Cost Details',
                                  hint: isRent
                                      ? 'e.g. 2 months advance'
                                      : 'e.g. Digital map/tax',
                                  cardBg: cardBg,
                                  border: border,
                                  textSecondary: textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── 5. Property Images ──────────────────────────────────────
                if (_currentStep == 4) ...[
                  _SectionCard(
                    cardBg: cardBg,
                    border: border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeading(
                          title: '5. Property Images',
                          subtitle:
                              'Upload multiple photos and tap any photo to set it as the cover image',
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: 14),
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: _isUploadingImage
                              ? null
                              : _pickAndUploadImages,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 26,
                            ),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _softMintBorder,
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: const BoxDecoration(
                                    color: _softMintBg,
                                    shape: BoxShape.circle,
                                  ),
                                  child: _isUploadingImage
                                      ? const Padding(
                                          padding: EdgeInsets.all(14),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: _forestGreen,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.add_a_photo_outlined,
                                          color: _forestGreen,
                                          size: 26,
                                        ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _isUploadingImage
                                      ? 'Uploading property photos...'
                                      : 'Click to upload property photos',
                                  style: const TextStyle(
                                    color: _forestGreen,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'PNG, JPG, JPEG up to 5MB each',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_imageUrls.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 102,
                            child: ReorderableListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: _imageUrls.length,
                              buildDefaultDragHandles: false,
                              onReorder: (oldIndex, newIndex) {
                                setState(() {
                                  if (newIndex > oldIndex) newIndex--;
                                  final image = _imageUrls.removeAt(oldIndex);
                                  _imageUrls.insert(newIndex, image);
                                  _coverIndex = 0;
                                });
                              },
                              itemBuilder: (context, index) {
                                final url = _imageUrls[index];
                                final isCover = index == _coverIndex;
                                return ReorderableDelayedDragStartListener(
                                  key: ValueKey(url),
                                  index: index,
                                  child: Stack(
                                    children: [
                                      GestureDetector(
                                        onTap: () => _setCoverImage(index),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: isCover
                                                  ? _forestGreen
                                                  : border,
                                              width: isCover ? 2.5 : 1,
                                            ),
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            child: Image.network(
                                              url,
                                              width: 102,
                                              height: 102,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  Container(
                                                    width: 102,
                                                    height: 102,
                                                    color: _softMintBg,
                                                    child: const Icon(
                                                      Icons.image_outlined,
                                                      color: _forestGreen,
                                                    ),
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        left: 6,
                                        bottom: 6,
                                        child: GestureDetector(
                                          onTap: () => _setCoverImage(index),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isCover
                                                  ? _forestGreen
                                                  : Colors.black54,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              isCover ? 'Cover' : 'Set Cover',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 4,
                                        top: 4,
                                        child: GestureDetector(
                                          onTap: () => _removeImage(index),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(
                                              color: Colors.black54,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.close_rounded,
                                              color: Colors.white,
                                              size: 14,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => setState(
                              () => _showAdvancedMedia = !_showAdvancedMedia,
                            ),
                            icon: Icon(
                              _showAdvancedMedia
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.video_call_outlined,
                              size: 18,
                              color: _forestGreen,
                            ),
                            label: Text(
                              _showAdvancedMedia
                                  ? 'Hide video & image URL options'
                                  : 'Add walkthrough video or image URL',
                              style: const TextStyle(
                                color: _forestGreen,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        if (_showAdvancedMedia) ...[
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _imageUrlInputController,
                                  decoration: _fieldDecoration(
                                    label: 'Image URL',
                                    hint: 'https://...',
                                    cardBg: cardBg,
                                    border: border,
                                    textSecondary: textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () =>
                                    _addImageUrl(_imageUrlInputController.text),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _forestGreen,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text('Add'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _isUploadingVideo
                                ? null
                                : _pickAndUploadVideo,
                            icon: _isUploadingVideo
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.videocam_outlined),
                            label: Text(
                              _videoUrl.isNotEmpty
                                  ? 'Walkthrough Video Uploaded (Replace)'
                                  : 'Upload Property Walkthrough Video',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── 6. Contact Information ──────────────────────────────────
                if (_currentStep == 5) ...[
                  _SectionCard(
                    cardBg: cardBg,
                    border: border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeading(
                          title: '6. Contact Information',
                          textPrimary: textPrimary,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _fullNameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: _fieldDecoration(
                            label: 'Contact Person Full Name *',
                            hint: 'e.g. Abebe Kebede',
                            prefixIcon: Icons.person_outline_rounded,
                            cardBg: cardBg,
                            border: border,
                            textSecondary: textSecondary,
                          ),
                          validator: (val) {
                            if (val == null || val.trim().length < 2) {
                              return 'Contact name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        EthiopianPhoneField(
                          controller: _phoneController,
                          outlinedStyle: true,
                          labelText: 'Primary Phone Number *',
                          hintText: '911223344',
                          validator: Validators.validateEthiopianPhone,
                        ),
                        const SizedBox(height: 12),
                        EthiopianPhoneField(
                          controller: _altPhoneController,
                          outlinedStyle: true,
                          labelText: 'Alternative Phone Number (Optional)',
                          hintText: '912345678',
                          validator: (val) {
                            final digits = (val ?? '').replaceAll(
                              RegExp(r'\D'),
                              '',
                            );
                            if (digits.isEmpty) return null;
                            return Validators.validateEthiopianPhone(val);
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _preferredContact,
                          isExpanded: true,
                          decoration: _dropdownDecoration(
                            label: 'Preferred Contact Method',
                            cardBg: cardBg,
                            border: border,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'PHONE',
                              child: Text('Phone Call / WhatsApp'),
                            ),
                            DropdownMenuItem(
                              value: 'TELEGRAM',
                              child: Text('Telegram'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _preferredContact = val);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 7. Additional Information ───────────────────────────────
                  _SectionCard(
                    cardBg: cardBg,
                    border: border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeading(
                          title: '7. Additional Information',
                          textPrimary: textPrimary,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<bool>(
                                initialValue: _isAvailable,
                                isExpanded: true,
                                decoration: _dropdownDecoration(
                                  label: 'Availability',
                                  cardBg: cardBg,
                                  border: border,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: true,
                                    child: Text('Available Now'),
                                  ),
                                  DropdownMenuItem(
                                    value: false,
                                    child: Text('Reserved / Unavailable'),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _isAvailable = val);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _listedByRole,
                                isExpanded: true,
                                decoration: _dropdownDecoration(
                                  label: 'Owner or Agent',
                                  cardBg: cardBg,
                                  border: border,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'OWNER',
                                    child: Text('Property Owner'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'AGENT',
                                    child: Text('Real Estate Agent'),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _listedByRole = val);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _additionalNotesController,
                          minLines: 2,
                          maxLines: 4,
                          decoration: _fieldDecoration(
                            label: 'Additional Notes',
                            hint:
                                'Visiting hours, viewing instructions, or extra terms...',
                            cardBg: cardBg,
                            border: border,
                            textSecondary: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Confirmation, Live Preview & Actions ────────────────────
                if (_currentStep == 5) ...[
                  CheckboxListTile(
                    value: _confirmAccuracy,
                    activeColor: _forestGreen,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      'I confirm that the property information and photos provided are accurate.',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    onChanged: (val) =>
                        setState(() => _confirmAccuracy = val ?? false),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _openLivePreview,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text(
                      'Preview Listing Before Submitting',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _forestGreen,
                      side: const BorderSide(color: _forestGreen),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: OutlinedButton(
                          onPressed: widget.isSubmitting
                              ? null
                              : () => _handleSubmit(asDraft: true),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: textPrimary,
                            side: BorderSide(color: border),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Save as Draft',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 6,
                        child: SizedBox(
                          height: 54,
                          child: ElevatedButton(
                            onPressed: widget.isSubmitting
                                ? null
                                : () => _handleSubmit(asDraft: false),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _forestGreen,
                              disabledBackgroundColor: _forestGreen.withValues(
                                alpha: 0.6,
                              ),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: widget.isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    widget.isEditing
                                        ? 'Update Property'
                                        : 'Submit for Review',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (_currentStep < 5) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (_currentStep > 0) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _currentStep--),
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: _advanceStep,
                          style: FilledButton.styleFrom(
                            backgroundColor: _forestGreen,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Continue'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String? label,
    required String hint,
    IconData? prefixIcon,
    String? suffixText,
    required Color cardBg,
    required Color border,
    required Color textSecondary,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.75)),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: textSecondary)
          : null,
      suffixText: suffixText,
      filled: true,
      fillColor: cardBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _forestGreen, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error),
      ),
    );
  }

  InputDecoration _dropdownDecoration({
    required String label,
    required Color cardBg,
    required Color border,
  }) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      filled: true,
      fillColor: cardBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _forestGreen, width: 1.6),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  final Color cardBg;
  final Color border;

  const _SectionCard({
    required this.child,
    required this.cardBg,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }
}

class _PurposeChoiceButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PurposeChoiceButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1A5638) : const Color(0xFFF3F6F5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF1A5638) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 19,
              color: selected ? Colors.white : AppColors.textPrimaryLight,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textPrimaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final bool isEditing;
  final bool isDark;
  final VoidCallback onPreviewTap;

  const _InfoBanner({
    required this.isEditing,
    required this.isDark,
    required this.onPreviewTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.primary.withValues(alpha: 0.14)
            : const Color(0xFFEEF5F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? AppColors.primary.withValues(alpha: 0.4)
              : const Color(0xFFC9DDD1),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF1A5638),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing
                      ? 'Edit Property Listing'
                      : 'Post Property for Rent or Sale',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.primaryLight
                        : const Color(0xFF1A5638),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isEditing
                      ? 'Update pricing, photos, or location details below.'
                      : 'Complete the sections below with accurate ETB pricing, Ethiopian address details, and photos.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : const Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onPreviewTap,
            child: const Text(
              'Preview',
              style: TextStyle(
                color: Color(0xFF1A5638),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Color textPrimary;
  final Color? textSecondary;

  const _SectionHeading({
    required this.title,
    this.subtitle,
    required this.textPrimary,
    this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: TextStyle(
              fontSize: 12.5,
              color: textSecondary ?? AppColors.textSecondaryLight,
            ),
          ),
        ],
      ],
    );
  }
}

class _StepperBox extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final Color cardBg;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final ValueChanged<int> onChanged;

  const _StepperBox({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.cardBg,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: value > min ? () => onChanged(value - 1) : null,
                child: Icon(
                  Icons.remove_circle_outline_rounded,
                  size: 24,
                  color: value > min
                      ? textPrimary
                      : textSecondary.withValues(alpha: 0.4),
                ),
              ),
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: value < max ? () => onChanged(value + 1) : null,
                child: Icon(
                  Icons.add_circle_outline_rounded,
                  size: 24,
                  color: value < max
                      ? textPrimary
                      : textSecondary.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewChip extends StatelessWidget {
  final String label;
  const _PreviewChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF5F1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1A5638),
        ),
      ),
    );
  }
}

class _PreviewPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEEF5F1),
      child: const Center(
        child: Icon(
          Icons.home_work_outlined,
          size: 56,
          color: Color(0xFF1A5638),
        ),
      ),
    );
  }
}

class _AmenityOption {
  final String value;
  final String label;
  final IconData icon;

  const _AmenityOption(this.value, this.label, this.icon);
}
