import 'package:fpdart/fpdart.dart';

import 'package:speakup/core/errors/failures.dart';

import '../entities/coach_track.dart';
import '../entities/scenario.dart';

abstract class ScenarioRepository {
  /// Every pack for [track], core packs first.
  Future<Either<Failure, List<ScenarioPack>>> packs(CoachTrack track);

  /// A shipped or generated scenario by id.
  Future<Either<Failure, Scenario?>> byId(String id);

  /// Scenarios written for this user from their profile, newest first.
  Future<Either<Failure, List<Scenario>>> generated();

  Future<Either<Failure, void>> saveGenerated(Scenario scenario);

  Future<Either<Failure, void>> deleteGenerated(String id);
}
