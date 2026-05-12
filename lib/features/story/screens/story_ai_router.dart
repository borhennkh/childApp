import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/daily_progress_service.dart';
import '../../../../core/services/story_ai_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/story_shared_widgets.dart';
import 'beat_screen.dart';

class StoryAiRouter extends StatefulWidget {
  const StoryAiRouter({super.key});

  @override
  State<StoryAiRouter> createState() => _StoryAiRouterState();
}

class _StoryAiRouterState extends State<StoryAiRouter>
    with TickerProviderStateMixin {
  final StoryAiService _service = StoryAiService();

  String _loadingMessage = 'Finding your adventure...';
  String? _errorMessage;
  String? _sessionId;
  Timer? _pollTimer;
  int _pollCount = 0;

  late AnimationController _orbCtrl;
  late Animation<double> _orbScale;
  late AnimationController _progressCtrl;

  static const _pollingMessages = [
    'Gathering the characters...',
    'Crafting your story...',
    'Painting the scenes...',
    'Adding a sprinkle of magic...',
    'Almost ready...',
  ];

  @override
  void initState() {
    super.initState();
    _orbCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _orbScale = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _orbCtrl, curve: Curves.easeInOut),
    );
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 90),
    )..forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _orbCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final childId = context.read<AuthService>().childProfile?.id ?? '';
    if (childId.isEmpty) {
      _setError('Child profile not found.');
      return;
    }

    // If the child already finished reading today, pop back immediately.
    final progress = await DailyProgressService().load();
    if (progress.readingPhase == ActivityPhase.done) {
      if (mounted) Navigator.pop(context);
      return;
    }

    _setMessage('Finding your adventure...');
    final config = await _service.fetchConfig(childId);
    if (config == null) {
      _setError('No adventure set up for today.\nAsk your parent to configure one!');
      return;
    }

    final existing = await _service.getLatestSession(childId);
    final existingStatus = existing?['status'] as String?;
    if (existing != null &&
        (existingStatus == 'ready' ||
            existingStatus == 'generating' ||
            existingStatus == 'in_progress')) {
      _sessionId = existing['session_id'] as String;

      if (existingStatus == 'ready' || existingStatus == 'in_progress') {
        // Session is either freshly ready or the child already started reading.
        // Fetch full session details to get the title, then jump to the right beat.
        final status = await _service.getSessionStatus(_sessionId!);
        final storyTitle = status?['title'] as String? ?? 'Your Story';
        final savedBeat = (progress.sessionId == _sessionId && progress.currentBeat > 0)
            ? progress.currentBeat
            : 1;
        await _navigateToBeat(
          sessionId:  _sessionId!,
          beatNumber: savedBeat,
          storyTitle: storyTitle,
        );
        return;
      }

      // Still generating — fall through to polling.
      _startPolling();
      return;
    }

    _setMessage('Starting your story...');
    final sessionRes = await _service.createSession(
      configId: config['id'],
      childId: childId,
      theme: config['active_theme'] ?? 'fantasy',
      selectedSpecies: List<dynamic>.from(config['selected_species'] ?? []),
      characterCount: (config['character_count'] as num?)?.toInt() ?? 2,
      valueFocus: config['value_focus'] ?? 'courage',
      ageGroup: config['age_group'] ?? '7-9',
    );

    if (sessionRes == null) {
      _setError('Could not start your adventure.\nPlease try again.');
      return;
    }

    _sessionId = sessionRes['session_id'];
    _startPolling();
  }

  Future<void> _navigateToBeat({
    required String sessionId,
    required int beatNumber,
    required String storyTitle,
  }) async {
    _setMessage('Loading your story...');
    final beat = await _service.getBeat(sessionId, beatNumber);
    if (!mounted) return;
    if (beat == null) {
      _setError('Could not load your story.\nPlease try again.');
      return;
    }
    await DailyProgressService().markReadingInProgress(sessionId, beat: beatNumber);
    if (!mounted) return;
    final result = await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BeatScreen(
          sessionId:   sessionId,
          initialBeat: beat,
          storyTitle:  storyTitle,
        ),
      ),
    );
    if (result == true && mounted) Navigator.pop(context, true);
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _pollCount++;
      final msgIdx = (_pollCount ~/ 2).clamp(0, _pollingMessages.length - 1);
      _setMessage(_pollingMessages[msgIdx]);

      final status = await _service.getSessionStatus(_sessionId!);
      if (status == null) return;

      if (status['status'] == 'ready') {
        timer.cancel();
        final storyTitle = status['title'] as String? ?? 'Your Story';
        await _navigateToBeat(sessionId: _sessionId!, beatNumber: 1, storyTitle: storyTitle);
      } else if (status['status'] == 'error') {
        timer.cancel();
        _setError('Something went wrong.\nPlease go back and try again.');
      }
    });
  }

  void _setMessage(String msg) {
    if (mounted) setState(() => _loadingMessage = msg);
  }

  void _setError(String msg) {
    if (mounted) setState(() => _errorMessage = msg);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeepest,
      body: StoryBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const StoryStarField(),
            _errorMessage != null ? _buildError() : _buildLoading(),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Pulsing gold orb
            ScaleTransition(
              scale: _orbScale,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: AppTheme.ctaGradientColors,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.ctaAmber.withValues(alpha: 0.5),
                      blurRadius: 36,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.auto_stories,
                  color: Color(0xFF1A1040),
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: 44),

            // Animated loading message
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.2),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
                  child: child,
                ),
              ),
              child: Text(
                _loadingMessage,
                key: ValueKey(_loadingMessage),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 56),
              child: AnimatedBuilder(
                animation: _progressCtrl,
                builder: (_, __) => ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _progressCtrl.value,
                    minHeight: 4,
                    backgroundColor: AppTheme.white08,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppTheme.ctaAmber),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            Text(
              'This takes a couple of minutes\nthe first time.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppTheme.white60,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.auto_stories, color: AppTheme.accentAmber, size: 72),
              const SizedBox(height: 24),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 18,
                  color: Colors.white,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 36),
              StoryGoldButton(
                label: 'Go Back',
                fontSize: 18,
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
