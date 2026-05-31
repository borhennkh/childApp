// Tiny client for the child's daily mood check-in (Family Wellbeing).

import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';

class WellbeingApi {
  WellbeingApi()
      : _dio = Dio(BaseOptions(
          baseUrl: AppConstants.djangoBaseUrl.endsWith('/')
              ? AppConstants.djangoBaseUrl
              : '${AppConstants.djangoBaseUrl}/',
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          contentType: Headers.jsonContentType,
          validateStatus: (s) => s != null && s < 500,
        ));

  final Dio _dio;

  Future<bool> checkedInToday(String childId) async {
    final r = await _dio.get('v2/psychiatrist/mood/today/$childId');
    if (r.statusCode == 200 && r.data is Map) {
      return (r.data as Map)['checked_in'] == true;
    }
    return false;
  }

  Future<bool> submitMood(String childId, int mood, {String note = ''}) async {
    final r = await _dio.post('v2/psychiatrist/mood', data: {
      'child_id': childId,
      'mood': mood,
      if (note.isNotEmpty) 'note': note,
    });
    return r.statusCode == 201 || r.statusCode == 200;
  }
}
