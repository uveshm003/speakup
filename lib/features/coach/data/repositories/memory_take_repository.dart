import 'package:fpdart/fpdart.dart';

import 'package:speakup/core/errors/failures.dart';

import '../../domain/entities/take.dart';
import '../../domain/repositories/take_repository.dart';

/// Keeps takes in memory where ObjectBox is unavailable (web) and in tests.
class MemoryTakeRepository implements TakeRepository {
  final Map<String, Take> _takes = <String, Take>{};
  int _nextId = 1;

  @override
  Future<Either<Failure, Take>> save(Take take) async {
    final Take saved = take.dbId == 0 ? take.copyWith(dbId: _nextId++) : take;
    _takes[take.id] = saved;
    return Right<Failure, Take>(saved);
  }

  @override
  Future<Either<Failure, List<Take>>> all({String? scenarioId}) async {
    final List<Take> list = _takes.values.where((Take t) => scenarioId == null || t.scenarioId == scenarioId).toList()
      ..sort((Take a, Take b) => b.createdAt.compareTo(a.createdAt));
    return Right<Failure, List<Take>>(list);
  }

  @override
  Future<Either<Failure, Take?>> byId(String id) async => Right<Failure, Take?>(_takes[id]);

  @override
  Future<Either<Failure, void>> delete(String id) async {
    _takes.remove(id);
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> deleteAll() async {
    _takes.clear();
    return const Right<Failure, void>(null);
  }
}
