import 'dart:async';
import 'dart:io';

import '../speech_analyzer.dart';
import '../text_generator.dart';
import 'coach_recorder.dart';
import 'roleplay_partner.dart';

/// Roleplay on the phone: hold to talk, then speech to text, the on-device model and the phone's voice.
class PushToTalkPartner implements RoleplayPartner {
  PushToTalkPartner({
    required TextGenerator generator,
    required SpeechAnalyzer analyzer,
    required String sttModelId,
    required SpeechSynth synth,
    required CoachRecorder recorder,
    required Directory workDir,
    required String system,
    required String openingLine,
    required int maxPartnerTurns,
  }) : _generator = generator,
       _analyzer = analyzer,
       _sttModelId = sttModelId,
       _synth = synth,
       _recorder = recorder,
       _workDir = workDir,
       _system = system,
       _openingLine = openingLine,
       _maxPartnerTurns = maxPartnerTurns;

  final TextGenerator _generator;
  final SpeechAnalyzer _analyzer;
  final String _sttModelId;
  final SpeechSynth _synth;
  final CoachRecorder _recorder;
  final Directory _workDir;
  final String _system;
  final String _openingLine;
  final int _maxPartnerTurns;
  final StreamController<RoleplayState> _states = StreamController<RoleplayState>.broadcast();
  final Stopwatch _clock = Stopwatch();
  ChatSession? _chat;
  String? _turnPath;
  int _partnerTurns = 0;

  /// Whether the button is down. It can come up again before the microphone has started.
  bool _held = false;
  bool _starting = false;
  RoleplayState _state = const RoleplayState();

  @override
  bool get pushToTalk => true;

  @override
  Stream<RoleplayState> get states => _states.stream;

  @override
  RoleplayState get state => _state;

  void _emit(RoleplayState s) {
    // Something still under way when the conversation ended must not bring it back.
    if (_state.status == RoleplayStatus.ended) return;
    _state = s.copyWith(seconds: _clock.elapsedMilliseconds / 1000, notice: s.notice);
    if (!_states.isClosed) _states.add(_state);
  }

  void _say(RoleplaySpeaker who, String text) => _emit(_state.copyWith(lines: <RoleplayLine>[..._state.lines, RoleplayLine(who, text)]));

  /// Not every phone has a voice, and one that fails must not hold the conversation up: the words are on the screen too.
  Future<void> _aloud(Future<void> Function() voice) async {
    try {
      await voice();
    } catch (_) {}
  }

  @override
  Future<void> start() async {
    _clock.start();
    _emit(_state.copyWith(status: RoleplayStatus.connecting));
    try {
      _chat = await _generator.openChat(system: '$_system\n\nYou have already opened with: "$_openingLine"', maxOutputTokens: 160);
    } catch (e) {
      _emit(_state.copyWith(status: RoleplayStatus.ended, error: 'The coach model could not start.'));
      return;
    }
    if (_state.status == RoleplayStatus.ended) {
      await _chat?.close();
      return;
    }
    _partnerTurns = 1;
    _say(RoleplaySpeaker.partner, _openingLine);
    _emit(_state.copyWith(status: RoleplayStatus.partnerSpeaking));
    await _aloud(() => _synth.speak(_openingLine));
    if (_state.status == RoleplayStatus.partnerSpeaking) _emit(_state.copyWith(status: RoleplayStatus.ready));
  }

  @override
  Future<void> startTalking() async {
    if (_state.status != RoleplayStatus.ready && _state.status != RoleplayStatus.partnerSpeaking) return;
    _held = true;
    if (_starting) return;
    _starting = true;
    try {
      await _aloud(_synth.stop);
      if (!await _recorder.hasPermission()) {
        _emit(_state.copyWith(status: RoleplayStatus.ready, notice: 'SpeakUp needs the microphone to hear you. Allow it in Settings.'));
        return;
      }
      await _workDir.create(recursive: true);
      // Let go already: to answer the permission prompt, or after no more than a tap.
      if (!_held || _state.status == RoleplayStatus.ended) return _tooShort();
      _turnPath = '${_workDir.path}/turn_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _recorder.startWav(_turnPath!);
      if (!_held || _state.status == RoleplayStatus.ended) {
        await _recorder.cancel();
        return _tooShort();
      }
      _emit(_state.copyWith(status: RoleplayStatus.listening));
    } catch (_) {
      _emit(_state.copyWith(status: RoleplayStatus.ready, notice: 'The microphone could not start. Close any app that is using it, then try again.'));
    } finally {
      _starting = false;
    }
  }

  void _tooShort() => _emit(_state.copyWith(status: RoleplayStatus.ready, notice: 'Hold the button while you speak.'));

  @override
  Future<void> stopTalking() async {
    _held = false;
    if (_state.status != RoleplayStatus.listening) return;
    _emit(_state.copyWith(status: RoleplayStatus.thinking));
    String? path = _turnPath;
    try {
      path = await _recorder.stop() ?? path;
    } catch (_) {}
    String heard = '';
    try {
      if (path != null) heard = (await _analyzer.analyse(path, sttModelId: _sttModelId)).transcript.text.trim();
    } catch (_) {
    } finally {
      if (path != null) unawaited(File(path).delete().then((_) {}, onError: (_) {}));
    }
    if (_state.status == RoleplayStatus.ended) return;
    if (heard.isEmpty) {
      _emit(_state.copyWith(status: RoleplayStatus.ready, notice: "Didn't catch that. Hold the button while you speak."));
      return;
    }
    _say(RoleplaySpeaker.user, heard);
    final StringBuffer reply = StringBuffer();
    try {
      await for (final String piece in _chat!.send(heard).timeout(const Duration(seconds: 90))) {
        reply.write(piece);
      }
    } catch (_) {
      _emit(_state.copyWith(status: RoleplayStatus.ready, notice: 'No reply came. Try saying that again.'));
      return;
    }
    final String text = reply.toString().trim();
    if (text.isEmpty) {
      _emit(_state.copyWith(status: RoleplayStatus.ready, notice: 'No reply came. Try saying that again.'));
      return;
    }
    _partnerTurns++;
    _say(RoleplaySpeaker.partner, text);
    _emit(_state.copyWith(status: RoleplayStatus.partnerSpeaking));
    await _aloud(() => _synth.speak(text));
    // Ended, or answered already: the button cuts the partner off.
    if (_state.status != RoleplayStatus.partnerSpeaking) return;
    if (_partnerTurns > _maxPartnerTurns) {
      await end();
    } else {
      _emit(_state.copyWith(status: RoleplayStatus.ready));
    }
  }

  @override
  Future<void> end() async {
    if (_state.status == RoleplayStatus.ended) return;
    _clock.stop();
    _held = false;
    await _aloud(_synth.stop);
    try {
      if (_state.status == RoleplayStatus.listening) await _recorder.cancel();
      await _chat?.close();
      await _recorder.dispose();
    } catch (_) {}
    _emit(_state.copyWith(status: RoleplayStatus.ended));
    await _states.close();
  }
}
