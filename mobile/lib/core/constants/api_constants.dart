class ApiConstants {
  /// Compile-time override for production builds:
  /// `flutter build apk --release --dart-define=API_BASE_URL=https://api.betora.et`
  static const String envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static bool get hasProductionUrlOverride => envBaseUrl.isNotEmpty;

  // The active base URL. Updated at runtime by auto-discovery in dev mode only.
  static String baseUrl = envBaseUrl.isNotEmpty
      ? envBaseUrl
      : 'http://localhost:5000';

  /// Ordered list of candidate URLs tried during auto-discovery.
  /// The first URL that responds to a health probe becomes the new [baseUrl].
  static const List<String> candidateBaseUrls = [
    'http://localhost:5000',
    'http://192.168.1.5:5000',
    'http://192.168.1.6:5000',
    'http://192.168.1.2:5000',
    'http://192.168.1.7:5000',
    'http://192.168.1.3:5000',
    'http://192.168.1.4:5000',
    'http://192.168.1.8:5000',
    'http://10.0.2.2:5000',
  ];

  // Auth endpoints
  static const String sendOtp = '/api/auth/send-otp';
  static const String sendRegistrationOtp = '/api/auth/send-registration-otp';
  static const String verifyRegistrationOtp =
      '/api/auth/verify-registration-otp';
  static const String register = '/api/auth/register';
  static const String verifyOtp = '/api/auth/verify-otp';
  static const String resendOtp = '/api/auth/resend-otp';
  static const String login = '/api/auth/login';
  static const String refresh = '/api/auth/refresh';
  static const String logout = '/api/auth/logout';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword = '/api/auth/reset-password';
  static const String me = '/api/auth/me';
  static const String profile = '/api/auth/profile';
  static const String changePassword = '/api/auth/change-password';
  static const String deleteAccount = '/api/auth/account';

  // Upload endpoints
  static const String upload = '/api/upload';
  static const String uploadImage = '/api/upload/image';
  static const String uploadVideo = '/api/upload/video';
  static const String uploadDocument = '/api/upload/document';

  static const String properties = '/api/properties';
  static const String propertySections = '/api/properties/sections';
  static const String myProperties = '/api/properties/my-properties';
  static String propertyById(String id) => '/api/properties/$id';
  static String propertySimilar(String id) => '/api/properties/$id/similar';
  static String propertyContact(String id) => '/api/properties/$id/contact';
  static String propertyAvailability(String id) =>
      '/api/properties/$id/availability';
  static String propertyStatus(String id) => '/api/properties/$id/status';
  static String propertyFavorite(String id) => '/api/properties/$id/favorite';
  static String propertyInquiries(String id) => '/api/properties/$id/inquiries';
  static String propertyReport(String id) => '/api/properties/$id/report';

  // Favorites endpoints
  static const String favorites = '/api/favorites';

  // Inquiries endpoints
  static const String inquiries = '/api/inquiries';
  static String inquiryById(String id) => '/api/inquiries/$id';
  static String inquiryStatus(String id) => '/api/inquiries/$id/status';

  // Notifications endpoints
  static const String notifications = '/api/notifications';
  static String notificationRead(String id) => '/api/notifications/$id/read';
  static const String notificationsReadAll = '/api/notifications/read-all';

  // Location and reference data
  static const String locationRegions = '/api/locations/regions';
  static const String locationAmenities = '/api/locations/amenities';
  static String locationCities(String region) =>
      '/api/locations/cities?region=${Uri.encodeQueryComponent(region)}';
  static String locationSubCities(String city) =>
      '/api/locations/sub-cities?city=${Uri.encodeQueryComponent(city)}';
  static String locationNeighborhoods(String city, {String? subCity}) {
    final query = <String, String>{
      'city': city,
      if (subCity != null && subCity.isNotEmpty) 'subCity': subCity,
    };
    return Uri(path: '/api/locations/neighborhoods', queryParameters: query)
        .toString();
  }

  // Rental Requests endpoints
  static const String rentalRequests = '/api/rental-requests';
  static String rentalRequestById(String id) => '/api/rental-requests/$id';
  static String rentalRequestStatus(String id) =>
      '/api/rental-requests/$id/status';

  // Agent Applications & Agents directory
  static const String agentApplications = '/api/agent-applications';
  static const String agentApplicationMine = '/api/agent-applications/me';
  static const String agents = '/api/agents';
  static String agentById(String id) => '/api/agents/$id';

  // Health check endpoint (used by auto-discovery probe)
  static const String health = '/';

  // Request timeouts
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // Short timeout for health probing during auto-discovery
  static const Duration probeTimeout = Duration(seconds: 2);
}
