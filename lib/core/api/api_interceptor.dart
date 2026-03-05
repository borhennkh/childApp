import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import '../services/storage_service.dart';
import '../services/pairing_service.dart';
import 'api_endpoints.dart';

class AuthInterceptor extends Interceptor {
  final StorageService _storageService = StorageService();
  
  // Lazy initialization to avoid circular dependency
  PairingService? _pairingService;
  PairingService get pairingService {
    _pairingService ??= PairingService();
    return _pairingService!;
  }
  
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      // Skip adding token for pairing endpoint
      if (options.path == ApiEndpoints.completePairing) {
        return handler.next(options);
      }
      
      // Skip for refresh endpoint to avoid infinite loop
      if (options.path == ApiEndpoints.refreshToken) {
        return handler.next(options);
      }
      
      // Check if token needs refresh before using it
      await _ensureValidToken();
      
      // Add access token for authenticated endpoints
      final accessToken = await _storageService.getAccessToken();
      if (accessToken != null) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
      
      handler.next(options);
    } catch (e) {
      debugPrint('⚠️ Error in auth interceptor: $e');
      handler.next(options); // Continue anyway
    }
  }
  
  /// Ensure token is valid, refresh if needed
  Future<void> _ensureValidToken() async {
    final accessToken = await _storageService.getAccessToken();
    
    if (_shouldRefreshToken(accessToken)) {
      await _refreshAccessToken();
    }
  }
  
  /// Check if token needs refresh
  bool _shouldRefreshToken(String? accessToken) {
    if (accessToken == null) return false;
    
    try {
      // Parse JWT without verification (just to read exp claim)
      final parts = accessToken.split('.');
      if (parts.length != 3) return false;
      
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(decoded) as Map<String, dynamic>;
      
      final exp = map['exp'] as int?;
      if (exp == null) return false;
      
      final expiryTime = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      final now = DateTime.now();
      
      // Refresh if token expires in less than 5 minutes
      return expiryTime.difference(now).inMinutes < 5;
    } catch (e) {
      return false;
    }
  }
  
  /// Refresh access token
  Future<void> _refreshAccessToken() async {
    final refreshToken = await _storageService.getRefreshToken();
    final deviceId = await _storageService.getDeviceId();
    
    if (refreshToken == null || deviceId == null) {
      return;
    }
    
    try {
      final newAccessToken = await pairingService.refreshTokens(deviceId, refreshToken);
      
      // Store new access token
      await _storageService.saveAccessToken(newAccessToken);
      debugPrint('✅ Token refreshed successfully');
    } catch (e) {
      debugPrint('❌ Token refresh failed (likely 401): $e');
      // Clear tokens to force re-pairing on next app launch
      await _storageService.deleteTokens();
      // Don't throw - let the request proceed and show appropriate error
    }
  }
  
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('❌ API Error: ${err.response?.statusCode} ${err.requestOptions.path}');
    debugPrint('   Message: ${err.message}');
    debugPrint('   Response: ${err.response?.data}');
    handler.next(err);
  }
}

class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('📤 ${options.method} ${options.uri}');
    if (options.data != null) {
      debugPrint('   Body: ${options.data}');
    }
    handler.next(options);
  }
  
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint('📥 ${response.statusCode} ${response.requestOptions.uri}');
    debugPrint('   Data: ${response.data}');
    handler.next(response);
  }
}
