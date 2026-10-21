import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';

class LeaderboardRepository {
  final ApiClient apiClient;

  LeaderboardRepository({required this.apiClient});

  String _extractErrorMessage(dynamic data, [String defaultMsg = 'An error occurred']) {
    if (data is Map) {
      if (data['message'] != null) return data['message'].toString();
      if (data['detail'] != null) return data['detail'].toString();
      if (data['error'] != null) return data['error'].toString();
      final firstVal = data.values.firstOrNull;
      if (firstVal is List && firstVal.isNotEmpty) return firstVal.first.toString();
      if (firstVal is String) return firstVal;
    }
    return defaultMsg;
  }

  Future<Map<String, dynamic>> getLeaderboard({int? month, int? year}) async {
    try {
      final response = await apiClient.getLeaderboard(month: month, year: year);
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Failed to load leaderboard: ${response.statusCode}');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to load leaderboard',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to load leaderboard: $e');
    }
  }

  Future<Map<String, dynamic>> getPoints() async {
    try {
      final response = await apiClient.getPoints();
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Failed to load points: ${response.statusCode}');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to load points',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to load points: $e');
    }
  }
}
