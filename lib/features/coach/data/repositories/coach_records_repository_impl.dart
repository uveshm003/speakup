import 'dart:convert';

import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';
import 'package:speakup/core/errors/failures.dart';

import '../../domain/entities/ai_output_report.dart';
import '../../domain/entities/roleplay_session.dart';
import '../../domain/repositories/coach_records_repository.dart';

class CoachRecordsRepositoryImpl implements CoachRecordsRepository {
  CoachRecordsRepositoryImpl(this._box);

  static const String roleplaysKey = 'roleplays';
  static const String reportsKey = 'ai_reports';
  static const int roleplayLimit = 50;

  final Box<String> _box;

  List<Map<String, dynamic>> _list(String key) {
    final String? raw = _box.get(key);
    if (raw == null) return <Map<String, dynamic>>[];
    return (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<void> _put(String key, List<Map<String, dynamic>> items) => _box.put(key, jsonEncode(items));

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() body) async {
    try {
      return Right<Failure, T>(await body());
    } catch (e) {
      return Left<Failure, T>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<RoleplaySession>>> roleplays() => _guard(() async => _list(roleplaysKey).map(RoleplaySession.fromJson).toList());

  @override
  Future<Either<Failure, void>> saveRoleplay(RoleplaySession session) => _guard(() async {
    final List<Map<String, dynamic>> items = <Map<String, dynamic>>[
      session.toJson(),
      ..._list(roleplaysKey).where((Map<String, dynamic> j) => j['id'] != session.id),
    ];
    await _put(roleplaysKey, items.take(roleplayLimit).toList());
  });

  @override
  Future<Either<Failure, void>> deleteRoleplay(String id) =>
      _guard(() => _put(roleplaysKey, _list(roleplaysKey).where((Map<String, dynamic> j) => j['id'] != id).toList()));

  @override
  Future<Either<Failure, List<AiOutputReport>>> reports() => _guard(() async => _list(reportsKey).map(AiOutputReport.fromJson).toList());

  @override
  Future<Either<Failure, void>> saveReport(AiOutputReport report) =>
      _guard(() => _put(reportsKey, <Map<String, dynamic>>[report.toJson(), ..._list(reportsKey)]));

  @override
  Future<Either<Failure, void>> clear() => _guard(() async {
    await _box.delete(roleplaysKey);
    await _box.delete(reportsKey);
  });
}
