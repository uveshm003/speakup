import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import '../speech_analyzer.dart';

/// The phone's own voice for the roleplay partner. Prefers Indian English where the phone has it.
class TtsSpeechSynth implements SpeechSynth {
  TtsSpeechSynth() : _tts = FlutterTts();

  final FlutterTts _tts;
  bool _ready = false;
  Completer<void> _done = Completer<void>()..complete();

  Future<void> _setUp() async {
    if (_ready) return;
    _ready = true;
    try {
      final bool indian = (await _tts.isLanguageAvailable('en-IN')) == true;
      await _tts.setLanguage(indian ? 'en-IN' : 'en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
  }

  @override
  Future<void> speak(String text) async {
    await _setUp();
    final Completer<void> done = _done = Completer<void>();
    try {
      await _tts.speak(text);
    } finally {
      if (!done.isCompleted) done.complete();
    }
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
    if (!_done.isCompleted) _done.complete();
  }

  @override
  Future<void> get done => _done.future;
}
