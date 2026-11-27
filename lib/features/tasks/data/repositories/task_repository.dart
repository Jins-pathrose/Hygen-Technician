import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:hygen_technician/core/network/api_client.dart';
import 'package:hygen_technician/features/tasks/data/models/spare_part_model.dart';

class TaskRepository {
  final ApiClient apiClient;

  TaskRepository({required this.apiClient});

  String _extractErrorMessage(
    dynamic data, [
    String defaultMsg = 'An error occurred',
  ]) {
    if (data is Map) {
      if (data['message'] != null) return data['message'].toString();
      if (data['detail'] != null) return data['detail'].toString();
      if (data['error'] != null) return data['error'].toString();
      final firstVal = data.values.firstOrNull;
      if (firstVal is List && firstVal.isNotEmpty) {
        return firstVal.first.toString();
      }
      if (firstVal is String) return firstVal;
    }
    return defaultMsg;
  }

  Future<Map<String, dynamic>> getTodayTasks() async {
    final response = await apiClient.getTodayTasks();
    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Failed to load today tasks: ${response.statusCode}');
  }

  Future<List<dynamic>> getTasks({
    String? date,
    String? taskType,
    String? status,
  }) async {
    final response = await apiClient.getTasks(
      date: date,
      taskType: taskType,
      status: status,
    );
    if (response.statusCode == 200) {
      if (response.data is List) {
        return response.data as List<dynamic>;
      } else if (response.data is Map && response.data['results'] != null) {
        return response.data['results'] as List<dynamic>;
      } else if (response.data is Map && response.data['tasks'] != null) {
        return response.data['tasks'] as List<dynamic>;
      }
      return [];
    }
    throw Exception('Failed to load tasks: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> getPointsSummary() async {
    try {
      final response = await apiClient.getPointsSummary();
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Failed to load points summary: ${response.statusCode}');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to load points summary',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to load points summary: $e');
    }
  }

  Future<Map<String, dynamic>> startTask(dynamic taskId) async {
    try {
      final response = await apiClient.startTask(taskId);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'message': 'Task started successfully.'};
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to start task',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to start task: $e');
    }
  }

  Future<Map<String, dynamic>> completeSiteVisit({
    required dynamic taskId,
    required String otp,
    required String contractType,
    required dynamic suggestedProduct,
    required String specialMaterialsTools,
    required String thirdPartyScope,
    required Map<String, dynamic> siteChecklist,
    required String siteVisitOutcome,
    required String additionalNotes,
    String? inputTds,
    String? outputTds,
    List<File> photos = const [],
  }) async {
    try {
      final Map<String, dynamic> formMap = {
        'otp': otp,
        'contract_type': contractType,
        'suggested_product': suggestedProduct.toString(),
        'special_materials_tools': specialMaterialsTools,
        'third_party_scope': thirdPartyScope,
        'site_checklist': jsonEncode(siteChecklist),
        'site_visit_outcome': siteVisitOutcome,
        'additional_notes': additionalNotes,
      };

      if (inputTds != null && inputTds.trim().isNotEmpty) {
        formMap['input_tds'] = inputTds.trim();
        formMap['water_input_tds'] = inputTds.trim();
      }
      if (outputTds != null && outputTds.trim().isNotEmpty) {
        formMap['output_tds'] = outputTds.trim();
        formMap['water_output_tds'] = outputTds.trim();
      }

      final formData = FormData.fromMap(formMap);

      for (int i = 0; i < photos.length && i < 4; i++) {
        final file = photos[i];
        if (await file.exists()) {
          final fileName = file.path.split(Platform.pathSeparator).last;
          formData.files.add(
            MapEntry(
              'site_photo_${i + 1}',
              await MultipartFile.fromFile(file.path, filename: fileName),
            ),
          );
        }
      }

      final response = await apiClient.completeSiteVisit(taskId, formData);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'message': 'Site visit task completed successfully.'};
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to complete site visit',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to complete site visit: $e');
    }
  }

  Future<List<dynamic>> getProducts() async {
    try {
      final response = await apiClient.getProducts();
      if (response.statusCode == 200) {
        if (response.data is List) {
          return response.data as List<dynamic>;
        } else if (response.data is Map && response.data['results'] is List) {
          return response.data['results'] as List<dynamic>;
        } else if (response.data is Map && response.data['products'] is List) {
          return response.data['products'] as List<dynamic>;
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<List<SparePartItem>> getSpareParts() async {
    try {
      final response = await apiClient.getSpareParts();
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> list = [];
        if (data is List) {
          list = data;
        } else if (data is Map && data['results'] is List) {
          list = data['results'] as List<dynamic>;
        } else if (data is Map && data['spare_parts'] is List) {
          list = data['spare_parts'] as List<dynamic>;
        }
        return list
            .map((item) {
              if (item is Map<String, dynamic>) {
                return SparePartItem.fromJson(item);
              } else if (item is Map) {
                return SparePartItem.fromJson(Map<String, dynamic>.from(item));
              }
              return null;
            })
            .whereType<SparePartItem>()
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getTaskDetails(dynamic taskId) async {
    try {
      final response = await apiClient.getTaskDetails(taskId);
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {};
    } catch (_) {
      return {};
    }
  }

  Future<Map<String, dynamic>> saveInstallationDetails({
    required dynamic taskId,
    required String serviceType,
    required String inputTds,
    required String outputTds,
    required String partsUsed,
    required String serviceStageDone,
    required String additionalNotes,
  }) async {
    try {
      final response = await apiClient.patchInstallation(taskId, {
        'service_type': serviceType,
        'input_tds': inputTds,
        'output_tds': outputTds,
        'parts_used': partsUsed,
        'service_stage_done': serviceStageDone,
        'additional_notes': additionalNotes,
      });
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'message': 'Service details saved successfully.'};
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to save installation details',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to save installation details: $e');
    }
  }

  Future<Map<String, dynamic>> saveInstallationMediaAndPayment({
    required dynamic taskId,
    required String paymentMode,
    required String paymentCollected,
    List<File> photos = const [],
  }) async {
    try {
      final formData = FormData.fromMap({
        'payment_mode': paymentMode,
        'payment_collected': paymentCollected,
      });

      for (int i = 0; i < photos.length && i < 4; i++) {
        final file = photos[i];
        if (await file.exists()) {
          final fileName = file.path.split(Platform.pathSeparator).last;
          formData.files.add(
            MapEntry(
              'photo_${i + 1}',
              await MultipartFile.fromFile(file.path, filename: fileName),
            ),
          );
        }
      }

      final response = await apiClient.patchInstallation(taskId, formData);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'message': 'Installation media and payment saved successfully.'};
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to save installation details',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to save installation details: $e');
    }
  }

  Future<Map<String, dynamic>> requestCustomerOtp(dynamic taskId) async {
    try {
      final response = await apiClient.requestCustomerOtp(taskId);
      // ignore: avoid_print
      print("===============${response.data}");
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'message': 'OTP sent successfully.'};
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to request customer OTP',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to request customer OTP: $e');
    }
  }

  Future<Map<String, dynamic>> verifyCustomerOtp({
    required dynamic taskId,
    required String otp,
  }) async {
    try {
      final response = await apiClient.verifyCustomerOtp(taskId, otp);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'message': 'OTP verified successfully.'};
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to verify customer OTP',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to verify customer OTP: $e');
    }
  }

  Future<Map<String, dynamic>> completeInstallation({
    required dynamic taskId,
    required String otp,
    required String serviceType,
    required String inputTds,
    required String outputTds,
    required String partsUsed,
    required String serviceStageDone,
    required String additionalNotes,
    required String paymentMode,
    required String paymentCollected,
    List<File> photos = const [],
  }) async {
    try {
      final Map<String, dynamic> formMap = {
        'otp': otp,
        'service_type': serviceType,
        'input_tds': inputTds,
        'output_tds': outputTds,
        'parts_used': partsUsed,
        'service_stage_done': serviceStageDone,
        'additional_notes': additionalNotes,
        'payment_mode': paymentMode,
        'payment_collected': paymentCollected,
      };

      final formData = FormData.fromMap(formMap);

      for (int i = 0; i < photos.length && i < 4; i++) {
        final file = photos[i];
        if (await file.exists()) {
          final fileName = file.path.split(Platform.pathSeparator).last;
          formData.files.add(
            MapEntry(
              'photo_${i + 1}',
              await MultipartFile.fromFile(file.path, filename: fileName),
            ),
          );
        }
      }

      final response = await apiClient.completeInstallation(taskId, formData);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'message': 'Installation completed successfully.'};
    } on DioException catch (e) {
      final msg = _extractErrorMessage(
        e.response?.data,
        e.message ?? 'Failed to complete installation',
      );
      throw Exception(msg);
    } catch (e) {
      throw Exception('Failed to complete installation: $e');
    }
  }
}
