import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/property_controller.dart';
import '../models/property.dart';

class AddPropertyScreen extends StatefulWidget {
  final PropertyController propertyController;
  final AuthController? authController;

  const AddPropertyScreen({
    super.key,
    required this.propertyController,
    this.authController,
  });

  @override
  State<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends State<AddPropertyScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _cityController = TextEditingController(text: 'Addis Ababa');
  final _subCityController = TextEditingController();
  final _streetController = TextEditingController();
  final _priceController = TextEditingController();
  final _areaController = TextEditingController();

  double? _selectedLatitude;
  double? _selectedLongitude;

  final _imagePicker = ImagePicker();
  final _apiService = ApiService();

  // GlobalKeys for auto-scrolling to the first invalid field
  final _titleKey = GlobalKey();
  final _descriptionKey = GlobalKey();
  final _categoryKey = GlobalKey();
  final _listingTypeKey = GlobalKey();
  final _cityKey = GlobalKey();
  final _priceKey = GlobalKey();
  final _areaKey = GlobalKey();

  // Inline validation error messages
  String? _titleError;
  String? _descriptionError;
  String? _categoryError;
  String? _listingTypeError;
  String? _cityError;
  String? _priceError;
  String? _areaError;

  int _currentStep = 0;
  PropertyType? _selectedCategory;
  ListingType? _selectedListingType;
  int _bedrooms = 1;
  int _bathrooms = 1;
  bool _isFurnished = false;
  bool _parkingAvailable = false;
  bool _isUploadingImage = false;
  final List<String> _imageUrls = [];

  static const _stepLabels = ['Basic', 'Location', 'Details', 'Media'];

  @override
  void initState() {
    super.initState();
    _titleController.addListener(() {
      if (_titleError != null && _validateTitle(_titleController.text) == null) {
        _titleError = null;
      }
      setState(() {});
    });
    _descriptionController.addListener(() {
      if (_descriptionError != null &&
          _validateDescription(_descriptionController.text) == null) {
        _descriptionError = null;
      }
      setState(() {});
    });
    _cityController.addListener(() {
      if (_cityError != null && _validateCity(_cityController.text) == null) {
        setState(() => _cityError = null);
      }
    });
    _priceController.addListener(() {
      if (_priceError != null &&
          _validatePrice(_priceController.text) == null) {
        setState(() => _priceError = null);
      }
    });
    _areaController.addListener(() {
      if (_areaError != null && _validateArea(_areaController.text) == null) {
        setState(() => _areaError = null);
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _cityController.dispose();
    _subCityController.dispose();
    _streetController.dispose();
    _priceController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = true}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  String? _validateTitle(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return 'Property title is required.';
    if (value.length < 5) {
      return 'Title must be at least 5 characters.';
    }
    return null;
  }

  String? _validateDescription(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return 'Property description is required.';
    if (value.length < 10) {
      return 'Description must be at least 10 characters.';
    }
    return null;
  }

  String? _validateCity(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return 'City is required.';
    if (value.length < 2) return 'Please enter a valid city name.';
    return null;
  }

  String? _validatePrice(String raw) {
    final value = raw.trim();
    final isSale = _selectedListingType == ListingType.sale;
    if (value.isEmpty) {
      return isSale
          ? 'Sale price (ETB) is required.'
          : 'Monthly rent (ETB) is required.';
    }
    final price = double.tryParse(value);
    if (price == null || price <= 0) {
      return 'Enter a valid amount greater than 0.';
    }
    return null;
  }

  String? _validateArea(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return null; // Optional
    final area = double.tryParse(value);
    if (area == null || area <= 0) {
      return 'Enter a valid area in m² greater than 0.';
    }
    return null;
  }

  void _scrollToKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        alignment: 0.2,
      );
    }
  }

  bool _validateCurrentStep() {
    GlobalKey? firstInvalidKey;

    if (_currentStep == 0) {
      final titleErr = _validateTitle(_titleController.text);
      final descErr = _validateDescription(_descriptionController.text);
      final catErr = _selectedCategory == null
          ? 'Please select a property category.'
          : null;
      final typeErr = _selectedListingType == null
          ? 'Please select a listing type.'
          : null;

      setState(() {
        _titleError = titleErr;
        _descriptionError = descErr;
        _categoryError = catErr;
        _listingTypeError = typeErr;
      });

      if (titleErr != null) {
        firstInvalidKey = _titleKey;
      } else if (descErr != null) {
        firstInvalidKey = _descriptionKey;
      } else if (catErr != null) {
        firstInvalidKey = _categoryKey;
      } else if (typeErr != null) {
        firstInvalidKey = _listingTypeKey;
      }
    } else if (_currentStep == 1) {
      final cityErr = _validateCity(_cityController.text);
      setState(() => _cityError = cityErr);
      if (cityErr != null) firstInvalidKey = _cityKey;
    } else if (_currentStep == 2) {
      final priceErr = _validatePrice(_priceController.text);
      final areaErr = _validateArea(_areaController.text);
      setState(() {
        _priceError = priceErr;
        _areaError = areaErr;
      });
      if (priceErr != null) {
        firstInvalidKey = _priceKey;
      } else if (areaErr != null) {
        firstInvalidKey = _areaKey;
      }
    }

    if (firstInvalidKey != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToKey(firstInvalidKey!),
      );
      _showMessage('Please complete all required fields before proceeding.');
      return false;
    }

    return true;
  }

  void _nextStep() {
    if (!_validateCurrentStep()) return;
    if (_currentStep < 3) {
      setState(() => _currentStep++);
    } else {
      _submitProperty();
    }
  }

  Future<void> _pickAndUploadImages() async {
    try {
      final picked = await _imagePicker.pickMultiImage(imageQuality: 80);
      if (picked.isEmpty) return;

      setState(() => _isUploadingImage = true);
      String? lastError;
      var uploadedCount = 0;

      for (final file in picked) {
        final res = await _apiService.uploadImage(file.path);
        if (res.isSuccess && res.data is Map) {
          final url = (res.data as Map)['url']?.toString() ?? '';
          if (url.isNotEmpty) {
            setState(() => _imageUrls.add(url));
            uploadedCount++;
          } else {
            lastError = 'Server returned an empty image URL.';
          }
        } else {
          lastError = res.error ?? 'Failed to upload image.';
        }
      }

      if (!mounted) return;
      if (lastError != null && uploadedCount == 0) {
        _showMessage(lastError);
      } else if (lastError != null) {
        _showMessage(
          'Uploaded $uploadedCount photo(s). One or more failed: $lastError',
        );
      } else if (uploadedCount > 0) {
        _showMessage(
          '$uploadedCount photo(s) uploaded successfully.',
          isError: false,
        );
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Could not upload image: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _submitProperty() async {
    final user = widget.authController?.currentUser;
    final price = double.tryParse(_priceController.text.trim()) ?? 0;
    final area = double.tryParse(_areaController.text.trim()) ?? 0;
    final isSale = _selectedListingType == ListingType.sale;

    final payload = <String, dynamic>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'propertyType': (_selectedCategory ?? PropertyType.apartment)
          .toApiString(),
      'listingType': (isSale ? ListingType.sale : ListingType.rent)
          .toApiString(),
      'price': {
        'amount': price,
        'currency': 'ETB',
        'priceType': isSale ? 'TOTAL' : 'MONTHLY',
      },
      'monthlyRent': price,
      'bedrooms': _bedrooms,
      'bathrooms': _bathrooms,
      'area': area > 0 ? area : 1,
      'isFurnished': _isFurnished,
      'furnishingStatus': _isFurnished ? 'FULLY_FURNISHED' : 'UNFURNISHED',
      'parkingAvailable': _parkingAvailable,
      'location': {
        'region': _cityController.text.trim(),
        'city': _cityController.text.trim(),
        'subCity': _subCityController.text.trim(),
        'specificArea': _streetController.text.trim(),
        'address': _streetController.text.trim(),
        'latitude': ?_selectedLatitude,
        'longitude': ?_selectedLongitude,
      },
      'images': _imageUrls.asMap().entries.map((entry) {
        return {
          'url': entry.value,
          'isCover': entry.key == 0,
        };
      }).toList(),
      if (user != null) 'contactName': user.fullName,
      if (user != null && user.phoneNumber.isNotEmpty)
        'contactPhone': user.phoneNumber,
    };

    final result = await widget.propertyController.createProperty(payload);
    if (!mounted) return;
    if (result.isSuccess) {
      _showMessage(
        'Your property has been submitted successfully and is awaiting admin approval.',
        isError: false,
      );
      Navigator.of(context).pop(result.data);
    } else {
      _showMessage(
        widget.propertyController.errorMessage ?? 'Failed to submit property.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0E110E) : const Color(0xFFF5F7F6);
    final barColor = isDark ? const Color(0xFF151816) : Colors.white;
    final fieldBg = isDark ? const Color(0xFF1A1E1B) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF454C47)
        : const Color(0xFFD0DBD5);
    final titleColor = isDark ? Colors.white : const Color(0xFF112A1F);
    final hintColor = isDark
        ? const Color(0xFF7D8580)
        : const Color(0xFF6E8078);
    final counterColor = isDark ? Colors.white70 : const Color(0xFF5D6E66);
    final accentGreen = isDark
        ? const Color(0xFF48C785)
        : const Color(0xFF1A5638);
    final activeAmber = const Color(0xFFF59E0B);
    final inactiveCircle = isDark
        ? const Color(0xFF282D2A)
        : const Color(0xFFDDE5E0);

    return ListenableBuilder(
      listenable: widget.propertyController,
      builder: (context, _) {
        final isSubmitting = widget.propertyController.isSubmitting;
        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: bgColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: titleColor),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              'Post New Property',
              style: TextStyle(
                color: titleColor,
                fontSize: 21,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          body: Column(
            children: [
              // ── Horizontal Stepper Header ──────────────────────────────────
              Container(
                width: double.infinity,
                color: barColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: List.generate(_stepLabels.length, (i) {
                      final isActive = i == _currentStep;
                      final isDone = i < _currentStep;
                      final circleColor = isActive
                          ? activeAmber
                          : (isDone ? accentGreen : inactiveCircle);
                      final numColor = isActive || isDone
                          ? const Color(0xFF111412)
                          : (isDark ? Colors.white70 : const Color(0xFF3E4C46));
                      final labelColor = isActive
                          ? titleColor
                          : (isDark ? Colors.white70 : const Color(0xFF4C6358));

                      return Padding(
                        padding: EdgeInsets.only(
                          right: i < _stepLabels.length - 1 ? 16 : 0,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            if (i <= _currentStep) {
                              setState(() => _currentStep = i);
                            }
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: circleColor,
                                  shape: BoxShape.circle,
                                ),
                                child: isDone
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 15,
                                        color: Colors.white,
                                      )
                                    : Text(
                                        '${i + 1}',
                                        style: TextStyle(
                                          color: numColor,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _stepLabels[i],
                                style: TextStyle(
                                  color: labelColor,
                                  fontSize: 15.5,
                                  fontWeight: isActive
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),

              // ── Step Content ──────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_currentStep == 0)
                        _buildBasicStep(
                          fieldBg: fieldBg,
                          borderColor: borderColor,
                          titleColor: titleColor,
                          hintColor: hintColor,
                          counterColor: counterColor,
                          accentGreen: accentGreen,
                          isDark: isDark,
                        )
                      else if (_currentStep == 1)
                        _buildLocationStep(
                          fieldBg: fieldBg,
                          borderColor: borderColor,
                          titleColor: titleColor,
                          hintColor: hintColor,
                          accentGreen: accentGreen,
                        )
                      else if (_currentStep == 2)
                        _buildDetailsStep(
                          fieldBg: fieldBg,
                          borderColor: borderColor,
                          titleColor: titleColor,
                          hintColor: hintColor,
                          accentGreen: accentGreen,
                          isDark: isDark,
                        )
                      else
                        _buildMediaStep(
                          fieldBg: fieldBg,
                          borderColor: borderColor,
                          titleColor: titleColor,
                          hintColor: hintColor,
                          accentGreen: accentGreen,
                        ),

                      const SizedBox(height: 22),

                      // ── Navigation Buttons ─────────────────────────────────
                      Row(
                        children: [
                          if (_currentStep > 0) ...[
                            OutlinedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () => setState(() => _currentStep--),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: titleColor,
                                side: BorderSide(color: borderColor),
                                minimumSize: const Size(0, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                              ),
                              child: const Text(
                                'Back',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          ElevatedButton(
                            onPressed: isSubmitting ? null : _nextStep,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentGreen,
                              foregroundColor: isDark
                                  ? const Color(0xFF0A1D14)
                                  : Colors.white,
                              elevation: 0,
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 30,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _currentStep == 3 ? 'Publish' : 'Next',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildErrorText(String? error) {
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 10),
      child: Text(
        error,
        style: const TextStyle(
          color: AppColors.error,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildBasicStep({
    required Color fieldBg,
    required Color borderColor,
    required Color titleColor,
    required Color hintColor,
    required Color counterColor,
    required Color accentGreen,
    required bool isDark,
  }) {
    final titleBorder = _titleError != null ? AppColors.error : borderColor;
    final descBorder =
        _descriptionError != null ? AppColors.error : borderColor;
    final catBorder = _categoryError != null ? AppColors.error : borderColor;
    final typeBorder =
        _listingTypeError != null ? AppColors.error : borderColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Property Title
        Container(
          key: _titleKey,
          decoration: BoxDecoration(
            color: fieldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: titleBorder,
              width: _titleError != null ? 1.5 : 1.1,
            ),
          ),
          child: TextField(
            controller: _titleController,
            maxLength: 70,
            style: TextStyle(color: titleColor, fontSize: 16),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Property Title *',
              hintStyle: TextStyle(color: hintColor, fontSize: 16),
              prefixIcon: Icon(
                Icons.title_rounded,
                color: _titleError != null ? AppColors.error : accentGreen,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _titleError != null
                  ? Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Text(
                        _titleError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                '${_titleController.text.length}/70',
                textAlign: TextAlign.right,
                style: TextStyle(color: counterColor, fontSize: 12.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Description
        Container(
          key: _descriptionKey,
          decoration: BoxDecoration(
            color: fieldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: descBorder,
              width: _descriptionError != null ? 1.5 : 1.1,
            ),
          ),
          child: TextField(
            controller: _descriptionController,
            maxLength: 1000,
            minLines: 5,
            maxLines: 7,
            style: TextStyle(color: titleColor, fontSize: 16),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Description *',
              hintStyle: TextStyle(color: hintColor, fontSize: 16),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Align(
                  alignment: Alignment.topCenter,
                  widthFactor: 1.0,
                  heightFactor: 4.0,
                  child: Icon(
                    Icons.description_rounded,
                    color: _descriptionError != null
                        ? AppColors.error
                        : accentGreen,
                  ),
                ),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _descriptionError != null
                  ? Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Text(
                        _descriptionError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                '${_descriptionController.text.length}/1000',
                textAlign: TextAlign.right,
                style: TextStyle(color: counterColor, fontSize: 12.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Property Category Dropdown
        Container(
          key: _categoryKey,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: fieldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: catBorder,
              width: _categoryError != null ? 1.5 : 1.1,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<PropertyType>(
              value: _selectedCategory,
              isExpanded: true,
              dropdownColor: isDark ? const Color(0xFF1E2420) : Colors.white,
              hint: Text(
                'Property Category *',
                style: TextStyle(color: hintColor, fontSize: 16),
              ),
              icon: Icon(Icons.arrow_drop_down_rounded, color: titleColor),
              items: PropertyType.values
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(
                        t.displayName,
                        style: TextStyle(color: titleColor, fontSize: 15.5),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() {
                _selectedCategory = val;
                if (val != null) _categoryError = null;
              }),
            ),
          ),
        ),
        _buildErrorText(_categoryError),
        const SizedBox(height: 16),

        // Listing Type Dropdown
        Container(
          key: _listingTypeKey,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: fieldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: typeBorder,
              width: _listingTypeError != null ? 1.5 : 1.1,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<ListingType>(
              value: _selectedListingType,
              isExpanded: true,
              dropdownColor: isDark ? const Color(0xFF1E2420) : Colors.white,
              hint: Text(
                'Listing Type *',
                style: TextStyle(color: hintColor, fontSize: 16),
              ),
              icon: Icon(Icons.arrow_drop_down_rounded, color: titleColor),
              items: const [
                DropdownMenuItem(value: ListingType.rent, child: Text('Rent')),
                DropdownMenuItem(value: ListingType.sale, child: Text('Sale')),
              ],
              onChanged: (val) => setState(() {
                _selectedListingType = val;
                if (val != null) _listingTypeError = null;
              }),
            ),
          ),
        ),
        _buildErrorText(_listingTypeError),
      ],
    );
  }

  Future<void> _openInGoogleMaps(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      _showMessage('Could not open Google Maps.');
    }
  }

  Future<void> _pickFromGoogleMap() async {
    final initialCenter = LatLng(
      _selectedLatitude ?? 9.0192,
      _selectedLongitude ?? 38.7525,
    );
    LatLng? pickedPoint = _selectedLatitude != null &&
            _selectedLongitude != null
        ? LatLng(_selectedLatitude!, _selectedLongitude!)
        : null;

    final result = await showDialog<LatLng>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
          final accentGreen = isDark
              ? const Color(0xFF48C785)
              : const Color(0xFF1A5638);
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.map_rounded, size: 22),
                SizedBox(width: 8),
                Expanded(child: Text('Pick Location on Map')),
              ],
            ),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            content: SizedBox(
              width: 480,
              height: 360,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Tap on the map to place the property pin.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: initialCenter,
                          initialZoom: 13,
                          onTap: (_, point) =>
                              setDialogState(() => pickedPoint = point),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'et.betora.app',
                          ),
                          if (pickedPoint != null)
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: pickedPoint!,
                                  width: 44,
                                  height: 44,
                                  child: const Icon(
                                    Icons.location_pin,
                                    color: AppColors.error,
                                    size: 42,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (pickedPoint != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Lat: ${pickedPoint!.latitude.toStringAsFixed(5)}, '
                            'Lng: ${pickedPoint!.longitude.toStringAsFixed(5)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _openInGoogleMaps(
                            pickedPoint!.latitude,
                            pickedPoint!.longitude,
                          ),
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: const Text('Google Maps'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: pickedPoint == null
                    ? null
                    : () => Navigator.of(dialogContext).pop(pickedPoint),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentGreen,
                  foregroundColor: isDark
                      ? const Color(0xFF0A1D14)
                      : Colors.white,
                  minimumSize: const Size(0, 42),
                ),
                child: const Text('Use Location'),
              ),
            ],
          );
        },
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _selectedLatitude = result.latitude;
        _selectedLongitude = result.longitude;
      });
      _showMessage('Location pinned successfully.', isError: false);
    }
  }

  Widget _buildLocationStep({
    required Color fieldBg,
    required Color borderColor,
    required Color titleColor,
    required Color hintColor,
    required Color accentGreen,
  }) {
    Widget input(
      TextEditingController c,
      String hint,
      IconData icon, {
      Key? key,
      String? error,
    }) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              key: key,
              decoration: BoxDecoration(
                color: fieldBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: error != null ? AppColors.error : borderColor,
                  width: error != null ? 1.5 : 1.1,
                ),
              ),
              child: TextField(
                controller: c,
                style: TextStyle(color: titleColor, fontSize: 16),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(color: hintColor, fontSize: 16),
                  prefixIcon: Icon(
                    icon,
                    color: error != null ? AppColors.error : accentGreen,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 18,
                  ),
                ),
              ),
            ),
            _buildErrorText(error),
            const SizedBox(height: 16),
          ],
        );

    final hasPin = _selectedLatitude != null && _selectedLongitude != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        input(
          _cityController,
          'City *',
          Icons.location_city,
          key: _cityKey,
          error: _cityError,
        ),
        input(
          _subCityController,
          'Subcity',
          Icons.map_outlined,
        ),
        input(
          _streetController,
          'Street',
          Icons.location_on_outlined,
        ),
        OutlinedButton.icon(
          onPressed: _pickFromGoogleMap,
          icon: Icon(Icons.location_pin, color: accentGreen),
          label: Text(
            hasPin ? 'Change Location on Map' : 'Pick from Google Maps',
            style: TextStyle(
              color: titleColor,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: fieldBg,
            side: BorderSide(
              color: hasPin ? accentGreen : borderColor,
              width: hasPin ? 1.4 : 1.1,
            ),
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        if (hasPin) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: fieldBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accentGreen.withAlpha(120)),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: accentGreen, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${_selectedLatitude!.toStringAsFixed(5)}, '
                    '${_selectedLongitude!.toStringAsFixed(5)}',
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Open in Google Maps',
                  icon: Icon(Icons.open_in_new_rounded, color: accentGreen),
                  onPressed: () => _openInGoogleMaps(
                    _selectedLatitude!,
                    _selectedLongitude!,
                  ),
                ),
                IconButton(
                  tooltip: 'Clear pin',
                  icon: Icon(Icons.close_rounded, color: hintColor),
                  onPressed: () => setState(() {
                    _selectedLatitude = null;
                    _selectedLongitude = null;
                  }),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDetailsStep({
    required Color fieldBg,
    required Color borderColor,
    required Color titleColor,
    required Color hintColor,
    required Color accentGreen,
    required bool isDark,
  }) {
    Widget counterRow(String label, int val, VoidCallback dec, VoidCallback inc) {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: fieldBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(color: titleColor, fontSize: 16)),
            Row(
              children: [
                IconButton(
                  onPressed: dec,
                  icon: Icon(Icons.remove_circle_outline, color: accentGreen),
                ),
                Text(
                  '$val',
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  onPressed: inc,
                  icon: Icon(Icons.add_circle_outline, color: accentGreen),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final priceHint = _selectedListingType == ListingType.sale
        ? 'Sale Price (ETB) *'
        : 'Monthly Rent (ETB) *';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: _priceKey,
          decoration: BoxDecoration(
            color: fieldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _priceError != null ? AppColors.error : borderColor,
              width: _priceError != null ? 1.5 : 1.1,
            ),
          ),
          child: TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: TextStyle(color: titleColor, fontSize: 16),
            decoration: InputDecoration(
              hintText: priceHint,
              hintStyle: TextStyle(color: hintColor, fontSize: 16),
              prefixIcon: Icon(
                Icons.payments_outlined,
                color: _priceError != null ? AppColors.error : accentGreen,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 18,
              ),
            ),
          ),
        ),
        _buildErrorText(_priceError),
        const SizedBox(height: 16),
        Container(
          key: _areaKey,
          decoration: BoxDecoration(
            color: fieldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _areaError != null ? AppColors.error : borderColor,
              width: _areaError != null ? 1.5 : 1.1,
            ),
          ),
          child: TextField(
            controller: _areaController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: TextStyle(color: titleColor, fontSize: 16),
            decoration: InputDecoration(
              hintText: 'Area (m², Optional)',
              hintStyle: TextStyle(color: hintColor, fontSize: 16),
              prefixIcon: Icon(
                Icons.straighten_rounded,
                color: _areaError != null ? AppColors.error : accentGreen,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 18,
              ),
            ),
          ),
        ),
        _buildErrorText(_areaError),
        const SizedBox(height: 16),
        counterRow(
          'Bedrooms',
          _bedrooms,
          () => setState(() => _bedrooms = (_bedrooms - 1).clamp(0, 20)),
          () => setState(() => _bedrooms = (_bedrooms + 1).clamp(0, 20)),
        ),
        counterRow(
          'Bathrooms',
          _bathrooms,
          () => setState(() => _bathrooms = (_bathrooms - 1).clamp(0, 20)),
          () => setState(() => _bathrooms = (_bathrooms + 1).clamp(0, 20)),
        ),
        SwitchListTile(
          value: _isFurnished,
          activeThumbColor: accentGreen,
          title: Text('Furnished', style: TextStyle(color: titleColor)),
          onChanged: (v) => setState(() => _isFurnished = v),
        ),
        SwitchListTile(
          value: _parkingAvailable,
          activeThumbColor: accentGreen,
          title: Text('Parking Available', style: TextStyle(color: titleColor)),
          onChanged: (v) => setState(() => _parkingAvailable = v),
        ),
      ],
    );
  }

  Widget _buildMediaStep({
    required Color fieldBg,
    required Color borderColor,
    required Color titleColor,
    required Color hintColor,
    required Color accentGreen,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: _isUploadingImage ? null : _pickAndUploadImages,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: fieldBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor, width: 1.1),
            ),
            child: Column(
              children: [
                if (_isUploadingImage)
                  const CircularProgressIndicator()
                else
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 40,
                    color: accentGreen,
                  ),
                const SizedBox(height: 10),
                Text(
                  _isUploadingImage
                      ? 'Uploading photos...'
                      : 'Tap to add property photos',
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_imageUrls.length} photo(s) uploaded',
                  style: TextStyle(color: hintColor, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        if (_imageUrls.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _imageUrls.asMap().entries.map((entry) {
              final url = entry.value;
              return Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      url,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 96,
                        height: 96,
                        color: Colors.grey.withAlpha(50),
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _imageUrls.removeAt(entry.key)),
                      child: const CircleAvatar(
                        radius: 11,
                        backgroundColor: Colors.black87,
                        child: Icon(Icons.close, size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
