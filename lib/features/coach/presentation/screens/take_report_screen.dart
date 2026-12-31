import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/core/widgets/spoken_time.dart';
import 'package:speakup/features/card_draw/domain/entities/vocab_word.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';

import '../../domain/entities/ai_output_report.dart';
import '../../domain/entities/feedback_report.dart';
import '../../domain/entities/scenario.dart';
import '../../domain/entities/speech_metrics.dart';
import '../../domain/entities/take.dart';
import '../bloc/coach_bloc.dart';
import '../bloc/coach_state.dart';
import '../bloc/take_report_bloc.dart';
import '../widgets/coach_style.dart';
import '../widgets/metric_row.dart';
import '../widgets/report_ai_sheet.dart';
import '../widgets/rubric_row.dart';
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
            actions: <Widget>[
              BarActions(
                children: <Widget>[
                  if (take != null && kDebugMode) TextButton(onPressed: () => _exportForTestSet(take), child: const Text('Export for test set')),
                  if (take != null) TextButton(onPressed: () => _delete(context), child: const Text('Delete')),
                ],
              ),
            ],
          ),
          body: switch (state.status) {
            TakeReportStatus.loading || TakeReportStatus.deleted => const LoadingWidget(message: 'Opening your take…'),
            TakeReportStatus.missing => const EmptyStateWidget(title: 'This take is gone.'),
            TakeReportStatus.ready => _Report(take: take!, scenario: state.scenario, previous: state.previous),
          },
          bottomNavigationBar: state.status == TakeReportStatus.ready && state.scenario != null ? _Again(scenario: state.scenario!) : null,
        );
      },
    );
  }

  Future<void> _delete(BuildContext context) async {
    final TakeReportBloc bloc = context.read<TakeReportBloc>();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext c) => AlertDialog(
        scrollable: true,
        title: const Text('Delete this take?'),
        content: const Text('Its scores, transcript and any kept recording are removed.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
          FilledButton(style: AppTheme.destructiveButton(c), onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok ?? false) bloc.add(const TakeReportDeleteRequested());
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
    try {
      await SharePlus.instance.share(
        ShareParams(files: files, fileNameOverrides: <String>['real-${take.id}.json', if (take.audioPath != null) 'real-${take.id}.wav']),
      );
    } catch (e) {
      debugPrint('Export failed: $e');
    }
  }
}

class _Report extends StatelessWidget {
  const _Report({required this.take, required this.scenario, required this.previous});

  final Take take;
  final Scenario? scenario;
  final List<Take> previous;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final SpeechMetrics? m = take.metrics;
    final FeedbackReport? r = take.report;
    if (take.status == TakeStatus.failed || m == null) {
      return const EmptyStateWidget(title: 'This take could not be analysed.', subtitle: 'Try recording it again.');
    }
    final SpeechMetrics? before = previous.where((Take t) => t.metrics?.version == m.version).firstOrNull?.metrics;
    final bool hasWords = take.transcript != null && !take.transcript!.isEmpty;
    final bool judged = r != null && !r.isMetricsOnly;
    return PageBody(
      children: <Widget>[
        Text('${take.scenarioTitle}, ${MaterialLocalizations.of(context).formatMediumDate(take.createdAt)}', style: text.bodySmall),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          header: true,
          child: Text(
            judged && r.summary.isNotEmpty
                ? r.summary
                : m.activeSeconds < 1
                ? 'No speech was heard in this take.'
                : 'You spoke for ${spokenAmount(m.activeSeconds.round())}.',
            style: text.headlineLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        const SectionTitle(title: 'Measured', subtitle: 'On your phone, the same way every time'),
        if (hasWords) ...<Widget>[
          MetricRow(
            label: 'Pace',
            value: '${m.wordsPerMinute.round()} words a minute',
            detail: 'Aim for ${m.minWpm} to ${m.maxWpm}.${_since(before?.wordsPerMinute, m.wordsPerMinute)}',
            band: m.paceBand,
            scale: MetricScale(value: m.wordsPerMinute, from: 60, to: 220, goodFrom: m.minWpm.toDouble(), goodTo: m.maxWpm.toDouble()),
          ),
          MetricRow(
            label: 'Fillers',
            value: '${m.fillersPerMinute.toStringAsFixed(1)} a minute',
            detail:
                '${m.fillers.isEmpty ? 'None heard' : '${m.fillerCount} in all: ${_top(m.fillers)}'}.'
                '${_since(before?.fillersPerMinute, m.fillersPerMinute)}',
            band: m.fillerBand,
            scale: MetricScale(
              value: m.fillersPerMinute,
              from: 0,
              to: SpeechMetricsThresholds.fairFillersPerMinute * 2,
              goodFrom: 0,
              goodTo: SpeechMetricsThresholds.goodFillersPerMinute,
            ),
          ),
        ],
        MetricRow(
          label: 'Long pauses',
          value: '${m.longPauseCount}',
          detail: m.longPauseCount == 0 ? 'None over 2 seconds.' : 'The longest was ${m.longestPauseSeconds.toStringAsFixed(1)} seconds.',
          band: m.pauseBand,
          scale: MetricScale(value: m.longPauseCount.toDouble(), from: 0, to: 6, goodFrom: 0, goodTo: 0),
        ),
        MetricRow(
          label: 'Length',
          value: formatSeconds(m.activeSeconds),
          detail: 'Aim for about ${formatSeconds(m.targetSeconds.toDouble())}.',
          band: m.timeBand,
          scale: MetricScale(value: m.timeRatio, from: 0, to: 2, goodFrom: 0.8, goodTo: 1.15),
        ),
        if (hasWords) ...<Widget>[
          MetricRow(label: 'Hedges', value: '${m.hedgeCount}', detail: m.hedges.isEmpty ? 'None heard.' : '${_top(m.hedges)}.'),
          MetricRow(
            label: 'Repeats and restarts',
            value: '${m.repeatedWordCount + m.restartCount}',
            detail: 'Words said twice, or a sentence begun again.',
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        if (judged) _Judged(report: r, take: take) else _NoJudgement(hasWords: hasWords, noAudio: take.durationSeconds < _noAudioSeconds),
        if (hasWords) ...<Widget>[
          const SizedBox(height: AppSpacing.xxl),
          const SectionTitle(title: 'What you said'),
          TranscriptView(transcript: take.transcript!, metrics: m),
        ],
      ],
    );
  }

  /// " Last time it was 131."
  static String _since(double? before, double now) {
    if (before == null) return '';
    if ((now - before).abs() < 0.05) return ' Same as last time.';
    return ' Last time it was ${before.toStringAsFixed(before >= 10 ? 0 : 1)}.';
  }

  static String _top(Map<String, int> counts) {
    final List<MapEntry<String, int>> e = counts.entries.toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) => b.value.compareTo(a.value));
    return e.take(3).map((MapEntry<String, int> x) => '“${x.key}” ${x.value == 1 ? 'once' : '${x.value} times'}').join(', ');
  }
}

/// The two ways to go again, kept in reach however long the report is.
class _Again extends StatelessWidget {
  const _Again({required this.scenario});

  final Scenario scenario;

  @override
  Widget build(BuildContext context) {
    return BottomActionBar(
      child: ActionPair(
        primary: 'Try it again',
        onPrimary: () => context.pushReplacement(AppRoutes.coachRecord, extra: scenario),
        secondary: 'Roleplay it',
        onSecondary: () => context.push(AppRoutes.coachRoleplay, extra: scenario),
      ),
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
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionTitle(
          title: 'Feedback',
          subtitle: report.engine == FeedbackEngine.cloud ? 'Written by Gemini in the cloud' : 'Written by the coach model on your phone',
        ),
        if (report.clarity != null) RubricRow(title: 'Clarity', score: report.clarity!),
        if (report.structure != null) RubricRow(title: 'Structure', score: report.structure!),
        if (report.missingSteps.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text('Missing from ${take.frame.label}: ${report.missingSteps.join(', ')}.', style: text.bodyMedium),
          ),
        if (report.vocabulary != null) RubricRow(title: 'Vocabulary', score: report.vocabulary!),
        if (report.impact != null) RubricRow(title: 'Impact', score: report.impact!),
        if (report.wordSuggestions.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xl),
          const SectionTitle(title: 'Words to swap'),
          VocabList(
            words: <VocabWord>[for (final WordSuggestion w in report.wordSuggestions) VocabWord(word: w.word, meaning: w.alternatives.join(', '))],
          ),
        ],
        if (report.weakestLine.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xl),
          Text('Your weakest line', style: text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text('“${report.weakestLine}”', style: text.headlineSmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: AppSpacing.lg),
          Text('Try saying', style: text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text('“${report.rewrite}”', style: text.headlineMedium),
        ],
        if (report.nextStep.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xl),
          Text('Next time', style: text.titleMedium),
          Text(report.nextStep, style: text.bodyLarge),
        ],
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: Flush.left(
            child: TextButton(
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
              child: const Text('Report this feedback'),
            ),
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
    final CoachState coach = context.watch<CoachBloc>().state;
    final String why = noAudio
        ? 'The microphone picked up no sound. Check that no other app is using it, then try again.'
        : !hasWords
        ? (coach.hasSpeechModel
              ? 'The take was too quiet or too short to transcribe.'
              : 'Download the speech model to get a transcript and feedback.')
        : coach.hasCoachModel || coach.cloudConfigured
        ? 'The coach could not write it. Your measured results are above.'
        : 'Download the coach model in Coach settings for feedback on clarity, structure, vocabulary and impact.';
    final bool canDownload = !noAudio && (hasWords ? !coach.hasCoachModel && !coach.cloudConfigured : !coach.hasSpeechModel);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionTitle(title: 'No feedback this time', subtitle: why),
        if (canDownload) OutlinedButton(onPressed: () => context.push(AppRoutes.coachSettings), child: const Text('Open Coach settings')),
      ],
    );
  }
}
