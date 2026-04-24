import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/story_ai_service.dart';
import 'active_scene_screen.dart';

class StoryAiRouter extends StatefulWidget {
  const StoryAiRouter({super.key});

  @override
  State<StoryAiRouter> createState() => _StoryAiRouterState();
}

class _StoryAiRouterState extends State<StoryAiRouter> {
  final StoryAiService _storyAiService = StoryAiService();
  bool _isLoading = true;
  String? _childId;
  String? _configId;
  Map<String, dynamic>? _sceneSet;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Use addPostFrameCallback to access provider and load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSceneSet();
    });
  }

  Future<void> _loadSceneSet() async {
    final authService = context.read<AuthService>();
    final childId = authService.childProfile?.id ?? '';
    if (childId.isEmpty) {
      if (mounted) {
        setState(() {
          _errorMessage = "Child profile not found.";
          _isLoading = false;
        });
      }
      return;
    }

    final res = await _storyAiService.fetchActiveSceneSet(childId);
    if (!mounted) return;

    if (res != null) {
      setState(() {
        _childId = childId;
        _configId = res['configId'];
        _sceneSet = res['sceneSet'];
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = "No active adventure found today. Ask your parent to configure one!";
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF2D1B69),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 16),
              Text('Finding your adventure...', style: TextStyle(color: Colors.white, fontSize: 18))
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Story Time')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18),
            ),
          ),
        ),
      );
    }

    // Wrap the ActiveSceneScreen or pass the onFinished parameter somewhere if needed.
    // For now, after ActiveSceneScreen finishes, it goes to GeneratedStoryScreen.
    // That means the user stays in the AI flow. The onFinished might be neglected or passed through.
    return ActiveSceneScreen(
      childId: _childId!,
      configId: _configId!,
      sceneSet: _sceneSet!,
    );
  }
}
