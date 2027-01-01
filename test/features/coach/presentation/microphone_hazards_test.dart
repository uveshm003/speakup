import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';
import 'package:speakup/core/ai/speech_analyzer.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/core/ai/voice/coach_recorder.dart';
import 'package:speakup/core/ai/voice/push_to_talk_partner.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/features/coach/data/repositories/memory_take_repository.dart';
import 'package:speakup/features/coach/domain/repositories/coach_records_repository.dart';
import 'package:speakup/features/coach/domain/repositories/usage_repository.dart';
import 'package:speakup/features/coach/presentation/bloc/coach_state.dart';
import 'package:speakup/features/coach/presentation/bloc/roleplay_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/take_bloc.dart';
import 'package:speakup/features/coach/presentation/bloc/take_event.dart';
import 'package:speakup/features/coach/presentation/bloc/take_state.dart';

import '../domain/generate_feedback_test.dart' show scenario;
import '../fakes.dart';

/// What hurried hands do around a microphone: press twice, let go early, leave before it has started.
void main() {
  Future<void> pause([int ms = 20]) => Future<void>.delayed(Duration(milliseconds: ms));

  group('recording a take', () {
    late _Recorder mic;
    late TakeBloc bloc;
    late MemoryTakeRepository takes;

    setUp(() {
      mic = _Recorder();
      takes = MemoryTakeRepository();
      bloc = TakeBloc(
        scenario: scenario,
        ai: Future<AiServices>.value(FakeAiServices()),
        takes: takes,
        usage: _NoUsage(),
        coach: CoachState.new,
        onUsageChanged: () {},
        recorder: mic,
      );
    });

    test('pressing Start twice records once', () async {
      bloc
        ..add(const TakeStartRequested())
        ..add(const TakeStartRequested());
      await pause();
      expect(mic.starts, 1);
      await bloc.close();
      // A second clock would go on ticking into the closed bloc.
      await pause(600);
      expect(mic.recording, isFalse);
    });

    test('leaving while the permission prompt is open does not start the microphone', () async {
      mic.permission = Completer<bool>();
      bloc.add(const TakeStartRequested());
      await pause();
      await bloc.close();
      mic.permission!.complete(true);
      await pause(600);
      expect(mic.recording, isFalse);
    });

    test('leaving while the microphone starts stops it again', () async {
      mic.starting = Completer<void>();
      bloc.add(const TakeStartRequested());
      await pause();
      final Future<void> closed = bloc.close();
      mic.starting!.complete();
      await closed;
      await pause(600);
      expect(mic.recording, isFalse);
    });

    test('a permission check that fails says so', () async {
      mic.permissionError = true;
      bloc.add(const TakeStartRequested());
      await pause();
      expect(bloc.state.phase, TakePhase.ready);
      expect(bloc.state.message, isNotEmpty);
      await bloc.close();
    });

    test('hiding the app holds the take until it is back', () async {
      bloc.add(const TakeStartRequested());
      await pause(300);
      bloc.add(const TakeHidden(true));
      await pause();
      expect(mic.paused, isTrue);
      final double held = bloc.state.seconds;
      await pause(900);
      expect(bloc.state.seconds, closeTo(held, 0.3));
      bloc.add(const TakeHidden(false));
      await pause(600);
      expect(mic.paused, isFalse);
      expect(bloc.state.seconds, greaterThan(held + 0.3));
      await bloc.close();
    });

    test('a second refusal of the microphone is said again', () async {
      mic.refused = true;
      final List<String> said = <String>[];
      final StreamSubscription<TakeState> sub = bloc.stream.listen((TakeState s) => said.add(s.message));
      bloc.add(const TakeStartRequested());
      await pause();
      bloc.add(const TakeStartRequested());
      await pause();
      expect(said.where((String m) => m.contains('needs the microphone')), hasLength(2));
      await sub.cancel();
      await bloc.close();
    });

    test('pressing Done twice ends the take once', () async {
      bloc.add(const TakeStartRequested());
      await pause();
      bloc
        ..add(const TakeStopRequested())
        ..add(const TakeStopRequested());
      await pause();
      expect(mic.stops, 1);
      expect(bloc.state.phase, TakePhase.ready);
      await bloc.close();
    });

    test('a microphone that will not stop does not trap the page', () async {
      bloc.add(const TakeStartRequested());
      await pause();
      mic.stopError = true;
      bloc.add(const TakeDiscardRequested());
      await pause();
      expect(bloc.state.phase, TakePhase.ready);
      await bloc.close();
    });
  });

  group('holding to talk', () {
    late _Recorder mic;
    late _Synth voice;
    late PushToTalkPartner partner;

    setUp(() async {
      mic = _Recorder();
      voice = _Synth();
      partner = PushToTalkPartner(
        generator: _Generator(),
        analyzer: _Analyzer(),
        sttModelId: 'x',
        synth: voice,
        recorder: mic,
        workDir: Directory.systemTemp,
        system: '',
        openingLine: 'Hello',
        maxPartnerTurns: 5,
      );
    });

    test('a quick tap does not leave the microphone on', () async {
      await partner.start();
      mic.starting = Completer<void>();
      final Future<void> down = partner.startTalking();
      await pause();
      final Future<void> up = partner.stopTalking();
      mic.starting!.complete();
      await Future.wait(<Future<void>>[down, up]);
      await pause();
      expect(mic.recording, isFalse);
      expect(partner.state.status, RoleplayStatus.ready);
    });

    test('asks for the microphone, and says when it is refused', () async {
      await partner.start();
      mic.permission = Completer<bool>()..complete(false);
      await partner.startTalking();
      expect(mic.starts, 0);
      expect(partner.state.notice, contains('microphone'));
      expect(partner.state.status, RoleplayStatus.ready);
    });

    test('a microphone that will not start says so', () async {
      await partner.start();
      mic.startError = true;
      await partner.startTalking();
      expect(partner.state.notice, contains('microphone'));
      expect(partner.state.status, RoleplayStatus.ready);
    });

    test('a phone without a voice can still hold the conversation', () async {
      voice.broken = true;
      await partner.start();
      expect(partner.state.status, RoleplayStatus.ready);
      await partner.startTalking();
      expect(partner.state.status, RoleplayStatus.listening);
      await partner.stopTalking();
      expect(partner.state.lines.last.text, 'And then?');
      await partner.end();
      expect(partner.state.status, RoleplayStatus.ended);
    });

    test('ending while the partner thinks stays ended', () async {
      final Completer<void> reply = Completer<void>();
      _Chat.wait = reply.future;
      addTearDown(() => _Chat.wait = null);
      await partner.start();
      await partner.startTalking();
      final Future<void> up = partner.stopTalking();
      await pause();
      await partner.end();
      reply.complete();
      await up;
      expect(partner.state.status, RoleplayStatus.ended);
    });
  });

  test('leaving while the partner gets ready does not start the conversation', () async {
    final _SlowAi ai = _SlowAi()..partner = FakePartner();
    ai.models.states[speechSpec.id] = const ModelState(ModelPhase.installed);
    final RoleplayBloc bloc = RoleplayBloc(
      scenario: scenario,
      ai: Future<AiServices>.value(ai),
      records: _NoRecords(),
      usage: _NoUsage(),
      coach: () => CoachState(
        support: ai.support,
        models: <String, ModelState>{for (final ModelSpec m in ModelCatalog.all) m.id: const ModelState(ModelPhase.installed)},
      ),
      onUsageChanged: () {},
    )..add(const RoleplayStartRequested());
    await pause();
    await bloc.close();
    ai.ready.complete();
    await pause();
    expect(ai.partner!.state.lines, isEmpty, reason: 'the partner spoke to an empty page');
    expect(ai.partner!.state.status, RoleplayStatus.ended);
  });
}

class _Recorder extends CoachRecorder {
  Completer<bool>? permission;
  Completer<void>? starting;
  bool permissionError = false;
  bool startError = false;
  bool stopError = false;
  int starts = 0;
  int stops = 0;
  bool recording = false;
  bool paused = false;
  bool refused = false;

  @override
  Future<bool> hasPermission() async {
    if (permissionError) throw Exception('no activity');
    return permission?.future ?? !refused;
  }

  @override
  Future<void> startWav(String path) async {
    if (startError) throw Exception('busy');
    starts++;
    await starting?.future;
    recording = true;
  }

  @override
  Stream<double> levels() => const Stream<double>.empty();

  @override
  Future<String?> stop() async {
    if (stopError) throw Exception('gone');
    if (recording) stops++;
    recording = false;
    return null;
  }

  @override
  Future<void> cancel() async => recording = false;

  @override
  Future<void> pause() async => paused = true;

  @override
  Future<void> resume() async => paused = false;

  @override
  Future<void> dispose() async => recording = false;
}

class _Synth implements SpeechSynth {
  bool broken = false;

  @override
  Future<void> speak(String text) async => broken ? throw Exception('no voice') : null;

  @override
  Future<void> stop() async => broken ? throw Exception('no voice') : null;

  @override
  Future<void> get done async {}
}

class _Analyzer implements SpeechAnalyzer {
  @override
  Future<SpeechAnalysis> analyse(String wavPath, {String? sttModelId}) async => const SpeechAnalysis(
    transcript: Transcript(words: <TranscriptWord>[TranscriptWord('Yes', 0, 1)], engine: 'x'),
    speech: <SpeechSpan>[SpeechSpan(0, 1)],
    durationSeconds: 1,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Generator implements TextGenerator {
  @override
  Future<ChatSession> openChat({required String system, double temperature = 0.7, int maxOutputTokens = 256}) async => _Chat();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Chat implements ChatSession {
  static Future<void>? wait;

  @override
  Stream<String> send(String userText) async* {
    await wait;
    yield 'And then?';
  }

  @override
  Future<void> close() async {}
}

/// Takes its time to load the partner's model, as a phone does.
class _SlowAi extends FakeAiServices {
  final Completer<void> ready = Completer<void>();

  @override
  Future<RoleplayPartner?> roleplayPartner({
    required RoleplayRoute route,
    required String system,
    required String openingLine,
    required int maxPartnerTurns,
    required Duration maxDuration,
    void Function(TokenUsage usage)? onUsage,
  }) async {
    await ready.future;
    return partner;
  }
}

class _NoUsage implements UsageRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw CacheFailure('${invocation.memberName}');
}

class _NoRecords implements CoachRecordsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw CacheFailure('${invocation.memberName}');
}
