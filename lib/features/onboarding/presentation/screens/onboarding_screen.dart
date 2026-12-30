import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/router/router_refresh.dart';
import 'package:speakup/config/theme/app_colors.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/prompt_text.dart';
import 'package:speakup/core/widgets/voice_line.dart';
import 'package:speakup/features/card_draw/domain/entities/vocab_word.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';
import 'package:speakup/features/settings/domain/entities/user_settings.dart';
import 'package:speakup/features/settings/domain/repositories/settings_repository.dart';

const List<({String title, String body, Widget example})> _kSteps = <({String title, String body, Widget example})>[
  (
    title: 'Get a prompt',
    body: 'There is a new one every day, and hundreds more on eleven topics. You can write your own too.',
    example: _TopicExample(),
  ),
  (title: 'Take a minute', body: 'Each prompt comes with points to cover and words to use. Read them, then begin.', example: _NotesExample()),
  (
    title: 'Speak until the time is up',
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
      _pages.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic);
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
              padding: EdgeInsets.symmetric(horizontal: AppLayout.gutter(context), vertical: AppSpacing.xs),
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
                    padding: EdgeInsets.symmetric(horizontal: AppLayout.gutter(context), vertical: AppSpacing.lg),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          ExcludeSemantics(child: _kSteps[i].example),
                          const SizedBox(height: AppSpacing.xxl),
                          Semantics(header: true, child: Text(_kSteps[i].title, style: text.titleLarge)),
                          const SizedBox(height: AppSpacing.sm),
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
  Widget build(BuildContext context) => const PromptText('Describe a time you changed your mind about something important.');
}

class _NotesExample extends StatelessWidget {
  const _NotesExample();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GuideList(guide: <String>['What you used to think', 'What made you doubt it', 'What you think now']),
        VocabList(
          words: <VocabWord>[VocabWord(word: 'reconsider', meaning: 'to think about a decision again')],
        ),
      ],
    );
  }
}

/// A piece of the speaking page, part of the way through a talk.
class _TimerExample extends StatefulWidget {
  const _TimerExample();

  @override
  State<_TimerExample> createState() => _TimerExampleState();
}

class _TimerExampleState extends State<_TimerExample> {
  /// How loud each moment was, 0 to 9. The run of noughts is a pause.
  static const String _talk = '375846293514300006841537';

  final VoiceTrace _voice = VoiceTrace(steps: 60);

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < _talk.length; i++) {
      _voice.hear((i + 0.5) / _voice.steps, -45 + int.parse(_talk[i]) * 4.4);
    }
  }

  @override
  void dispose() {
    _voice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return ColoredBox(
      color: AppColorsLive.ground,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            VoiceLine(trace: _voice),
            const SizedBox(height: AppSpacing.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('1:12', style: text.titleLarge?.copyWith(fontSize: 64, height: 1.05, letterSpacing: -1, color: AppColorsLive.ink)),
            ),
            Text('left of 2 min', style: text.bodySmall?.copyWith(color: AppColorsLive.soft)),
          ],
        ),
      ),
    );
  }
}
