import 'dart:convert';
import 'package:hygen_technician/core/network/api_client.dart';
import 'package:hygen_technician/core/network/token_manager.dart';

class AuthRepository {
  final ApiClient apiClient;
  final TokenManager tokenManager;

  AuthRepository({
    required this.apiClient,
    required this.tokenManager,
  });

  bool isAuthenticated() {
    return tokenManager.isLoggedIn();
  }

  Map<String, dynamic>? getCachedUser() {
    final raw = tokenManager.getUserData();
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> login({
    required String emailOrPhone,
    required String password,
  }) async {
    final response = await apiClient.login(emailOrPhone, password);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data;
      final access = data['access'] as String?;
      final refresh = data['refresh'] as String?;
      final user = data['user'];

      if (access != null && refresh != null) {
        await tokenManager.saveTokens(access: access, refresh: refresh);
      }
      if (user != null) {
        await tokenManager.saveUser(jsonEncode(user));
      }
      return data is Map<String, dynamic> ? data : <String, dynamic>{};
    } else {
      throw Exception('Login failed with status code ${response.statusCode}');
    }
  }

  Future<void> logout() async {
    try {
      final fcmToken = tokenManager.getRegisteredFcmToken() ?? tokenManager.getFcmToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await apiClient.unregisterFcmToken(fcmToken);
      }
    } catch (_) {
      // Do not block logout on notification API failure
    } finally {
      await tokenManager.clearRegisteredFcmToken();
      await apiClient.logout();
    }
  }
}
