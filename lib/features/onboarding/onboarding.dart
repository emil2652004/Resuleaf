import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the introduction still has to be shown on this device.
class Onboarding extends ValueNotifier<bool> {
  Onboarding({required bool pending}) : super(pending);

  static const _key = 'onboarding_done';

  static Future<Onboarding> load() async {
    try {
      final done = await SharedPreferencesAsync().getBool(_key) ?? false;
      return Onboarding(pending: !done);
    } catch (_) {
      return Onboarding(pending: false); // Never in the way of signing in.
    }
  }

  Future<void> finish() async {
    value = false;
    try {
      await SharedPreferencesAsync().setBool(_key, true);
    } catch (_) {
      // At worst the introduction is shown once more.
    }
  }
}
