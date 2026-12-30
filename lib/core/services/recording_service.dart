import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Thin wrapper around the `record` package.
///
/// Calls run one after another in the order they were made, so leaving the page while the
/// microphone is still starting (or the permission prompt is open) cannot leave it running.
class RecordingService {
  RecordingService() : _recorder = AudioRecorder();

  static const String _folder = 'recordings';

  final AudioRecorder _recorder;

  Future<void> _queue = Future<void>.value();
  bool _disposed = false;
  bool _isRecording = false;
  String? _currentPath;

  bool get isRecording => _isRecording;

  Future<T> _inOrder<T>(Future<T> Function() operation) {
    final Future<T> result = _queue.then((_) => operation());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Requests permission and starts recording to a file named [sessionId].m4a
  /// inside the app's documents directory.
  ///
  /// Returns `true` if recording started successfully, `false` if permission
  /// was denied or an error occurred.
  Future<bool> startRecording(String sessionId) => _inOrder(() async {
    if (_disposed || _isRecording) return _isRecording;
    try {
      if (!await _recorder.hasPermission() || _disposed) return false;
      final Directory dir = Directory('${(await getApplicationDocumentsDirectory()).path}/$_folder');
      await dir.create(recursive: true);
      if (_disposed) return false;

      final String path = '${dir.path}/$sessionId.m4a';
      _currentPath = path;
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000, sampleRate: 44100), path: path);
      _isRecording = true;
      return true;
    } catch (_) {
      _isRecording = false;
      _currentPath = null;
      return false;
    }
  });

  /// How loud the microphone is, ten times a second: 0 dBFS at most, falling towards silence. Listen once recording has started.
  Stream<double> levels() => _recorder.onAmplitudeChanged(const Duration(milliseconds: 100)).map((Amplitude a) => a.current);

  Future<void> pauseRecording() => _inOrder(() async {
    if (!_isRecording) return;
    try {
      await _recorder.pause();
    } catch (_) {}
  });

  Future<void> resumeRecording() => _inOrder(() async {
    if (!_isRecording) return;
    try {
      await _recorder.resume();
    } catch (_) {}
  });

  /// Stops the current recording and returns the absolute path of the saved
  /// file, or `null` if nothing was being recorded or nothing was written.
  Future<String?> stopRecording() => _inOrder(() async {
    if (!_isRecording) return null;
    final String? path = _currentPath;
    _isRecording = false;
    _currentPath = null;
    try {
      await _recorder.stop();
      return path != null && await File(path).exists() ? path : null;
    } catch (_) {
      return null;
    }
  });

  /// Cancels the current recording without saving.
  Future<void> cancelRecording() => _inOrder(_cancel);

  Future<void> _cancel() async {
    if (!_isRecording) return;
    _isRecording = false;
    _currentPath = null;
    try {
      await _recorder.cancel();
    } catch (_) {}
  }

  /// Finds a saved recording. The app's folder moves when iOS updates the app, so a path stored
  /// earlier may be out of date while the file itself is still in the recordings folder.
  static Future<String?> resolve(String storedPath) async {
    try {
      if (await File(storedPath).exists()) return storedPath;
      final String name = storedPath.split(RegExp(r'[/\\]')).last;
      final String moved = '${(await getApplicationDocumentsDirectory()).path}/$_folder/$name';
      return await File(moved).exists() ? moved : null;
    } catch (_) {
      return null;
    }
  }

  /// Deletes a previously saved recording file.
  static Future<void> deleteRecordingFile(String path) async {
    try {
      final String? found = await resolve(path);
      if (found != null) await File(found).delete();
    } catch (_) {}
  }

  /// Stops the microphone, discards an unfinished recording, and frees the recorder.
  Future<void> dispose() {
    _disposed = true;
    return _inOrder(() async {
      await _cancel();
      try {
        await _recorder.dispose();
      } catch (_) {}
    });
  }
}
