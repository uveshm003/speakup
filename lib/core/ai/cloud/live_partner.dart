import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';

import '../text_generator.dart';
import '../voice/coach_recorder.dart';
import '../voice/roleplay_partner.dart';

/// Real-time roleplay through Gemini Live: the microphone streams up, the partner's voice streams back, and both sides are
/// transcribed for the record. Ends by itself at [maxDuration].
class LivePartner implements RoleplayPartner {
  LivePartner({
    required LiveGenerativeModel model,
    required CoachRecorder recorder,
    required String openingLine,
    required this.maxDuration,
    this.onUsage,
  }) : _model = model,
       _recorder = recorder,
       _openingLine = openingLine;

  static const int _outputRate = 24000;

  final LiveGenerativeModel _model;
  final CoachRecorder _recorder;
  final String _openingLine;
  final Duration maxDuration;
  final void Function(TokenUsage usage)? onUsage;
  final StreamController<RoleplayState> _states = StreamController<RoleplayState>.broadcast();
  final Stopwatch _clock = Stopwatch();
  LiveSession? _session;

  /// Set when this side ends the call, so the line going quiet after that is no surprise.
  bool _hungUp = false;
  StreamSubscription<Uint8List>? _mic;
  Timer? _ticker;
  RoleplayState _state = const RoleplayState();
  final StringBuffer _partnerTurn = StringBuffer();
  final StringBuffer _userTurn = StringBuffer();

  @override
  bool get pushToTalk => false;

  @override
  Stream<RoleplayState> get states => _states.stream;

  @override
  RoleplayState get state => _state;

  void _emit(RoleplayState s) {
    // Something still under way when the call ended must not bring it back.
    if (_state.status == RoleplayStatus.ended) return;
    _state = s.copyWith(seconds: _clock.elapsedMilliseconds / 1000, notice: s.notice);
    if (!_states.isClosed) _states.add(_state);
  }

  /// Keeps the live line of each speaker growing in place, so the transcript reads like a chat.
  void _write(RoleplaySpeaker who, StringBuffer buffer, String piece) {
    buffer.write(piece);
    final List<RoleplayLine> lines = List<RoleplayLine>.of(_state.lines);
    if (lines.isNotEmpty && lines.last.speaker == who) {
      lines[lines.length - 1] = RoleplayLine(who, buffer.toString().trim());
    } else {
      lines.add(RoleplayLine(who, buffer.toString().trim()));
    }
    _emit(_state.copyWith(lines: lines));
  }

  @override
  Future<void> start() async {
    _emit(_state.copyWith(status: RoleplayStatus.connecting));
    try {
      if (!await _recorder.hasPermission()) {
        await _fail('SpeakUp needs the microphone for a call. Allow it in Settings.');
        return;
      }
      _session = await _model.connect();
      await FlutterPcmSound.setup(sampleRate: _outputRate, channelCount: 1, iosAudioCategory: IosAudioCategory.playAndRecord);
      await FlutterPcmSound.setFeedThreshold(_outputRate ~/ 10);
      FlutterPcmSound.setFeedCallback((_) {});
      _clock.start();
      unawaited(_listen());
      await _session!.sendTextRealtime('Begin the conversation now by saying: "$_openingLine"');
      final Stream<Uint8List> mic = await _recorder.startPcmStream();
      // Hung up while it was connecting: what has started since then has to stop.
      if (_state.status == RoleplayStatus.ended) {
        await _shutDown();
        return;
      }
      _mic = mic.listen((Uint8List chunk) {
        _session?.sendAudioRealtime(InlineDataPart('audio/pcm;rate=${CoachRecorder.sampleRate}', chunk));
      });
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_clock.elapsed >= maxDuration) {
          end();
        } else {
          _emit(_state);
        }
      });
      _emit(_state.copyWith(status: RoleplayStatus.ready));
    } catch (e) {
      await _fail('The call could not connect. Try again, or use push-to-talk.');
    }
  }

  Future<void> _fail(String why) async {
    await _shutDown();
    _emit(_state.copyWith(status: RoleplayStatus.ended, error: why));
    await _states.close();
  }

  Future<void> _listen() async {
    try {
      await for (final LiveServerResponse r in _session!.receive()) {
        final UsageMetadata? u = r.usageMetadata;
        if (u != null) {
          onUsage?.call(
            TokenUsage(model: 'live', inputTokens: u.promptTokenCount ?? 0, outputTokens: u.candidatesTokenCount ?? 0, at: DateTime.now()),
          );
        }
        final LiveServerMessage m = r.message;
        if (m is! LiveServerContent) continue;
        final String? heard = m.inputTranscription?.text;
        if (heard != null && heard.isNotEmpty) {
          if (_partnerTurn.isNotEmpty) _partnerTurn.clear();
          _write(RoleplaySpeaker.user, _userTurn, heard);
          if (_state.status != RoleplayStatus.listening) _emit(_state.copyWith(status: RoleplayStatus.listening));
        }
        final String? said = m.outputTranscription?.text;
        if (said != null && said.isNotEmpty) {
          if (_userTurn.isNotEmpty) _userTurn.clear();
          _write(RoleplaySpeaker.partner, _partnerTurn, said);
        }
        for (final Part p in m.modelTurn?.parts ?? const <Part>[]) {
          if (p is InlineDataPart && p.mimeType.startsWith('audio/')) {
            if (_state.status != RoleplayStatus.partnerSpeaking) _emit(_state.copyWith(status: RoleplayStatus.partnerSpeaking));
            await FlutterPcmSound.feed(PcmArrayInt16(bytes: ByteData.sublistView(p.bytes)));
            FlutterPcmSound.start();
          }
        }
        if (m.turnComplete == true || m.interrupted == true) {
          _partnerTurn.clear();
          _userTurn.clear();
          if (_state.status != RoleplayStatus.ended) _emit(_state.copyWith(status: RoleplayStatus.ready));
        }
      }
    } catch (_) {
      // Said below, as when the other end hangs up.
    }
    if (!_hungUp) await _fail('The call dropped.');
  }

  @override
  Future<void> startTalking() async {}

  @override
  Future<void> stopTalking() async {}

  Future<void> _shutDown() async {
    _hungUp = true;
    _ticker?.cancel();
    _clock.stop();
    await _mic?.cancel();
    _mic = null;
    try {
      await _recorder.stop();
      await _recorder.dispose();
    } catch (_) {}
    try {
      await _session?.close();
    } catch (_) {}
    _session = null;
    try {
      await FlutterPcmSound.release();
    } catch (_) {}
  }

  @override
  Future<void> end() async {
    if (_state.status == RoleplayStatus.ended) return;
    await _shutDown();
    _emit(_state.copyWith(status: RoleplayStatus.ended));
    await _states.close();
  }
}
