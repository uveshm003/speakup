import 'package:equatable/equatable.dart';

import 'package:speakup/core/ai/speech_types.dart';

import 'coach_track.dart';
import 'feedback_report.dart';
import 'scenario.dart';
import 'speech_metrics.dart';

enum TakeStatus { recorded, analysed, failed }

/// One recorded attempt at a scenario, with what was measured and judged.
class Take extends Equatable {
  const Take({
    required this.id,
    required this.scenarioId,
    required this.scenarioTitle,
    required this.track,
    required this.frame,
    required this.createdAt,
    required this.durationSeconds,
    required this.status,
    this.dbId = 0,
    this.audioPath,
    this.transcript,
    this.speech = const <SpeechSpan>[],
    this.metrics,
    this.report,
  });

  /// ObjectBox id; 0 until saved.
  final int dbId;
  final String id;
  final String scenarioId;
  final String scenarioTitle;
  final CoachTrack track;
  final StructureFrame frame;
  final DateTime createdAt;
  final double durationSeconds;
  final TakeStatus status;

  /// Kept only when the user turned on "Keep recordings".
  final String? audioPath;
  final Transcript? transcript;
  final List<SpeechSpan> speech;
  final SpeechMetrics? metrics;
  final FeedbackReport? report;

  Take copyWith({
    int? dbId,
    TakeStatus? status,
    double? durationSeconds,
    String? audioPath,
    bool clearAudioPath = false,
    Transcript? transcript,
    List<SpeechSpan>? speech,
    SpeechMetrics? metrics,
    FeedbackReport? report,
  }) {
    return Take(
      dbId: dbId ?? this.dbId,
      id: id,
      scenarioId: scenarioId,
      scenarioTitle: scenarioTitle,
      track: track,
      frame: frame,
      createdAt: createdAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      status: status ?? this.status,
      audioPath: clearAudioPath ? null : audioPath ?? this.audioPath,
      transcript: transcript ?? this.transcript,
      speech: speech ?? this.speech,
      metrics: metrics ?? this.metrics,
      report: report ?? this.report,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    dbId,
    id,
    scenarioId,
    scenarioTitle,
    track,
    frame,
    createdAt,
    durationSeconds,
    status,
    audioPath,
    transcript,
    speech,
    metrics,
    report,
  ];
}
