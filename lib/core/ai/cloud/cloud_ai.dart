import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart' hide ChatSession;
import 'package:firebase_ai/firebase_ai.dart' as fai show ChatSession;
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';

import '../text_generator.dart';
import 'cloud_config.dart';

/// Server-side limits and kill switches, from Firebase Remote Config. The defaults are what a fresh install uses before the
/// first fetch, and what the app uses when the fetch fails.
class CloudLimits {
  const CloudLimits({
    this.feedbackEnabled = true,
    this.liveEnabled = true,
    this.scenariosEnabled = true,
    this.freeFeedbackPerMonth = 3,
    this.proFeedbackPerMonth = 150,
    this.proLiveMinutesPerMonth = 60,
    this.liveSessionMaxMinutes = 10,
  });

  final bool feedbackEnabled;
  final bool liveEnabled;
  final bool scenariosEnabled;
  final int freeFeedbackPerMonth;
  final int proFeedbackPerMonth;
  final int proLiveMinutesPerMonth;
  final int liveSessionMaxMinutes;

  static const CloudLimits off = CloudLimits(feedbackEnabled: false, liveEnabled: false, scenariosEnabled: false);

  static Map<String, Object> get defaults => <String, Object>{
    'cloud_feedback_enabled': true,
    'cloud_live_enabled': true,
    'cloud_scenarios_enabled': true,
    'free_cloud_feedback_per_month': 3,
    'pro_cloud_feedback_per_month': 150,
    'pro_live_minutes_per_month': 60,
    'live_session_max_minutes': 10,
  };

  factory CloudLimits.fromRemote(FirebaseRemoteConfig rc) => CloudLimits(
    feedbackEnabled: rc.getBool('cloud_feedback_enabled'),
    liveEnabled: rc.getBool('cloud_live_enabled'),
    scenariosEnabled: rc.getBool('cloud_scenarios_enabled'),
    freeFeedbackPerMonth: rc.getInt('free_cloud_feedback_per_month'),
    proFeedbackPerMonth: rc.getInt('pro_cloud_feedback_per_month'),
    proLiveMinutesPerMonth: rc.getInt('pro_live_minutes_per_month'),
    liveSessionMaxMinutes: rc.getInt('live_session_max_minutes'),
  );
}

/// Firebase AI Logic (Gemini) with App Check. Nothing here runs unless the build has a Firebase project (see [CloudConfig]).
class CloudAi {
  CloudAi._(this._ai, this.limits);

  final FirebaseAI _ai;
  CloudLimits limits;

  /// Starts Firebase and App Check, and reads the limits. Returns null when the build has no Firebase project or start-up
  /// fails: the app then runs on the phone alone.
  static Future<CloudAi?> start() async {
    final FirebaseOptions? options = CloudConfig.options;
    if (options == null) return null;
    try {
      await Firebase.initializeApp(options: options);
      await FirebaseAppCheck.instance.activate(
        providerAndroid: CloudConfig.appCheckDebug ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
        providerApple: CloudConfig.appCheckDebug ? const AppleDebugProvider() : const AppleAppAttestWithDeviceCheckFallbackProvider(),
      );
      final FirebaseRemoteConfig rc = FirebaseRemoteConfig.instance;
      await rc.setDefaults(CloudLimits.defaults);
      await rc.setConfigSettings(RemoteConfigSettings(fetchTimeout: const Duration(seconds: 10), minimumFetchInterval: const Duration(hours: 1)));
      CloudLimits limits = CloudLimits.fromRemote(rc);
      final CloudAi cloud = CloudAi._(FirebaseAI.googleAI(), limits);
      unawaited(rc.fetchAndActivate().then((_) => cloud.limits = CloudLimits.fromRemote(rc)).catchError((Object _) => cloud.limits));
      return cloud;
    } catch (_) {
      return null;
    }
  }

  CloudTextGenerator text({void Function(TokenUsage usage)? onUsage}) => CloudTextGenerator(_ai, CloudConfig.textModel, onUsage);

  LiveGenerativeModel live({required String system, String voice = 'Puck'}) => _ai.liveGenerativeModel(
    model: CloudConfig.liveModel,
    systemInstruction: Content.system(system),
    liveGenerationConfig: LiveGenerationConfig(
      responseModalities: <ResponseModalities>[ResponseModalities.audio],
      speechConfig: SpeechConfig(voiceName: voice),
      inputAudioTranscription: AudioTranscriptionConfig(),
      outputAudioTranscription: AudioTranscriptionConfig(),
    ),
  );
}

class CloudTextGenerator implements TextGenerator {
  CloudTextGenerator(this._ai, this.modelId, this._onUsage);

  final FirebaseAI _ai;
  final void Function(TokenUsage usage)? _onUsage;

  @override
  final String modelId;

  void _log(UsageMetadata? u) {
    if (u == null || _onUsage == null) return;
    _onUsage(TokenUsage(model: modelId, inputTokens: u.promptTokenCount ?? 0, outputTokens: u.candidatesTokenCount ?? 0, at: DateTime.now()));
  }

  @override
  Future<String> generate(TextRequest request) async {
    final GenerativeModel model = _ai.generativeModel(
      model: modelId,
      systemInstruction: request.system.isEmpty ? null : Content.system(request.system),
      generationConfig: GenerationConfig(
        temperature: request.temperature,
        maxOutputTokens: request.maxOutputTokens,
        responseMimeType: request.jsonSchema == null ? null : 'application/json',
        responseJsonSchema: request.jsonSchema,
      ),
    );
    final GenerateContentResponse r = await model.generateContent(<Content>[Content.text(request.prompt)]);
    _log(r.usageMetadata);
    final String? text = r.text;
    if (text == null || text.isEmpty) throw const FormatException('empty answer');
    return text;
  }

  @override
  Future<ChatSession> openChat({required String system, double temperature = 0.7, int maxOutputTokens = 256}) async {
    final GenerativeModel model = _ai.generativeModel(
      model: modelId,
      systemInstruction: Content.system(system),
      generationConfig: GenerationConfig(temperature: temperature, maxOutputTokens: maxOutputTokens),
    );
    return _CloudChat(model.startChat(), _log);
  }
}

class _CloudChat implements ChatSession {
  _CloudChat(this._chat, this._log);

  final fai.ChatSession _chat;
  final void Function(UsageMetadata?) _log;

  @override
  Stream<String> send(String userText) async* {
    UsageMetadata? last;
    await for (final GenerateContentResponse r in _chat.sendMessageStream(Content.text(userText))) {
      last = r.usageMetadata ?? last;
      final String? t = r.text;
      if (t != null && t.isNotEmpty) yield t;
    }
    _log(last);
  }

  @override
  Future<void> close() async {}
}
