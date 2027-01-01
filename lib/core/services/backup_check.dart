import 'dart:convert';

/// The kind of backup this version of the app writes, and the newest it can read.
const int backupVersion = 1;

/// A backup written by a later version of the app.
class NewerBackup implements Exception {
  const NewerBackup();
}

/// Reads a backup file and makes sure every part of it can be restored, so a damaged one is turned away whole instead of
/// leaving half of itself behind, or a card that cannot be opened.
///
/// Throws a [FormatException] when it is not a backup, and [NewerBackup] when this version is too old to read it.
Map<String, dynamic> readBackup(String raw) {
  final Object? decoded = jsonDecode(raw);
  if (decoded is! Map<String, dynamic>) throw const FormatException('Not a backup');
  final Object? version = decoded['version'];
  if (version is! int || version < 1) throw const FormatException('Unknown version');
  // It may hold things this version would drop without a word.
  if (version > backupVersion) throw const NewerBackup();

  for (final Map<String, dynamic> category in _records(decoded, 'categories')) {
    _expect<String>(category, const <String>['categoryId', 'name', 'iconEmoji', 'createdAt']);
  }
  for (final Map<String, dynamic> card in _records(decoded, 'customCards')) {
    _expect<String>(card, const <String>['cardId', 'title', 'category', 'difficultyRaw', 'guideJson', 'vocabJson', 'createdAt', 'customCategoryId']);
    _expect<bool>(card, const <String>['isFavorite']);
  }
  // Notes changed on the cards that come with the app. Older backups have none.
  final List<Map<String, dynamic>> edited = _records(decoded, 'editedCards');
  for (final Map<String, dynamic> card in edited) {
    _expect<String>(card, const <String>['cardId', 'guideJson', 'vocabJson']);
  }
  for (final Map<String, dynamic> card in <Map<String, dynamic>>[..._records(decoded, 'customCards'), ...edited]) {
    final Object? guide = jsonDecode(card['guideJson'] as String? ?? '[]');
    if (guide is! List || guide.any((Object? point) => point is! String)) throw const FormatException('Unreadable talking points');
    final Object? words = jsonDecode(card['vocabJson'] as String? ?? '[]');
    if (words is! List || words.any((Object? word) => word is! Map<String, dynamic> || word['word'] is! String || word['meaning'] is! String)) {
      throw const FormatException('Unreadable words');
    }
  }
  for (final Map<String, dynamic> session in _records(decoded, 'sessions')) {
    _expect<String>(session, const <String>['sessionId', 'cardId', 'cardTitle', 'category', 'completedAt', 'recordingPath']);
    _expect<int>(session, const <String>['durationSeconds']);
    _expect<bool>(session, const <String>['wasCompleted']);
  }
  if (decoded['favoriteCardIds'] is! List?) throw const FormatException('Unreadable saved list');
  final Object? settings = decoded['settings'];
  if (settings != null) {
    if (settings is! Map<String, dynamic>) throw const FormatException('Unreadable settings');
    _expect<int>(settings, const <String>['defaultTimerSeconds']);
  }
  return decoded;
}

List<Map<String, dynamic>> _records(Map<String, dynamic> backup, String key) {
  final Object? list = backup[key];
  if (list == null) return const <Map<String, dynamic>>[];
  if (list is! List || list.any((Object? record) => record is! Map<String, dynamic>)) throw FormatException('Unreadable $key');
  return list.cast<Map<String, dynamic>>();
}

/// Older backups leave fields out, so a missing one is fine.
void _expect<T>(Map<String, dynamic> record, List<String> fields) {
  for (final String field in fields) {
    if (record[field] is! T?) throw FormatException('Unreadable $field');
  }
}
