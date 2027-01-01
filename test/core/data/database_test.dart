@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart' hide Box;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:speakup/core/constants/app_constants.dart';
import 'package:speakup/core/services/db_management_service.dart';
import 'package:speakup/features/card_draw/data/datasources/card_asset_data_source.dart';
import 'package:speakup/features/card_draw/data/repositories/card_repository_impl.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/entities/vocab_word.dart';
import 'package:speakup/features/coach/data/repositories/take_repository_impl.dart';
import 'package:speakup/features/custom_categories/data/repositories/category_repository_impl.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/history/presentation/bloc/history_state.dart';
import 'package:speakup/features/practice/data/repositories/session_repository_impl.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';
import 'package:speakup/features/settings/data/models/user_settings_hive.dart';
import 'package:speakup/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:speakup/objectbox.g.dart';

import '../../support/memory_repositories.dart';
import '../../support/real_store.dart';
import '../../ui/fake_devices.dart' show FakePaths;
import '../../ui/speakup_world.dart' show sampleTakes;

/// The repositories on the database the app really uses. The screens are tested on lists in memory, which hide what storage
/// does to a date, a link between records or a file.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late Store store;
  late CardRepositoryImpl cards;
  late CategoryRepositoryImpl groups;
  late SessionRepositoryImpl sessions;
  late SettingsRepositoryImpl settings;
  late DbManagementService data;

  Future<void> open(String name) async {
    folder = Directory.systemTemp.createTempSync(name);
    PathProviderPlatform.instance = FakePaths(folder.path);
    Hive.init(folder.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(UserSettingsHiveAdapter());
    await Hive.openBox<UserSettingsHive>(AppConstants.hiveSettingsBoxName);
    await Hive.openBox<String>(AppConstants.hiveChallengesBoxName);
    store = openRealStore(folder);
    cards = CardRepositoryImpl(store);
    groups = CategoryRepositoryImpl(store);
    sessions = SessionRepositoryImpl(store);
    settings = SettingsRepositoryImpl(Hive.box<UserSettingsHive>(AppConstants.hiveSettingsBoxName), sessions);
    data = DbManagementService(store: store, reseedDeck: () => CardAssetDataSource(store, settings).seedBuiltInDeckIfNeeded());
  }

  Future<void> shut() async {
    store.close();
    await Hive.close();
    folder.deleteSync(recursive: true);
  }

  if (noDatabase != null) {
    test('the real database', () {}, skip: noDatabase);
    return;
  }

  setUp(() => open('speakup_db'));
  tearDown(shut);

  Future<List<TopicCard>> allCards() async => (await cards.getAll()).getOrElse((_) => throw StateError('no cards'));
  Future<List<PracticeSession>> allSessions() async => (await sessions.getAllSessions()).getOrElse((_) => throw StateError('no sessions'));
  Future<void> seed() => CardAssetDataSource(store, settings).seedBuiltInDeckIfNeeded();

  final DateTime now = DateTime.now();
  // Where the phone is ahead of UTC, the first minute of today still belongs to yesterday there; behind it, the last minute
  // belongs to tomorrow.
  final DateTime edge = now.timeZoneOffset.isNegative ? DateTime(now.year, now.month, now.day, 23, 59) : DateTime(now.year, now.month, now.day, 0, 1);

  group('days', () {
    test('a session belongs to the day it was spoken on, whatever day it is in UTC', () async {
      await sessions.saveSession(testSession('s', edge));
      final PracticeSession back = (await allSessions()).single;
      expect(back.completedAt, edge);
      expect(back.completedAt.isUtc, isFalse);

      await settings.updateStreak();
      expect((await settings.getSettings()).getOrElse((_) => throw StateError('')).currentStreak, 1);

      final HistoryState state = HistoryState(allSessions: <PracticeSession>[back]);
      expect(state.sessionsPerDayKey.keys.single, now.toIso8601String().substring(0, 10));
    });
  });

  group('deck', () {
    test('seeds once, and a second start adds nothing', () async {
      await seed();
      final int first = (await allCards()).length;
      expect(first, 242);
      await seed();
      expect((await allCards()).length, first);
    });

    test('a renamed group takes its cards along, and a deleted one takes them away', () async {
      await groups.create(CustomCategory(categoryId: 'g', name: 'Old', iconEmoji: 'x', createdAt: now));
      await cards.addCustomCard(testCard('mine', isCustom: true, category: 'Old', customCategoryId: 'g'));
      await groups.update(CustomCategory(categoryId: 'g', name: 'New', iconEmoji: 'x', createdAt: now));
      expect((await allCards()).single.category, 'New');
      expect((await cards.getByCustomCategoryId('g')).getOrElse((_) => <TopicCard>[]), hasLength(1));
      await groups.delete('g');
      expect(await allCards(), isEmpty);
    });
  });

  group('recordings', () {
    File recording(String name) => File('${folder.path}/recordings/$name')
      ..createSync(recursive: true)
      ..writeAsBytesSync(const <int>[1]);

    test('go with their session', () async {
      final File f = recording('s.m4a');
      await sessions.saveSession(testSession('s', now, recordingPath: f.path));
      await sessions.deleteSession('s');
      expect(f.existsSync(), isFalse);
    });

    test('a backup cannot make the app delete some other file', () async {
      final File other = File('${folder.path}/thesis.docx')..writeAsStringSync('years of work');
      final File backup = File('${folder.path}/b.json')
        ..writeAsStringSync(
          jsonEncode(<String, dynamic>{
            'version': 1,
            'customCards': <dynamic>[],
            'categories': <dynamic>[],
            'sessions': <dynamic>[
              <String, dynamic>{
                'sessionId': 's',
                'cardId': 'c',
                'cardTitle': 'T',
                'category': 'C',
                'durationSeconds': 60,
                'completedAt': now.toIso8601String(),
                'recordingPath': other.path,
              },
            ],
          }),
        );
      expect((await data.restoreFromFile(backup.path)).isRight(), isTrue);
      await sessions.deleteSession('s');
      expect(other.existsSync(), isTrue);
    });
  });

  group('backup', () {
    test('brings everything back on another phone', () async {
      await seed();
      final TopicCard builtIn = (await allCards()).first;
      await cards.toggleFavorite(builtIn.cardId);
      await cards.updateCardContent(
        cardId: builtIn.cardId,
        guide: const <String>['My own point'],
        vocab: const <VocabWord>[VocabWord(word: 'w', meaning: 'm')],
      );
      await groups.create(CustomCategory(categoryId: 'g', name: 'Work', iconEmoji: 'x', createdAt: now));
      await cards.addCustomCard(testCard('mine', isCustom: true, category: 'Work', customCategoryId: 'g', isFavorite: true));
      await sessions.saveSession(testSession('s', edge));
      final String json = await data.backupJson();
      await shut();

      await open('speakup_db_2');
      await seed();
      final File file = File('${folder.path}/b.json')..writeAsStringSync(json);
      expect((await data.restoreFromFile(file.path)).isRight(), isTrue);

      final List<TopicCard> all = await allCards();
      expect(all, hasLength(243));
      final TopicCard edited = all.firstWhere((TopicCard c) => c.cardId == builtIn.cardId);
      expect(edited.isFavorite, isTrue);
      expect(edited.guide, <String>['My own point']);
      expect(edited.vocabBoost.single.word, 'w');
      final TopicCard mine = all.firstWhere((TopicCard c) => c.cardId == 'mine');
      expect((mine.category, mine.customCategoryId, mine.isFavorite), ('Work', 'g', true));
      expect((await allSessions()).single.completedAt, edge);

      // Twice changes nothing.
      await data.restoreFromFile(file.path);
      expect(await allCards(), hasLength(243));
      expect(await allSessions(), hasLength(1));
    });

    test('deleting everything leaves the cards that came with the app', () async {
      await seed();
      await cards.addCustomCard(testCard('mine', isCustom: true));
      await sessions.saveSession(testSession('s', now));
      expect((await data.deleteAll()).isRight(), isTrue);
      expect(await allCards(), hasLength(242));
      expect(await allSessions(), isEmpty);
    });
  });

  test('takes are saved, changed, listed newest first and deleted with their recording', () async {
    final TakeRepositoryImpl takes = TakeRepositoryImpl(store);
    for (final take in sampleTakes()) {
      await takes.save(take);
      await takes.save(take.copyWith(durationSeconds: 9));
    }
    final List<dynamic> all = (await takes.all()).getOrElse((_) => throw StateError(''));
    expect(all.map((dynamic t) => t.id), <String>['t4', 't3', 't2', 't1']);
    expect(all.first.durationSeconds, 9);

    // An iPhone moves the app's folder when it updates the app, so the stored path no longer leads to the file.
    final File kept = File('${folder.path}/coach_recordings/t1.wav')
      ..createSync(recursive: true)
      ..writeAsBytesSync(const <int>[1]);
    await takes.save(sampleTakes().first.copyWith(audioPath: '/old/container/coach_recordings/t1.wav'));
    await takes.delete('t1');
    expect(kept.existsSync(), isFalse);
    expect((await takes.all()).getOrElse((_) => throw StateError('')), hasLength(3));
  });
}
