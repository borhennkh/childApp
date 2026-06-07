import 'package:flutter/foundation.dart';
import 'dart:convert';
import '../models/api_error.dart';
import '../models/child_profile.dart';
import 'django_integration_service.dart';
import 'native_monitoring_bridge.dart';
import 'storage_service.dart';
import 'pairing_service.dart';

class AuthService extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  final PairingService _pairingService = PairingService();
  
  bool _isAuthenticated = false;
  ChildProfile? _childProfile;
  bool _isLoading = true;
  
  bool get isAuthenticated => _isAuthenticated;
  ChildProfile? get childProfile => _childProfile;
  bool get isLoading => _isLoading;
  
  /// Initialize auth state on app startup
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      debugPrint('🔍 Checking for stored credentials...');
      final accessToken = await _storageService.getAccessToken();
      final childProfile = await _storageService.getChildProfile();
      
      if (accessToken != null && childProfile != null) {
        _isAuthenticated = true;
        _childProfile = childProfile;
        debugPrint('✅ Found existing session for ${childProfile.name}');
        await _resumeDjangoAndMonitoring(childProfile);
      } else {
        _isAuthenticated = false;
        _childProfile = null;
        debugPrint('ℹ️ No existing session found');
      }
    } catch (e) {
      debugPrint('❌ Error initializing auth: $e');
      _isAuthenticated = false;
      _childProfile = null;
    } finally {
      _isLoading = false;
      notifyListeners();
      debugPrint('📱 Auth initialization complete - authenticated: $_isAuthenticated');
    }
  }
  
  /// Authenticate with pairing code
  Future<void> authenticate({
    required String code,
  }) async {
    final response = await _pairingService.completePairing(
      code: code,
    );
    
    // Store tokens securely
    await _storageService.saveAccessToken(response.accessToken);
    await _storageService.saveRefreshToken(response.refreshToken);
    
    // Store device ID
    await _storageService.saveDeviceId(response.deviceId);
    
    // Store child profile
    await _storageService.saveChildProfile(response.childProfile);
    
    // Update state
    _isAuthenticated = true;
    _childProfile = response.childProfile;
    notifyListeners();

    await DjangoIntegrationService.registerAfterPairing(
      deviceId: response.deviceId,
      childProfile: response.childProfile,
    );
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await NativeMonitoringBridge.start(deviceId: response.deviceId);
    }
  }

  Future<void> _resumeDjangoAndMonitoring(ChildProfile profile) async {
    final deviceId = await _storageService.getDeviceId();
    if (deviceId == null) return;
    await DjangoIntegrationService.registerAfterPairing(
      deviceId: deviceId,
      childProfile: profile,
    );
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await NativeMonitoringBridge.start(deviceId: deviceId);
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
  
  /// Ensure token is valid before API calls
  Future<void> ensureValidToken() async {
    final accessToken = await _storageService.getAccessToken();
    
    if (_shouldRefreshToken(accessToken)) {
      await refreshAccessToken();
    }
  }
  
  /// Refresh access token
  Future<void> refreshAccessToken() async {
    final refreshToken = await _storageService.getRefreshToken();
    final deviceId = await _storageService.getDeviceId();
    
    if (refreshToken == null || deviceId == null) {
      await logout();
      return;
    }
    
    try {
      final tokens = await _pairingService.refreshTokens(deviceId, refreshToken);

      // Persist BOTH tokens — the server rotates the refresh token on every
      // call, so keeping the old one would break the next refresh.
      await _storageService.saveAccessToken(tokens.accessToken);
      await _storageService.saveRefreshToken(tokens.refreshToken);

      notifyListeners();
    } catch (e) {
      // Only log out on a definitive auth rejection (expired/rotated refresh
      // token). A transient network error — e.g. the backend is briefly
      // unreachable right after the app reopens — must NOT wipe the session,
      // or we would force a needless re-pair and orphan the parent's rules.
      if (e is ApiError && e.statusCode == 401) {
        debugPrint('❌ Refresh rejected (401) — logging out: $e');
        await logout();
      } else {
        debugPrint('⚠️ Token refresh failed (transient, keeping session): $e');
      }
      rethrow;
    }
  }
  
  /// Logout and clear all data
  Future<void> logout() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await NativeMonitoringBridge.stop();
    }
    await _storageService.clearAll();
    
    _isAuthenticated = false;
    _childProfile = null;
    notifyListeners();
  }
}
