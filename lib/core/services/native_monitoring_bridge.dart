import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../constants/app_constants.dart';

/// Android MethodChannel → Kotlin monitoring / blocking stack.
class NativeMonitoringBridge {
  NativeMonitoringBridge._();

  static const MethodChannel _channel = MethodChannel('com.smartscreens/monitoring');

  static bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Starts foreground polling, usage upload, and accessibility-driven blocking.
  static Future<void> start({
    required String deviceId,
    String? djangoBaseUrl,
  }) async {
    if (!_supported) return;
    final base = djangoBaseUrl ?? AppConstants.djangoBaseUrl;
    try {
      await _channel.invokeMethod<void>('startMonitoring', <String, dynamic>{
        'apiBaseUrl': base,
        'deviceId': deviceId,
      });
    } catch (e, st) {
      debugPrint('NativeMonitoringBridge.start failed: $e\n$st');
    }
  }

  static Future<void> stop() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('stopMonitoring');
    } catch (e, st) {
      debugPrint('NativeMonitoringBridge.stop failed: $e\n$st');
    }
  }

  static Future<void> blockApp({
    required String packageName,
    String appName = '',
  }) async {
    if (!_supported) return;
    await _channel.invokeMethod<void>('blockApp', <String, dynamic>{
      'packageName': packageName,
      'appName': appName,
    });
  }

  static Future<void> unblockApp({required String packageName}) async {
    if (!_supported) return;
    await _channel.invokeMethod<void>('unblockApp', <String, dynamic>{
      'packageName': packageName,
    });
  }

  static Future<List<String>> getBlockedPackages() async {
    if (!_supported) return [];
    final raw = await _channel.invokeMethod<List<dynamic>>('getBlockedApps');
    if (raw == null) return [];
    return raw.map((e) => e.toString()).toList();
  }
}
