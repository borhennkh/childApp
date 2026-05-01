import 'package:flutter/material.dart';
import '../../../../core/services/story_ai_service.dart';
import 'generated_story_screen.dart';

class ActiveSceneScreen extends StatefulWidget {
  final String childId;
  final String configId;
  final Map<String, dynamic> sceneSet;

  const ActiveSceneScreen({
    super.key,
    required this.childId,
    required this.configId,
    required this.sceneSet,
  });

  @override
  State<ActiveSceneScreen> createState() => _ActiveSceneScreenState();
}

class _ActiveSceneScreenState extends State<ActiveSceneScreen> {
  final StoryAiService _storyAiService = StoryAiService();
  final TextEditingController _reflectionController = TextEditingController();
  int _currentIndex = 0;
  bool _isLoading = false;

  List<dynamic> get scenes => widget.sceneSet['scenes'] as List<dynamic>;

  Future<void> _submitReflection() async {
    if (_reflectionController.text.trim().isEmpty) return;

    setState(() => _isLoading = true);

    final currentScene = scenes[_currentIndex];
    final success = await _storyAiService.postReflection(
      childId: widget.childId,
      configId: widget.configId,
      sceneId: currentScene['id'],
      reflectionText: _reflectionController.text.trim(),
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to post reflection')),
      );
      setState(() => _isLoading = false);
      return;
    }

    _reflectionController.clear();
    
    if (_currentIndex < scenes.length - 1) {
      if (mounted) {
        setState(() {
          _currentIndex++;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() => _isLoading = false);
        // Navigate to loading/listening generated story
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GeneratedStoryScreen(
              childId: widget.childId,
              configId: widget.configId,
              sceneSetId: widget.sceneSet['id'],
            ),
          ),
        );
        if (result == true && mounted) {
          Navigator.pop(context, true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (scenes.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Story Time')),
        body: const Center(child: Text('No scenes available.')),
      );
    }

    final scene = scenes[_currentIndex];
    final folderPath = widget.sceneSet['folder_path'] ?? 'assets/scene_sets/';
    final imagePath = '${StoryAiService().baseUrl}/$folderPath${scene['image_filename']}';

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        title: Text('Scene ${_currentIndex + 1} of ${scenes.length}'),
        backgroundColor: const Color(0xFF7A5AF8),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))],
                      ),
                      clipBehavior: Clip.hardEdge,
                      // In development, handle broken network images gracefully
                      child: Image.network(
                        imagePath,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => Container(
                          color: Colors.grey[300],
                          child: const Center(
                            child: Icon(Icons.broken_image, size: 60, color: Colors.grey),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'What do you see? What do you think is happening?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2D1B69)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _reflectionController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Type your thoughts here...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _submitReflection,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7A5AF8),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: Text(
                      _currentIndex < scenes.length - 1 ? 'Next Scene ➡️' : 'Create My Story 🚀',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  )
                ],
              ),
            ),
    );
  }
}
