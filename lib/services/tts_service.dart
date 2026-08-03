import 'package:flutter_tts/flutter_tts.dart';

/// Voice-cue engine — the signature "hands-free" feel of Vyayam.
///
/// The guided workout/yoga player speaks each step aloud so the user never has
/// to look at the screen. Kept deliberately small and defensive: on devices
/// with no TTS engine it just silently no-ops.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _enabled = true;
  bool _ready = false;

  bool get enabled => _enabled;
  set enabled(bool v) {
    _enabled = v;
    if (!v) stop();
  }

  Future<void> init() async {
    try {
      await _tts.setSpeechRate(0.48); // calm, clear pace
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> speak(String text) async {
    if (!_enabled || !_ready || text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // No engine available — stay silent rather than crash the workout.
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
