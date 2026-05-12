class ApiError {
  final int statusCode;
  final String message;
  final String? code;
  
  const ApiError({
    required this.statusCode,
    required this.message,
    this.code,
  });
  
  factory ApiError.fromJson(Map<String, dynamic> json) {
    return ApiError(
      statusCode: json['statusCode'] as int? ?? 500,
      message: _extractMessage(json),
      code: json['code'] as String?,
    );
  }
  
  static String _extractMessage(Map<String, dynamic> json) {
    final message = json['message'];
    if (message is String) return message;
    if (message is List) return (message as List).join(', ');
    return 'An error occurred';
  }
  
  String get userFriendlyMessage {
    switch (code) {
      case 'PAIRING_CODE_EXPIRED':
        return 'This code has expired. Please ask your parent for a new code.';
      case 'PAIRING_CODE_INVALID':
        return 'Invalid or already used code. Please ask your parent for a new code.';
      case 'INVALID_REFRESH_TOKEN':
        return 'Your session has expired. Please pair your device again.';
      case 'CHILD_NOT_FOUND':
        return 'An error occurred. Please try pairing again.';
      case 'DEVICE_REVOKED':
        return 'This device has been removed by your parent.';
      default:
        // Fallback based on HTTP status code if error code is missing/unknown
        if (statusCode == 400) {
          return 'Invalid code. Please check the code and try again.';
        }
        if (statusCode == 410) {
          return 'This code has expired. Please ask your parent for a new code.';
        }
        return message;
    }
  }
}
