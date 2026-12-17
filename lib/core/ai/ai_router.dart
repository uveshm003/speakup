/// Everything the router needs to know, read fresh for each request.
class AiContext {
  const AiContext({
    required this.isPro,
    required this.online,
    required this.cloudConfigured,
    required this.cloudConsent,
    required this.cloudFeedbackLeft,
    required this.liveMinutesLeft,
    required this.onDeviceSupported,
    required this.onDeviceModelReady,
    required this.speechModelReady,
    this.cloudFeedbackEnabled = true,
    this.cloudLiveEnabled = true,
    this.cloudScenariosEnabled = true,
  });

  final bool isPro;
  final bool online;

  /// A Firebase project is set up in this build.
  final bool cloudConfigured;

  /// The user agreed to send transcripts and audio for cloud requests (rule 6).
  final bool cloudConsent;

  /// Cloud feedbacks left this month: Pro's allowance, or the free taste.
  final int cloudFeedbackLeft;

  /// Real-time roleplay minutes left this month (Pro only).
  final double liveMinutesLeft;

  /// The phone can run the on-device language model at all.
  final bool onDeviceSupported;

  /// The on-device language model is downloaded.
  final bool onDeviceModelReady;

  /// A speech-to-text model is downloaded.
  final bool speechModelReady;

  /// Remote kill switches, one per cloud feature.
  final bool cloudFeedbackEnabled;
  final bool cloudLiveEnabled;
  final bool cloudScenariosEnabled;

  bool get _cloudUsable => online && cloudConfigured && cloudConsent;

  bool get onDeviceReady => onDeviceSupported && onDeviceModelReady;
}

enum AiRoute { cloud, onDevice }

enum RoleplayRoute {
  /// Real-time two-way voice in the cloud (Pro).
  live,

  /// Hold to talk; speech to text, the on-device model and the phone's voice.
  pushToTalk,

  /// Neither is possible; the screen explains what to download.
  unavailable,
}

/// Picks where each AI request runs, following the plan's routing rules. Measurement (rule 1) never comes here: it always runs
/// on the phone. Callers try routes in order and move to the next on an error or timeout (rule 5).
abstract final class AiRouter {
  /// Rule 2: cloud when Pro or within the free taste, online and within allowance; else the on-device model; else none (the
  /// caller shows measured results only and offers the download).
  static List<AiRoute> feedback(AiContext c) => <AiRoute>[
    if (c._cloudUsable && c.cloudFeedbackEnabled && c.cloudFeedbackLeft > 0) AiRoute.cloud,
    if (c.onDeviceReady) AiRoute.onDevice,
  ];

  /// Rule 3: Gemini Live for Pro users who are online, else the on-device push-to-talk loop.
  static RoleplayRoute roleplay(AiContext c) {
    if (c.isPro && c._cloudUsable && c.cloudLiveEnabled && c.liveMinutesLeft > 0) return RoleplayRoute.live;
    if (c.onDeviceReady && c.speechModelReady) return RoleplayRoute.pushToTalk;
    return RoleplayRoute.unavailable;
  }

  /// Rule 4: on-device first; Pro falls back to the cloud when the on-device answer fails (or there is no on-device model).
  static List<AiRoute> scenarioWriting(AiContext c) => <AiRoute>[
    if (c.onDeviceReady) AiRoute.onDevice,
    if (c.isPro && c._cloudUsable && c.cloudScenariosEnabled) AiRoute.cloud,
  ];
}
