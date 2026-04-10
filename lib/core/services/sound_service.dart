import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Two-player sound service:
///  - [playSfx] → dedicated player for short one-shot effects (whoosh).
///  - [play]    → main player for sequential sounds (tick countdown).
///
/// Audio focus is disabled globally so the two players never compete
/// for Android's audio focus and neither gets paused by the other.
class SoundService {
  SoundService._() {
    // Disable Android audio focus management — game SFX does not need it
    // and two players requesting focus simultaneously causes one to be paused.
    AudioPlayer.global.setAudioContext(
      AudioContext(
        android: AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
      ),
    );
  }

  static final SoundService instance = SoundService._();

  final AudioPlayer _sfxPlayer  = AudioPlayer();
  final AudioPlayer _mainPlayer = AudioPlayer();
  final AudioPlayer _loopPlayer = AudioPlayer();

  Future<BytesSource> _source(String fileName) async {
    final data = await rootBundle.load('lib/assets/sounds/$fileName');
    return BytesSource(data.buffer.asUint8List());
  }

  /// Short one-shot SFX (whoosh). Never interrupted by [play].
  Future<void> playSfx(String fileName) async {
    try {
      await _sfxPlayer.play(await _source(fileName));
    } catch (e) {
      debugPrint('SoundService SFX: failed to play "$fileName" — $e');
    }
  }

  /// Same as [playSfx] but waits until the sound finishes playing.
  /// Use this when you need to do something (e.g. navigate) only after
  /// the sound has fully completed.
  Future<void> playSfxAwait(String fileName) async {
    await playSfx(fileName);
    try {
      await _sfxPlayer.onPlayerComplete.first;
    } catch (_) {}
  }

  /// Main sound (tick countdown). Stops any previous main sound first.
  Future<void> play(String fileName) async {
    try {
      await _mainPlayer.stop();
    } catch (_) {}
    try {
      await _mainPlayer.play(await _source(fileName));
    } catch (e) {
      debugPrint('SoundService main: failed to play "$fileName" — $e');
    }
  }

  /// Looping sound (e.g. drawing brush). Only one loop at a time.
  Future<void> playLoop(String fileName) async {
    try {
      await _loopPlayer.setReleaseMode(ReleaseMode.loop);
      await _loopPlayer.play(await _source(fileName));
    } catch (e) {
      debugPrint('SoundService loop: failed to play "$fileName" — $e');
    }
  }

  Future<void> stopLoop() async {
    try {
      await _loopPlayer.stop();
    } catch (_) {}
  }

  /// Stop the SFX player immediately (call when app goes to background).
  Future<void> stopSfx() async {
    try {
      await _sfxPlayer.stop();
    } catch (_) {}
  }

  /// Stop the main player immediately (call from dispose when leaving a screen
  /// that started a main sound, e.g. countdown screen).
  Future<void> stopMain() async {
    try {
      await _mainPlayer.stop();
    } catch (_) {}
  }
}
