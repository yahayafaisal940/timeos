// lib/services/dnd_service.dart
// Controls Android Do-Not-Disturb via MethodChannel
import 'package:flutter/services.dart';

class DndService {
  static final DndService instance = DndService._();
  DndService._();

  static const _ch = MethodChannel('com.dollarm.timeos/dnd');

  /// Enable DND (total silence). Returns true if successful.
  Future<bool> enableDnd() async {
    try {
      final ok = await _ch.invokeMethod<bool>('enableDnd');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Restore normal ringer mode.
  Future<void> disableDnd() async {
    try { await _ch.invokeMethod('disableDnd'); } catch (_) {}
  }

  /// Check if we have notification policy access (needed for DND).
  Future<bool> hasPermission() async {
    try {
      final ok = await _ch.invokeMethod<bool>('hasPermission');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Open system settings page for notification policy access.
  Future<void> openPermissionSettings() async {
    try { await _ch.invokeMethod('openPermissionSettings'); } catch (_) {}
  }
}
