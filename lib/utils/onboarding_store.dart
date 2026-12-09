import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers that the user finished (or skipped) onboarding.
///
/// Older builds wrote `hasSeenOnboarding` but read `onboarding_completed`,
/// so onboarding came back on every launch. Both keys are honored on read.
abstract final class OnboardingStore {
  static const key = 'onboarding_completed';
  static const legacyKey = 'hasSeenOnboarding';

  static Future<bool> isDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(key) ?? prefs.getBool(legacyKey) ?? false;
    } catch (e) {
      debugPrint('OnboardingStore.isDone failed: $e');
      return false;
    }
  }

  static Future<void> markDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, true);
    } catch (e) {
      debugPrint('OnboardingStore.markDone failed: $e');
    }
  }
}
