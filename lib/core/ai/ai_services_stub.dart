import 'ai_router.dart';
import 'ai_services.dart';
import 'device_ai_support.dart';
import 'models/model_manager.dart';
import 'speech_analyzer.dart';
import 'text_generator.dart';
import 'voice/roleplay_partner.dart';

Future<AiServices> createAiServices() async => const NoAiServices();

/// The web build, and tests that need no AI.
class NoAiServices implements AiServices {
  const NoAiServices();

  @override
  DeviceAiSupport get support => DeviceAiSupport.none;

  @override
  ModelManager? get models => null;

  @override
  SpeechAnalyzer? get analyzer => null;

  @override
  Future<bool> isOnline() async => false;

  @override
  bool get cloudConfigured => false;

  @override
  CloudAllowances get allowances => CloudAllowances.none;

  @override
  Future<TextGenerator?> generator(AiRoute route, {void Function(TokenUsage usage)? onUsage}) async => null;

  @override
  Future<String> newTakePath(String takeId) => throw UnsupportedError('Recording takes needs the mobile app.');

  @override
  Future<String?> finishTakeAudio(String tempPath, String takeId, {required bool keep}) async => null;

  @override
  Future<void> deleteAudio(String path) async {}

  @override
  Future<RoleplayPartner?> roleplayPartner({
    required RoleplayRoute route,
    required String system,
    required String openingLine,
    required int maxPartnerTurns,
    required Duration maxDuration,
    void Function(TokenUsage usage)? onUsage,
  }) async => null;

  @override
  Future<void> releaseModels() async {}
}
