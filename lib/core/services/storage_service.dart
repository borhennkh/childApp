import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/child_profile.dart';
import '../constants/app_constants.dart';

class StorageService {
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  
  // ── Secure Storage (Tokens) ─────────────────────────────────────────────
  
  Future<void> saveAccessToken(String token) async {
    await _secureStorage.write(
      key: AppConstants.accessTokenKey,
      value: token,
    );
  }
  
  Future<String?> getAccessToken() async {
    return await _secureStorage.read(key: AppConstants.accessTokenKey);
  }
  
  Future<void> saveRefreshToken(String token) async {
    await _secureStorage.write(
      key: AppConstants.refreshTokenKey,
      value: token,
    );
  }
  
  Future<String?> getRefreshToken() async {
    return await _secureStorage.read(key: AppConstants.refreshTokenKey);
  }
  
  Future<void> deleteTokens() async {
    await _secureStorage.delete(key: AppConstants.accessTokenKey);
    await _secureStorage.delete(key: AppConstants.refreshTokenKey);
  }
  
  // ── Shared Preferences (Child Profile & Settings) ───────────────────────
  
  Future<void> saveDeviceId(String deviceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.deviceIdKey, deviceId);
  }
  
  Future<String?> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.deviceIdKey);
  }
  
  Future<void> saveChildProfile(ChildProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(profile.toJson());
    await prefs.setString(AppConstants.childProfileKey, json);
  }
  
  Future<ChildProfile?> getChildProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(AppConstants.childProfileKey);
    if (json == null) return null;
    
    try {
      final Map<String, dynamic> map = jsonDecode(json);
      return ChildProfile.fromJson(map);
    } catch (e) {
      return null;
    }
  }
  
  Future<void> deleteChildProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.childProfileKey);
    await prefs.remove(AppConstants.deviceIdKey);
  }
  
  // ── Clear All Data ────────────────────────────────────────────────────────
  
  Future<void> clearAll() async {
    await _secureStorage.deleteAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
