import 'dart:convert';

import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';

import 'package:speakup/core/errors/failures.dart';

import '../../domain/entities/coach_track.dart';
import '../../domain/entities/scenario.dart';
import '../../domain/repositories/scenario_repository.dart';
import '../datasources/scenario_asset_source.dart';

/// Shipped packs come from assets; scenarios generated for the user live in the coach Hive box as one JSON list.
class ScenarioRepositoryImpl implements ScenarioRepository {
  ScenarioRepositoryImpl(this._assets, this._box);

  static const String generatedKey = 'generated_scenarios';

  final ScenarioAssetSource _assets;
  final Box<String> _box;

  @override
  Future<Either<Failure, List<ScenarioPack>>> packs(CoachTrack track) async {
    try {
      final List<ScenarioPack> all = await _assets.load();
      final List<ScenarioPack> forTrack = all.where((ScenarioPack p) => p.track == track).toList()
        ..sort((ScenarioPack a, ScenarioPack b) => (b.isCore ? 1 : 0) - (a.isCore ? 1 : 0));
      return Right<Failure, List<ScenarioPack>>(forTrack);
    } catch (e) {
      return Left<Failure, List<ScenarioPack>>(FormatFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Scenario?>> byId(String id) async {
    try {
      for (final ScenarioPack pack in await _assets.load()) {
        for (final Scenario s in pack.scenarios) {
          if (s.id == id) return Right<Failure, Scenario?>(s);
        }
      }
      final Scenario? generated = _readGenerated().where((Scenario s) => s.id == id).firstOrNull;
      return Right<Failure, Scenario?>(generated);
    } catch (e) {
      return Left<Failure, Scenario?>(FormatFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Scenario>>> generated() async {
    try {
      return Right<Failure, List<Scenario>>(_readGenerated());
    } catch (e) {
      return Left<Failure, List<Scenario>>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveGenerated(Scenario scenario) async {
    try {
      final List<Scenario> list = _readGenerated().where((Scenario s) => s.id != scenario.id).toList()..insert(0, scenario);
      await _box.put(generatedKey, jsonEncode(list.map((Scenario s) => s.toJson()).toList()));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteGenerated(String id) async {
    try {
      final List<Scenario> list = _readGenerated().where((Scenario s) => s.id != id).toList();
      await _box.put(generatedKey, jsonEncode(list.map((Scenario s) => s.toJson()).toList()));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(CacheFailure(e.toString()));
    }
  }

  List<Scenario> _readGenerated() {
    final String? raw = _box.get(generatedKey);
    if (raw == null) return <Scenario>[];
    return (jsonDecode(raw) as List<dynamic>).map((dynamic s) => Scenario.fromJson(s as Map<String, dynamic>)).toList();
  }
}
