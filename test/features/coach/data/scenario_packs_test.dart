import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';
import 'package:speakup/core/errors/failures.dart';
import 'package:speakup/features/coach/data/datasources/scenario_asset_source.dart';
import 'package:speakup/features/coach/data/repositories/scenario_repository_impl.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';
import 'package:speakup/features/coach/domain/entities/scenario.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late Box<String> box;
  late ScenarioRepositoryImpl repo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('coach_scenarios');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('coach_test');
    repo = ScenarioRepositoryImpl(ScenarioAssetSource(), box);
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  List<ScenarioPack> right(Either<Failure, List<ScenarioPack>> e) => e.getOrElse((Failure f) => throw StateError('$f'));

  test('every track has at least two free packs, listed first', () async {
    for (final CoachTrack track in CoachTrack.values) {
      final List<ScenarioPack> packs = right(await repo.packs(track));
      expect(packs.where((ScenarioPack p) => p.isCore).length, greaterThanOrEqualTo(2), reason: track.name);
      expect(packs.first.isCore, isTrue);
      expect(packs.every((ScenarioPack p) => p.track == track), isTrue);
    }
  });

  test('every shipped scenario is complete and its id unique', () async {
    final Set<String> ids = <String>{};
    for (final CoachTrack track in CoachTrack.values) {
      for (final ScenarioPack pack in right(await repo.packs(track))) {
        expect(pack.scenarios, hasLength(greaterThanOrEqualTo(5)), reason: pack.id);
        for (final Scenario s in pack.scenarios) {
          expect(ids.add(s.id), isTrue, reason: 'duplicate id ${s.id}');
          expect(s.packId, pack.id);
          expect(s.title.trim(), isNotEmpty);
          expect(s.brief.trim(), isNotEmpty);
          expect(s.task.trim(), isNotEmpty);
          expect(s.openingLine.trim(), isNotEmpty, reason: s.id);
          expect(s.talkingPoints.length, inInclusiveRange(3, 4), reason: s.id);
          expect(s.targetSeconds, inInclusiveRange(45, 180), reason: s.id);
          expect(s.minWpm, lessThan(s.maxWpm));
          expect(s.minWpm, inInclusiveRange(100, 140));
          expect(s.maxWpm, inInclusiveRange(140, 180));
        }
      }
    }
    expect(ids.length, 40);
  });

  test('finds shipped and generated scenarios by id', () async {
    expect((await repo.byId('sp_tell_me_about_yourself')).getOrElse((_) => null)?.title, 'Tell me about yourself');
    const Scenario mine = Scenario(
      id: 'gen_1',
      packId: 'generated',
      track: CoachTrack.professional,
      title: 'Mine',
      brief: 'b',
      task: 't',
      talkingPoints: <String>['a', 'b', 'c'],
      frame: StructureFrame.star,
      targetSeconds: 60,
      isGenerated: true,
    );
    await repo.saveGenerated(mine);
    expect((await repo.byId('gen_1')).getOrElse((_) => null), mine);
    expect((await repo.generated()).getOrElse((_) => <Scenario>[]), <Scenario>[mine]);
    await repo.deleteGenerated('gen_1');
    expect((await repo.generated()).getOrElse((_) => <Scenario>[]), isEmpty);
  });
}
