import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../config/env.dart';

/// RevenueCat wrapper. The server (Cloud Functions webhook) is the authority for Pro on the backend;
/// this client value only gates UI.
class SubscriptionService {
  final _ctrl = StreamController<bool>.broadcast();
  bool _isPro = false;
  bool configured = false;

  bool get isPro => _isPro;
  Stream<bool> get changes => _ctrl.stream;

  Future<void> init() async {
    if (Env.personal) {
      _isPro = true;
      _ctrl.add(true);
      return;
    }
    if (kIsWeb) return; // store purchases exist only in the phone apps
    final key = defaultTargetPlatform == TargetPlatform.iOS ? Env.revenueCatAppleKey : Env.revenueCatGoogleKey;
    if (key.isEmpty) return; // not configured: everyone is on Free
    try {
      await Purchases.configure(PurchasesConfiguration(key));
      configured = true;
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
    } catch (e) {
      debugPrint('RevenueCat init failed: $e');
    }
  }

  void _apply(CustomerInfo info) {
    _isPro = info.entitlements.active.containsKey(Env.proEntitlement);
    _ctrl.add(_isPro);
  }

  Future<void> identify(String? uid) async {
    if (!configured) return;
    if (uid == null) {
      await Purchases.logOut().catchError((_) => Purchases.getCustomerInfo());
    } else {
      final r = await Purchases.logIn(uid);
      _apply(r.customerInfo);
    }
  }

  Future<List<Package>> packages() async {
    if (!configured) return [];
    final o = await Purchases.getOfferings();
    return o.current?.availablePackages ?? [];
  }

  /// Returns null on success, or an Arabic error message.
  Future<String?> buy(Package p) async {
    try {
      _apply(await Purchases.purchasePackage(p));
      return null;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) return '';
      return 'تعذر إتمام الشراء. حاول مرة أخرى.';
    }
  }

  Future<bool> restore() async {
    if (!configured) return false;
    _apply(await Purchases.restorePurchases());
    return _isPro;
  }
}
