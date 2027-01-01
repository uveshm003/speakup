import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import 'ai_router.dart';
import 'device_ai_support.dart';
import 'models/model_manager.dart';
import 'speech_analyzer.dart';
import 'text_generator.dart';
import 'voice/roleplay_partner.dart';

import 'ai_services_stub.dart' if (dart.library.io) 'ai_services_io.dart' as platform;

/// Everything the coach needs from the AI layer, built once at start-up. On the web every part is missing and the coach
/// explains that it needs the mobile app.
abstract class AiServices {
  static Future<AiServices> create() => platform.createAiServices();

  /// The app's one instance, started in `main`.
  static Future<AiServices> get shared => _shared ??= create();
  static Future<AiServices>? _shared;

  @visibleForTesting
  static set shared(Future<AiServices> services) => _shared = services;

  DeviceAiSupport get support;

  /// Null on the web.
  ModelManager? get models;

  /// Null on the web.
  SpeechAnalyzer? get analyzer;

  /// Whether any network is connected. Cloud calls still fail over to the phone when it is not reachable.
  Future<bool> isOnline();

  /// Whether the build has a Firebase project and it started.
  bool get cloudConfigured;

  /// The monthly allowances and kill switches, as the server last said.
  CloudAllowances get allowances;

  /// The generator for [route], or null when it cannot run now. [onUsage] logs each cloud call's tokens.
  Future<TextGenerator?> generator(AiRoute route, {void Function(TokenUsage usage)? onUsage});

  /// Where takes are recorded before analysis.
  Future<String> newTakePath(String takeId);

  /// After analysis: moves the recording to permanent storage when [keep], else deletes it. Returns the kept path.
  Future<String?> finishTakeAudio(String tempPath, String takeId, {required bool keep});

  /// Deletes a kept recording.
  Future<void> deleteAudio(String path);

  Future<RoleplayPartner?> roleplayPartner({
    required RoleplayRoute route,
    required String system,
    required String openingLine,
    required int maxPartnerTurns,
    required Duration maxDuration,
    void Function(TokenUsage usage)? onUsage,
  });

  /// Frees the on-device model's memory.
  Future<void> releaseModels();
}

/// What the server allows, read from Remote Config. Off when the build has no cloud.
class CloudAllowances extends Equatable {
  const CloudAllowances({
    required this.feedbackEnabled,
    required this.liveEnabled,
    required this.scenariosEnabled,
    required this.freeFeedbackPerMonth,
    required this.proFeedbackPerMonth,
    required this.proLiveMinutesPerMonth,
    required this.liveSessionMaxMinutes,
  });

  static const CloudAllowances none = CloudAllowances(
    feedbackEnabled: false,
    liveEnabled: false,
    scenariosEnabled: false,
    freeFeedbackPerMonth: 0,
    proFeedbackPerMonth: 0,
    proLiveMinutesPerMonth: 0,
    liveSessionMaxMinutes: 0,
  );

  final bool feedbackEnabled;
  final bool liveEnabled;
  final bool scenariosEnabled;
  final int freeFeedbackPerMonth;
  final int proFeedbackPerMonth;
  final int proLiveMinutesPerMonth;
  final int liveSessionMaxMinutes;

  @override
  List<Object?> get props => <Object?>[
    feedbackEnabled,
    liveEnabled,
    scenariosEnabled,
    freeFeedbackPerMonth,
    proFeedbackPerMonth,
    proLiveMinutesPerMonth,
    liveSessionMaxMinutes,
  ];
}
