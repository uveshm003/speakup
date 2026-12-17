import 'package:fpdart/fpdart.dart';
import 'package:speakup/core/errors/failures.dart';

import '../entities/entitlement.dart';

abstract class EntitlementRepository {
  Entitlement get current;

  Stream<Entitlement> get changes;

  /// Connects to the store and asks it to confirm past purchases.
  Future<void> start();

  /// Empty when the store is unavailable (the web, a phone without Play services, or products not set up yet).
  Future<Either<Failure, List<ProProduct>>> products();

  /// Opens the store's purchase sheet. The result arrives on [changes].
  Future<Either<Failure, void>> buy(ProProduct product);

  Future<Either<Failure, void>> restore();

  /// Debug builds only: act as Pro without a purchase, to test Pro screens.
  Future<void> setDebugPro(bool on);
}
