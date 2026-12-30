import 'package:flutter/foundation.dart';

/// How many resumes the free plan has room for.
const freeResumeLimit = 2;

/// The allowances of the backend, see backend/.env.example.
const freeAiUses = 10, proAiUses = 500;

/// A failed purchase, with a message that can be shown to the user.
class BillingFailure implements Exception {
  const BillingFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One way to pay for Pro.
class PlanOption {
  const PlanOption({
    required this.id,
    required this.name,
    required this.price,
    this.renews = true,
  });

  final String id;

  /// For example "Monthly".
  final String name;

  /// In the user's currency, as the store writes it.
  final String price;
  final bool renews;
}

/// What the signed-in user has paid for. Listeners hear about changes.
///
/// This decides what the app shows. The backend checks for itself.
abstract class BillingService extends ChangeNotifier {
  /// False if this build has no payments. Then nothing is limited in the app.
  bool get available;

  bool get isPro;

  /// True once it is certain that the user is on the free plan. Someone who
  /// pays is never held back because the store cannot be reached.
  Future<bool> limitsApply();

  /// Where the subscription can be cancelled, if there is one.
  String? get manageUrl;

  /// The methods below throw [BillingFailure].
  Future<List<PlanOption>> options();

  /// Returns false if the user changed their mind.
  Future<bool> buy(PlanOption option);

  /// Returns true if an earlier purchase was found.
  Future<bool> restore();
}

/// For builds without a RevenueCat key.
class NoBilling extends BillingService {
  @override
  bool get available => false;

  @override
  bool get isPro => false;

  @override
  Future<bool> limitsApply() async => false;

  @override
  String? get manageUrl => null;

  @override
  Future<List<PlanOption>> options() async => const [];

  @override
  Future<bool> buy(PlanOption option) async => false;

  @override
  Future<bool> restore() async => false;
}
