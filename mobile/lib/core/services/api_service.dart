import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../storage/token_storage.dart';
import '../utils/result.dart';

class ApiService {
  final http.Client _client;

  /// Invoked when both access & refresh tokens are expired/revoked.
  static VoidCallback? onSessionExpired;

  // Prevents concurrent discovery calls or concurrent token refreshes from racing.
  bool _isDiscovering = false;
  Future<bool>? _refreshFuture;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  // ─────────────────────────────────────────────────────────────────────────
  // Auto-discovery: probe candidate URLs, pick the first that responds.
  // ─────────────────────────────────────────────────────────────────────────

  /// Probes [candidateBaseUrls] concurrently and updates [ApiConstants.baseUrl]
  /// with the first reachable URL that returns a successful HTTP response.
  Future<bool> _tryAutoDiscover() async {
    // Never probe cleartext LAN/emulator candidates in release builds.
    if (kReleaseMode || ApiConstants.hasProductionUrlOverride || _isDiscovering) {
      return false;
    }
    _isDiscovering = true;

    try {
      final results = await Future.wait<String?>(
        ApiConstants.candidateBaseUrls.map((candidate) async {
          try {
            final clean = candidate.endsWith('/')
                ? candidate.substring(0, candidate.length - 1)
                : candidate;
            final probeUri = Uri.parse('$clean${ApiConstants.health}');
            final response = await _client
                .get(probeUri)
                .timeout(ApiConstants.probeTimeout);
            if (response.statusCode >= 200 && response.statusCode < 400) {
              return candidate;
            }
          } catch (_) {}
          return null;
        }),
      );

      for (final found in results) {
        if (found != null) {
          if (ApiConstants.baseUrl != found) {
            // ignore: avoid_print
            print('[ApiService] Auto-discovered server at $found');
            ApiConstants.baseUrl = found;
          }
          return true;
        }
      }
      return false;
    } finally {
      _isDiscovering = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Headers
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, String>> _getHeaders({bool requireAuth = false}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (requireAuth) {
      final storage = await TokenStorage.getInstance();
      final token = await storage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // URI builder
  // ─────────────────────────────────────────────────────────────────────────

  Uri _buildUri(String endpoint) {
    if (endpoint.startsWith('http://') || endpoint.startsWith('https://')) {
      return Uri.parse(endpoint);
    }
    final base = ApiConstants.baseUrl.endsWith('/')
        ? ApiConstants.baseUrl.substring(0, ApiConstants.baseUrl.length - 1)
        : ApiConstants.baseUrl;
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    return Uri.parse('$base$path');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // HTTP methods — each will auto-discover + retry once on SocketException
  // ─────────────────────────────────────────────────────────────────────────

  Future<Result<dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requireAuth = false,
  }) async {
    try {
      return await _doPost(endpoint, body: body, requireAuth: requireAuth);
    } on SocketException {
      // Attempt discovery and retry exactly once.
      final found = await _tryAutoDiscover();
      if (found) {
        try {
          return await _doPost(endpoint, body: body, requireAuth: requireAuth);
        } on SocketException {
          // Fall through to failure.
        }
      }
      return Result.failure(
        'Unable to connect to the server. Make sure your phone is on the same Wi-Fi as your computer.',
      );
    } on TimeoutException {
      return Result.failure('Connection timed out. Please try again later.');
    } catch (e) {
      return Result.failure('An unexpected error occurred: ${e.toString()}');
    }
  }

  Future<Result<dynamic>> _doPost(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requireAuth = false,
  }) async {
    Future<http.Response> send() async {
      final uri = _buildUri(endpoint);
      final headers = await _getHeaders(requireAuth: requireAuth);
      return _client
          .post(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConstants.connectTimeout);
    }

    return _executeWithTokenRefresh(endpoint, send, requireAuth: requireAuth);
  }

  Future<Result<dynamic>> get(
    String endpoint, {
    bool requireAuth = true,
  }) async {
    try {
      return await _doGet(endpoint, requireAuth: requireAuth);
    } on SocketException {
      final found = await _tryAutoDiscover();
      if (found) {
        try {
          return await _doGet(endpoint, requireAuth: requireAuth);
        } on SocketException {
          // Fall through.
        }
      }
      return Result.failure(
        'Unable to connect to the server. Make sure your phone is on the same Wi-Fi as your computer.',
      );
    } on TimeoutException {
      return Result.failure('Connection timed out.');
    } catch (e) {
      return Result.failure('An error occurred: ${e.toString()}');
    }
  }

  Future<Result<dynamic>> _doGet(
    String endpoint, {
    bool requireAuth = true,
  }) async {
    Future<http.Response> send() async {
      final uri = _buildUri(endpoint);
      final headers = await _getHeaders(requireAuth: requireAuth);
      return _client
          .get(uri, headers: headers)
          .timeout(ApiConstants.connectTimeout);
    }

    return _executeWithTokenRefresh(endpoint, send, requireAuth: requireAuth);
  }

  Future<Result<dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) async {
    try {
      return await _doPut(endpoint, body: body, requireAuth: requireAuth);
    } on SocketException {
      final found = await _tryAutoDiscover();
      if (found) {
        try {
          return await _doPut(endpoint, body: body, requireAuth: requireAuth);
        } on SocketException {
          // Fall through.
        }
      }
      return Result.failure(
        'Unable to connect to the server. Make sure your phone is on the same Wi-Fi as your computer.',
      );
    } on TimeoutException {
      return Result.failure('Connection timed out.');
    } catch (e) {
      return Result.failure('An error occurred: ${e.toString()}');
    }
  }

  Future<Result<dynamic>> _doPut(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) async {
    Future<http.Response> send() async {
      final uri = _buildUri(endpoint);
      final headers = await _getHeaders(requireAuth: requireAuth);
      return _client
          .put(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConstants.connectTimeout);
    }

    return _executeWithTokenRefresh(endpoint, send, requireAuth: requireAuth);
  }

  Future<Result<dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) async {
    try {
      return await _doPatch(endpoint, body: body, requireAuth: requireAuth);
    } on SocketException {
      final found = await _tryAutoDiscover();
      if (found) {
        try {
          return await _doPatch(endpoint, body: body, requireAuth: requireAuth);
        } on SocketException {
          // Fall through.
        }
      }
      return Result.failure(
        'Unable to connect to the server. Make sure your phone is on the same Wi-Fi as your computer.',
      );
    } on TimeoutException {
      return Result.failure('Connection timed out.');
    } catch (e) {
      return Result.failure('An error occurred: ${e.toString()}');
    }
  }

  Future<Result<dynamic>> _doPatch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) async {
    Future<http.Response> send() async {
      final uri = _buildUri(endpoint);
      final headers = await _getHeaders(requireAuth: requireAuth);
      return _client
          .patch(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConstants.connectTimeout);
    }

    return _executeWithTokenRefresh(endpoint, send, requireAuth: requireAuth);
  }

  Future<Result<dynamic>> delete(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) async {
    try {
      return await _doDelete(endpoint, body: body, requireAuth: requireAuth);
    } on SocketException {
      final found = await _tryAutoDiscover();
      if (found) {
        try {
          return await _doDelete(
            endpoint,
            body: body,
            requireAuth: requireAuth,
          );
        } on SocketException {
          // Fall through.
        }
      }
      return Result.failure(
        'Unable to connect to the server. Make sure your phone is on the same Wi-Fi as your computer.',
      );
    } on TimeoutException {
      return Result.failure('Connection timed out.');
    } catch (e) {
      return Result.failure('An error occurred: ${e.toString()}');
    }
  }

  Future<Result<dynamic>> _doDelete(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) async {
    Future<http.Response> send() async {
      final uri = _buildUri(endpoint);
      final headers = await _getHeaders(requireAuth: requireAuth);
      return _client
          .delete(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConstants.connectTimeout);
    }

    return _executeWithTokenRefresh(endpoint, send, requireAuth: requireAuth);
  }

  Future<Result<dynamic>> _executeWithTokenRefresh(
    String endpoint,
    Future<http.Response> Function() send, {
    required bool requireAuth,
  }) async {
    var response = await send();
    if (response.statusCode == 401 &&
        requireAuth &&
        !endpoint.contains('/auth/login') &&
        !endpoint.contains('/auth/register') &&
        !endpoint.contains('/auth/logout') &&
        !endpoint.contains('/auth/refresh')) {
      final refreshed = await _tryRefreshSession();
      if (refreshed) {
        response = await send();
      } else {
        onSessionExpired?.call();
      }
    }
    return _handleResponse(response);
  }

  Future<bool> _tryRefreshSession() async {
    if (_refreshFuture != null) {
      return _refreshFuture!;
    }
    _refreshFuture = _performTokenRefresh();
    try {
      return await _refreshFuture!;
    } finally {
      _refreshFuture = null;
    }
  }

  Future<bool> _performTokenRefresh() async {
    try {
      final storage = await TokenStorage.getInstance();
      final refreshToken = await storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await storage.clearSession();
        return false;
      }

      final uri = _buildUri(ApiConstants.refresh);
      final response = await _client
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(ApiConstants.connectTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final payload = decoded is Map && decoded['data'] is Map
            ? decoded['data'] as Map
            : (decoded is Map ? decoded : null);
        if (payload != null) {
          final newAccess =
              (payload['accessToken'] ?? payload['token'])?.toString() ?? '';
          final newRefresh = payload['refreshToken']?.toString() ?? '';
          if (newAccess.isNotEmpty) {
            await storage.saveToken(newAccess);
          }
          if (newRefresh.isNotEmpty) {
            await storage.saveRefreshToken(newRefresh);
          }
          if (payload['user'] is Map) {
            await storage.saveUserJson(jsonEncode(payload['user']));
          }
          return newAccess.isNotEmpty;
        }
      }

      await storage.clearSession();
      return false;
    } catch (_) {
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Response handler
  // ─────────────────────────────────────────────────────────────────────────

  Result<dynamic> _handleResponse(http.Response response) {
    dynamic decodedBody;
    try {
      if (response.body.isNotEmpty) {
        decodedBody = jsonDecode(response.body);
      }
    } catch (_) {
      decodedBody = response.body;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return Result.success(decodedBody);
    }

    String errorMessage = 'Request failed with status: ${response.statusCode}';
    if (decodedBody is Map) {
      errorMessage =
          decodedBody['message'] ??
          decodedBody['error'] ??
          decodedBody['msg'] ??
          errorMessage;
    }

    return Result.failure(errorMessage, statusCode: response.statusCode);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // File uploads
  // ─────────────────────────────────────────────────────────────────────────

  /// Upload an image file to the backend → Cloudinary.
  Future<Result<dynamic>> uploadImage(String filePath) async {
    return _uploadFile(
      endpoint: ApiConstants.uploadImage,
      fieldName: 'image',
      filePath: filePath,
      timeoutSeconds: 30,
    );
  }

  /// Upload an interior video file to the backend → Cloudinary.
  Future<Result<dynamic>> uploadVideo(String filePath) async {
    return _uploadFile(
      endpoint: ApiConstants.uploadVideo,
      fieldName: 'video',
      filePath: filePath,
      timeoutSeconds: 120,
    );
  }

  /// Upload a private identity or license document (never returned as a public URL).
  Future<Result<dynamic>> uploadDocument(String filePath) async {
    return _uploadFile(
      endpoint: ApiConstants.uploadDocument,
      fieldName: 'document',
      filePath: filePath,
      timeoutSeconds: 45,
    );
  }

  Future<Result<dynamic>> _uploadFile({
    required String endpoint,
    required String fieldName,
    required String filePath,
    int timeoutSeconds = 30,
  }) async {
    try {
      return await _doUploadFile(
        endpoint: endpoint,
        fieldName: fieldName,
        filePath: filePath,
        timeoutSeconds: timeoutSeconds,
      );
    } on SocketException {
      final found = await _tryAutoDiscover();
      if (found) {
        try {
          return await _doUploadFile(
            endpoint: endpoint,
            fieldName: fieldName,
            filePath: filePath,
            timeoutSeconds: timeoutSeconds,
          );
        } on SocketException {
          // Fall through.
        }
      }
      return Result.failure(
        'Unable to connect to the server. Make sure your phone is on the same Wi-Fi as your computer.',
      );
    } on TimeoutException {
      return Result.failure('Upload timed out. Please try again.');
    } catch (e) {
      return Result.failure('Upload failed: ${e.toString()}');
    }
  }

  Future<Result<dynamic>> _doUploadFile({
    required String endpoint,
    required String fieldName,
    required String filePath,
    int timeoutSeconds = 30,
  }) async {
    Future<http.Response> send() async {
      final storage = await TokenStorage.getInstance();
      final token = await storage.getToken();

      final uri = _buildUri(endpoint);
      final request = http.MultipartRequest('POST', uri);

      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.files.add(await http.MultipartFile.fromPath(fieldName, filePath));

      final streamed = await _client
          .send(request)
          .timeout(Duration(seconds: timeoutSeconds));
      return http.Response.fromStream(streamed);
    }

    return _executeWithTokenRefresh(endpoint, send, requireAuth: true);
  }
}
