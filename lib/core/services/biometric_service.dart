import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Desbloqueio com biometria/PIN: digital/rosto no Android, Windows Hello no PC.
class BiometricService {
  BiometricService([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (e) {
      debugPrint('biometric availability failed: $e');
      return false;
    }
  }

  /// Usa biometria com fallback para PIN/senha do dispositivo.
  Future<bool> authenticate({String reason = 'Desbloqueie o Obsidian Body'}) async {
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: false);
    } catch (e) {
      debugPrint('biometric auth failed: $e');
      return false;
    }
  }
}
