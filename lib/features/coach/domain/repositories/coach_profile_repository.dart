import 'package:fpdart/fpdart.dart';

import 'package:speakup/core/errors/failures.dart';

import '../entities/coach_preferences.dart';
import '../entities/coach_profile.dart';

abstract class CoachProfileRepository {
  /// Null until the user has set up the coach.
  Future<Either<Failure, CoachProfile?>> profile();

  Future<Either<Failure, void>> saveProfile(CoachProfile profile);

  Future<Either<Failure, CoachPreferences>> preferences();

  Future<Either<Failure, void>> savePreferences(CoachPreferences preferences);

  /// Removes the profile, preferences and generated scenarios.
  Future<Either<Failure, void>> clear();
}
