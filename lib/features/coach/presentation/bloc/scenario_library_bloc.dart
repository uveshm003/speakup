import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/text_generator.dart';

import '../../domain/entities/coach_track.dart';
import '../../domain/entities/scenario.dart';
import '../../domain/repositories/scenario_repository.dart';
import '../../domain/repositories/usage_repository.dart';
import '../../domain/usecases/generate_scenario.dart';
import 'coach_state.dart';

sealed class ScenarioLibraryEvent extends Equatable {
  const ScenarioLibraryEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ScenarioLibraryLoadRequested extends ScenarioLibraryEvent {
  const ScenarioLibraryLoadRequested(this.track);

  final CoachTrack track;

  @override
  List<Object?> get props => <Object?>[track];
}

final class ScenarioGenerateRequested extends ScenarioLibraryEvent {
  const ScenarioGenerateRequested({this.focus = ''});

  final String focus;

  @override
  List<Object?> get props => <Object?>[focus];
}

final class ScenarioGeneratedDeleted extends ScenarioLibraryEvent {
  const ScenarioGeneratedDeleted(this.id);

  final String id;

  @override
  List<Object?> get props => <Object?>[id];
}

enum ScenarioLibraryStatus { loading, ready, failure }

class ScenarioLibraryState extends Equatable {
  const ScenarioLibraryState({
    this.status = ScenarioLibraryStatus.loading,
    this.track = CoachTrack.student,
    this.packs = const <ScenarioPack>[],
    this.generated = const <Scenario>[],
    this.generating = false,
    this.message = '',
    this.newScenarioId,
  });

  final ScenarioLibraryStatus status;
  final CoachTrack track;
  final List<ScenarioPack> packs;
  final List<Scenario> generated;
  final bool generating;
  final String message;

  /// The scenario just written, to open it.
  final String? newScenarioId;

  ScenarioLibraryState copyWith({
    ScenarioLibraryStatus? status,
    CoachTrack? track,
    List<ScenarioPack>? packs,
    List<Scenario>? generated,
    bool? generating,
    String? message,
    String? newScenarioId,
  }) => ScenarioLibraryState(
    status: status ?? this.status,
    track: track ?? this.track,
    packs: packs ?? this.packs,
    generated: generated ?? this.generated,
    generating: generating ?? this.generating,
    message: message ?? '',
    newScenarioId: newScenarioId,
  );

  @override
  List<Object?> get props => <Object?>[status, track, packs, generated, generating, message, newScenarioId];
}

class ScenarioLibraryBloc extends Bloc<ScenarioLibraryEvent, ScenarioLibraryState> {
  ScenarioLibraryBloc({
    required ScenarioRepository scenarios,
    required UsageRepository usage,
    required Future<AiServices> ai,
    required CoachState Function() coach,
    required void Function() onUsageChanged,
  }) : _scenarios = scenarios,
       _usage = usage,
       _ai = ai,
       _coach = coach,
       _onUsageChanged = onUsageChanged,
       super(const ScenarioLibraryState()) {
    on<ScenarioLibraryLoadRequested>(_onLoad);
    on<ScenarioGenerateRequested>(_onGenerate);
    on<ScenarioGeneratedDeleted>(_onDelete);
  }

  final ScenarioRepository _scenarios;
  final UsageRepository _usage;
  final Future<AiServices> _ai;
  final CoachState Function() _coach;
  final void Function() _onUsageChanged;

  Future<void> _onLoad(ScenarioLibraryLoadRequested event, Emitter<ScenarioLibraryState> emit) async {
    emit(state.copyWith(status: ScenarioLibraryStatus.loading, track: event.track));
    final packs = await _scenarios.packs(event.track);
    final generated = await _scenarios.generated();
    packs.match(
      (f) => emit(state.copyWith(status: ScenarioLibraryStatus.failure, message: f.message ?? 'Scenarios could not load.')),
      (List<ScenarioPack> p) => emit(
        state.copyWith(
          status: ScenarioLibraryStatus.ready,
          packs: p,
          generated: generated.getOrElse((_) => const <Scenario>[]).where((Scenario s) => s.track == event.track).toList(),
        ),
      ),
    );
  }

  Future<void> _onGenerate(ScenarioGenerateRequested event, Emitter<ScenarioLibraryState> emit) async {
    final CoachState coach = _coach();
    final profile = coach.profile;
    if (profile == null || state.generating) return;
    emit(state.copyWith(generating: true));
    final AiServices ai = await _ai;
    final List<AiRoute> routes = AiRouter.scenarioWriting(coach.aiContext(online: await ai.isOnline()));
    if (routes.isEmpty) {
      emit(state.copyWith(generating: false, message: 'Download the coach model in Coach settings to write scenarios for you.'));
      return;
    }
    AiRoute? used;
    void logTokens(TokenUsage u) => _usage.logTokens('scenario', u);
    final Scenario? s = await GenerateScenario((AiRoute r) async {
      used = r;
      return ai.generator(r, onUsage: logTokens);
    })(profile, routes: routes, focus: event.focus);
    if (s == null) {
      emit(state.copyWith(generating: false, message: 'The scenario could not be written. Try again.'));
      return;
    }
    if (used == AiRoute.cloud) {
      await _usage.addCloudScenario(DateTime.now());
      _onUsageChanged();
    }
    await _scenarios.saveGenerated(s);
    emit(state.copyWith(generating: false, generated: <Scenario>[s, ...state.generated], newScenarioId: s.id));
  }

  Future<void> _onDelete(ScenarioGeneratedDeleted event, Emitter<ScenarioLibraryState> emit) async {
    await _scenarios.deleteGenerated(event.id);
    emit(state.copyWith(generated: state.generated.where((Scenario s) => s.id != event.id).toList()));
  }
}
