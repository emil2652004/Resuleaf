import 'package:mobile/features/billing/billing_service.dart';

/// Stands in for the store in tests.
class FakeBilling extends BillingService {
  FakeBilling({this.isPro = false});

  @override
  bool isPro;

  /// What [buy] does: throws this, or succeeds unless [cancels].
  String? failure;
  bool cancels = false;
  bool hasEarlierPurchase = false;

  @override
  bool get available => true;

  @override
  Future<bool> limitsApply() async => !isPro;

  @override
  String? get manageUrl => isPro ? 'https://example.com' : null;

  void setPro(bool value) {
    isPro = value;
    notifyListeners();
  }

  bool hasLifetime = false;

  @override
  Future<List<PlanOption>> options() async => [
    const PlanOption(id: 'm', name: 'Monthly', price: r'$4.99'),
    const PlanOption(id: 'y', name: 'Yearly', price: r'$39.99'),
    if (hasLifetime)
      const PlanOption(
        id: 'l',
        name: 'Lifetime',
        price: r'$99.99',
        renews: false,
      ),
  ];

  @override
  Future<bool> buy(PlanOption option) async {
    if (failure != null) throw BillingFailure(failure!);
    if (!cancels) setPro(true);
    return !cancels;
  }

  @override
  Future<bool> restore() async {
    if (hasEarlierPurchase) setPro(true);
    return hasEarlierPurchase;
  }
}
