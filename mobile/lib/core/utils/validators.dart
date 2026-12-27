class Validators {
  static String? validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full name';
    }
    if (value.trim().length < 3) {
      return 'Name must be at least 3 characters';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email address';
    }
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  static String? validateEthiopianPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your phone number';
    }
    // Remove spaces, hyphens, and parentheses
    final cleaned = value.replaceAll(RegExp(r'[\s\-()]'), '');

    // Ethiopian phone formats:
    // +251 9... (Ethio Telecom)
    // +251 7... (Safaricom Ethiopia)
    // 09...
    // 07...
    final phoneRegex = RegExp(r'^(\+251|0)?[79]\d{8}$');
    if (!phoneRegex.hasMatch(cleaned)) {
      return 'Enter a valid Ethiopian phone (e.g. 912345678 or 0912345678)';
    }
    return null;
  }

  static String normalizeEthiopianPhone(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    if (cleaned.startsWith('+251')) return cleaned;
    if (cleaned.startsWith('251') && cleaned.length == 12) return '+$cleaned';
    if (cleaned.startsWith('0') && cleaned.length == 10) return '+251${cleaned.substring(1)}';
    if (cleaned.length == 9 && (cleaned.startsWith('9') || cleaned.startsWith('7'))) {
      return '+251$cleaned';
    }
    return cleaned;
  }

  /// Password validation for login only (does not enforce complexity so
  /// existing accounts with legacy passwords can still sign in).
  static String? validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }

  /// Strong password validation for registration, password reset, and change.
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Include at least one uppercase letter';
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Include at least one lowercase letter';
    }
    if (!RegExp(r'\d').hasMatch(value)) {
      return 'Include at least one number';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }
}
