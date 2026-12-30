import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/word_tabs.dart';

/// "Library" and its four parts. [current] is the route of the part on screen.
class LibraryHeader extends StatelessWidget {
  const LibraryHeader({required this.current, super.key, this.action});

  final String current;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PageTitle('Library', action: action),
        WordOptions<String>(
          options: const <(String, String)>[
            (AppRoutes.topics, 'Topics'),
            (AppRoutes.saved, 'Saved'),
            (AppRoutes.myCards, 'My cards'),
            (AppRoutes.challenges, 'Challenges'),
          ],
          selected: current,
          onSelected: (String route) => context.go(route),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
