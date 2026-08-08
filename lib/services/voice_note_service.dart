import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Records, imports and plays the personal voice notes attached to medicine
/// reminders ("Amma, time for your BP tablet") — a familiar voice is far
/// harder to ignore than a beep, especially for elders.
///
/// Files are copied into the app's documents dir under `voice_notes/` so a
/// reminder keeps working even if the original file is moved or deleted.
class VoiceNoteService {
  VoiceNoteService._();
  static final VoiceNoteService instance = VoiceNoteService._();

  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  bool _recording = false;
  bool _playerConfigured = false;
  bool get isRecording => _recording;

  /// Voice notes belong on the ALARM stream at full volume — the media
  /// stream is often at 0, which made playback silently inaudible.
  Future<void> _configurePlayer() async {
    if (_playerConfigured) return;
    _playerConfigured = true;
    try {
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            usageType: AndroidUsageType.alarm,
            contentType: AndroidContentType.speech,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
      await _player.setVolume(1.0);
    } catch (_) {}
  }

  Future<Directory> _dir() async {
    final docs = await getApplicationDocumentsDirectory();
    final d = Directory('${docs.path}${Platform.pathSeparator}voice_notes');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Starts a mic recording. Returns false when mic permission is denied.
  Future<bool> startRecording() async {
    if (_recording) return true;
    try {
      if (!await _recorder.hasPermission()) return false;
      final d = await _dir();
      final path =
          '${d.path}${Platform.pathSeparator}rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      _recording = true;
      return true;
    } catch (_) {
      _recording = false;
      return false;
    }
  }

  /// Stops recording and returns the saved file path (null if none).
  Future<String?> stopRecording() async {
    if (!_recording) return null;
    _recording = false;
    try {
      return await _recorder.stop();
    } catch (_) {
      return null;
    }
  }

  /// Lets the user pick an audio file from device storage and copies it into
  /// the app's folder. Returns the stable copied path, or null if cancelled.
  Future<String?> pickFromStorage() async {
    try {
      final res = await FilePicker.pickFiles(type: FileType.audio);
      final src = res?.files.single.path;
      if (src == null) return null;
      final d = await _dir();
      final dot = src.lastIndexOf('.');
      final ext = dot == -1 ? '.m4a' : src.substring(dot);
      final dest =
          '${d.path}${Platform.pathSeparator}pick_${DateTime.now().millisecondsSinceEpoch}$ext';
      await File(src).copy(dest);
      return dest;
    } catch (_) {
      return null;
    }
  }

  /// Plays a voice note (stops anything already playing first).
  Future<void> play(String path) async {
    try {
      await _configurePlayer();
      await _player.stop();
      if (await File(path).exists()) {
        await _player.play(DeviceFileSource(path));
      }
    } catch (_) {}
  }

  Future<void> stopPlayback() async {
    try {
      await _player.stop();
    } catch (_) {}
  }

  /// Deletes a stored voice note file; safe to call with null or a
  /// missing file.
  Future<void> delete(String? path) async {
    if (path == null) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
