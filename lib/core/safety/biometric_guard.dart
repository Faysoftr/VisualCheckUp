import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';

class BiometricGuard {
  const BiometricGuard._();

  static final LocalAuthentication _auth = LocalAuthentication();
  static Future<bool> Function({String reason})? _authOverride;

  static void setAuthOverrideForTesting(
    Future<bool> Function({String reason})? override,
  ) {
    _authOverride = override;
  }

  static Future<bool> authenticate({
    String reason = 'Sensitive health data',
  }) async {
    final override = _authOverride;
    if (override != null) {
      return override(reason: reason);
    }
    try {
      final available = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (!available && !canCheck) {
        return true;
      }
      try {
        return await _auth.authenticate(
          localizedReason: reason,
          options: const AuthenticationOptions(
            biometricOnly: false,
            stickyAuth: true,
          ),
        );
      } on MissingPluginException {
        return true;
      } on PlatformException catch (error) {
        if (error.code == 'channel-error' ||
            error.code == 'NotAvailable' ||
            error.code == 'NotSupported') {
          return true;
        }
        return false;
      }
    } catch (_) {
      return false;
    }
  }
}
