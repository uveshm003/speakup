import 'package:fpdart/fpdart.dart';
import 'package:speakup/core/ai/text_generator.dart';
import 'package:speakup/core/errors/failures.dart';

import '../entities/coach_usage.dart';

/// Counts cloud use per month. Kept when the user deletes their coach data: it holds no content, and the free allowance
/// should not reset by deleting.
abstract class UsageRepository {
  Future<Either<Failure, CoachUsage>> month(DateTime now);

  Future<Either<Failure, void>> addCloudFeedback(DateTime now);

  Future<Either<Failure, void>> addCloudScenario(DateTime now);

  Future<Either<Failure, void>> addLiveSeconds(DateTime now, double seconds);

  /// Keeps the latest 500 calls.
  Future<Either<Failure, void>> logTokens(String feature, TokenUsage usage);

  Future<Either<Failure, List<TokenLogEntry>>> tokenLog();
}
