import 'package:fpdart/fpdart.dart';
import 'package:speakup/core/errors/failures.dart';

import '../entities/ai_output_report.dart';
import '../entities/roleplay_session.dart';

/// Roleplay transcripts and AI-output reports, kept on the phone.
abstract class CoachRecordsRepository {
  Future<Either<Failure, List<RoleplaySession>>> roleplays();

  /// Keeps the latest 50.
  Future<Either<Failure, void>> saveRoleplay(RoleplaySession session);

  Future<Either<Failure, void>> deleteRoleplay(String id);

  Future<Either<Failure, List<AiOutputReport>>> reports();

  Future<Either<Failure, void>> saveReport(AiOutputReport report);

  /// Removes every roleplay and report.
  Future<Either<Failure, void>> clear();
}
