import 'dart:convert';

import 'package:fpdart/fpdart.dart' hide Order;
import 'package:speakup/core/ai/speech_types.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/core/utils/stored_file.dart';
import 'package:speakup/objectbox.g.dart';

import '../../domain/entities/coach_track.dart';
import '../../domain/entities/feedback_report.dart';
import '../../domain/entities/scenario.dart';
import '../../domain/entities/speech_metrics.dart';
import '../../domain/entities/take.dart';
import '../../domain/repositories/take_repository.dart';
import '../models/coach_take_entity.dart';

class TakeRepositoryImpl implements TakeRepository {
  TakeRepositoryImpl(Store store) : _box = store.box<CoachTakeEntity>();

  final Box<CoachTakeEntity> _box;

  @override
  Future<Either<Failure, Take>> save(Take take) async {
    try {
      final CoachTakeEntity? existing = _box.query(CoachTakeEntity_.takeId.equals(take.id)).build().findFirst();
      final CoachTakeEntity entity = toEntity(take)..id = existing?.id ?? 0;
      final int id = _box.put(entity);
      return Right<Failure, Take>(take.copyWith(dbId: id));
    } catch (e) {
      return Left<Failure, Take>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Take>>> all({String? scenarioId}) async {
    try {
      final QueryBuilder<CoachTakeEntity> builder = scenarioId == null ? _box.query() : _box.query(CoachTakeEntity_.scenarioId.equals(scenarioId));
      final Query<CoachTakeEntity> query = (builder..order(CoachTakeEntity_.createdAt, flags: Order.descending)).build();
      final List<Take> takes = query.find().map(fromEntity).toList();
      query.close();
      return Right<Failure, List<Take>>(takes);
    } catch (e) {
      return Left<Failure, List<Take>>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Take?>> byId(String id) async {
    try {
      final CoachTakeEntity? e = _box.query(CoachTakeEntity_.takeId.equals(id)).build().findFirst();
      return Right<Failure, Take?>(e == null ? null : fromEntity(e));
    } catch (e) {
      return Left<Failure, Take?>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> delete(String id) async {
    try {
      final CoachTakeEntity? e = _box.query(CoachTakeEntity_.takeId.equals(id)).build().findFirst();
      if (e != null) {
        await _deleteFile(e.audioPath);
        _box.remove(e.id);
      }
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteAll() async {
    try {
      for (final CoachTakeEntity e in _box.getAll()) {
        await _deleteFile(e.audioPath);
      }
      _box.removeAll();
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(CacheFailure(e.toString()));
    }
  }

  static Future<void> _deleteFile(String? path) async {
    if (path == null) return;
    await (await storedFile('coach_recordings', path))?.delete();
  }

  static CoachTakeEntity toEntity(Take t) => CoachTakeEntity(
    id: t.dbId,
    takeId: t.id,
    scenarioId: t.scenarioId,
    scenarioTitle: t.scenarioTitle,
    track: t.track.name,
    frame: t.frame.name,
    createdAt: t.createdAt,
    durationSeconds: t.durationSeconds,
    status: t.status.name,
    audioPath: t.audioPath,
    transcriptJson: t.transcript == null ? null : jsonEncode(t.transcript!.toJson()),
    speechJson: jsonEncode(t.speech.map((SpeechSpan s) => s.toJson()).toList()),
    metricsJson: t.metrics == null ? null : jsonEncode(t.metrics!.toJson()),
    reportJson: t.report == null ? null : jsonEncode(t.report!.toJson()),
    wordsPerMinute: t.metrics?.wordsPerMinute ?? 0,
    fillerCount: t.metrics?.fillerCount ?? 0,
    metricsVersion: t.metrics?.version ?? 0,
    engine: t.report?.engine.name ?? '',
  );

  static Take fromEntity(CoachTakeEntity e) => Take(
    dbId: e.id,
    id: e.takeId,
    scenarioId: e.scenarioId,
    scenarioTitle: e.scenarioTitle,
    track: CoachTrack.fromName(e.track),
    frame: StructureFrame.fromName(e.frame),
    createdAt: e.createdAt,
    durationSeconds: e.durationSeconds,
    status: TakeStatus.values.firstWhere((TakeStatus s) => s.name == e.status, orElse: () => TakeStatus.recorded),
    audioPath: e.audioPath,
    transcript: e.transcriptJson == null ? null : Transcript.fromJson(jsonDecode(e.transcriptJson!) as Map<String, dynamic>),
    speech: e.speechJson == null
        ? const <SpeechSpan>[]
        : (jsonDecode(e.speechJson!) as List<dynamic>).map((dynamic s) => SpeechSpan.fromJson(s as Map<String, dynamic>)).toList(),
    metrics: e.metricsJson == null ? null : SpeechMetrics.fromJson(jsonDecode(e.metricsJson!) as Map<String, dynamic>),
    report: e.reportJson == null ? null : FeedbackReport.fromJson(jsonDecode(e.reportJson!) as Map<String, dynamic>),
  );
}
