import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/ai_router.dart';

AiContext ctx({
  bool isPro = false,
  bool online = true,
  bool cloudConfigured = true,
  bool cloudConsent = true,
  int cloudFeedbackLeft = 3,
  double liveMinutesLeft = 30,
  bool onDeviceSupported = true,
  bool onDeviceModelReady = true,
  bool speechModelReady = true,
  bool cloudFeedbackEnabled = true,
  bool cloudLiveEnabled = true,
  bool cloudScenariosEnabled = true,
}) => AiContext(
  isPro: isPro,
  online: online,
  cloudConfigured: cloudConfigured,
  cloudConsent: cloudConsent,
  cloudFeedbackLeft: cloudFeedbackLeft,
  liveMinutesLeft: liveMinutesLeft,
  onDeviceSupported: onDeviceSupported,
  onDeviceModelReady: onDeviceModelReady,
  speechModelReady: speechModelReady,
  cloudFeedbackEnabled: cloudFeedbackEnabled,
  cloudLiveEnabled: cloudLiveEnabled,
  cloudScenariosEnabled: cloudScenariosEnabled,
);

void main() {
  group('feedback (rule 2)', () {
    test('tries the cloud first, then the phone', () {
      expect(AiRouter.feedback(ctx(isPro: true)), <AiRoute>[AiRoute.cloud, AiRoute.onDevice]);
    });

    test('a free user gets the cloud while the monthly taste lasts', () {
      expect(AiRouter.feedback(ctx(cloudFeedbackLeft: 1)), <AiRoute>[AiRoute.cloud, AiRoute.onDevice]);
      expect(AiRouter.feedback(ctx(cloudFeedbackLeft: 0)), <AiRoute>[AiRoute.onDevice]);
    });

    test('offline, the phone only', () {
      expect(AiRouter.feedback(ctx(isPro: true, online: false)), <AiRoute>[AiRoute.onDevice]);
    });

    test('no cloud without consent (rule 6), without a Firebase project, or when switched off remotely', () {
      expect(AiRouter.feedback(ctx(isPro: true, cloudConsent: false)), <AiRoute>[AiRoute.onDevice]);
      expect(AiRouter.feedback(ctx(isPro: true, cloudConfigured: false)), <AiRoute>[AiRoute.onDevice]);
      expect(AiRouter.feedback(ctx(isPro: true, cloudFeedbackEnabled: false)), <AiRoute>[AiRoute.onDevice]);
    });

    test('nothing to try means measured results only', () {
      expect(AiRouter.feedback(ctx(online: false, onDeviceModelReady: false)), isEmpty);
      expect(AiRouter.feedback(ctx(online: false, onDeviceSupported: false)), isEmpty);
    });
  });

  group('roleplay (rule 3)', () {
    test('Pro and online gets real-time voice', () {
      expect(AiRouter.roleplay(ctx(isPro: true)), RoleplayRoute.live);
    });

    test('free users, offline users and Pro users out of minutes get push-to-talk', () {
      expect(AiRouter.roleplay(ctx()), RoleplayRoute.pushToTalk);
      expect(AiRouter.roleplay(ctx(isPro: true, online: false)), RoleplayRoute.pushToTalk);
      expect(AiRouter.roleplay(ctx(isPro: true, liveMinutesLeft: 0)), RoleplayRoute.pushToTalk);
      expect(AiRouter.roleplay(ctx(isPro: true, cloudLiveEnabled: false)), RoleplayRoute.pushToTalk);
    });

    test('push-to-talk needs both the language model and a speech model', () {
      expect(AiRouter.roleplay(ctx(speechModelReady: false)), RoleplayRoute.unavailable);
      expect(AiRouter.roleplay(ctx(onDeviceModelReady: false)), RoleplayRoute.unavailable);
    });
  });

  group('scenario writing (rule 4)', () {
    test('on the phone first; Pro falls back to the cloud', () {
      expect(AiRouter.scenarioWriting(ctx()), <AiRoute>[AiRoute.onDevice]);
      expect(AiRouter.scenarioWriting(ctx(isPro: true)), <AiRoute>[AiRoute.onDevice, AiRoute.cloud]);
      expect(AiRouter.scenarioWriting(ctx(isPro: true, onDeviceModelReady: false)), <AiRoute>[AiRoute.cloud]);
      expect(AiRouter.scenarioWriting(ctx(onDeviceModelReady: false)), isEmpty);
    });
  });
}
