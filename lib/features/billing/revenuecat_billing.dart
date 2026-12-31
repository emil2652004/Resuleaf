import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../splash/splash_screen.dart';
import 'billing_service.dart';

/// The app's public key, from config/supabase.json. Empty turns payments off.
const _key = String.fromEnvironment('REVENUECAT_KEY');

/// RevenueCat closes a release build that has a Test Store key, so such a
/// build goes without payments instead.
bool get isBillingConfigured =>
    _key.isNotEmpty && !(kReleaseMode && _key.startsWith('test_'));

/// The entitlement's identifier in RevenueCat. The backend uses the same.
const _entitlement = 'resuleaf_pro';

class RevenueCatBilling extends BillingService {
  /// [syncServer] tells the backend to look up the plan again.
  RevenueCatBilling({required String userId, required this._syncServer}) {
    _ready = _start(userId);
  }

  static bool _configured = false;

  final Future<void> Function() _syncServer;
  late final Future<void> _ready;
  CustomerInfo? _info;
  List<Package> _packages = const [];
  bool _disposed = false;

  @override
  bool get available => true;

  @override
  bool get isPro =>
      _info?.entitlements.active.containsKey(_entitlement) == true;

  @override
  String? get manageUrl => _info?.managementURL;

  @override
  Future<bool> limitsApply() async {
    await _ready.timeout(const Duration(seconds: 5), onTimeout: () {});
    return _info != null && !isPro;
  }

  Future<void> _start(String userId) async {
    try {
      if (_configured) {
        _info = (await Purchases.logIn(userId)).customerInfo;
      } else {
        await Purchases.configure(
          PurchasesConfiguration(_key)..appUserID = userId,
        );
        _configured = true;
        _info = await Purchases.getCustomerInfo();
      }
    } catch (_) {
      // Unknown for now. The listener below hears when the store answers.
    }
    if (_disposed) return;
    Purchases.addCustomerInfoUpdateListener(_onInfo);
    notifyListeners();
    _tellServer();
  }

  void _onInfo(CustomerInfo info) {
    if (_disposed) return;
    final before = isPro;
    _info = info;
    notifyListeners();
    if (isPro != before) _tellServer();
  }

  /// If this fails, RevenueCat's own message to the backend does the same.
  void _tellServer() => _syncServer().ignore();

  @override
  Future<List<PlanOption>> options() => _guard(() async {
    _packages =
        (await Purchases.getOfferings()).current?.availablePackages ?? const [];
    return [
      for (final package in _packages)
        PlanOption(
          id: package.identifier,
          name: switch (package.packageType) {
            PackageType.monthly => 'Monthly',
            PackageType.annual => 'Yearly',
            PackageType.lifetime => 'Lifetime',
            _ => package.storeProduct.title,
          },
          price: package.storeProduct.priceString,
          renews: package.packageType != PackageType.lifetime,
        ),
    ];
  });

  @override
  Future<bool> buy(PlanOption option) => _guard(() async {
    final package = _packages.firstWhere((p) => p.identifier == option.id);
    try {
      final result = await SplashScreen.withoutReplay(
        () => Purchases.purchase(PurchaseParams.package(package)),
      );
      _onInfo(result.customerInfo);
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return false;
      }
      rethrow;
    }
    if (!isPro) {
      throw const BillingFailure(
        'The purchase went through, but Pro is not active yet. Wait a minute, '
        'then tap Restore purchases.',
      );
    }
    return true;
  });

  @override
  Future<bool> restore() => _guard(() async {
    _onInfo(await Purchases.restorePurchases());
    return isPro;
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    await _ready;
    try {
      return await action();
    } on BillingFailure {
      rethrow;
    } on PlatformException catch (e) {
      throw BillingFailure(switch (PurchasesErrorHelper.getErrorCode(e)) {
        PurchasesErrorCode.networkError ||
        PurchasesErrorCode.offlineConnectionError =>
          'Could not reach the store. Check your connection.',
        PurchasesErrorCode.paymentPendingError =>
          'Your payment is pending. Pro starts when it is approved.',
        PurchasesErrorCode.productAlreadyPurchasedError =>
          'You already bought this. Tap Restore purchases.',
        _ => 'The store could not do that. You can try again.',
      });
    } catch (_) {
      throw const BillingFailure('The store is not available right now.');
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    Purchases.removeCustomerInfoUpdateListener(_onInfo);
    super.dispose();
  }
}
