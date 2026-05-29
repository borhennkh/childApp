import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';
import '../models/child_profile.dart';

/// Registers the paired device with the Django monitoring backend.
/// Failures are logged only — Nest pairing and the child UX keep working.
class DjangoIntegrationService {
  DjangoIntegrationService._();

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.djangoBaseUrl.endsWith('/') ? AppConstants.djangoBaseUrl : '${AppConstants.djangoBaseUrl}/',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
      validateStatus: (s) => s != null && s < 500,
    ),
  );

  static String _deviceModelLabel() {
    if (kIsWeb) return 'web';
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
      }
    } catch (_) {}
    return 'unknown';
  }

  /// Call after successful Nest pairing. Uses [deviceId] and profile from the core API.
  static Future<void> registerAfterPairing({
    required String deviceId,
    required ChildProfile childProfile,
  }) async {
    try {
      final body = <String, dynamic>{
        'device_id': deviceId,
        'parent_id': childProfile.parentId,
        'child_name': childProfile.name,
        'device_model': _deviceModelLabel(),
      };
      final res = await _dio.post<Map<String, dynamic>>('start/register', data: body);
      if (res.statusCode == 200 && res.data?['status'] == 'ok') {
        debugPrint('✅ Django device register ok');
      } else {
        debugPrint('⚠️ Django register unexpected: ${res.statusCode} ${res.data}');
      }
    } catch (e, st) {
      debugPrint('⚠️ Django register failed (non-fatal): $e\n$st');
    }
  }
}
