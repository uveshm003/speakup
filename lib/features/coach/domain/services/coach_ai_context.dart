import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/device_ai_support.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';

import '../entities/coach_preferences.dart';
import '../entities/coach_usage.dart';

/// Builds the router's view of the world from what the coach knows.
abstract final class CoachAiContext {
  static AiContext build({
    required bool isPro,
    required bool online,
    required bool cloudConfigured,
    required CoachPreferences preferences,
    required CoachUsage usage,
    required CloudAllowances allowances,
    required DeviceAiSupport support,
    required Map<String, ModelState> models,
  }) {
    bool installed(String id) => models[id]?.isInstalled ?? false;
    final int feedbackAllowance = isPro ? allowances.proFeedbackPerMonth : allowances.freeFeedbackPerMonth;
    return AiContext(
      isPro: isPro,
      online: online,
      cloudConfigured: cloudConfigured,
      cloudConsent: preferences.hasCloudConsent,
      cloudFeedbackLeft: (feedbackAllowance - usage.cloudFeedback).clamp(0, 1 << 30),
      liveMinutesLeft: isPro ? (allowances.proLiveMinutesPerMonth - usage.liveMinutes).clamp(0, double.infinity) : 0,
      onDeviceSupported: support.languageModel,
      onDeviceModelReady: installed(ModelCatalog.gemma.id),
      speechModelReady: installed(ModelCatalog.whisperTiny.id) || installed(ModelCatalog.whisperBase.id),
      cloudFeedbackEnabled: allowances.feedbackEnabled,
      cloudLiveEnabled: allowances.liveEnabled,
      cloudScenariosEnabled: allowances.scenariosEnabled,
    );
  }
}
