import 'package:dio/dio.dart';
import '../constants/app_constants.dart';
import 'api_interceptor.dart';

class DioClient {
  static late Dio _dio;
  static bool _initialized = false;
  
  static void initialize() {
    if (_initialized) return;
    
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        validateStatus: (status) {
          // Accept all status codes to handle them in interceptor
          return status != null && status < 500;
        },
      ),
    );
    
    // Add interceptors
    _dio.interceptors.add(AuthInterceptor());
    _dio.interceptors.add(LoggingInterceptor());
    
    _initialized = true;
  }
  
  static Dio get instance {
    if (!_initialized) {
      throw StateError('DioClient not initialized. Call DioClient.initialize() first.');
    }
    return _dio;
  }
}
