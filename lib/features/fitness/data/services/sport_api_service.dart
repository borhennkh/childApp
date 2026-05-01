import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../../core/constants/app_constants.dart';
import '../models/sport_models.dart';

class SportApiService {
  static const _baseUrl = AppConstants.storytellerBaseUrl;

  void _log(String msg) => debugPrint('🏋️ SPORT >>> $msg');

  Future<DailyExerciseResponse?> getDailyExercise(
    String childId, {
    String? sessionId,
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl/sport/daily/$childId').replace(
        queryParameters: sessionId != null ? {'session_id': sessionId} : null,
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return DailyExerciseResponse.fromJson(
            jsonDecode(res.body) as Map<String, dynamic>);
      }
      _log('getDailyExercise error ${res.statusCode}: ${res.body}');
      return null;
    } catch (e) {
      _log('getDailyExercise exception: $e');
      return null;
    }
  }

  Future<SportCompletionResult?> completeSession({
    required String childId,
    required String exerciseId,
    required int actualReps,
    required int targetReps,
    String? storySessionId,
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl/sport/sessions');
      final body = {
        'child_id': childId,
        'exercise_id': exerciseId,
        'actual_reps': actualReps,
        'target_reps': targetReps,
        if (storySessionId != null) 'story_session_id': storySessionId,
      };
      final res = await http
          .post(uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(body))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200 || res.statusCode == 201) {
        return SportCompletionResult.fromJson(
            jsonDecode(res.body) as Map<String, dynamic>);
      }
      _log('completeSession error ${res.statusCode}: ${res.body}');
      return null;
    } catch (e) {
      _log('completeSession exception: $e');
      return null;
    }
  }

  Future<SportProfileData?> getProfile(String childId) async {
    try {
      final uri = Uri.parse('$_baseUrl/sport/profile/$childId');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return SportProfileData.fromJson(
            jsonDecode(res.body) as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      _log('getProfile exception: $e');
      return null;
    }
  }
}
