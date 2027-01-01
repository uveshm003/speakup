import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/services/backup_check.dart';

void main() {
  Map<String, dynamic> backup({Map<String, dynamic> card = const <String, dynamic>{}, Map<String, dynamic> all = const <String, dynamic>{}}) =>
      <String, dynamic>{
        'version': 1,
        'categories': <dynamic>[
          <String, dynamic>{'categoryId': 'g', 'name': 'Work', 'iconEmoji': '💼', 'createdAt': '2026-12-01T10:00:00Z'},
        ],
        'customCards': <dynamic>[
          <String, dynamic>{
            'cardId': 'c',
            'title': 'Describe your work',
            'guideJson': '["One","Two"]',
            'vocabJson': '[{"word":"apt","meaning":"fitting"}]',
            'isFavorite': true,
            'customCategoryId': null,
            ...card,
          },
        ],
        'favoriteCardIds': <String>['a'],
        'sessions': <dynamic>[
          <String, dynamic>{'sessionId': 's', 'durationSeconds': 60, 'wasCompleted': true, 'recordingPath': null},
        ],
        'settings': <String, dynamic>{'defaultTimerSeconds': 120},
        ...all,
      };

  test('reads a whole backup, and an old one with parts missing', () {
    expect(readBackup(jsonEncode(backup()))['version'], 1);
    expect(readBackup('{"version":1}'), <String, dynamic>{'version': 1});
    expect(() => readBackup('{"version":2}'), throwsA(isA<NewerBackup>()));
  });

  final Map<String, String> damaged = <String, String>{
    'not JSON': 'hello',
    'cut short': jsonEncode(backup()).substring(0, 200),
    'a list': '[]',
    'no version': '{}',
    'a version in words': '{"version":"1"}',
    'a card that is a word': jsonEncode(
      backup(
        all: <String, dynamic>{
          'customCards': <String>['c'],
        },
      ),
    ),
    'cards that are not a list': jsonEncode(backup(all: <String, dynamic>{'customCards': 'c'})),
    'talking points that are not JSON': jsonEncode(backup(card: <String, dynamic>{'guideJson': 'One'})),
    'talking points that are numbers': jsonEncode(backup(card: <String, dynamic>{'guideJson': '[1]'})),
    'a word without its meaning': jsonEncode(backup(card: <String, dynamic>{'vocabJson': '[{"word":"apt"}]'})),
    'a title that is a number': jsonEncode(backup(card: <String, dynamic>{'title': 3})),
    'a saved list in words': jsonEncode(backup(all: <String, dynamic>{'favoriteCardIds': 'a'})),
    'settings in words': jsonEncode(backup(all: <String, dynamic>{'settings': 'x'})),
  };
  for (final MapEntry<String, String>(:String key, :String value) in damaged.entries) {
    test('turns away $key', () => expect(() => readBackup(value), throwsFormatException));
  }
}
