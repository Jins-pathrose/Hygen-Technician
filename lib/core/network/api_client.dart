import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'token_manager.dart';

class ApiClient {
  late final Dio dio;
  final TokenManager tokenManager;
  final Function() onLogout;

  ApiClient({required this.tokenManager, required this.onLogout}) {
    dio = Dio(
      BaseOptions(
        baseUrl: dotenv.env['BASE_URL'] ?? 'http://192.168.1.65:8000/',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final accessToken = tokenManager.getAccessToken();
          if (accessToken != null) {
            options.headers['Authorization'] = 'Bearer $accessToken';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          if (e.response?.statusCode == 401) {
            // Token might be expired, try to refresh
            final refreshToken = tokenManager.getRefreshToken();
            if (refreshToken != null) {
              try {
                // Call refresh token API
                final refreshDio = Dio(
                  BaseOptions(
                    baseUrl: dio.options.baseUrl,
                    headers: {'Content-Type': 'application/json'},
                  ),
                );

                final response = await refreshDio.post(
                  '/api/technician/refresh/',
                  data: {'refresh': refreshToken},
                );

                if (response.statusCode == 200) {
                  final newAccess = response.data['access'];
                  final newRefresh = response.data['refresh'] ?? refreshToken;

                  await tokenManager.saveTokens(
                    access: newAccess,
                    refresh: newRefresh,
                  );

                  // Retry original request
                  final opts = Options(
                    method: e.requestOptions.method,
                    headers: {
                      ...e.requestOptions.headers,
                      'Authorization': 'Bearer $newAccess',
                    },
                  );

                  final cloneReq = await dio.request(
                    e.requestOptions.path,
                    options: opts,
                    data: e.requestOptions.data,
                    queryParameters: e.requestOptions.queryParameters,
                  );
                  return handler.resolve(cloneReq);
                }
              } catch (refreshError) {
                // Refresh failed, clear tokens and logout
                await tokenManager.clearTokens();
                onLogout();
                return handler.next(e);
              }
            }

            // No refresh token or refresh failed
            await tokenManager.clearTokens();
            onLogout();
          }
          return handler.next(e);
        },
      ),
    );
  }

  Future<Response> login(String emailOrPhone, String password) async {
    return await dio.post(
      '/api/technician/login/',
      data: {'email_or_phone': emailOrPhone, 'password': password},
    );
  }

  Future<void> logout() async {
    try {
      final refreshToken = tokenManager.getRefreshToken();
      if (refreshToken != null) {
        await dio.post(
          '/api/technician/logout/',
          data: {'refresh': refreshToken},
        );
      }
    } catch (e) {
      // Ignore errors on logout, just proceed to clear
    } finally {
      await tokenManager.clearTokens();
      onLogout();
    }
  }

  Future<Response> getProfile() async {
    return await dio.get('/api/technician/profile/');
  }

  Future<Response> getTodayTasks() async {
    return await dio.get('/api/technician/tasks/today/');
  }

  Future<Response> getTasks({
    String? date,
    String? taskType,
    String? status,
  }) async {
    final Map<String, dynamic> queryParams = {};
    if (date != null && date.isNotEmpty) {
      queryParams['date'] = date;
    }
    if (taskType != null && taskType.isNotEmpty) {
      queryParams['task_type'] = taskType;
    }
    if (status != null && status.isNotEmpty) {
      queryParams['status'] = status;
    }
    return await dio.get(
      '/api/technician/tasks/',
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
  }

  Future<Response> startTask(dynamic taskId) async {
    return await dio.post('/api/technician/tasks/$taskId/start/');
  }

  Future<Response> completeSiteVisit(dynamic taskId, FormData formData) async {
    return await dio.post(
      '/api/technician/tasks/$taskId/complete-site-visit/',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
  }

  Future<Response> getProducts() async {
    return await dio.get('/api/technician/products/');
  }

  Future<Response> getSpareParts() async {
    return await dio.get('/api/technician/spare-parts/');
  }

  Future<Response> getLeaderboard({int? month, int? year}) async {
    final Map<String, dynamic> queryParams = {};
    if (month != null) {
      queryParams['month'] = month;
    }
    if (year != null) {
      queryParams['year'] = year;
    }
    return await dio.get(
      '/api/technician/leaderboard/',
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
  }

  Future<Response> getPoints() async {
    return await dio.get('/api/technician/points/');
  }

  Future<Response> getPointsSummary() async {
    return await dio.get('/api/technician/points/summary/');
  }

  Future<Response> getTaskDetails(dynamic taskId) async {
    return await dio.get('/api/technician/tasks/$taskId/');
  }

  Future<Response> completeInstallation(
    dynamic taskId,
    FormData formData,
  ) async {
    return await dio.post(
      '/api/technician/tasks/$taskId/complete-installation/',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
  }

  Future<Response> patchInstallation(dynamic taskId, dynamic data) async {
    try {
      return await dio.patch(
        '/api/technician/tasks/$taskId/installation/',
        data: data,
        options:
            data is FormData
                ? Options(contentType: 'multipart/form-data')
                : null,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 405) {
        return await dio.post(
          '/api/technician/tasks/$taskId/installation/',
          data: data,
          options:
              data is FormData
                  ? Options(contentType: 'multipart/form-data')
                  : null,
        );
      }
      rethrow;
    }
  }

  Future<Response> requestCustomerOtp(dynamic taskId, [String? otp]) async {
    final Map<String, dynamic>? data =
        otp != null && otp.isNotEmpty ? {'otp': otp} : null;
    return await dio.post(
      '/api/technician/tasks/$taskId/request-customer-otp/',
      data: data,
    );
  }

  Future<Response> verifyCustomerOtp(dynamic taskId, String otp) async {
    try {
      return await dio.post(
        '/api/technician/tasks/$taskId/request-customer-otp/',
        data: {'otp': otp},
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 405) {
        try {
          return await dio.post(
            '/api/technician/tasks/$taskId/verify-customer-otp/',
            data: {'otp': otp},
          );
        } catch (_) {
          return await dio.patch(
            '/api/technician/tasks/$taskId/installation/',
            data: {'otp': otp, 'customer_otp': otp},
          );
        }
      }
      rethrow;
    }
  }

  // ───────────────────────── Notifications ─────────────────────────

  Future<Response> registerFcmToken(String fcmToken) async {
    return await dio.post(
      '/api/notifications/register-token/',
      data: {'fcm_token': fcmToken},
    );
  }

  Future<Response> unregisterFcmToken(String fcmToken) async {
    return await dio.post(
      '/api/notifications/unregister-token/',
      data: {'fcm_token': fcmToken},
    );
  }

  Future<Response> getNotifications({bool? unreadOnly, int? page}) async {
    final Map<String, dynamic> queryParams = {};
    if (unreadOnly == true) {
      queryParams['unread_only'] = 'true';
    }
    if (page != null && page > 1) {
      queryParams['page'] = page;
    }
    return await dio.get(
      '/api/notifications/',
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
  }

  Future<Response> markNotificationAsRead(int notificationId) async {
    return await dio.patch(
      '/api/notifications/$notificationId/read/',
    );
  }

  Future<Response> markAllNotificationsAsRead() async {
    return await dio.post(
      '/api/notifications/mark-all-read/',
    );
  }
}
