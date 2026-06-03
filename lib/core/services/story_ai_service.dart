import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../constants/app_constants.dart';

class StoryAiService {
  final String _baseUrl = AppConstants.storytellerBaseUrl;

  String get baseUrl => _baseUrl;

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

  /// Fetch the latest config object (all fields) for a child.
  Future<Map<String, dynamic>?> fetchConfig(String childId) async {
    try {
      final url = Uri.parse('$_baseUrl/config/latest/$childId');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      _log('❌ fetchConfig error: $e');
    }
    return null;
  }

  // ── Session API (5-beat co-authorship flow) ──────────────────────────────────

  /// Create a new story session. Returns immediately with status 'generating' —
  /// poll [getSessionStatus] until status is 'ready'.
  Future<Map<String, dynamic>?> createSession({
    required String configId,
    required String childId,
    required String theme,
    required List<dynamic> selectedSpecies,
    required int characterCount,
    required String valueFocus,
    required String ageGroup,
  }) async {
    _log('CREATE SESSION config=$configId child=$childId');
    try {
      final url = Uri.parse('$_baseUrl/sessions');
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'config_id': configId,
          'child_id': childId,
          'theme': theme,
          'selected_species': selectedSpecies,
          'character_count': characterCount,
          'value_focus': valueFocus,
          'age_group': ageGroup,
        }),
      ).timeout(const Duration(seconds: 15));
      if (res.statusCode == 201 || res.statusCode == 200) {
        return jsonDecode(res.body);
      }
      _log('❌ createSession ${res.statusCode}: ${res.body}');
    } catch (e) {
      _log('❌ createSession error: $e');
    }
    return null;
  }

  /// List a child's completed adventures for the library. Returns lightweight
  /// metadata only (no beats/images): { id, title, status, current_beat,
  /// created_at, completed_at }.
  Future<List<dynamic>> fetchCompletedSessions(String childId) async {
    try {
      final url =
          Uri.parse('$_baseUrl/sessions/by-child/$childId?status=completed');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
    } catch (e) {
      _log('❌ fetchCompletedSessions error: $e');
    }
    return [];
  }

  /// Get the latest session for a child (any status).
  Future<Map<String, dynamic>?> getLatestSession(String childId) async {
    try {
      final url = Uri.parse('$_baseUrl/sessions/latest-by-child/$childId');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        return body['session'] as Map<String, dynamic>?;
      }
    } catch (e) {
      _log('❌ getLatestSession error: $e');
    }
    return null;
  }

  /// Poll session status. Keep calling until status == 'ready'.
  Future<Map<String, dynamic>?> getSessionStatus(String sessionId) async {
    try {
      final url = Uri.parse('$_baseUrl/sessions/$sessionId');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      _log('❌ getSessionStatus error: $e');
    }
    return null;
  }

  /// Fetch one beat: narrative text + base64 scene image + choice prompt + options.
  Future<Map<String, dynamic>?> getBeat(String sessionId, int beatNumber) async {
    _log('GET BEAT $beatNumber session=$sessionId');
    try {
      final url = Uri.parse('$_baseUrl/sessions/$sessionId/beats/$beatNumber');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      _log('❌ getBeat error: $e');
    }
    return null;
  }

  /// Poll until the beat is fully complete (text + image, not still generating).
  /// Beats are only written to DB when complete, so this is mostly a safety net.
  Future<Map<String, dynamic>?> pollBeat(String sessionId, int beatNumber,
      {int maxWaitSeconds = 180}) async {
    final deadline = DateTime.now().add(Duration(seconds: maxWaitSeconds));
    while (DateTime.now().isBefore(deadline)) {
      await Future.delayed(const Duration(seconds: 2));
      final beat = await getBeat(sessionId, beatNumber);
      final isComplete = beat != null &&
          (beat['narrative_text'] as String? ?? '').isNotEmpty &&
          beat['image_status'] != 'generating';
      if (isComplete) return beat;
    }
    return null;
  }

  /// Submit child's choice for a beat. Returns { completed, next_beat }.
  Future<Map<String, dynamic>?> submitChoice(
    String sessionId,
    int beatNumber,
    String choice,
    int choiceIndex,
  ) async {
    _log('SUBMIT CHOICE beat=$beatNumber index=$choiceIndex choice=$choice');
    try {
      final url =
          Uri.parse('$_baseUrl/sessions/$sessionId/beats/$beatNumber/choice');
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'choice': choice, 'choice_index': choiceIndex}),
      ).timeout(const Duration(seconds: 30));
      if (res.statusCode == 200 || res.statusCode == 201) {
        return jsonDecode(res.body);
      }
    } catch (e) {
      _log('❌ submitChoice error: $e');
    }
    return null;
  }

  /// Submit child's drawing sketch → AI generates an image from it.
  /// Returns {generated_image_b64, image_status, drawing_task}.
  Future<Map<String, dynamic>?> submitDrawing({
    required String sessionId,
    required String sketchB64,
    String style = 'cartoon',
  }) async {
    _log('SUBMIT DRAWING session=$sessionId style=$style');
    try {
      final url = Uri.parse('$_baseUrl/sessions/$sessionId/drawing');
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'sketch_b64': sketchB64, 'style': style}),
      ).timeout(const Duration(minutes: 12));
      if (res.statusCode == 200 || res.statusCode == 201) {
        return jsonDecode(res.body);
      }
      _log('❌ submitDrawing ${res.statusCode}: ${res.body}');
    } catch (e) {
      _log('❌ submitDrawing error: $e');
    }
    return null;
  }

  /// Submit a free-mode sketch (no session) → AI captions and generates an image.
  /// Returns {generated_image_b64, image_status}.
  Future<Map<String, dynamic>?> submitFreeDrawing({
    required String sketchB64,
    String style = 'cartoon',
  }) async {
    _log('SUBMIT FREE DRAWING style=$style');
    try {
      final url = Uri.parse('$_baseUrl/sessions/free-drawing');
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'sketch_b64': sketchB64, 'style': style}),
      ).timeout(const Duration(minutes: 12));
      if (res.statusCode == 200 || res.statusCode == 201) {
        return jsonDecode(res.body);
      }
      _log('❌ submitFreeDrawing ${res.statusCode}: ${res.body}');
    } catch (e) {
      _log('❌ submitFreeDrawing error: $e');
    }
    return null;
  }

  /// Fetch world state — moral lessons and child choices for the completion screen.
  Future<Map<String, dynamic>?> getWorldState(String sessionId) async {
    try {
      final url = Uri.parse('$_baseUrl/sessions/$sessionId/world-state');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      _log('❌ getWorldState error: $e');
    }
    return null;
  }
}
