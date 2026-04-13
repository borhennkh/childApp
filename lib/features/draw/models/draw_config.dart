/// Determines the context in which [MagicDrawScreen] is opened.
///
/// Drives the top-bar subtitle now, and the AI integration path later.
/// Canvas logic in [MagicDrawScreen] is never touched when adding new modes.
enum DrawMode {
  /// No predefined task. The child draws freely.
  /// Future path: drawing → auto-detect subject → AI generation.
  freeExplore,

  /// The child has been given a specific drawing prompt (e.g. "Draw a cat").
  /// Future path: prompt + drawing → AI generation (no detection step).
  dailyTask,
}

/// Immutable configuration passed to [MagicDrawScreen] at construction time.
class DrawConfig {
  final DrawMode mode;

  /// Shown as the subtitle in the drawing screen's top bar when non-null.
  /// Only meaningful in [DrawMode.dailyTask].
  final String? taskPrompt;

  const DrawConfig._({required this.mode, this.taskPrompt});

  /// Free exploration — no task, no prompt.
  const DrawConfig.freeExplore()
      : mode = DrawMode.freeExplore,
        taskPrompt = null;

  /// Guided daily task. Supply [prompt] to show it in the top bar.
  const DrawConfig.dailyTask({String? prompt})
      : mode = DrawMode.dailyTask,
        taskPrompt = prompt;
}
