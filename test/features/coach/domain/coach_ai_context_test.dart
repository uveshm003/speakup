import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/device_ai_support.dart';
import 'package:speakup/core/ai/models/model_manager.dart';
import 'package:speakup/features/coach/domain/entities/coach_preferences.dart';
import 'package:speakup/features/coach/domain/entities/coach_usage.dart';
import 'package:speakup/features/coach/domain/services/coach_ai_context.dart';

void main() {
  const CloudAllowances allowances = CloudAllowances(
    feedbackEnabled: true,
    liveEnabled: true,
    scenariosEnabled: true,
    freeFeedbackPerMonth: 3,
    proFeedbackPerMonth: 150,
    proLiveMinutesPerMonth: 60,
    liveSessionMaxMinutes: 10,
  );

  AiContext build({bool isPro = false, int used = 0, double liveSeconds = 0, Map<String, ModelState> models = const <String, ModelState>{}}) =>
      CoachAiContext.build(
        isPro: isPro,
        online: true,
        cloudConfigured: true,
        preferences: const CoachPreferences(cloudConsentVersion: CoachPreferences.currentCloudConsentVersion),
        usage: CoachUsage(month: '2026-12', cloudFeedback: used, liveSeconds: liveSeconds),
        allowances: allowances,
        support: const DeviceAiSupport(speech: true, languageModel: true),
        models: models,
      );

  test('free users get the monthly taste; Pro gets the Pro allowance', () {
    expect(build(used: 2).cloudFeedbackLeft, 1);
    expect(build(used: 5).cloudFeedbackLeft, 0);
    expect(build(isPro: true, used: 5).cloudFeedbackLeft, 145);
  });

  test('live minutes are Pro only and run down with use', () {
    expect(build(liveSeconds: 0).liveMinutesLeft, 0);
    expect(build(isPro: true, liveSeconds: 600).liveMinutesLeft, 50);
  });

  test('either Whisper model counts as a speech model', () {
    expect(build().speechModelReady, isFalse);
    expect(build(models: const <String, ModelState>{'whisper-base.en': ModelState(ModelPhase.installed)}).speechModelReady, isTrue);
    expect(build(models: const <String, ModelState>{'gemma-4-e2b-it': ModelState(ModelPhase.installed)}).onDeviceReady, isTrue);
  });
}
