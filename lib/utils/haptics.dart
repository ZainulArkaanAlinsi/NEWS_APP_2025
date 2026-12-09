import 'package:flutter/services.dart';

/// Light selection tick for tab, segment, save and filter changes.
void tick() {
  try {
    HapticFeedback.selectionClick();
  } catch (_) {
    // Haptics are optional (web, tests).
  }
}
