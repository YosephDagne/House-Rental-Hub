import 'package:flutter/material.dart';
import '../../../core/utils/result.dart';
import '../models/property.dart';
import '../services/property_service.dart';

class PropertyController extends ChangeNotifier {
  final PropertyService _propertyService;

  PropertyController({PropertyService? propertyService})
    : _propertyService = propertyService ?? PropertyService();

  PropertyService get propertyService => _propertyService;

  // Browsing state
  List<Property> _properties = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalProperties = 0;

  // Landlord properties state
  List<Property> _myProperties = [];
  bool _isLoadingMyProperties = false;

  // Property detail state
  Property? _selectedProperty;
  bool _isLoadingDetails = false;

  // Submission state
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;

  // Filter state
  String? _filterCity;
  String? _filterRegion;
  PropertyType? _filterPropertyType;
  ListingType? _filterListingType;
  String? _filterSearch;
  num? _filterMinRent;
  num? _filterMaxRent;
  int? _filterBedrooms;
  int? _filterMinBedrooms;
  int? _filterMinBathrooms;
  int? _filterMinYearBuilt;
  int? _filterMaxYearBuilt;
  bool? _filterParkingAvailable;
  bool? _filterIsAvailable = true;
  bool? _filterIsFurnished;
  final Set<String> _filterAmenities = <String>{};
  double? _mapLatitude;
  double? _mapLongitude;
  double? _mapRadiusKm;
  String _sortBy =
      'newest'; // 'newest' | 'price_asc' | 'price_desc' | 'most_viewed'

  // Getters
  List<Property> get properties => _properties;
  List<Property> get myProperties => _myProperties;
  Property? get selectedProperty => _selectedProperty;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isLoadingMyProperties => _isLoadingMyProperties;
  bool get isLoadingDetails => _isLoadingDetails;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  int get totalProperties => _totalProperties;
  int get currentPage => _currentPage;
  int get totalPages => _totalPages;

  // Filter getters
  String? get filterCity => _filterCity;
  String? get filterRegion => _filterRegion;
  PropertyType? get filterPropertyType => _filterPropertyType;
  ListingType? get filterListingType => _filterListingType;
  String? get filterSearch => _filterSearch;
  num? get filterMinRent => _filterMinRent;
  num? get filterMaxRent => _filterMaxRent;
  int? get filterBedrooms => _filterBedrooms;
  bool? get filterIsAvailable => _filterIsAvailable;
  bool? get filterIsFurnished => _filterIsFurnished;
  Set<String> get filterAmenities => Set.unmodifiable(_filterAmenities);
  bool get isSearchingNearby => _mapRadiusKm != null;
  String get sortBy => _sortBy;
  bool get hasActiveFilters =>
      _filterListingType != null ||
      (_filterCity != null && _filterCity!.isNotEmpty) ||
      (_filterRegion != null && _filterRegion!.isNotEmpty) ||
      (_filterSearch != null && _filterSearch!.isNotEmpty) ||
      _filterPropertyType != null ||
      _filterMinRent != null ||
      _filterMaxRent != null ||
      _filterBedrooms != null ||
      _filterMinBedrooms != null ||
      _filterMinBathrooms != null ||
      _filterMinYearBuilt != null ||
      _filterMaxYearBuilt != null ||
      _filterParkingAvailable != null ||
      _filterIsFurnished != null ||
      _filterAmenities.isNotEmpty ||
      _mapRadiusKm != null ||
      _filterIsAvailable != true ||
      _sortBy != 'newest';

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  /// Load public / tenant properties list
  Future<void> loadProperties({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
    }

    if (_currentPage == 1) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    } else {
      _isLoadingMore = true;
      notifyListeners();
    }

    final result = await _propertyService.getProperties(
      city: _filterCity,
      region: _filterRegion,
      propertyType: _filterPropertyType?.toApiString(),
      listingType: _filterListingType?.toApiString(),
      search: _filterSearch,
      minRent: _filterMinRent,
      maxRent: _filterMaxRent,
      bedrooms: _filterBedrooms,
      minBedrooms: _filterMinBedrooms,
      minBathrooms: _filterMinBathrooms,
      minYearBuilt: _filterMinYearBuilt,
      maxYearBuilt: _filterMaxYearBuilt,
      parkingAvailable: _filterParkingAvailable,
      isAvailable: _filterIsAvailable,
      isFurnished: _filterIsFurnished,
      amenities: _filterAmenities.toList(),
      latitude: _mapLatitude,
      longitude: _mapLongitude,
      radiusKm: _mapRadiusKm,
      sortBy: _sortBy,
      page: _currentPage,
      limit: 15,
    );

    _isLoading = false;
    _isLoadingMore = false;

    if (result.isSuccess && result.data != null) {
      final response = result.data!;
      if (_currentPage == 1) {
        _properties = response.properties;
      } else {
        _properties.addAll(response.properties);
      }
      _totalPages = response.totalPages;
      _totalProperties = response.total;
    } else {
      _errorMessage = result.error ?? 'Failed to load properties';
    }

    notifyListeners();
  }

  /// Load more properties for infinite scrolling / pagination
  Future<void> loadMore() async {
    if (_isLoadingMore || _isLoading || _currentPage >= _totalPages) return;
    _currentPage++;
    await loadProperties();
  }

  /// Load current landlord's properties
  Future<void> loadMyProperties({bool refresh = false}) async {
    _isLoadingMyProperties = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _propertyService.getLandlordProperties(
      page: 1,
      limit: 50,
    );

    _isLoadingMyProperties = false;

    if (result.isSuccess && result.data != null) {
      _myProperties = result.data!.properties;
    } else {
      _errorMessage = result.error ?? 'Failed to load your properties';
    }

    notifyListeners();
  }

  /// Load specific property details by ID
  Future<void> loadPropertyDetails(String id) async {
    _isLoadingDetails = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _propertyService.getPropertyById(id);

    _isLoadingDetails = false;

    if (result.isSuccess && result.data != null) {
      _selectedProperty = result.data;
    } else {
      _errorMessage = result.error ?? 'Failed to load property details';
    }

    notifyListeners();
  }

  /// Create new property (Landlord only)
  Future<Result<Property>> createProperty(
    Map<String, dynamic> propertyData,
  ) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _propertyService.createProperty(propertyData);

    _isSubmitting = false;

    if (result.isSuccess && result.data != null) {
      _successMessage = 'Property published successfully!';
      _myProperties.insert(0, result.data!);
      _properties.insert(0, result.data!);
    } else {
      _errorMessage = result.error ?? 'Failed to create property';
    }

    notifyListeners();
    return result;
  }

  /// Update existing property
  Future<Result<Property>> updateProperty(
    String id,
    Map<String, dynamic> propertyData,
  ) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _propertyService.updateProperty(id, propertyData);

    _isSubmitting = false;

    if (result.isSuccess && result.data != null) {
      _successMessage = 'Property updated successfully!';
      final updated = result.data!;
      _updateLocalProperty(updated);
    } else {
      _errorMessage = result.error ?? 'Failed to update property';
    }

    notifyListeners();
    return result;
  }

  /// Delete property
  Future<Result<bool>> deleteProperty(String id) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _propertyService.deleteProperty(id);

    _isSubmitting = false;

    if (result.isSuccess) {
      _successMessage = 'Property deleted successfully';
      _myProperties.removeWhere((p) => p.id == id);
      _properties.removeWhere((p) => p.id == id);
      if (_selectedProperty?.id == id) {
        _selectedProperty = null;
      }
    } else {
      _errorMessage = result.error ?? 'Failed to delete property';
    }

    notifyListeners();
    return result;
  }

  /// Toggle availability status
  Future<Result<Property>> toggleAvailability(String id, bool newStatus) async {
    _errorMessage = null;
    notifyListeners();

    final result = await _propertyService.updateAvailability(id, newStatus);

    if (result.isSuccess && result.data != null) {
      final updated = result.data!;
      _updateLocalProperty(updated);
      _successMessage = updated.isAvailable
          ? 'Property marked as Available'
          : 'Property marked as Unavailable';
    } else {
      _errorMessage = result.error ?? 'Failed to update availability';
    }

    notifyListeners();
    return result;
  }

  Future<Result<Property>> updateStatus(String id, String status) async {
    _errorMessage = null;
    notifyListeners();

    final result = await _propertyService.updateStatus(id, status);
    if (result.isSuccess && result.data != null) {
      _updateLocalProperty(result.data!);
      _successMessage = 'Listing status updated.';
    } else {
      _errorMessage = result.error ?? 'Failed to update listing status';
    }

    notifyListeners();
    return result;
  }

  void _updateLocalProperty(Property updated) {
    final myIndex = _myProperties.indexWhere((p) => p.id == updated.id);
    if (myIndex != -1) {
      _myProperties[myIndex] = updated;
    }

    final pubIndex = _properties.indexWhere((p) => p.id == updated.id);
    if (pubIndex != -1) {
      _properties[pubIndex] = updated;
    }

    if (_selectedProperty?.id == updated.id) {
      _selectedProperty = updated;
    }
  }

  // Filter mutators
  void setFilterListingType(ListingType? type) {
    _filterListingType = type;
    notifyListeners();
  }

  void setFilterCity(String? city) {
    _filterCity = city;
    notifyListeners();
  }

  void setFilterRegion(String? region) {
    _filterRegion = region;
    notifyListeners();
  }

  void setFilterPropertyType(PropertyType? type) {
    _filterPropertyType = type;
    notifyListeners();
  }

  void setFilterSearch(String? search) {
    _filterSearch = search;
    notifyListeners();
  }

  void setFilterRentRange(num? min, num? max) {
    _filterMinRent = min;
    _filterMaxRent = max;
    notifyListeners();
  }

  void setFilterBedrooms(int? beds) {
    _filterBedrooms = beds;
    notifyListeners();
  }

  void setFilterMinBedrooms(int? beds) {
    _filterMinBedrooms = beds;
    notifyListeners();
  }

  void setFilterMinBathrooms(int? baths) {
    _filterMinBathrooms = baths;
    notifyListeners();
  }

  void setFilterYearBuiltRange(int? minYear, int? maxYear) {
    _filterMinYearBuilt = minYear;
    _filterMaxYearBuilt = maxYear;
    notifyListeners();
  }

  void setFilterParkingAvailable(bool? available) {
    _filterParkingAvailable = available;
    notifyListeners();
  }

  void setFilterIsAvailable(bool? isAvailable) {
    _filterIsAvailable = isAvailable;
    notifyListeners();
  }

  void setFilterIsFurnished(bool? isFurnished) {
    _filterIsFurnished = isFurnished;
    notifyListeners();
  }

  void toggleFilterAmenity(String amenity) {
    if (!_filterAmenities.add(amenity)) _filterAmenities.remove(amenity);
    notifyListeners();
  }

  void setFilterAmenities(Iterable<String> amenities) {
    _filterAmenities
      ..clear()
      ..addAll(amenities);
    notifyListeners();
  }

  void searchThisArea({
    required double latitude,
    required double longitude,
    double radiusKm = 10,
  }) {
    _mapLatitude = latitude;
    _mapLongitude = longitude;
    _mapRadiusKm = radiusKm;
    notifyListeners();
  }

  void clearMapArea() {
    _mapLatitude = null;
    _mapLongitude = null;
    _mapRadiusKm = null;
    notifyListeners();
  }

  void setSortBy(String sort) {
    _sortBy = sort;
    notifyListeners();
  }

  void clearFilters() {
    _filterListingType = null;
    _filterCity = null;
    _filterRegion = null;
    _filterPropertyType = null;
    _filterSearch = null;
    _filterMinRent = null;
    _filterMaxRent = null;
    _filterBedrooms = null;
    _filterMinBedrooms = null;
    _filterMinBathrooms = null;
    _filterMinYearBuilt = null;
    _filterMaxYearBuilt = null;
    _filterParkingAvailable = null;
    _filterIsFurnished = null;
    _filterAmenities.clear();
    _mapLatitude = null;
    _mapLongitude = null;
    _mapRadiusKm = null;
    _filterIsAvailable = true;
    _sortBy = 'newest';
    notifyListeners();
  }
}
