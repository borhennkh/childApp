import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/services/story_ai_service.dart';
import '../../../../core/services/auth_service.dart';
import 'generated_story_screen.dart';

class StoryLibraryRouter extends StatelessWidget {
  const StoryLibraryRouter({super.key});

  @override
  Widget build(BuildContext context) {
    // ChildApp puts AuthService near the root or it's accessible via context or we can just fetch via a fresh instance since it reads from storage. 
    // Wait, AuthService in childApp uses ChangeNotifier, so it's probably provided.
    final authService = context.read<AuthService>();
    final childId = authService.childProfile?.id ?? '';
    
    return LibraryScreen(childId: childId);
  }
}

class LibraryScreen extends StatefulWidget {
  final String childId;

  const LibraryScreen({super.key, required this.childId});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final StoryAiService _storyAiService = StoryAiService();
  List<dynamic> _stories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLibrary();
  }

  Future<void> _loadLibrary() async {
    final stories = await _storyAiService.fetchLibrary(widget.childId);
    if (mounted) {
      setState(() {
        _stories = stories;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Story Library')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _stories.isEmpty
              ? const Center(child: Text('No stories yet!'))
              : ListView.builder(
                  itemCount: _stories.length,
                  itemBuilder: (context, index) {
                    final story = _stories[index];
                    return ListTile(
                      leading: const Icon(Icons.book, size: 40, color: Color(0xFF7A5AF8)),
                      title: Text(story['story_title']),
                      subtitle: Text(story['created_at'].toString().split('T').first),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        // Normally we'd navigate to a detail viewer or GeneratedStoryScreen could handle it.
                        // For GeneratedStoryScreen we need configId, so we just pass dummy or read from story.
                        // Or we can create an extension of GeneratedStoryScreen that takes storyId and avoids polling.
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LibraryViewerScreen(storyId: story['id']),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }
}

class LibraryViewerScreen extends StatefulWidget {
  final String storyId;
  const LibraryViewerScreen({super.key, required this.storyId});

  @override
  State<LibraryViewerScreen> createState() => _LibraryViewerScreenState();
}

class _LibraryViewerScreenState extends State<LibraryViewerScreen> {
  final StoryAiService _storyAiService = StoryAiService();
  Map<String, dynamic>? _storyData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStory();
  }

  Future<void> _loadStory() async {
    final details = await _storyAiService.fetchStoryDetail(widget.storyId);
    if (mounted) {
      setState(() {
        _storyData = details;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_storyData == null) return const Scaffold(body: Center(child: Text('Error loading story.')));

    final title = _storyData!['story_title'];
    final content = _storyData!['story_content'];
    final sections = content['sections'] as List<dynamic>;
    final scenes = _storyData!['scene_set']['scenes'] as List<dynamic>;
    final folderPath = _storyData!['scene_set']['folder_path'] ?? 'assets/scene_sets/';

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xFF7A5AF8),
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: sections.length,
        itemBuilder: (context, index) {
          final section = sections[index];
          final scene = index < scenes.length ? scenes[index] : null;
          final imagePath = scene != null ? 'http://10.0.2.2:3001/$folderPath${scene['image_filename']}' : null;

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
