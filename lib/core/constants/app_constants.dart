class AppConstants {
  // API Configuration
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.100.37:3000',
  );
  
  // Storage Keys
  static const String accessTokenKey = 'device_access_token';
  static const String refreshTokenKey = 'device_refresh_token';
  static const String deviceIdKey = 'device_id';
  static const String childProfileKey = 'child_profile';
  static const String onboardingCompleteKey = 'onboarding_complete';
  
  // Pairing
  static const int pairingCodeLength = 6;
  static const Duration pairingRequestTimeout = Duration(seconds: 30);
  
  // Token Refresh
  static const Duration tokenRefreshThreshold = Duration(minutes: 5);
}
