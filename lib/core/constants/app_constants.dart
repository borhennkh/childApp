class AppConstants {
  // API Configuration — all traffic goes through the Nginx API gateway over
  // HTTPS (:443), which routes by URL prefix to the backend microservices.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://192.168.1.154/api/core',
  );

  static const String djangoBaseUrl = String.fromEnvironment(
    'DJANGO_BASE_URL',
    defaultValue: 'https://192.168.1.154/api/monitoring',
  );

  static const String storytellerBaseUrl = String.fromEnvironment(
    'STORYTELLER_BASE_URL',
    defaultValue: 'https://192.168.1.154/api/storyteller',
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
