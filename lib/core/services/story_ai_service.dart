import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class StoryAiService {
  final String _baseUrl = 'http://10.0.2.2:3001';

  void _log(String message) {
    debugPrint('📖📖📖 CHILD STORY AI >>> $message');
  }

  /// Get active scene set for a child by hitting config endpoint then scene endpoint
  Future<Map<String, dynamic>?> fetchActiveSceneSet(String childId) async {
    _log('FETCH ACTIVE SCENE SET for $childId');

    try {
      // 1. Get latest config
      final configUrl = Uri.parse('$_baseUrl/config/latest/$childId');
      final configRes = await http.get(configUrl).timeout(const Duration(seconds: 10));
      
      if (configRes.statusCode != 200) {
        _log('No active config found or error: ${configRes.body}');
        return null;
      }
      
      final config = jsonDecode(configRes.body);
      final configId = config['id'];

      // 2. We either need to select or directly get active. The parent might not have triggered select.
      // Call select first just in case. If already selected, it might throw 400 but we can catch.
      final selectUrl = Uri.parse('$_baseUrl/scene/select/$configId');
      await http.post(selectUrl).timeout(const Duration(seconds: 10));

      // 3. Get active scene set
      final activeUrl = Uri.parse('$_baseUrl/scene/active/$configId');
      final activeRes = await http.get(activeUrl).timeout(const Duration(seconds: 10));

      if (activeRes.statusCode == 200) {
        final sceneSet = jsonDecode(activeRes.body);
        return {
          'configId': configId,
          'sceneSet': sceneSet,
        };
      }
      return null;
    } catch (e) {
      _log('❌ Error: $e');
      return null;
    }
  }

  /// Post child's reflection
  Future<bool> postReflection({
    required String childId,
    required String configId,
    required String sceneId,
    required String reflectionText,
  }) async {
    _log('POST REFLECTION for scene $sceneId');
    try {
      final url = Uri.parse('$_baseUrl/reflection');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'child_id': childId,
          'config_id': configId,
          'scene_id': sceneId,
          'reflection_text': reflectionText,
        }),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 201;
    } catch (e) {
      _log('❌ Error post reflection: $e');
      return false;
    }
  }

  /// Fetch library
  Future<List<dynamic>> fetchLibrary(String childId) async {
    try {
      final url = Uri.parse('$_baseUrl/story/library/$childId');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
    } catch (e) {
      _log('❌ Fetch library error: $e');
    }
    return [];
  }

  /// Fetch single story details
  Future<Map<String, dynamic>?> fetchStoryDetail(String storyId) async {
    try {
      final url = Uri.parse('$_baseUrl/story/$storyId');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {
      _log('❌ Fetch story detail error: $e');
    }
    return null;
  }
}
