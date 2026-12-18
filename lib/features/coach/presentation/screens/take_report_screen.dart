import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/widgets/app_button.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/section_title.dart';

import '../../domain/entities/ai_output_report.dart';
import '../../domain/entities/feedback_report.dart';
import '../../domain/entities/scenario.dart';
import '../../domain/entities/speech_metrics.dart';
import '../../domain/entities/take.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_state.dart';
import '../bloc/take_report_bloc.dart';
import '../widgets/coach_style.dart';
import '../widgets/metric_tile.dart';
import '../widgets/report_ai_sheet.dart';
import '../widgets/rubric_card.dart';
import '../widgets/transcript_view.dart';

/// Measured results, judged feedback and the marked-up transcript for one take.
class TakeReportScreen extends StatelessWidget {
  const TakeReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TakeReportBloc, TakeReportState>(
      listener: (BuildContext context, TakeReportState state) {
        if (state.status == TakeReportStatus.deleted) context.pop();
        if (state.message.isNotEmpty) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
      },
      builder: (BuildContext context, TakeReportState state) {
        final Take? take = state.take;
        return Scaffold(
          appBar: AppBar(
            title: Text(take?.scenarioTitle ?? 'Your take'),
            actions: <Widget>[
              if (take != null)
                PopupMenuButton<String>(
                  onSelected: (String v) => _onMenu(context, v, state),
                  itemBuilder: (BuildContext c) => <PopupMenuEntry<String>>[
                    const PopupMenuItem<String>(value: 'delete', child: Text('Delete this take')),
                    if (kDebugMode) const PopupMenuItem<String>(value: 'export', child: Text('Export for test set')),
                  ],
                ),
            ],
          ),
          body: switch (state.status) {
            TakeReportStatus.loading || TakeReportStatus.deleted => const LoadingWidget(),
            TakeReportStatus.missing => const EmptyStateWidget(icon: Icons.search_off, title: 'This take is gone'),
            TakeReportStatus.ready => _Report(take: take!, scenario: state.scenario, previous: state.previous),
          },
        );
      },
    );
  }

  Future<void> _onMenu(BuildContext context, String value, TakeReportState state) async {
    final TakeReportBloc bloc = context.read<TakeReportBloc>();
    if (value == 'delete') {
      final bool? ok = await showDialog<bool>(
        context: context,
        builder: (BuildContext c) => AlertDialog(
          title: const Text('Delete this take?'),
          content: const Text('Its scores, transcript and any kept recording are removed.'),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
          ],
        ),
      );
      if (ok ?? false) bloc.add(const TakeReportDeleteRequested());
    } else if (value == 'export') {
      await _exportForTestSet(state.take!);
    }
  }

  /// Debug builds: shares the take in the hand-scored test set format (docs/handscored-test-set.md), with the hand counts
  /// left at -1 to fill in by ear.
  Future<void> _exportForTestSet(Take take) async {
    final Map<String, dynamic> json = <String, dynamic>{
      'id': 'real-${take.id}',
      'synthetic': false,
      'track': take.track.name,
      'scenarioId': take.scenarioId,
      'notes': '',
      'engine': take.transcript?.engine ?? 'none',
      'words': take.transcript?.words.map((TranscriptWord w) => w.toJson()).toList() ?? <dynamic>[],
      'speech': take.speech.map((SpeechSpan s) => s.toJson()).toList(),
      'totalSeconds': take.durationSeconds,
      'targetSeconds': take.metrics?.targetSeconds ?? 60,
      'hand': <String, dynamic>{
        'fillers': -1,
        'hedges': -1,
        'longPauses': -1,
        'repeats': -1,
        'restarts': -1,
        'wpm': <int>[-1, -1],
      },
    };
    final String text = const JsonEncoder.withIndent('  ').convert(json);
    final List<XFile> files = <XFile>[XFile.fromData(utf8.encode(text), mimeType: 'application/json', name: 'real-${take.id}.json')];
    if (take.audioPath != null) files.add(XFile(take.audioPath!, mimeType: 'audio/wav'));
    await SharePlus.instance.share(
      ShareParams(files: files, fileNameOverrides: <String>['real-${take.id}.json', if (take.audioPath != null) 'real-${take.id}.wav']),
    );
  }
}

class _Report extends StatelessWidget {
  const _Report({required this.take, required this.scenario, required this.previous});

  final Take take;
  final Scenario? scenario;
  final List<Take> previous;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SpeechMetrics? m = take.metrics;
    final FeedbackReport? r = take.report;
    if (take.status == TakeStatus.failed || m == null) {
      return EmptyStateWidget(
        icon: Icons.error_outline,
        title: 'This take could not be analysed',
        subtitle: 'Try recording it again.',
        action: scenario == null
            ? null
            : AppButton(
                label: 'Record again',
                onPressed: () => context.pushReplacement(AppRoutes.coachRecord, extra: scenario),
              ),
      );
    }
    final SpeechMetrics? before = previous.where((Take t) => t.metrics?.version == m.version).firstOrNull?.metrics;
    final bool hasWords = take.transcript != null && !take.transcript!.isEmpty;
    return ListView(
      padding: AppLayout.pagePadding(context),
      children: <Widget>[
        if (r != null && !r.isMetricsOnly && r.summary.isNotEmpty) ...<Widget>[
          Text(r.summary, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.lg),
        ],
        const SectionTitle(title: 'Measured', subtitle: 'On your phone, the same way every time'),
        const SizedBox(height: AppSpacing.sm),
        _TileWrap(
          children: <Widget>[
            if (hasWords)
              MetricTile(
                label: 'Pace',
                value: '${m.wordsPerMinute.round()} wpm',
                detail: 'Aim ${m.minWpm}–${m.maxWpm}${_delta(before?.wordsPerMinute, m.wordsPerMinute, 'wpm')}',
                band: m.paceBand,
              ),
            if (hasWords)
              MetricTile(
                label: 'Fillers',
                value: '${m.fillersPerMinute.toStringAsFixed(1)} / min',
                detail: '${m.fillerCount} in all${_delta(before?.fillersPerMinute, m.fillersPerMinute, '/min')}',
                band: m.fillerBand,
              ),
            MetricTile(
              label: 'Long pauses',
              value: '${m.longPauseCount}',
              detail: m.longPauseCount == 0 ? 'None over 2 s' : 'Longest ${m.longestPauseSeconds.toStringAsFixed(1)} s',
              band: m.pauseBand,
            ),
            MetricTile(
              label: 'Length',
              value: formatSeconds(m.activeSeconds),
              detail: 'Target ${formatSeconds(m.targetSeconds.toDouble())}',
              band: m.timeBand,
            ),
            if (hasWords) MetricTile(label: 'Hedges', value: '${m.hedgeCount}', detail: _top(m.hedges, 'None')),
            if (hasWords)
              MetricTile(
                label: 'Repeats and restarts',
                value: '${m.repeatedWordCount + m.restartCount}',
                detail: 'Words said twice, or a sentence begun again',
              ),
          ],
        ),
        if (hasWords && m.fillers.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text('Your fillers: ${_top(m.fillers, '')}', style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: AppSpacing.xl),
        if (r == null || r.isMetricsOnly)
          _NoJudgement(hasWords: hasWords, noAudio: take.durationSeconds < _noAudioSeconds)
        else
          _Judged(report: r, take: take),
        if (hasWords) ...<Widget>[
          const SizedBox(height: AppSpacing.xl),
          const SectionTitle(title: 'What you said'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: TranscriptView(transcript: take.transcript!, metrics: m, speech: take.speech),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        if (scenario != null) ...<Widget>[
          AppButton(
            label: 'Try it again',
            icon: const Icon(Icons.replay),
            fullWidth: true,
            onPressed: () => context.pushReplacement(AppRoutes.coachRecord, extra: scenario),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Roleplay it',
            icon: const Icon(Icons.forum_outlined),
            variant: AppButtonVariant.secondary,
            fullWidth: true,
            onPressed: () => context.push(AppRoutes.coachRoleplay, extra: scenario),
          ),
        ],
        const SizedBox(height: AppSpacing.huge),
      ],
    );
  }

  static String _delta(double? before, double now, String unit) {
    if (before == null) return '';
    final double d = now - before;
    if (d.abs() < 0.05) return ' · same as last time';
    return ' · ${d > 0 ? '+' : '−'}${d.abs().toStringAsFixed(d.abs() >= 10 ? 0 : 1)} $unit';
  }

  static String _top(Map<String, int> counts, String none) {
    if (counts.isEmpty) return none;
    final List<MapEntry<String, int>> e = counts.entries.toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) => b.value.compareTo(a.value));
    return e.take(3).map((MapEntry<String, int> x) => '"${x.key}" ×${x.value}').join(', ');
  }
}

/// Metric tiles two or three to a row, each as tall as its text needs.
class _TileWrap extends StatelessWidget {
  const _TileWrap({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final int columns = AppLayout.isWide(context) ? 3 : 2;
        final double width = (c.maxWidth - AppSpacing.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[for (final Widget w in children) SizedBox(width: width, child: w)],
        );
      },
    );
  }
}

class _Judged extends StatelessWidget {
  const _Judged({required this.report, required this.take});

  final FeedbackReport report;
  final Take take;

  String _asText() {
    final StringBuffer b = StringBuffer()..writeln(report.summary);
    for (final (String name, RubricScore? s) in <(String, RubricScore?)>[
      ('Clarity', report.clarity),
      ('Structure', report.structure),
      ('Vocabulary', report.vocabulary),
      ('Impact', report.impact),
    ]) {
      if (s != null) b.writeln('$name ${s.score}/5: ${s.comment}${s.evidence.isEmpty ? '' : ' ("${s.evidence}")'}');
    }
    if (report.weakestLine.isNotEmpty) b.writeln('Weakest line: ${report.weakestLine} -> ${report.rewrite}');
    if (report.nextStep.isNotEmpty) b.writeln('Next: ${report.nextStep}');
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionTitle(
          title: 'Feedback',
          subtitle: report.engine == FeedbackEngine.cloud ? 'Written by Gemini in the cloud' : 'Written by the coach model on your phone',
        ),
        const SizedBox(height: AppSpacing.sm),
        if (report.clarity != null) RubricCard(title: 'Clarity', score: report.clarity!),
        if (report.structure != null) RubricCard(title: 'Structure · ${take.frame.label}', score: report.structure!),
        if (report.missingSteps.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text('Missing: ${report.missingSteps.join(', ')}', style: theme.textTheme.bodyMedium),
          ),
        if (report.vocabulary != null) RubricCard(title: 'Vocabulary', score: report.vocabulary!),
        if (report.impact != null) RubricCard(title: 'Impact', score: report.impact!),
        if (report.wordSuggestions.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text('Words to swap', style: theme.textTheme.titleMedium),
          for (final WordSuggestion w in report.wordSuggestions)
            Text('"${w.word}" → ${w.alternatives.join(', ')}', style: theme.textTheme.bodyMedium),
        ],
        if (report.weakestLine.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Your weakest line', style: theme.textTheme.labelLarge),
                Text('"${report.weakestLine}"', style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
                const SizedBox(height: AppSpacing.sm),
                Text('Try instead', style: theme.textTheme.labelLarge),
                Text(report.rewrite, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
        if (report.nextStep.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.flag_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(report.nextStep, style: theme.textTheme.titleMedium)),
            ],
          ),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.outlined_flag, size: 18),
            label: const Text('Report this feedback'),
            onPressed: () async {
              final TakeReportBloc bloc = context.read<TakeReportBloc>();
              final AiOutputReport? r = await showReportAiSheet(
                context,
                kind: 'feedback',
                model: report.model,
                promptVersion: report.promptVersion,
                content: _asText(),
              );
              if (r != null) bloc.add(TakeReportAiOutputReported(r));
            },
          ),
        ),
      ],
    );
  }
}

/// Takes are at least 3 seconds, so less audio than this means the microphone gave nothing: another app had it, or the
/// phone blocked it.
const double _noAudioSeconds = 0.5;

class _NoJudgement extends StatelessWidget {
  const _NoJudgement({required this.hasWords, this.noAudio = false});

  final bool hasWords;
  final bool noAudio;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CoachState coach = context.watch<CoachBloc>().state;
    final String why = noAudio
        ? 'The microphone picked up no sound. Check that no other app is using it, then try again.'
        : !hasWords
        ? (coach.hasSpeechModel
              ? 'The take was too quiet or too short to transcribe.'
              : 'Download the speech model to get a transcript and feedback.')
        : coach.hasCoachModel || coach.cloudConfigured
        ? 'Feedback could not be written this time. Your measured results are above.'
        : 'Download the coach model in Coach settings for feedback on clarity, structure, vocabulary and impact.';
    return AppCard(
      child: Row(
        children: <Widget>[
          Icon(Icons.info_outline, color: theme.colorScheme.outline),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(why, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
