import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_def.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_bloc.dart';
import 'package:speakup/features/challenges/presentation/bloc/challenges_event.dart';

/// "7 days, 2 sessions a day".
String challengeSummary(ChallengeDef def) => '${def.durationDays} days, ${def.tasksPerDay} ${def.tasksPerDay == 1 ? 'session' : 'sessions'} a day';

/// Opens the card set aside for [day], or the topic list when there is none (or it has been deleted).
Future<void> practiceChallengeDay(BuildContext context, ChallengeDef def, ChallengeProgress progress, int day) async {
  final String? cardId = progress.dailyPromptIds['$day'];
  final TopicCard? card = cardId == null ? null : (await context.read<CardRepository>().getByCardId(cardId)).toNullable();
  if (!context.mounted) return;
  if (card != null) {
    context.push(AppRoutes.timerSetup, extra: card);
  } else {
    context.push(Uri(path: AppRoutes.categorySelect, queryParameters: <String, String>{'category': ?def.category}).toString());
  }
}

Future<void> confirmLeaveChallenge(BuildContext context, ChallengeDef def) async {
  final bool? leave = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      scrollable: true,
      title: const Text('Leave this challenge?'),
      content: Text('Your progress on "${def.title}" is deleted.'),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Stay')),
        FilledButton(style: AppTheme.destructiveButton(context), onPressed: () => Navigator.of(context).pop(true), child: const Text('Leave')),
      ],
    ),
  );
  if (leave == true && context.mounted) context.read<ChallengesBloc>().add(ChallengeAbandoned(def.id));
}
