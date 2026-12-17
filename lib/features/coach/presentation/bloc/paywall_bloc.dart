import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/entitlement.dart';
import '../../domain/repositories/entitlement_repository.dart';

sealed class PaywallEvent extends Equatable {
  const PaywallEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class PaywallLoadRequested extends PaywallEvent {
  const PaywallLoadRequested();
}

final class PaywallBuyRequested extends PaywallEvent {
  const PaywallBuyRequested(this.product);

  final ProProduct product;

  @override
  List<Object?> get props => <Object?>[product];
}

final class PaywallRestoreRequested extends PaywallEvent {
  const PaywallRestoreRequested();
}

final class PaywallEntitlementChanged extends PaywallEvent {
  const PaywallEntitlementChanged(this.entitlement);

  final Entitlement entitlement;

  @override
  List<Object?> get props => <Object?>[entitlement];
}

enum PaywallStatus { loading, ready, busy }

class PaywallState extends Equatable {
  const PaywallState({
    this.status = PaywallStatus.loading,
    this.products = const <ProProduct>[],
    this.entitlement = Entitlement.free,
    this.message = '',
  });

  final PaywallStatus status;
  final List<ProProduct> products;
  final Entitlement entitlement;
  final String message;

  PaywallState copyWith({PaywallStatus? status, List<ProProduct>? products, Entitlement? entitlement, String? message}) => PaywallState(
    status: status ?? this.status,
    products: products ?? this.products,
    entitlement: entitlement ?? this.entitlement,
    message: message ?? '',
  );

  @override
  List<Object?> get props => <Object?>[status, products, entitlement, message];
}

class PaywallBloc extends Bloc<PaywallEvent, PaywallState> {
  PaywallBloc({required EntitlementRepository entitlements}) : _entitlements = entitlements, super(const PaywallState()) {
    on<PaywallLoadRequested>(_onLoad);
    on<PaywallBuyRequested>(_onBuy);
    on<PaywallRestoreRequested>(_onRestore);
    on<PaywallEntitlementChanged>(
      (PaywallEntitlementChanged e, Emitter<PaywallState> emit) =>
          emit(state.copyWith(status: PaywallStatus.ready, entitlement: e.entitlement, message: e.entitlement.isPro ? 'Pro is on. Thank you.' : '')),
    );
    _sub = _entitlements.changes.listen((Entitlement e) => add(PaywallEntitlementChanged(e)));
  }

  final EntitlementRepository _entitlements;
  late final StreamSubscription<Entitlement> _sub;

  Future<void> _onLoad(PaywallLoadRequested event, Emitter<PaywallState> emit) async {
    emit(state.copyWith(status: PaywallStatus.loading, entitlement: _entitlements.current));
    final products = await _entitlements.products();
    products.match(
      (f) => emit(state.copyWith(status: PaywallStatus.ready, message: 'The store is not reachable right now.')),
      (List<ProProduct> p) => emit(state.copyWith(status: PaywallStatus.ready, products: p)),
    );
  }

  Future<void> _onBuy(PaywallBuyRequested event, Emitter<PaywallState> emit) async {
    emit(state.copyWith(status: PaywallStatus.busy));
    final r = await _entitlements.buy(event.product);
    r.match((f) => emit(state.copyWith(status: PaywallStatus.ready, message: f.message ?? 'The purchase did not start.')), (_) {
      emit(state.copyWith(status: PaywallStatus.ready));
    });
  }

  Future<void> _onRestore(PaywallRestoreRequested event, Emitter<PaywallState> emit) async {
    emit(state.copyWith(status: PaywallStatus.busy));
    await _entitlements.restore();
    emit(
      state.copyWith(
        status: PaywallStatus.ready,
        entitlement: _entitlements.current,
        message: _entitlements.current.isPro ? 'Pro is on.' : 'Asked the store. If you have Pro, it turns on in a moment.',
      ),
    );
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
