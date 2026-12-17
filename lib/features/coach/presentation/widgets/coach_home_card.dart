import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_card.dart';

import '../bloc/coach_bloc.dart';
import '../bloc/coach_state.dart';

/// The way into the coach from Home. Hidden where the coach cannot run (the web).
class CoachHomeCard extends StatelessWidget {
  const CoachHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return BlocBuilder<CoachBloc, CoachState>(
      buildWhen: (CoachState a, CoachState b) => a.available != b.available || a.profile != b.profile,
      builder: (BuildContext context, CoachState state) {
        if (!state.available) return const SizedBox.shrink();
        final String event = state.profile?.upcomingEvent ?? '';
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: AppCard(
            onTap: () => context.push(AppRoutes.coach),
            child: Row(
              children: <Widget>[
                Icon(Icons.record_voice_over_outlined, color: theme.colorScheme.primary, size: 32),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Speaking coach', style: theme.textTheme.titleLarge),
                      Text(
                        event.isNotEmpty ? 'Rehearse for $event' : 'Rehearse a real interview, meeting or call and get feedback',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        );
      },
    );
  }
}
