import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';

import '../../domain/entities/coach_preferences.dart';
import '../../domain/entities/coach_profile.dart';
import '../../domain/entities/coach_usage.dart';
import '../../domain/entities/entitlement.dart';
import '../../domain/repositories/coach_profile_repository.dart';
import '../../domain/repositories/coach_records_repository.dart';
import '../../domain/repositories/entitlement_repository.dart';
import '../../domain/repositories/take_repository.dart';
import '../../domain/repositories/usage_repository.dart';
import 'coach_event.dart';
import 'coach_state.dart';

/// The coach's shared state: profile, preferences, Pro, models, allowances and this month's usage.
class CoachBloc extends Bloc<CoachEvent, CoachState> {
  CoachBloc({
    required Future<AiServices> ai,
    required CoachProfileRepository profiles,
    required TakeRepository takes,
    required CoachRecordsRepository records,
    required UsageRepository usage,
    required EntitlementRepository entitlements,
    DateTime Function()? clock,
  }) : _aiFuture = ai,
       _profiles = profiles,
       _takes = takes,
       _records = records,
       _usage = usage,
       _entitlements = entitlements,
       _clock = clock ?? DateTime.now,
       super(CoachState()) {
    on<CoachStarted>(_onStarted);
    on<CoachProfileSaved>(_onProfileSaved);
    on<CoachPreferencesChanged>(_onPreferencesChanged);
    on<CoachModelInstallRequested>(_onInstall);
    on<CoachModelCancelRequested>((CoachModelCancelRequested e, Emitter<CoachState> emit) async => (await _aiFuture).models?.cancel(e.id));
    on<CoachModelDeleteRequested>(_onDelete);
    on<CoachPromptConsumed>((CoachPromptConsumed e, Emitter<CoachState> emit) => emit(state.copyWith(clearPrompt: true)));
    on<CoachUsageRefreshRequested>((CoachUsageRefreshRequested e, Emitter<CoachState> emit) => _refreshUsage(emit));
    on<CoachAllDataDeleteRequested>(_onDeleteAll);
    on<CoachDebugProToggled>((CoachDebugProToggled e, Emitter<CoachState> emit) => _entitlements.setDebugPro(e.on));
    on<CoachModelsUpdated>((CoachModelsUpdated e, Emitter<CoachState> emit) => emit(state.copyWith(models: e.models)));
    on<CoachEntitlementUpdated>((CoachEntitlementUpdated e, Emitter<CoachState> emit) => emit(state.copyWith(entitlement: e.entitlement)));
  }

  final Future<AiServices> _aiFuture;
  final CoachProfileRepository _profiles;
  final TakeRepository _takes;
  final CoachRecordsRepository _records;
  final UsageRepository _usage;
  final EntitlementRepository _entitlements;
  final DateTime Function() _clock;
  StreamSubscription<Map<String, ModelState>>? _modelSub;
  final Set<String> _checking = <String>{};
  StreamSubscription<Entitlement>? _proSub;

  Future<void> _onStarted(CoachStarted event, Emitter<CoachState> emit) async {
    final CoachProfile? profile = (await _profiles.profile()).getOrElse((_) => null);
    final CoachPreferences prefs = (await _profiles.preferences()).getOrElse((_) => const CoachPreferences());
    emit(state.copyWith(profile: profile, preferences: prefs, entitlement: _entitlements.current));
    _proSub ??= _entitlements.changes.listen((Entitlement e) => add(CoachEntitlementUpdated(e)));
    unawaited(_entitlements.start());
    final AiServices ai = await _aiFuture;
    final ModelManager? models = ai.models;
    final Map<String, ModelState> states = <String, ModelState>{
      if (models != null)
        for (final ModelSpec m in ModelCatalog.all) m.id: models.stateOf(m.id),
    };
    _modelSub ??= models?.changes.listen((Map<String, ModelState> m) => add(CoachModelsUpdated(m)));
    emit(
      state.copyWith(
        status: CoachStatus.ready,
        support: ai.support,
        models: states,
        allowances: ai.allowances,
        cloudConfigured: ai.cloudConfigured,
        entitlement: _entitlements.current,
      ),
    );
    await _refreshUsage(emit);
  }

  Future<void> _refreshUsage(Emitter<CoachState> emit) async {
    final DateTime now = _clock();
    final CoachUsage usage = (await _usage.month(now)).getOrElse((_) => CoachUsage(month: CoachUsage.monthOf(now)));
    final String month = CoachUsage.monthOf(now);
    final int tokens = (await _usage.tokenLog())
        .getOrElse((_) => const [])
        .where((e) => CoachUsage.monthOf(e.at) == month)
        .fold(0, (int sum, e) => sum + e.inputTokens + e.outputTokens);
    final AiServices ai = await _aiFuture;
    emit(state.copyWith(usage: usage, monthTokens: tokens, allowances: ai.allowances));
  }

  Future<void> _onProfileSaved(CoachProfileSaved event, Emitter<CoachState> emit) async {
    final result = await _profiles.saveProfile(event.profile);
    emit(
      result.isRight()
          ? state.copyWith(profile: event.profile)
          : state.copyWith(prompt: const CoachPrompt.message('Your answers could not be saved. Check that there is free space, then try again.')),
    );
  }

  Future<void> _onPreferencesChanged(CoachPreferencesChanged event, Emitter<CoachState> emit) async {
    final result = await _profiles.savePreferences(event.preferences);
    emit(
      result.isRight()
          ? state.copyWith(preferences: event.preferences)
          : state.copyWith(prompt: const CoachPrompt.message('That choice could not be saved. Check that there is free space, then try again.')),
    );
  }

  Future<void> _onInstall(CoachModelInstallRequested event, Emitter<CoachState> emit) async {
    final ModelManager? models = (await _aiFuture).models;
    // Pressed twice, it would ask twice.
    if (models == null || !_checking.add(event.spec.id)) return;
    final DownloadCheck check;
    try {
      check = await models.check(event.spec);
    } finally {
      _checking.remove(event.spec.id);
    }
    if (!check.enoughSpace) {
      emit(
        state.copyWith(
          prompt: CoachPrompt.message('Not enough free space. ${event.spec.title} needs ${event.spec.sizeLabel} and a little room to spare.'),
        ),
      );
      return;
    }
    if (!check.onWifi && !event.confirmed) {
      emit(state.copyWith(prompt: CoachPrompt.offWifi(event.spec)));
      return;
    }
    try {
      await models.install(event.spec);
    } catch (_) {
      // The model's state carries the reason, and the screen shows it.
    }
  }

  Future<void> _onDelete(CoachModelDeleteRequested event, Emitter<CoachState> emit) async {
    final AiServices ai = await _aiFuture;
    if (event.id == ModelCatalog.gemma.id) await ai.releaseModels();
    await ai.models?.delete(event.id);
  }

  Future<void> _onDeleteAll(CoachAllDataDeleteRequested event, Emitter<CoachState> emit) async {
    // Each part is tried even when one fails, so as little as possible stays behind.
    final List<bool> done = <bool>[(await _takes.deleteAll()).isRight(), (await _records.clear()).isRight(), (await _profiles.clear()).isRight()];
    if (done.contains(false)) {
      emit(state.copyWith(prompt: const CoachPrompt.message('Not all of your coach data could be deleted. Try again.')));
      return;
    }
    emit(state.copyWith(clearProfile: true, preferences: const CoachPreferences(), prompt: const CoachPrompt.message('Your coach data is deleted.')));
  }

  @override
  Future<void> close() async {
    await _modelSub?.cancel();
    await _proSub?.cancel();
    return super.close();
  }
}
