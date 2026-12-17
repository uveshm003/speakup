import 'package:fpdart/fpdart.dart';

import 'package:speakup/core/errors/failures.dart';

import '../entities/take.dart';

abstract class TakeRepository {
  /// Inserts or updates [take]; returns it with its storage id.
  Future<Either<Failure, Take>> save(Take take);

  /// Newest first. With [scenarioId], only takes of that scenario.
  Future<Either<Failure, List<Take>>> all({String? scenarioId});

  Future<Either<Failure, Take?>> byId(String id);

  /// Deletes the take and its recording file, if one was kept.
  Future<Either<Failure, void>> delete(String id);

  /// Deletes every take and recording.
  Future<Either<Failure, void>> deleteAll();
}
