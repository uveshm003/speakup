import 'speech_types.dart';

/// What the phone heard in a recording.
class SpeechAnalysis {
  const SpeechAnalysis({required this.transcript, required this.speech, required this.durationSeconds});

  /// Empty when no speech-to-text model is installed; pauses still come from [speech].
  final Transcript transcript;
  final List<SpeechSpan> speech;
  final double durationSeconds;
}

/// Voice activity detection and speech to text over a 16 kHz mono WAV file, on the phone.
abstract class SpeechAnalyzer {
  /// [sttModelId] picks the speech-to-text model; null means voice activity only.
  Future<SpeechAnalysis> analyse(String wavPath, {String? sttModelId});
}

/// Speaks text aloud, for the roleplay partner.
abstract class SpeechSynth {
  Future<void> speak(String text);

  Future<void> stop();

  /// Completes when the current utterance has finished.
  Future<void> get done;
}
