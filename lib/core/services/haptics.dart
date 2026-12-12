import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Haptics apenas no Android (no Windows não há motor de vibração).
abstract final class Haptics {
  static bool get _enabled => !kIsWeb && Platform.isAndroid;

  static Future<void> tap() async {
    if (_enabled) await HapticFeedback.selectionClick();
  }

  static Future<void> light() async {
    if (_enabled) await HapticFeedback.lightImpact();
  }

  static Future<void> medium() async {
    if (_enabled) await HapticFeedback.mediumImpact();
  }

  /// Celebração de PR: duas batidas fortes.
  static Future<void> celebrate() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await HapticFeedback.heavyImpact();
  }
}
