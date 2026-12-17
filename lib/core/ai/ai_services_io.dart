import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'ai_router.dart';
import 'ai_services.dart';
import 'cloud/cloud_ai.dart';
import 'cloud/live_partner.dart';
import 'device_ai_support.dart';
import 'models/model_manager.dart';
import 'models/model_manager_io.dart';
import 'speech/sherpa_speech_analyzer.dart';
import 'speech_analyzer.dart';
import 'text/edge_text_generator.dart';
import 'text_generator.dart';
import 'voice/coach_recorder.dart';
import 'voice/push_to_talk_partner.dart';
import 'voice/roleplay_partner.dart';
import 'voice/tts_speech_synth.dart';

Future<AiServices> createAiServices() async {
  final DeviceAiSupport support = await DeviceAiSupport.detect();
  final Directory support0 = await getApplicationSupportDirectory();
  final Directory root = Directory('${support0.path}/coach');
  final Directory cache = Directory('${(await getTemporaryDirectory()).path}/coach');
  final Directory docs = Directory('${(await getApplicationDocumentsDirectory()).path}/coach_recordings');
  final ModelManagerIo models = ModelManagerIo(
    root: Directory('${root.path}/models'),
    languageModelSupported: support.languageModel,
    unsupportedReason: support.reason,
  );
  if (support.languageModel) {
    try {
      await EdgeTextGenerator.initialise();
    } catch (_) {}
  }
  await models.refresh();
  final CloudAi? cloud = await CloudAi.start();
  return IoAiServices._(support, models, SherpaSpeechAnalyzer(models: models, workDir: root), cloud, cache, docs);
}

class IoAiServices implements AiServices {
  IoAiServices._(this.support, this._models, this._analyzer, this._cloud, this._cache, this._recordings);

  @override
  final DeviceAiSupport support;
  final ModelManagerIo _models;
  final SherpaSpeechAnalyzer _analyzer;
  final CloudAi? _cloud;
  final Directory _cache;
  final Directory _recordings;
  EdgeTextGenerator? _edge;

  @override
  ModelManager get models => _models;

  @override
  SpeechAnalyzer get analyzer => _analyzer;

  @override
  bool get cloudConfigured => _cloud != null;

  @override
  CloudAllowances get allowances {
    final CloudLimits? l = _cloud?.limits;
    if (l == null) return CloudAllowances.none;
    return CloudAllowances(
      feedbackEnabled: l.feedbackEnabled,
      liveEnabled: l.liveEnabled,
      scenariosEnabled: l.scenariosEnabled,
      freeFeedbackPerMonth: l.freeFeedbackPerMonth,
      proFeedbackPerMonth: l.proFeedbackPerMonth,
      proLiveMinutesPerMonth: l.proLiveMinutesPerMonth,
      liveSessionMaxMinutes: l.liveSessionMaxMinutes,
    );
  }

  @override
  Future<TextGenerator?> generator(AiRoute route, {void Function(TokenUsage usage)? onUsage}) async {
    switch (route) {
      case AiRoute.cloud:
        return _cloud?.text(onUsage: onUsage);
      case AiRoute.onDevice:
        if (!support.languageModel || !_models.stateOf('gemma-4-e2b-it').isInstalled) return null;
        return _edge ??= EdgeTextGenerator();
    }
  }

  @override
  Future<String> newTakePath(String takeId) async {
    await _cache.create(recursive: true);
    return '${_cache.path}/$takeId.wav';
  }

  @override
  Future<String> keepTakeAudio(String tempPath, String takeId) async {
    await _recordings.create(recursive: true);
    final String target = '${_recordings.path}/$takeId.wav';
    await File(tempPath).rename(target).catchError((Object _) async => File(tempPath).copy(target));
    return target;
  }

  @override
  Future<RoleplayPartner?> roleplayPartner({
    required RoleplayRoute route,
    required String system,
    required String openingLine,
    required int maxPartnerTurns,
    required Duration maxDuration,
    void Function(TokenUsage usage)? onUsage,
  }) async {
    switch (route) {
      case RoleplayRoute.live:
        final CloudAi? cloud = _cloud;
        if (cloud == null) return null;
        return LivePartner(
          model: cloud.live(system: system),
          recorder: CoachRecorder(),
          openingLine: openingLine,
          maxDuration: maxDuration,
          onUsage: onUsage,
        );
      case RoleplayRoute.pushToTalk:
        final String? stt = _models.preferredSpeechModel;
        final TextGenerator? gen = await generator(AiRoute.onDevice);
        if (stt == null || gen == null) return null;
        return PushToTalkPartner(
          generator: gen,
          analyzer: _analyzer,
          sttModelId: stt,
          synth: TtsSpeechSynth(),
          recorder: CoachRecorder(),
          workDir: _cache,
          system: system,
          openingLine: openingLine,
          maxPartnerTurns: maxPartnerTurns,
        );
      case RoleplayRoute.unavailable:
        return null;
    }
  }

  @override
  Future<void> releaseModels() async {
    await _edge?.release();
  }
}
