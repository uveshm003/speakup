import 'dart:convert';

import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';

import 'package:speakup/core/errors/failures.dart';

import '../../domain/entities/coach_preferences.dart';
import '../../domain/entities/coach_profile.dart';
import '../../domain/repositories/coach_profile_repository.dart';
import 'scenario_repository_impl.dart';

/// Keeps the coach profile and preferences as JSON strings in the coach Hive box.
class CoachProfileRepositoryImpl implements CoachProfileRepository {
  CoachProfileRepositoryImpl(this._box);

  static const String profileKey = 'profile';
  static const String preferencesKey = 'preferences';

  final Box<String> _box;

  @override
  Future<Either<Failure, CoachProfile?>> profile() async {
    try {
      final String? raw = _box.get(profileKey);
      return Right<Failure, CoachProfile?>(raw == null ? null : CoachProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>));
    } catch (e) {
      return Left<Failure, CoachProfile?>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveProfile(CoachProfile profile) async {
    try {
      await _box.put(profileKey, jsonEncode(profile.toJson()));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CoachPreferences>> preferences() async {
    try {
      final String? raw = _box.get(preferencesKey);
      return Right<Failure, CoachPreferences>(
        raw == null ? const CoachPreferences() : CoachPreferences.fromJson(jsonDecode(raw) as Map<String, dynamic>),
      );
    } catch (e) {
      return Left<Failure, CoachPreferences>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> savePreferences(CoachPreferences preferences) async {
    try {
      await _box.put(preferencesKey, jsonEncode(preferences.toJson()));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> clear() async {
    try {
      await _box.deleteAll(<String>[profileKey, preferencesKey, ScenarioRepositoryImpl.generatedKey]);
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(CacheFailure(e.toString()));
    }
  }
}
