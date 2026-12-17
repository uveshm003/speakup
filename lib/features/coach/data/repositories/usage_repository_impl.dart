import 'dart:convert';

import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/core/errors/failures.dart';

import '../../domain/entities/coach_usage.dart';
import '../../domain/repositories/usage_repository.dart';

class UsageRepositoryImpl implements UsageRepository {
  UsageRepositoryImpl(this._box);

  static const String tokenLogKey = 'token_log';
  static const int tokenLogLimit = 500;

  final Box<String> _box;

  static String keyFor(String month) => 'usage_$month';

  CoachUsage _read(DateTime now) {
    final String month = CoachUsage.monthOf(now);
    final String? raw = _box.get(keyFor(month));
    return raw == null ? CoachUsage(month: month) : CoachUsage.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<Either<Failure, void>> _update(DateTime now, CoachUsage Function(CoachUsage u) change) async {
    try {
      final CoachUsage next = change(_read(now));
      await _box.put(keyFor(next.month), jsonEncode(next.toJson()));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CoachUsage>> month(DateTime now) async {
    try {
      return Right<Failure, CoachUsage>(_read(now));
    } catch (e) {
      return Left<Failure, CoachUsage>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> addCloudFeedback(DateTime now) => _update(now, (CoachUsage u) => u.copyWith(cloudFeedback: u.cloudFeedback + 1));

  @override
  Future<Either<Failure, void>> addCloudScenario(DateTime now) => _update(now, (CoachUsage u) => u.copyWith(cloudScenarios: u.cloudScenarios + 1));

  @override
  Future<Either<Failure, void>> addLiveSeconds(DateTime now, double seconds) =>
      _update(now, (CoachUsage u) => u.copyWith(liveSeconds: u.liveSeconds + seconds));

  List<TokenLogEntry> _log() {
    final String? raw = _box.get(tokenLogKey);
    if (raw == null) return <TokenLogEntry>[];
    return (jsonDecode(raw) as List<dynamic>).map((dynamic e) => TokenLogEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<Either<Failure, void>> logTokens(String feature, TokenUsage usage) async {
    try {
      final List<TokenLogEntry> log = _log()
        ..add(TokenLogEntry(feature: feature, model: usage.model, inputTokens: usage.inputTokens, outputTokens: usage.outputTokens, at: usage.at));
      final List<TokenLogEntry> kept = log.length > tokenLogLimit ? log.sublist(log.length - tokenLogLimit) : log;
      await _box.put(tokenLogKey, jsonEncode(kept.map((TokenLogEntry e) => e.toJson()).toList()));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<TokenLogEntry>>> tokenLog() async {
    try {
      return Right<Failure, List<TokenLogEntry>>(_log().reversed.toList());
    } catch (e) {
      return Left<Failure, List<TokenLogEntry>>(CacheFailure(e.toString()));
    }
  }
}
