import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/router/router_refresh.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/cue_card.dart';
import 'package:speakup/features/card_draw/domain/entities/vocab_word.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';
import 'package:speakup/features/settings/domain/entities/user_settings.dart';
import 'package:speakup/features/settings/domain/repositories/settings_repository.dart';

const List<({String title, String body, Widget example})> _kSteps = <({String title, String body, Widget example})>[
  (title: 'Draw a card', body: 'Each one is a topic to speak on. There are eleven kinds, and you can write your own.', example: _TopicExample()),
  (title: 'Take a minute', body: 'The card gives you points to cover and words to use. Read them, then begin.', example: _NotesExample()),
  (
    title: 'Speak until time is up',
    body: 'You are recorded as you go, so you can hear yourself back. It stays on this device.',
    example: _TimerExample(),
  ),
];

/// Three steps shown once, on first launch.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _page = 0;
  bool _finishing = false;

  bool get _last => _page == _kSteps.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final SettingsRepository settings = context.read<SettingsRepository>();
    final UserSettings current = (await settings.getSettings()).getOrElse((_) => const UserSettings());
    final result = await settings.saveSettings(current.copyWith(hasSeenOnboarding: true));
    if (!mounted) return;
    if (result.isLeft()) {
      _finishing = false;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save. Please try again.')));
      return;
    }
    notifyAppRouterRefresh();
    context.go(AppRoutes.home);
  }

  void _next() {
    if (_last) {
      _finish();
    } else {
      _pages.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppLayout.horizontalPadding(context), vertical: AppSpacing.xs),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text('Step ${_page + 1} of ${_kSteps.length}', style: text.labelMedium)),
                  // Keeps its place on the last step so the row does not jump.
                  Visibility.maintain(
                    visible: !_last,
                    child: TextButton(onPressed: _finish, child: const Text('Skip')),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                onPageChanged: (int i) => setState(() => _page = i),
                itemCount: _kSteps.length,
                itemBuilder: (BuildContext context, int i) => Center(
                  child: SingleChildScrollView(
                    padding: AppLayout.pagePadding(context),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          ExcludeSemantics(child: _kSteps[i].example),
                          const SizedBox(height: AppSpacing.xxxl),
                          Text(_kSteps[i].title, style: text.displaySmall),
                          const SizedBox(height: AppSpacing.md),
                          Text(_kSteps[i].body, style: text.bodyLarge),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(onPressed: _next, child: Text(_last ? 'Get started' : 'Next')),
      ),
    );
  }
}

class _TopicExample extends StatelessWidget {
  const _TopicExample();

  @override
  Widget build(BuildContext context) {
    final TextStyle style = Theme.of(context).textTheme.headlineMedium!.copyWith(height: 1.45);
    return CueCard(
      ruleStyle: style,
      heading: const CategoryLabel(category: 'Storytelling & Personal'),
      child: Text('Describe a time you changed your mind about something important.', style: style),
    );
  }
}

class _NotesExample extends StatelessWidget {
  const _NotesExample();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GuideList(guide: <String>['What you used to think', 'What made you doubt it', 'What you think now']),
          SizedBox(height: AppSpacing.sm),
          Divider(),
          SizedBox(height: AppSpacing.sm),
          VocabList(
            words: <VocabWord>[VocabWord(word: 'reconsider', meaning: 'to think about a decision again')],
          ),
        ],
      ),
    );
  }
}

class _TimerExample extends StatelessWidget {
  const _TimerExample();

  @override
  Widget build(BuildContext context) {
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    return AppCard(
      child: Column(
        children: <Widget>[
          FittedBox(child: Text('1:24', style: Theme.of(context).textTheme.displayLarge)),
          const SizedBox(height: AppSpacing.md),
          const LinearProgressIndicator(value: 0.7, minHeight: 4),
          const SizedBox(height: AppSpacing.xl),
          DecoratedBox(
            decoration: BoxDecoration(color: tokens.live, borderRadius: BorderRadius.circular(AppRadius.full)),
            child: SizedBox.square(dimension: 64, child: Icon(Icons.mic, size: 28, color: tokens.onLive)),
          ),
        ],
      ),
    );
  }
}
