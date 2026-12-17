import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../models/model_catalog.dart';
import '../models/model_manager.dart';
import '../speech_analyzer.dart';
import '../speech_types.dart';
import 'word_timing.dart';

/// Voice activity (Silero, bundled) and speech to text (Whisper or Moonshine, downloaded) through sherpa-onnx. The work runs
/// in a background isolate: sherpa-onnx calls are synchronous and take seconds.
class SherpaSpeechAnalyzer implements SpeechAnalyzer {
  SherpaSpeechAnalyzer({required ModelManager models, required Directory workDir, this.threads = 2}) : _models = models, _workDir = workDir;

  static const String vadAsset = 'assets/coach/models/silero_vad.onnx';

  final ModelManager _models;
  final Directory _workDir;
  final int threads;
  String? _vadPath;

  Future<String> _vad() async {
    if (_vadPath != null) return _vadPath!;
    final File f = File('${_workDir.path}/silero_vad.onnx');
    final ByteData data = await rootBundle.load(vadAsset);
    if (!f.existsSync() || f.lengthSync() != data.lengthInBytes) {
      await f.parent.create(recursive: true);
      await f.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
    }
    return _vadPath = f.path;
  }

  @override
  Future<SpeechAnalysis> analyse(String wavPath, {String? sttModelId}) async {
    final String vad = await _vad();
    final ModelSpec? spec = sttModelId == null ? null : ModelCatalog.byId(sttModelId);
    final String? dir = spec == null ? null : _models.speechModelDir(spec.id);
    final _Job job = _Job(
      wavPath: wavPath,
      vadPath: vad,
      modelId: dir == null ? null : spec!.id,
      modelDir: dir,
      type: spec?.speechType,
      threads: threads,
    );
    final Map<String, Object?> result = await Isolate.run(() => _run(job));
    return SpeechAnalysis(
      transcript: Transcript.fromJson(result['transcript']! as Map<String, dynamic>),
      speech: (result['speech']! as List<dynamic>).map((dynamic s) => SpeechSpan.fromJson(s as Map<String, dynamic>)).toList(),
      durationSeconds: result['duration']! as double,
    );
  }
}

class _Job {
  const _Job({
    required this.wavPath,
    required this.vadPath,
    required this.modelId,
    required this.modelDir,
    required this.type,
    required this.threads,
  });

  final String wavPath;
  final String vadPath;
  final String? modelId;
  final String? modelDir;
  final SpeechModelType? type;
  final int threads;
}

/// Runs in the background isolate. Returns JSON so only plain data crosses back.
Map<String, Object?> _run(_Job job) {
  sherpa.initBindings();
  final sherpa.WaveData wave = sherpa.readWave(job.wavPath);
  if (wave.sampleRate != 16000) throw FormatException('expected 16 kHz audio, got ${wave.sampleRate}');
  final Float32List samples = wave.samples;
  const int rate = 16000;
  final double duration = samples.length / rate;

  final List<SpeechSpan> speech = _detectSpeech(samples, job.vadPath, job.threads);
  List<TranscriptWord> words = const <TranscriptWord>[];
  if (job.modelDir != null && speech.isNotEmpty) {
    words = _transcribe(samples, speech, job);
  }
  return <String, Object?>{
    'duration': duration,
    'speech': speech.map((SpeechSpan s) => s.toJson()).toList(),
    'transcript': Transcript(words: words, engine: job.modelId ?? 'none').toJson(),
  };
}

List<SpeechSpan> _detectSpeech(Float32List samples, String vadPath, int threads) {
  const int rate = 16000;
  const int window = 512;
  final sherpa.VoiceActivityDetector vad = sherpa.VoiceActivityDetector(
    config: sherpa.VadModelConfig(
      sileroVad: sherpa.SileroVadModelConfig(
        model: vadPath,
        threshold: 0.5,
        minSilenceDuration: 0.3,
        minSpeechDuration: 0.25,
        windowSize: window,
        maxSpeechDuration: 20,
      ),
      numThreads: threads,
      debug: false,
    ),
    bufferSizeInSeconds: 30,
  );
  final List<SpeechSpan> spans = <SpeechSpan>[];
  void drain() {
    while (!vad.isEmpty()) {
      final sherpa.SpeechSegment seg = vad.front();
      spans.add(SpeechSpan(seg.start / rate, (seg.start + seg.samples.length) / rate));
      vad.pop();
    }
  }

  try {
    for (int i = 0; i + window <= samples.length; i += window) {
      vad.acceptWaveform(Float32List.sublistView(samples, i, i + window));
      drain();
    }
    vad.flush();
    drain();
  } finally {
    vad.free();
  }
  return spans.map((SpeechSpan s) => SpeechSpan((s.start * 100).roundToDouble() / 100, (s.end * 100).roundToDouble() / 100)).toList();
}

List<TranscriptWord> _transcribe(Float32List samples, List<SpeechSpan> speech, _Job job) {
  const int rate = 16000;
  final String d = job.modelDir!;
  final sherpa.OfflineModelConfig model = job.type == SpeechModelType.moonshine
      ? sherpa.OfflineModelConfig(
          moonshine: sherpa.OfflineMoonshineModelConfig(
            preprocessor: '$d/preprocess.onnx',
            encoder: '$d/encode.onnx',
            uncachedDecoder: '$d/uncached_decode.onnx',
            cachedDecoder: '$d/cached_decode.onnx',
          ),
          tokens: '$d/tokens.txt',
          numThreads: job.threads,
          debug: false,
        )
      : sherpa.OfflineModelConfig(
          whisper: sherpa.OfflineWhisperModelConfig(
            encoder: '$d/encoder.onnx',
            decoder: '$d/decoder.onnx',
            language: 'en',
            task: 'transcribe',
            enableTokenTimestamps: true,
          ),
          tokens: '$d/tokens.txt',
          modelType: 'whisper',
          numThreads: job.threads,
          debug: false,
        );
  final sherpa.OfflineRecognizer recognizer = sherpa.OfflineRecognizer(sherpa.OfflineRecognizerConfig(model: model));
  final List<TranscriptWord> words = <TranscriptWord>[];
  try {
    // Whisper hears at most 30 seconds at a time: decode voiced stretches of up to 25 seconds, keeping the silences inside
    // them so token times stay true to the recording.
    for (final List<SpeechSpan> chunk in _chunks(speech, 25)) {
      final double from = math.max(0, chunk.first.start - 0.2);
      final double to = math.min(samples.length / rate, chunk.last.end + 0.3);
      final sherpa.OfflineStream stream = recognizer.createStream();
      try {
        stream.acceptWaveform(samples: Float32List.sublistView(samples, (from * rate).floor(), (to * rate).floor()), sampleRate: rate);
        recognizer.decode(stream);
        final sherpa.OfflineRecognizerResult r = recognizer.getResult(stream);
        if (r.timestamps.length == r.tokens.length && r.tokens.isNotEmpty) {
          words.addAll(WordTiming.fromTokens(r.tokens, r.timestamps.map((double t) => t + from).toList(), chunk));
        } else {
          words.addAll(WordTiming.spread(r.text, chunk));
        }
      } finally {
        stream.free();
      }
    }
  } finally {
    recognizer.free();
  }
  return words;
}

List<List<SpeechSpan>> _chunks(List<SpeechSpan> speech, double maxSeconds) {
  final List<List<SpeechSpan>> out = <List<SpeechSpan>>[];
  for (final SpeechSpan s in speech) {
    if (out.isNotEmpty && s.end - out.last.first.start <= maxSeconds) {
      out.last.add(s);
    } else {
      out.add(<SpeechSpan>[s]);
    }
  }
  return out;
}
