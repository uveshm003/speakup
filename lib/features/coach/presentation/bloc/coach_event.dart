import 'package:equatable/equatable.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';

import '../../domain/entities/coach_preferences.dart';
import '../../domain/entities/coach_profile.dart';
import '../../domain/entities/entitlement.dart';

sealed class CoachEvent extends Equatable {
  const CoachEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CoachStarted extends CoachEvent {
  const CoachStarted();
}

final class CoachProfileSaved extends CoachEvent {
  const CoachProfileSaved(this.profile);

  final CoachProfile profile;

  @override
  List<Object?> get props => <Object?>[profile];
}

final class CoachPreferencesChanged extends CoachEvent {
  const CoachPreferencesChanged(this.preferences);

  final CoachPreferences preferences;

  @override
  List<Object?> get props => <Object?>[preferences];
}

/// Starts a download. Off Wi-Fi, the first request asks; [confirmed] goes ahead anyway.
final class CoachModelInstallRequested extends CoachEvent {
  const CoachModelInstallRequested(this.spec, {this.confirmed = false});

  final ModelSpec spec;
  final bool confirmed;

  @override
  List<Object?> get props => <Object?>[spec.id, confirmed];
}

final class CoachModelCancelRequested extends CoachEvent {
  const CoachModelCancelRequested(this.id);

  final String id;

  @override
  List<Object?> get props => <Object?>[id];
}

final class CoachModelDeleteRequested extends CoachEvent {
  const CoachModelDeleteRequested(this.id);

  final String id;

  @override
  List<Object?> get props => <Object?>[id];
}

final class CoachPromptConsumed extends CoachEvent {
  const CoachPromptConsumed();
}

final class CoachUsageRefreshRequested extends CoachEvent {
  const CoachUsageRefreshRequested();
}

/// Deletes takes, recordings, roleplays, reports, the profile and generated scenarios. Keeps downloaded models and the
/// month's usage counts.
final class CoachAllDataDeleteRequested extends CoachEvent {
  const CoachAllDataDeleteRequested();
}

final class CoachDebugProToggled extends CoachEvent {
  const CoachDebugProToggled(this.on);

  final bool on;

  @override
  List<Object?> get props => <Object?>[on];
}

final class CoachModelsUpdated extends CoachEvent {
  const CoachModelsUpdated(this.models);

  final Map<String, ModelState> models;

  @override
  List<Object?> get props => <Object?>[models];
}

final class CoachEntitlementUpdated extends CoachEvent {
  const CoachEntitlementUpdated(this.entitlement);

  final Entitlement entitlement;

  @override
  List<Object?> get props => <Object?>[entitlement];
}
