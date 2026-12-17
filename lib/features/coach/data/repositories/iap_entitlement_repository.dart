import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:speakup/core/errors/failures.dart';

import '../../domain/entities/entitlement.dart';
import '../../domain/repositories/entitlement_repository.dart';

/// Pro through Google Play and the App Store. With no server to verify receipts yet, the store's word is cached on the phone
/// and Pro lapses [grace] after the store last confirmed it; every start asks the store to confirm again.
class IapEntitlementRepository implements EntitlementRepository {
  IapEntitlementRepository(this._box, {InAppPurchase? store, DateTime Function()? clock, this.grace = const Duration(days: 7)})
    : _storeOverride = store,
      _clock = clock ?? DateTime.now;

  static const String monthlyId = 'speakup_pro_monthly';
  static const String yearlyId = 'speakup_pro_yearly';
  static const Set<String> productIds = <String>{monthlyId, yearlyId};
  static const String stateKey = 'entitlement';
  static const String debugKey = 'debug_pro';

  final Box<String> _box;
  final InAppPurchase? _storeOverride;
  final DateTime Function() _clock;
  final Duration grace;
  final StreamController<Entitlement> _changes = StreamController<Entitlement>.broadcast();
  StreamSubscription<List<PurchaseDetails>>? _purchases;
  final Map<String, ProductDetails> _details = <String, ProductDetails>{};

  InAppPurchase get _store => _storeOverride ?? InAppPurchase.instance;

  @override
  Stream<Entitlement> get changes => _changes.stream;

  @override
  Entitlement get current {
    if (kDebugMode && _box.get(debugKey) == 'on') return const Entitlement(source: EntitlementSource.debug);
    final String? raw = _box.get(stateKey);
    if (raw == null) return Entitlement.free;
    final Map<String, dynamic> j = jsonDecode(raw) as Map<String, dynamic>;
    final DateTime confirmed = DateTime.parse(j['confirmedAt'] as String);
    if (_clock().difference(confirmed) > grace) return Entitlement.free;
    return Entitlement(source: EntitlementSource.store, productId: j['productId'] as String? ?? '', confirmedAt: confirmed);
  }

  @override
  Future<void> start() async {
    if (kIsWeb) return;
    try {
      if (!await _store.isAvailable()) return;
      _purchases ??= _store.purchaseStream.listen(_onPurchases, onError: (Object _) {});
      await _store.restorePurchases();
    } catch (_) {}
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final PurchaseDetails p in list) {
      if (!productIds.contains(p.productID)) continue;
      if (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) {
        await _box.put(stateKey, jsonEncode(<String, dynamic>{'productId': p.productID, 'confirmedAt': _clock().toIso8601String()}));
      }
      if (p.pendingCompletePurchase) {
        try {
          await _store.completePurchase(p);
        } catch (_) {}
      }
    }
    _changes.add(current);
  }

  @override
  Future<Either<Failure, List<ProProduct>>> products() async {
    if (kIsWeb) return const Right<Failure, List<ProProduct>>(<ProProduct>[]);
    try {
      if (!await _store.isAvailable()) return const Right<Failure, List<ProProduct>>(<ProProduct>[]);
      final ProductDetailsResponse r = await _store.queryProductDetails(productIds);
      for (final ProductDetails d in r.productDetails) {
        _details[d.id] = d;
      }
      final List<ProProduct> out = <ProProduct>[
        for (final ProductDetails d in r.productDetails)
          ProProduct(id: d.id, plan: d.id == yearlyId ? ProPlan.yearly : ProPlan.monthly, title: d.title, price: d.price, description: d.description),
      ]..sort((ProProduct a, ProProduct b) => a.plan.index.compareTo(b.plan.index));
      return Right<Failure, List<ProProduct>>(out);
    } catch (e) {
      return Left<Failure, List<ProProduct>>(UnknownFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> buy(ProProduct product) async {
    final ProductDetails? d = _details[product.id];
    if (d == null) return const Left<Failure, void>(UnknownFailure('That plan is not available right now.'));
    try {
      // Subscriptions are bought through buyNonConsumable in in_app_purchase.
      await _store.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: d));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(UnknownFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> restore() async {
    try {
      await start();
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(UnknownFailure(e.toString()));
    }
  }

  @override
  Future<void> setDebugPro(bool on) async {
    if (!kDebugMode) return;
    await _box.put(debugKey, on ? 'on' : 'off');
    _changes.add(current);
  }
}
