import 'package:equatable/equatable.dart';

enum ProPlan { monthly, yearly }

/// A Pro subscription as the store offers it.
class ProProduct extends Equatable {
  const ProProduct({required this.id, required this.plan, required this.title, required this.price, this.description = ''});

  final String id;
  final ProPlan plan;
  final String title;

  /// Formatted by the store, in the user's currency.
  final String price;
  final String description;

  @override
  List<Object?> get props => <Object?>[id, plan, title, price];
}

enum EntitlementSource { none, store, debug }

/// Whether this user has Pro, and why.
class Entitlement extends Equatable {
  const Entitlement({this.source = EntitlementSource.none, this.productId = '', this.confirmedAt});

  static const Entitlement free = Entitlement();

  final EntitlementSource source;
  final String productId;

  /// When the store last confirmed the subscription.
  final DateTime? confirmedAt;

  bool get isPro => source != EntitlementSource.none;

  @override
  List<Object?> get props => <Object?>[source, productId, confirmedAt];
}
