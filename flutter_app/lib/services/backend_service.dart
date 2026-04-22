import 'dart:io';
import 'package:dio/dio.dart';
import '../models/app_constants.dart';

class BackendService {
  late final Dio _dio;

  BackendService() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConstants.backendBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 120),
    ));
  }

  Future<Map<String, dynamic>> generateModel({
    required File imageFile,
    required int floors,
    double wallHeight = 3.0,
    void Function(double)? onProgress,
  }) async {
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(imageFile.path, filename: 'plot.jpg'),
      'floors': floors.toString(),
      'wall_height': wallHeight.toString(),
    });
    final response = await _dio.post(
      '/generate',
      data: formData,
      onSendProgress: (sent, total) {
        if (total > 0) onProgress?.call(sent / total);
      },
    );
    if (response.statusCode == 200) return response.data as Map<String, dynamic>;
    throw Exception('Failed to generate model: ${response.statusCode}');
  }

  String getGlbUrl() => '${AppConstants.backendBaseUrl}/house.glb';

  Future<bool> checkHealth() async {
    try {
      final r = await _dio.get('/health');
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
