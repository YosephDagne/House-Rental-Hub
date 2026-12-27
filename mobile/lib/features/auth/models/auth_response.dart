import 'user_model.dart';

class AuthResponse {
  final UserModel user;
  final String token;
  final String? refreshToken;
  final String? message;

  const AuthResponse({
    required this.user,
    required this.token,
    this.refreshToken,
    this.message,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    // Handle both direct and nested data patterns:
    // e.g. { "user": {...}, "token": "..." } or { "data": { "user": {...}, "token": "..." } }
    final payload = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    final userMap = (payload['user'] is Map<String, dynamic>)
        ? payload['user'] as Map<String, dynamic>
        : payload;

    final token = payload['token']?.toString() ??
        payload['accessToken']?.toString() ??
        json['token']?.toString() ??
        '';

    final refreshToken = payload['refreshToken']?.toString() ??
        json['refreshToken']?.toString();

    return AuthResponse(
      user: UserModel.fromJson(userMap),
      token: token,
      refreshToken: refreshToken,
      message: json['message']?.toString(),
    );
  }
}
