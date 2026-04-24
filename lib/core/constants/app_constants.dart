class AppConstants {
  // API Configuration
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  /// Django monitoring API (parental control commands, usage, reports).
  /// Run: `python manage.py runserver 0.0.0.0:8000`
  static const String djangoBaseUrl = String.fromEnvironment(
    'DJANGO_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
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
