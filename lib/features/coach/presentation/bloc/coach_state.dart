import 'package:equatable/equatable.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/device_ai_support.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';

import '../../domain/entities/coach_preferences.dart';
import '../../domain/entities/coach_profile.dart';
import '../../domain/entities/coach_usage.dart';
import '../../domain/entities/entitlement.dart';
import '../../domain/services/coach_ai_context.dart';

enum CoachStatus { loading, ready }

/// A question the screen should put to the user, such as downloading off Wi-Fi.
class CoachPrompt extends Equatable {
  const CoachPrompt.offWifi(this.spec) : message = '';

  const CoachPrompt.message(this.message) : spec = null;

  final ModelSpec? spec;
  final String message;

  @override
  List<Object?> get props => <Object?>[spec?.id, message];
}

class CoachState extends Equatable {
  CoachState({
    this.status = CoachStatus.loading,
    this.support = DeviceAiSupport.none,
    this.profile,
    this.preferences = const CoachPreferences(),
    this.entitlement = Entitlement.free,
    CoachUsage? usage,
    this.monthTokens = 0,
    this.models = const <String, ModelState>{},
    this.allowances = CloudAllowances.none,
    this.cloudConfigured = false,
    this.prompt,
  }) : usage = usage ?? CoachUsage(month: CoachUsage.monthOf(DateTime.now()));

  final CoachStatus status;
  final DeviceAiSupport support;
  final CoachProfile? profile;
  final CoachPreferences preferences;
  final Entitlement entitlement;
  final CoachUsage usage;

  /// Cloud tokens used this month, from the cost log.
  final int monthTokens;
  final Map<String, ModelState> models;
  final CloudAllowances allowances;
  final bool cloudConfigured;
  final CoachPrompt? prompt;

  bool get isPro => entitlement.isPro;

  /// The coach records and analyses on the phone: not on the web.
  bool get available => support.speech;

  ModelState model(String id) => models[id] ?? ModelState.notInstalled;

  bool get hasSpeechModel => model(ModelCatalog.whisperTiny.id).isInstalled || model(ModelCatalog.whisperBase.id).isInstalled;

  bool get hasCoachModel => model(ModelCatalog.gemma.id).isInstalled;

  int get cloudFeedbackAllowance => isPro ? allowances.proFeedbackPerMonth : allowances.freeFeedbackPerMonth;

  AiContext aiContext({required bool online}) => CoachAiContext.build(
    isPro: isPro,
    online: online,
    cloudConfigured: cloudConfigured,
    preferences: preferences,
    usage: usage,
    allowances: allowances,
    support: support,
    models: models,
  );

  CoachState copyWith({
    CoachStatus? status,
    DeviceAiSupport? support,
    CoachProfile? profile,
    bool clearProfile = false,
    CoachPreferences? preferences,
    Entitlement? entitlement,
    CoachUsage? usage,
    int? monthTokens,
    Map<String, ModelState>? models,
    CloudAllowances? allowances,
    bool? cloudConfigured,
    CoachPrompt? prompt,
    bool clearPrompt = false,
  }) => CoachState(
    status: status ?? this.status,
    support: support ?? this.support,
    profile: clearProfile ? null : profile ?? this.profile,
    preferences: preferences ?? this.preferences,
    entitlement: entitlement ?? this.entitlement,
    usage: usage ?? this.usage,
    monthTokens: monthTokens ?? this.monthTokens,
    models: models ?? this.models,
    allowances: allowances ?? this.allowances,
    cloudConfigured: cloudConfigured ?? this.cloudConfigured,
    prompt: clearPrompt ? null : prompt ?? this.prompt,
  );

  @override
  List<Object?> get props => <Object?>[
    status,
    support.speech,
    support.languageModel,
    profile,
    preferences,
    entitlement,
    usage,
    monthTokens,
    models,
    allowances.feedbackEnabled,
    allowances.freeFeedbackPerMonth,
    cloudConfigured,
    prompt,
  ];
}
