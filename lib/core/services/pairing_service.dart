import 'package:dio/dio.dart';
import '../api/dio_client.dart';
import '../api/api_endpoints.dart';
import '../models/pairing_response.dart';
import '../models/api_error.dart';

class PairingService {
  final Dio _dio = DioClient.instance;
  
  /// Complete device pairing with 6-digit code
  /// Returns PairingResponse on success, throws ApiError on failure
  Future<PairingResponse> completePairing({
    required String code,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.completePairing,
        data: {
          'code': code,
        },
      );
      
      if (response.statusCode == 200) {
        return PairingResponse.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw ApiError.fromJson(response.data as Map<String, dynamic>);
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw ApiError.fromJson(e.response!.data as Map<String, dynamic>);
      } else {
        throw ApiError(
          statusCode: 0,
          message: 'Network error. Please check your internet connection.',
          code: 'NETWORK_ERROR',
        );
      }
    }
  }
  
  /// Refresh device tokens
  Future<String> refreshTokens(String deviceId, String refreshToken) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.refreshToken,
        data: {
          'deviceId': deviceId,
          'refreshToken': refreshToken,
        },
      );
      
      if (response.statusCode == 200) {
        return response.data['accessToken'] as String;
      } else {
        throw ApiError.fromJson(response.data as Map<String, dynamic>);
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw ApiError.fromJson(e.response!.data as Map<String, dynamic>);
      } else {
        throw ApiError(
          statusCode: 0,
          message: 'Network error. Please check your internet connection.',
          code: 'NETWORK_ERROR',
        );
      }
    }
  }
}
