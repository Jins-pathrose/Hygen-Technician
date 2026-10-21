import 'dart:convert';
import 'package:hygen_technician/core/network/api_client.dart';
import 'package:hygen_technician/core/network/token_manager.dart';

class ProfileRepository {
  final ApiClient apiClient;
  final TokenManager tokenManager;

  ProfileRepository({
    required this.apiClient,
    required this.tokenManager,
  });

  Map<String, dynamic>? getCachedProfile() {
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

  Future<Map<String, dynamic>> getProfile() async {
    final response = await apiClient.getProfile();
    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      final profile = response.data as Map<String, dynamic>;
      await tokenManager.saveUser(jsonEncode(profile));
      return profile;
    }
    throw Exception('Failed to fetch profile: ${response.statusCode}');
  }
}
