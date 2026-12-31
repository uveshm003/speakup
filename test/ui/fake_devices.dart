import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:record_platform_interface/record_platform_interface.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';
import 'package:speakup/core/ai/speech_analyzer.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/core/ai/voice/coach_recorder.dart';
import 'package:speakup/core/ai/voice/push_to_talk_partner.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';

import '../features/coach/fakes.dart';

class FakePaths extends PathProviderPlatform {
  FakePaths(this.root);

  final String root;

  @override
  Future<String?> getApplicationDocumentsPath() async => root;

  @override
  Future<String?> getTemporaryPath() async => root;
}

enum Microphone { works, refused, busy }

/// A microphone that writes a small file, says no, or is in use by another app.
class FakeRecorder extends RecordPlatform {
  FakeRecorder(this.microphone);

  final Microphone microphone;
  final Map<String, String> _paths = <String, String>{};
  final Set<String> _paused = <String>{};
  final math.Random _random = math.Random(1);

  /// Recorders with the microphone on, to check that none is left behind.
  Iterable<String> get running => _paths.keys;

  @override
  Future<void> create(String recorderId) async {}

  @override
  Future<bool> hasPermission(String recorderId, {bool request = true}) async => microphone != Microphone.refused;

  @override
  Future<void> start(String recorderId, RecordConfig config, {required String path}) async {
    if (microphone == Microphone.busy) throw Exception('The microphone is in use');
    File(path).writeAsBytesSync(const <int>[1, 2, 3]);
    _paths[recorderId] = path;
  }

  @override
  Future<String?> stop(String recorderId) async => _paths.remove(recorderId);

  @override
  Future<void> cancel(String recorderId) async {
    final String? path = _paths.remove(recorderId);
    if (path != null && File(path).existsSync()) File(path).deleteSync();
  }

  @override
  Future<void> pause(String recorderId) async => _paused.add(recorderId);

  @override
  Future<void> resume(String recorderId) async => _paused.remove(recorderId);

  @override
  Future<bool> isRecording(String recorderId) async => _paths.containsKey(recorderId);

  @override
  Future<bool> isPaused(String recorderId) async => _paused.contains(recorderId);

  @override
  Future<Amplitude> getAmplitude(String recorderId) async => Amplitude(current: -40 * _random.nextDouble(), max: 0);

  @override
  Future<void> dispose(String recorderId) async => _paths.remove(recorderId);

  @override
  Stream<RecordState> onStateChanged(String recorderId) => const Stream<RecordState>.empty();

  @override
  void setOnConfigChanged(String recorderId, void Function(RecordConfig config)? handler) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Players that load anything, or nothing at all.
class FakePlayers extends JustAudioPlatform {
  FakePlayers({this.broken = false});

  final bool broken;

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async => _FakePlayer(request.id, broken: broken);

  @override
  Future<DisposePlayerResponse> disposePlayer(DisposePlayerRequest request) async => DisposePlayerResponse();

  @override
  Future<DisposeAllPlayersResponse> disposeAllPlayers(DisposeAllPlayersRequest request) async => DisposeAllPlayersResponse();
}

class _FakePlayer extends AudioPlayerPlatform {
  _FakePlayer(super.id, {required this.broken});

  static const Duration _length = Duration(seconds: 95);

  final bool broken;
  final StreamController<PlaybackEventMessage> _events = StreamController<PlaybackEventMessage>.broadcast();
  Duration _position = Duration.zero;

  void _tell(ProcessingStateMessage state) => _events.add(
    PlaybackEventMessage(
      processingState: state,
      updateTime: DateTime.now(),
      updatePosition: _position,
      bufferedPosition: _length,
      duration: _length,
      icyMetadata: null,
      currentIndex: 0,
      androidAudioSessionId: null,
    ),
  );

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    if (broken) throw Exception('Source error');
    _tell(ProcessingStateMessage.ready);
    return LoadResponse(duration: _length);
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async => PlayResponse();

  @override
  Future<PauseResponse> pause(PauseRequest request) async => PauseResponse();

  @override
  Future<SeekResponse> seek(SeekRequest request) async {
    _position = request.position ?? Duration.zero;
    _tell(_position >= _length ? ProcessingStateMessage.completed : ProcessingStateMessage.ready);
    return SeekResponse();
  }

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async => SetVolumeResponse();

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async => SetSpeedResponse();

  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async => SetPitchResponse();

  @override
  Future<SetSkipSilenceResponse> setSkipSilence(SetSkipSilenceRequest request) async => SetSkipSilenceResponse();

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async => SetLoopModeResponse();

  @override
  Future<SetShuffleModeResponse> setShuffleMode(SetShuffleModeRequest request) async => SetShuffleModeResponse();

  @override
  Future<SetShuffleOrderResponse> setShuffleOrder(SetShuffleOrderRequest request) async => SetShuffleOrderResponse();

  @override
  Future<SetAndroidAudioAttributesResponse> setAndroidAudioAttributes(SetAndroidAudioAttributesRequest request) async =>
      SetAndroidAudioAttributesResponse();

  @override
  Future<SetAutomaticallyWaitsToMinimizeStallingResponse> setAutomaticallyWaitsToMinimizeStalling(
    SetAutomaticallyWaitsToMinimizeStallingRequest request,
  ) async => SetAutomaticallyWaitsToMinimizeStallingResponse();

  @override
  Future<DisposeResponse> dispose(DisposeRequest request) async => DisposeResponse();
}

/// A coach whose models are downloaded: it hears every take and answers every line.
class ReadyAi extends FakeAiServices {
  ReadyAi({required this.folder}) {
    for (final ModelSpec m in ModelCatalog.all) {
      models.states[m.id] = const ModelState(ModelPhase.installed);
    }
  }

  final String folder;

  @override
  final SpeechAnalyzer analyzer = CannedAnalyzer();

  @override
  Future<String> newTakePath(String takeId) async => '$folder/$takeId.wav';

  @override
  Future<RoleplayPartner?> roleplayPartner({
    required RoleplayRoute route,
    required String system,
    required String openingLine,
    required int maxPartnerTurns,
    required Duration maxDuration,
    void Function(TokenUsage usage)? onUsage,
  }) async => PushToTalkPartner(
    generator: CannedGenerator(),
    analyzer: analyzer,
    sttModelId: ModelCatalog.whisperTiny.id,
    synth: SilentVoice(),
    recorder: CoachRecorder(),
    workDir: Directory(folder),
    system: system,
    openingLine: openingLine,
    maxPartnerTurns: maxPartnerTurns,
  );
}

class CannedAnalyzer implements SpeechAnalyzer {
  static const String _said = 'Um so basically I led the team and you know we shipped it two weeks early because everyone knew what mattered';

  @override
  Future<SpeechAnalysis> analyse(String wavPath, {String? sttModelId}) async {
    final List<String> words = _said.split(' ');
    return SpeechAnalysis(
      transcript: Transcript(
        words: <TranscriptWord>[for (int i = 0; i < words.length; i++) TranscriptWord(words[i], i * 0.4, i * 0.4 + 0.3)],
        engine: 'canned',
      ),
      speech: <SpeechSpan>[SpeechSpan(0, words.length * 0.4)],
      durationSeconds: words.length * 0.4 + 1,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class CannedGenerator implements TextGenerator {
  @override
  Future<ChatSession> openChat({required String system, double temperature = 0.7, int maxOutputTokens = 256}) async => _CannedChat();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CannedChat implements ChatSession {
  @override
  Stream<String> send(String userText) => Stream<String>.fromIterable(<String>['That is interesting. ', 'What would you do differently next time?']);

  @override
  Future<void> close() async {}
}

class SilentVoice implements SpeechSynth {
  @override
  Future<void> speak(String text) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> get done async {}
}
