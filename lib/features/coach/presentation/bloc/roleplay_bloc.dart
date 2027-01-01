import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:speakup/core/ai/ai_router.dart';
import 'package:speakup/core/ai/ai_services.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/core/ai/voice/roleplay_partner.dart';

import '../../domain/entities/ai_output_report.dart';
import '../../domain/entities/roleplay_session.dart';
import '../../domain/entities/scenario.dart';
import '../../domain/repositories/coach_records_repository.dart';
import '../../domain/repositories/usage_repository.dart';
import '../../domain/services/prompts/roleplay_prompt.dart';
import 'coach_state.dart';

sealed class RoleplayEvent extends Equatable {
  const RoleplayEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class RoleplayStartRequested extends RoleplayEvent {
  const RoleplayStartRequested();
}

final class RoleplayTalkPressed extends RoleplayEvent {
  const RoleplayTalkPressed();
}

final class RoleplayTalkReleased extends RoleplayEvent {
  const RoleplayTalkReleased();
}

final class RoleplayEndRequested extends RoleplayEvent {
  const RoleplayEndRequested();
}

final class RoleplayAiOutputReported extends RoleplayEvent {
  const RoleplayAiOutputReported(this.report);

  final AiOutputReport report;

  @override
  List<Object?> get props => <Object?>[report];
}

final class RoleplayPartnerChanged extends RoleplayEvent {
  const RoleplayPartnerChanged(this.partner);

  final RoleplayState partner;

  @override
  List<Object?> get props => <Object?>[partner.status, partner.lines.length, partner.seconds, partner.error, partner.notice];
}

class RoleplayBlocState extends Equatable {
  const RoleplayBlocState({
    this.route,
    this.partner = const RoleplayState(),
    this.saved = false,
    this.saveFailed = false,
    this.unavailableReason = '',
  });

  final RoleplayRoute? route;
  final RoleplayState partner;
  final bool saved;

  /// The conversation is over and could not be kept.
  final bool saveFailed;

  /// Why roleplay cannot start, in words for the user.
  final String unavailableReason;

  bool get live => route == RoleplayRoute.live;

  RoleplayBlocState copyWith({RoleplayRoute? route, RoleplayState? partner, bool? saved, bool? saveFailed, String? unavailableReason}) =>
      RoleplayBlocState(
        route: route ?? this.route,
        partner: partner ?? this.partner,
        saved: saved ?? this.saved,
        saveFailed: saveFailed ?? this.saveFailed,
        unavailableReason: unavailableReason ?? this.unavailableReason,
      );

  @override
  List<Object?> get props => <Object?>[
    route,
    partner.status,
    partner.lines.length,
    partner.lines.isEmpty ? '' : partner.lines.last.text,
    partner.seconds.floor(),
    partner.error,
    partner.notice,
    saved,
    saveFailed,
    unavailableReason,
  ];
}

class RoleplayBloc extends Bloc<RoleplayEvent, RoleplayBlocState> {
  RoleplayBloc({
    required this.scenario,
    required Future<AiServices> ai,
    required CoachRecordsRepository records,
    required UsageRepository usage,
    required CoachState Function() coach,
    required void Function() onUsageChanged,
    Future<void> Function()? coachReady,
  }) : _ai = ai,
       _coachReady = coachReady,
       _records = records,
       _usage = usage,
       _coach = coach,
       _onUsageChanged = onUsageChanged,
       super(const RoleplayBlocState()) {
    on<RoleplayStartRequested>(_onStart);
    on<RoleplayTalkPressed>((RoleplayTalkPressed e, Emitter<RoleplayBlocState> emit) => _partner?.startTalking());
    on<RoleplayTalkReleased>((RoleplayTalkReleased e, Emitter<RoleplayBlocState> emit) => _partner?.stopTalking());
    on<RoleplayEndRequested>((RoleplayEndRequested e, Emitter<RoleplayBlocState> emit) => _partner?.end());
    on<RoleplayPartnerChanged>(_onPartnerChanged);
    on<RoleplayAiOutputReported>((RoleplayAiOutputReported e, Emitter<RoleplayBlocState> emit) => _records.saveReport(e.report));
  }

  final Scenario scenario;
  final Future<AiServices> _ai;
  final CoachRecordsRepository _records;
  final UsageRepository _usage;
  final CoachState Function() _coach;

  /// Waits for the coach to know what this phone can do. A roleplay can be the first thing someone opens, from a saved take.
  final Future<void> Function()? _coachReady;
  final void Function() _onUsageChanged;
  RoleplayPartner? _partner;
  StreamSubscription<RoleplayState>? _sub;

  /// Set once the page is gone, so a partner that was still getting ready does not start talking.
  bool _closing = false;

  Future<void> _onStart(RoleplayStartRequested event, Emitter<RoleplayBlocState> emit) async {
    if (_partner != null) return;
    final AiServices ai = await _ai;
    await _coachReady?.call();
    final CoachState coach = _coach();
    final RoleplayRoute route = AiRouter.roleplay(coach.aiContext(online: await ai.isOnline()));
    if (route == RoleplayRoute.unavailable) {
      emit(
        state.copyWith(
          route: route,
          unavailableReason: !coach.support.languageModel
              ? coach.support.reason
              : 'Roleplay on the phone needs the speech model and the coach model. Download them in Coach settings.',
        ),
      );
      return;
    }
    final String opening = scenario.openingLine.isEmpty ? 'Hello. Shall we begin?' : scenario.openingLine;
    void logTokens(TokenUsage u) => _usage.logTokens(route == RoleplayRoute.live ? 'live' : 'roleplay', u);
    final RoleplayPartner? partner = await ai.roleplayPartner(
      route: route,
      system: RoleplayPrompt.system(scenario, coach.profile),
      openingLine: opening,
      maxPartnerTurns: RoleplayPrompt.turns,
      maxDuration: Duration(minutes: coach.allowances.liveSessionMaxMinutes.clamp(1, 30)),
      onUsage: logTokens,
    );
    if (partner == null) {
      emit(state.copyWith(route: RoleplayRoute.unavailable, unavailableReason: 'Roleplay could not start. Try again.'));
      return;
    }
    if (_closing) {
      await partner.end();
      return;
    }
    _partner = partner;
    _sub = partner.states.listen((RoleplayState s) => add(RoleplayPartnerChanged(s)));
    emit(state.copyWith(route: route, partner: partner.state));
    await partner.start();
  }

  Future<void> _onPartnerChanged(RoleplayPartnerChanged event, Emitter<RoleplayBlocState> emit) async {
    emit(state.copyWith(partner: event.partner));
    if (event.partner.status == RoleplayStatus.ended && !state.saved) {
      final bool kept = await _saveOnce(event.partner);
      emit(state.copyWith(saved: true, saveFailed: !kept));
    }
  }

  /// Ending and leaving can happen together, and both save. A call saved twice would also use up its minutes twice.
  Future<bool> _saveOnce(RoleplayState s) => _saving ??= _save(s);
  Future<bool>? _saving;

  Future<bool> _save(RoleplayState s) async {
    if (state.live && s.seconds > 0) {
      await _usage.addLiveSeconds(DateTime.now(), s.seconds);
      _onUsageChanged();
    }
    if (s.lines.where((RoleplayLine l) => l.speaker == RoleplaySpeaker.user).isEmpty) return true;
    final result = await _records.saveRoleplay(
      RoleplaySession(
        id: 'rp_${DateTime.now().millisecondsSinceEpoch}',
        scenarioId: scenario.id,
        scenarioTitle: scenario.title,
        persona: scenario.persona,
        live: state.live,
        createdAt: DateTime.now(),
        seconds: s.seconds,
        lines: s.lines,
      ),
    );
    return result.isRight();
  }

  @override
  Future<void> close() async {
    _closing = true;
    final RoleplayPartner? p = _partner;
    if (p != null && p.state.status != RoleplayStatus.ended) {
      await p.end();
    }
    // Also when the end was still on its way here.
    if (p != null) await _saveOnce(p.state);
    await _sub?.cancel();
    return super.close();
  }
}
