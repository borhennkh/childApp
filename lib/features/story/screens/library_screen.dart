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
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => LibraryViewerScreen(
                                storyId: _stories[index]['id'],
                              ),
                            ),
                          ),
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
    final title = story['story_title'] as String? ?? 'Untitled';
    final rawDate = story['created_at']?.toString() ?? '';
    final date = rawDate.contains('T') ? rawDate.split('T').first : rawDate;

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
                    child: Center(
                      child: Icon(
                        Icons.auto_stories,
                        color: AppTheme.white60,
                        size: 40,
                      ),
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
