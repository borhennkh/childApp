import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/services/story_ai_service.dart';

class GeneratedStoryScreen extends StatefulWidget {
  final String childId;
  final String configId;
  final String sceneSetId;

  const GeneratedStoryScreen({
    super.key,
    required this.childId,
    required this.configId,
    required this.sceneSetId,
  });

  @override
  State<GeneratedStoryScreen> createState() => _GeneratedStoryScreenState();
}

class _GeneratedStoryScreenState extends State<GeneratedStoryScreen> {
  final StoryAiService _storyAiService = StoryAiService();
  bool _isGenerating = true;
  String? _storyId;
  Map<String, dynamic>? _storyData;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startPollingForStory();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startPollingForStory() {
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      // Fetch library and check most recent
      final library = await _storyAiService.fetchLibrary(widget.childId);
      if (library.isNotEmpty) {
        // Just take the first one assuming it's ours if generated recently
        // In a perfect system, we'd add config_id to the library query
        final latestStoryId = library.first['id'];
        
        final details = await _storyAiService.fetchStoryDetail(latestStoryId);
        if (details != null && details['config_id'] == widget.configId) {
          timer.cancel();
          if (mounted) {
            setState(() {
              _isGenerating = false;
              _storyId = latestStoryId;
              _storyData = details;
            });
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isGenerating) {
      return Scaffold(
        backgroundColor: const Color(0xFF2D1B69),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.white),
              const SizedBox(height: 20),
              const Text(
                'The magical AI is writing your story...',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ],
          ),
        ),
      );
    }

    if (_storyData == null) {
      return const Scaffold(body: Center(child: Text('Error loading story.')));
    }

    final title = _storyData!['story_title'];
    final content = _storyData!['story_content'];
    final scenes = _storyData!['scene_set']['scenes'] as List<dynamic>;
    final folderPath = _storyData!['scene_set']['folder_path'] ?? 'assets/scene_sets/';

    final sections = content['sections'] as List<dynamic>;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xFF7A5AF8),
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: sections.length + 1,
        itemBuilder: (context, index) {
          if (index == sections.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7A5AF8),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: const Text('Next Activity 🚀', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            );
          }

          final section = sections[index];
          // attempt to match scene order or just use index since AI generated for each scene
          final scene = index < scenes.length ? scenes[index] : null;
          final imagePath = scene != null ? '${StoryAiService().baseUrl}/$folderPath${scene['image_filename']}' : null;

          return Card(
            elevation: 4,
            margin: const EdgeInsets.only(bottom: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (imagePath != null)
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    child: Image.network(
                      imagePath,
                      height: 250,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(height: 200, color: Colors.grey[300]),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section['section_title'] ?? 'Section ${index + 1}',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF2D1B69)),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        section['narrative'] ?? '',
                        style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.black87),
                      ),
                    ],
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}
