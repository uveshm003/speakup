import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:speakup/features/coach/data/repositories/coach_profile_repository_impl.dart';
import 'package:speakup/features/coach/domain/entities/coach_preferences.dart';
import 'package:speakup/features/coach/domain/entities/coach_profile.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';

void main() {
  late Directory dir;
  late Box<String> box;
  late CoachProfileRepositoryImpl repo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('coach_profile');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('coach_test');
    repo = CoachProfileRepositoryImpl(box);
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  test('has no profile until one is saved', () async {
    expect((await repo.profile()).getOrElse((_) => throw StateError('failed')), isNull);
  });

  test('saves and reads back a profile', () async {
    final CoachProfile p = CoachProfile(
      track: CoachTrack.professional,
      role: 'Backend engineer',
      industry: 'Fintech',
      goals: const <String>['Client calls'],
      upcomingEvent: 'Quarterly review',
      eventDate: DateTime(2027, 1, 20),
    );
    await repo.saveProfile(p);
    expect((await repo.profile()).getOrElse((_) => null), p);
  });

  test('preferences default to private: no audio kept, no cloud consent', () async {
    final CoachPreferences prefs = (await repo.preferences()).getOrElse((_) => throw StateError('failed'));
    expect(prefs.keepRecordings, isFalse);
    expect(prefs.hasCloudConsent, isFalse);
  });

  test('clear removes everything', () async {
    await repo.saveProfile(const CoachProfile(track: CoachTrack.student));
    await repo.savePreferences(const CoachPreferences(keepRecordings: true, cloudConsentVersion: 1));
    await repo.clear();
    expect((await repo.profile()).getOrElse((_) => throw StateError('failed')), isNull);
    expect((await repo.preferences()).getOrElse((_) => throw StateError('failed')), const CoachPreferences());
  });
}
