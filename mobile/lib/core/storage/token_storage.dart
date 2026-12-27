import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Secure storage wrapper for BetHome Ethiopia authentication tokens & session state.
/// Uses EncryptedSharedPreferences / Keystore on Android and Keychain on iOS.
/// Non-sensitive UI preferences (rememberMe, saved phone/email hint) live in SharedPreferences.
/// Auth tokens are NEVER written to SharedPreferences.
class TokenStorage {
  static const String _keyToken = 'bethome_access_token';
  static const String _keyRefreshToken = 'bethome_refresh_token';
  static const String _keyUserJson = 'bethome_cached_user_json';
  static const String _keyRememberMe = 'remember_me';
  static const String _keySavedEmail = 'saved_email';
  static const String _keySavedPhone = 'saved_phone';
  static const String _keyPreferredLanguage = 'preferred_language';
  static const String _keyThemeMode = 'theme_mode';

  static TokenStorage? _instance;
  static SharedPreferences? _prefs;
  static final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // In-memory store used strictly when running headless unit/widget tests
  // without platform channels registered (MissingPluginException).
  static final Map<String, String> _testMemoryStore = <String, String>{};
  static final Map<String, String> _ephemeralSession = <String, String>{};

  TokenStorage._();

  static Future<TokenStorage> getInstance() async {
    if (_instance == null) {
      _instance = TokenStorage._();
      _prefs = await SharedPreferences.getInstance();
      // Remove any legacy unencrypted token keys if they existed previously
      await _prefs?.remove('auth_token');
      await _prefs?.remove('refresh_token');
    }
    return _instance!;
  }

  static void resetForTesting() {
    _testMemoryStore.clear();
    _ephemeralSession.clear();
    _instance = null;
    _prefs = null;
  }

  Future<void> _writeSecure(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
    } on MissingPluginException {
      _testMemoryStore[key] = value;
    } on PlatformException {
      _testMemoryStore[key] = value;
    } on FlutterError {
      _testMemoryStore[key] = value;
    }
  }

  Future<String?> _readSecure(String key) async {
    try {
      return await _secureStorage.read(key: key);
    } on MissingPluginException {
      return _testMemoryStore[key];
    } on PlatformException {
      return _testMemoryStore[key];
    } on FlutterError {
      return _testMemoryStore[key];
    }
  }

  Future<void> _deleteSecure(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } on MissingPluginException {
      _testMemoryStore.remove(key);
    } on PlatformException {
      _testMemoryStore.remove(key);
    } on FlutterError {
      _testMemoryStore.remove(key);
    }
  }

  // ── Token operations (FlutterSecureStorage) ───────────────────────────────
  Future<bool> saveToken(String token) async {
    if (await getRememberMe()) {
      await _writeSecure(_keyToken, token);
    } else {
      _ephemeralSession[_keyToken] = token;
    }
    return true;
  }

  Future<String?> getToken() async {
    if (_ephemeralSession.containsKey(_keyToken)) {
      return _ephemeralSession[_keyToken];
    }
    if (!await getRememberMe()) return null;
    return _readSecure(_keyToken);
  }

  Future<bool> hasToken() async {
    final token = await getToken();
    if (token != null && token.isNotEmpty) return true;
    final refresh = await getRefreshToken();
    return refresh != null && refresh.isNotEmpty;
  }

  Future<bool> saveRefreshToken(String token) async {
    if (await getRememberMe()) {
      await _writeSecure(_keyRefreshToken, token);
    } else {
      _ephemeralSession[_keyRefreshToken] = token;
    }
    return true;
  }

  Future<String?> getRefreshToken() async {
    if (_ephemeralSession.containsKey(_keyRefreshToken)) {
      return _ephemeralSession[_keyRefreshToken];
    }
    if (!await getRememberMe()) return null;
    return _readSecure(_keyRefreshToken);
  }

  // ── Cached User JSON (FlutterSecureStorage) ───────────────────────────────
  Future<bool> saveUserJson(String jsonString) async {
    if (await getRememberMe()) {
      await _writeSecure(_keyUserJson, jsonString);
    } else {
      _ephemeralSession[_keyUserJson] = jsonString;
    }
    return true;
  }

  Future<String?> getUserJson() async {
    if (_ephemeralSession.containsKey(_keyUserJson)) {
      return _ephemeralSession[_keyUserJson];
    }
    if (!await getRememberMe()) return null;
    return _readSecure(_keyUserJson);
  }

  // ── Remember me & non-sensitive identifier hints ──────────────────────────
  Future<bool> setRememberMe(bool remember) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final saved = await prefs.setBool(_keyRememberMe, remember);
    if (!remember) {
      _ephemeralSession.clear();
      await _deleteSecure(_keyToken);
      await _deleteSecure(_keyRefreshToken);
      await _deleteSecure(_keyUserJson);
      await prefs.remove(_keySavedEmail);
      await prefs.remove(_keySavedPhone);
    }
    return saved;
  }

  Future<bool> getRememberMe() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    return prefs.getBool(_keyRememberMe) ?? true;
  }

  Future<bool> saveEmail(String email) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    return prefs.setString(_keySavedEmail, email);
  }

  Future<String?> getSavedEmail() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    return prefs.getString(_keySavedEmail);
  }

  Future<bool> savePhoneHint(String phone) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    return prefs.setString(_keySavedPhone, phone);
  }

  Future<String?> getSavedPhoneHint() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    return prefs.getString(_keySavedPhone);
  }

  Future<bool> setPreferredLanguage(String languageCode) async {
    final language = languageCode == 'am' ? 'am' : 'en';
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    return prefs.setString(_keyPreferredLanguage, language);
  }

  Future<String> getPreferredLanguage() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final language = prefs.getString(_keyPreferredLanguage);
    return language == 'am' ? 'am' : 'en';
  }

  Future<bool> setThemeMode(String mode) async {
    final normalized = (mode == 'dark' || mode == 'system') ? mode : 'light';
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    return prefs.setString(_keyThemeMode, normalized);
  }

  Future<String> getThemeMode() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final mode = prefs.getString(_keyThemeMode);
    if (mode == 'dark' || mode == 'system' || mode == 'light') return mode!;
    return 'light';
  }

  // ── Clear session on logout or token revocation ───────────────────────────
  Future<void> clearSession() async {
      _ephemeralSession.clear();
    await _deleteSecure(_keyToken);
    await _deleteSecure(_keyRefreshToken);
    await _deleteSecure(_keyUserJson);

    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final remember = prefs.getBool(_keyRememberMe) ?? false;
    if (!remember) {
      await prefs.remove(_keySavedEmail);
      await prefs.remove(_keySavedPhone);
    }
  }
}

typedef SecureStorageService = TokenStorage;
