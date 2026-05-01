import 'package:shared_preferences/shared_preferences.dart';

enum ActivityPhase { notStarted, inProgress, done }

class DailyProgress {
  final String? sessionId;
  final int currentBeat;
  final ActivityPhase readingPhase;
  final ActivityPhase drawingPhase;
  final ActivityPhase sportPhase;

  const DailyProgress({
    this.sessionId,
    this.currentBeat = 1,
    this.readingPhase = ActivityPhase.notStarted,
    this.drawingPhase = ActivityPhase.notStarted,
    this.sportPhase = ActivityPhase.notStarted,
  });
}

class DailyProgressService {
  static const _keyDate         = 'dp_date';
  static const _keySessionId    = 'dp_session_id';
  static const _keyCurrentBeat  = 'dp_current_beat';
  static const _keyReadingPhase = 'dp_reading_phase';
  static const _keyDrawingPhase = 'dp_drawing_phase';
  static const _keySportPhase   = 'dp_sport_phase';

  static const _allKeys = [
    _keyDate, _keySessionId, _keyCurrentBeat,
    _keyReadingPhase, _keyDrawingPhase, _keySportPhase,
  ];

  String get _today => DateTime.now().toIso8601String().substring(0, 10);

  Future<DailyProgress> load() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _today;
    if (prefs.getString(_keyDate) != today) {
      for (final k in _allKeys) {
        await prefs.remove(k);
      }
      await prefs.setString(_keyDate, today);
      return const DailyProgress();
    }
    return DailyProgress(
      sessionId:    prefs.getString(_keySessionId),
      currentBeat:  prefs.getInt(_keyCurrentBeat) ?? 1,
      readingPhase: _parsePhase(prefs.getString(_keyReadingPhase)),
      drawingPhase: _parsePhase(prefs.getString(_keyDrawingPhase)),
      sportPhase:   _parsePhase(prefs.getString(_keySportPhase)),
    );
  }

  ActivityPhase _parsePhase(String? s) => ActivityPhase.values.firstWhere(
    (p) => p.name == s,
    orElse: () => ActivityPhase.notStarted,
  );

  Future<void> markReadingInProgress(String sessionId, {int beat = 1}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDate, _today);
    await prefs.setString(_keySessionId, sessionId);
    await prefs.setInt(_keyCurrentBeat, beat);
    await prefs.setString(_keyReadingPhase, ActivityPhase.inProgress.name);
  }

  Future<void> markBeatRead(int beatNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyCurrentBeat, beatNumber);
  }

  Future<void> markReadingDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyReadingPhase, ActivityPhase.done.name);
  }

  Future<void> markDrawingDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDrawingPhase, ActivityPhase.done.name);
  }

  Future<void> markSportDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySportPhase, ActivityPhase.done.name);
  }

  /// Clears all progress so the child sees a fresh adventure.
  /// Called when the backend reports a new session the child hasn't started yet.
  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in _allKeys) {
      await prefs.remove(k);
    }
  }
}
