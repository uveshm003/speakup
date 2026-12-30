import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_event.dart';

import '../../support/memory_repositories.dart';

void main() {
  test('the challenge day turns over at midnight, not 24 hours after joining', () {
    final ChallengeProgress p = ChallengeProgress(challengeId: 'x', enrolledAt: DateTime(2026, 3, 7, 23));
    expect(p.dayOn(DateTime(2026, 3, 7, 23, 30)), 0);
    expect(p.dayOn(DateTime(2026, 3, 8, 7)), 1);
    // Across the usual clock-change weekends.
    expect(p.dayOn(DateTime(2026, 3, 9, 0, 5)), 2);
    expect(p.dayOn(DateTime(2026, 3, 30, 0, 5)), 23);
  });

  test('a challenge whose days ran out can be started again', () async {
    final MemoryChallengeRepository repo = MemoryChallengeRepository(<String, ChallengeProgress>{
      'debate_7': ChallengeProgress(challengeId: 'debate_7', enrolledAt: DateTime(2025), completedDays: const <int>[0]),
    });
    expect(repo.progress['debate_7']!.hasEnded(7), isTrue);

    final ChallengesBloc bloc = ChallengesBloc(
      challengeRepository: repo,
      cardRepository: MemoryCardRepository([testCard('d', category: 'Opinion & Debate')]),
    )..add(const ChallengeRestarted('debate_7'));
    await pumpEventQueue();
    final ChallengeProgress again = bloc.state.progress['debate_7']!;
    expect(again.currentDay, 0);
    expect(again.completedDays, isEmpty);
    expect(again.dailyPromptIds['6'], 'd');
    await bloc.close();
  });

  test('joining an unknown challenge does nothing', () async {
    final ChallengesBloc bloc = ChallengesBloc(challengeRepository: MemoryChallengeRepository(), cardRepository: MemoryCardRepository())
      ..add(const ChallengeEnrolRequested('nope'));
    await pumpEventQueue();
    expect(bloc.state.progress, isEmpty);
    await bloc.close();
  });
}
