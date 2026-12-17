import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

/// The microphone for the coach: 16 kHz mono WAV for takes (what the speech models read), or a raw 16-bit stream for
/// real-time roleplay.
class CoachRecorder {
  CoachRecorder();

  static const int sampleRate = 16000;

  /// Created on first use, so a screen can be built without touching the platform plugin.
  AudioRecorder? _created;
  AudioRecorder get _recorder => _created ??= AudioRecorder();

  Future<bool> hasPermission() => _recorder.hasPermission();

  /// Records a take to [path]. Audio processing is off so pauses and quiet fillers stay as they were said.
  Future<void> startWav(String path) => _recorder.start(
    const RecordConfig(encoder: AudioEncoder.wav, sampleRate: sampleRate, numChannels: 1, autoGain: false, echoCancel: false, noiseSuppress: false),
    path: path,
  );

  /// Raw 16-bit little-endian PCM, with echo cancelling so the partner's voice from the speaker is not sent back.
  Future<Stream<Uint8List>> startPcmStream() => _recorder.startStream(
    const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: sampleRate,
      numChannels: 1,
      echoCancel: true,
      noiseSuppress: true,
      androidConfig: AndroidRecordConfig(audioSource: AndroidAudioSource.voiceCommunication),
    ),
  );

  /// Input level in dBFS, about -60 (quiet) to 0 (loud), for a level meter.
  Stream<double> levels() => _recorder.onAmplitudeChanged(const Duration(milliseconds: 100)).map((Amplitude a) => a.current);

  Future<void> pause() => _recorder.pause();

  Future<void> resume() => _recorder.resume();

  /// Stops and returns the file path, if recording to a file.
  Future<String?> stop() => _recorder.stop();

  Future<void> cancel() => _recorder.cancel();

  Future<void> dispose() async => _created?.dispose();
}
