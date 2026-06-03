import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/services/story_ai_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/story_shared_widgets.dart';

class StoryLibraryRouter extends StatelessWidget {
  const StoryLibraryRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final childId = context.read<AuthService>().childProfile?.id ?? '';
    return LibraryScreen(childId: childId);
  }
}

// ── Library screen ─────────────────────────────────────────────────────────────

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
    // Merge two sources into one library: legacy "classic" stories
    // (generated_stories) and completed "adventure" sessions (story_sessions).
    final results = await Future.wait([
      _storyAiService.fetchLibrary(widget.childId),
      _storyAiService.fetchCompletedSessions(widget.childId),
    ]);

    final classic = results[0]
        .map<Map<String, dynamic>>((s) => {
              'id': s['id'],
              'title': s['story_title'] ?? 'Untitled',
              'created_at': s['created_at'],
              'kind': 'classic',
            })
        .toList();

    final adventures = results[1]
        .map<Map<String, dynamic>>((s) => {
              'id': s['id'],
              'title': s['title'] ?? 'My Adventure',
              'created_at': s['created_at'],
              'kind': 'adventure',
            })
        .toList();

    // created_at is ISO-8601, so lexicographic sort == chronological (newest first).
    final merged = [...classic, ...adventures]
      ..sort((a, b) => (b['created_at']?.toString() ?? '')
          .compareTo(a['created_at']?.toString() ?? ''));

    if (mounted) {
      setState(() {
        _stories = merged;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeepest,
      body: StoryBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const StoryStarField(count: 14),
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 90,
                  backgroundColor: AppTheme.bgDeepest,
                  foregroundColor: Colors.white,
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      '✨ My Stories',
                      style: GoogleFonts.nunito(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    centerTitle: false,
                    titlePadding: const EdgeInsets.only(left: 56, bottom: 14),
                  ),
                ),
                if (_isLoading)
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _ShimmerCard(index: i),
                      childCount: 4,
                    ),
                  )
                else if (_stories.isEmpty)
                  SliverFillRemaining(child: _buildEmptyState())
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, index) => _StoryCard(
                          story: _stories[index],
                          index: index,
                          onTap: () {
                            final entry = _stories[index];
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => entry['kind'] == 'adventure'
                                    ? AdventureViewerScreen(
                                        sessionId: entry['id'],
                                        title: entry['title'] as String? ??
                                            'My Adventure',
                                      )
                                    : LibraryViewerScreen(
                                        storyId: entry['id'],
                                      ),
                              ),
                            );
                          },
                        ),
                        childCount: _stories.length,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_stories, color: AppTheme.ctaAmber, size: 80),
          const SizedBox(height: 24),
          Text(
            'Your first story awaits!',
            style: GoogleFonts.nunito(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Start an adventure and come\nback to read it again.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 15,
              color: AppTheme.white60,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          StoryGoldButton(
            label: 'Back to Hub',
            fontSize: 16,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

// ── Story card ─────────────────────────────────────────────────────────────────

class _StoryCard extends StatelessWidget {
  final dynamic story;
  final int index;
  final VoidCallback onTap;

  const _StoryCard({
    required this.story,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final title =
        (story['title'] ?? story['story_title']) as String? ?? 'Untitled';
    final rawDate = story['created_at']?.toString() ?? '';
    final date = rawDate.contains('T') ? rawDate.split('T').first : rawDate;
    final isAdventure = story['kind'] == 'adventure';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + index * 80),
      curve: Curves.easeOut,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 24),
          child: child,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: GestureDetector(
          onTap: onTap,
          child: StoryGlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Thumbnail placeholder
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  child: Container(
                    height: 96,
                    decoration: AppTheme.skyBackground,
                    child: Stack(
                      children: [
                        Center(
                          child: Icon(
                            isAdventure ? Icons.explore : Icons.auto_stories,
                            color: AppTheme.white60,
                            size: 40,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              isAdventure ? 'Adventure' : 'Story',
                              style: GoogleFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Text info
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: GoogleFonts.nunito(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              date,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppTheme.white60,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppTheme.accentAmber,
                        size: 28,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Shimmer placeholder card ───────────────────────────────────────────────────

class _ShimmerCard extends StatefulWidget {
  final int index;
  const _ShimmerCard({required this.index});

  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, __) => StoryGlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                child: Container(
                  height: 96,
                  color: AppTheme.white08.withValues(
                    alpha: 0.06 + 0.06 * _anim.value,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 16,
                      width: 180,
                      decoration: BoxDecoration(
                        color: AppTheme.white25.withValues(
                          alpha: 0.2 + 0.15 * _anim.value,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 100,
                      decoration: BoxDecoration(
                        color: AppTheme.white08.withValues(
                          alpha: 0.12 + 0.1 * _anim.value,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Library viewer ─────────────────────────────────────────────────────────────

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
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.bgDeepest,
        body: StoryBackground(
          child: const Center(
            child: CircularProgressIndicator(color: AppTheme.ctaAmber),
          ),
        ),
      );
    }

    if (_storyData == null) {
      return Scaffold(
        backgroundColor: AppTheme.bgDeepest,
        body: StoryBackground(
          child: Center(
            child: Text(
              'Could not load this story.',
              style: GoogleFonts.nunito(fontSize: 18, color: Colors.white),
            ),
          ),
        ),
      );
    }

    final title = _storyData!['story_title'] as String? ?? 'Story';
    final content = _storyData!['story_content'];
    final sections = content['sections'] as List<dynamic>;
    final scenes = (_storyData!['scene_set']?['scenes'] as List<dynamic>?) ?? [];
    final folderPath = _storyData!['scene_set']?['folder_path'] ?? 'assets/scene_sets/';

    return Scaffold(
      backgroundColor: AppTheme.bgDeepest,
      body: StoryBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const StoryStarField(count: 12),
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: AppTheme.bgDeepest,
                  foregroundColor: Colors.white,
                  title: Text(
                    title,
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, index) {
                        final section = sections[index];
                        final scene =
                            index < scenes.length ? scenes[index] : null;
                        final imagePath = scene != null
                            ? '${_storyAiService.baseUrl}/$folderPath${scene['image_filename']}'
                            : null;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: StoryGlassCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (imagePath != null)
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(24),
                                    ),
                                    child: Image.network(
                                      imagePath,
                                      height: 220,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        height: 160,
                                        decoration: AppTheme.skyBackground,
                                        child: const Center(
                                          child: Icon(
                                            Icons.auto_stories,
                                            color: AppTheme.white60,
                                            size: 48,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        section['section_title'] ??
                                            'Section ${index + 1}',
                                        style: GoogleFonts.nunito(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        section['narrative'] ?? '',
                                        style: AppTheme.storyBodyStyle,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      childCount: sections.length,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Adventure viewer ─────────────────────────────────────────────────────────
//
// Replays a completed 5-beat adventure session. Fetches the beats the child
// actually walked (the orchestrator's getBeat resolves each beat along the
// session's choice_path) and renders them as a linear read-back, with the
// choice the child made shown between beats.

class AdventureViewerScreen extends StatefulWidget {
  final String sessionId;
  final String title;
  const AdventureViewerScreen({
    super.key,
    required this.sessionId,
    required this.title,
  });

  @override
  State<AdventureViewerScreen> createState() => _AdventureViewerScreenState();
}

class _AdventureViewerScreenState extends State<AdventureViewerScreen> {
  final StoryAiService _storyAiService = StoryAiService();
  List<Map<String, dynamic>> _beats = [];
  final Map<int, Uint8List> _images = {}; // beat_number -> decoded image
  String _choicePath = '';
  bool _isLoading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _loadAdventure();
  }

  Future<void> _loadAdventure() async {
    final session = await _storyAiService.getSessionStatus(widget.sessionId);
    if (session == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = true;
        });
      }
      return;
    }

    _choicePath = session['choice_path'] as String? ?? '';
    final lastBeat = (session['current_beat'] as int?) ?? 5;

    // Fetch every walked beat in parallel.
    final beats = await Future.wait([
      for (var n = 1; n <= lastBeat; n++) _storyAiService.getBeat(widget.sessionId, n),
    ]);

    final loaded = <Map<String, dynamic>>[];
    for (final b in beats) {
      if (b != null) loaded.add(b);
    }
    loaded.sort((a, b) =>
        (a['beat_number'] as int? ?? 0).compareTo(b['beat_number'] as int? ?? 0));

    if (mounted) {
      setState(() {
        _beats = loaded;
        _isLoading = false;
        _error = loaded.isEmpty;
      });
    }

    // Decode images off the main thread, updating as each finishes.
    for (final beat in loaded) {
      final num = beat['beat_number'] as int? ?? 0;
      final b64 = beat['scene_image_b64'] as String?;
      if (b64 == null || b64.isEmpty) continue;
      try {
        final bytes = await compute(base64Decode, b64);
        if (mounted) setState(() => _images[num] = bytes);
      } catch (_) {}
    }
  }

  /// What the child chose at this beat, derived from the session's choice_path
  /// (char N-1 = the option index chosen on beat N). Falls back to the beat's
  /// own recorded choice if the path is unavailable.
  String? _choiceForBeat(Map<String, dynamic> beat) {
    final beatNumber = beat['beat_number'] as int? ?? 0;
    final options = List<String>.from(beat['choice_options'] ?? []);
    if (beatNumber >= 1 && beatNumber <= _choicePath.length) {
      final idx = int.tryParse(_choicePath[beatNumber - 1]);
      if (idx != null && idx >= 0 && idx < options.length) return options[idx];
    }
    final made = beat['choice_made'] as String?;
    return (made != null && made.isNotEmpty) ? made : null;
  }

  static const _beatLabels = {
    'encounter': 'The Meeting',
    'obstacle': 'The Challenge',
    'choice': 'The Decision',
    'consequence': 'What Happened',
    'resolution': 'The Ending',
  };

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.bgDeepest,
        body: StoryBackground(
          child: const Center(
            child: CircularProgressIndicator(color: AppTheme.ctaAmber),
          ),
        ),
      );
    }

    if (_error || _beats.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.bgDeepest,
        body: StoryBackground(
          child: Center(
            child: Text(
              'Could not load this adventure.',
              style: GoogleFonts.nunito(fontSize: 18, color: Colors.white),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bgDeepest,
      body: StoryBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const StoryStarField(count: 12),
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: AppTheme.bgDeepest,
                  foregroundColor: Colors.white,
                  title: Text(
                    widget.title,
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, index) {
                        final beat = _beats[index];
                        final beatNumber = beat['beat_number'] as int? ?? index + 1;
                        final beatType = beat['beat_type'] as String? ?? '';
                        final imageBytes = _images[beatNumber];
                        final chosen = _choiceForBeat(beat);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: StoryGlassCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(24),
                                  ),
                                  child: imageBytes != null
                                      ? Image.memory(
                                          imageBytes,
                                          height: 220,
                                          fit: BoxFit.cover,
                                        )
                                      : Container(
                                          height: 160,
                                          decoration: AppTheme.skyBackground,
                                          child: const Center(
                                            child: Icon(
                                              Icons.auto_stories,
                                              color: AppTheme.white60,
                                              size: 48,
                                            ),
                                          ),
                                        ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _beatLabels[beatType] ??
                                            'Part $beatNumber',
                                        style: GoogleFonts.nunito(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        beat['narrative_text'] as String? ?? '',
                                        style: AppTheme.storyBodyStyle,
                                      ),
                                      if (chosen != null) ...[
                                        const SizedBox(height: 16),
                                        _ChosenChoiceRow(text: chosen),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      childCount: _beats.length,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── "You chose…" row shown beneath a beat in the adventure read-back ──────────

class _ChosenChoiceRow extends StatelessWidget {
  final String text;
  const _ChosenChoiceRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.white08,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.white25),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('★', style: TextStyle(color: AppTheme.ctaGold, fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You chose',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.white60,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
