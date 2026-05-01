/// Determines the context in which [MagicDrawScreen] is opened.
enum DrawMode {
  /// No predefined task. The child draws freely.
  freeExplore,

  /// The child has been given a specific drawing prompt (e.g. "Draw a cat").
  dailyTask,
}

/// Immutable configuration passed to [MagicDrawScreen] at construction time.
class DrawConfig {
  final DrawMode mode;

  /// Shown as the subtitle in the drawing screen's top bar when non-null.
  final String? taskPrompt;

  /// Session ID used to upload the finished sketch and generate an AI image.
  /// Null when the drawing is unrelated to a story session (freeExplore).
  final String? sessionId;

  const DrawConfig._({required this.mode, this.taskPrompt, this.sessionId});

  const DrawConfig.freeExplore()
      : mode = DrawMode.freeExplore,
        taskPrompt = null,
        sessionId = null;

  const DrawConfig.dailyTask({String? prompt, String? sessionId})
      : mode = DrawMode.dailyTask,
        taskPrompt = prompt,
        sessionId = sessionId;
}
