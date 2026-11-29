import 'package:local_auth/local_auth.dart';

class BiometricGuard {
  const BiometricGuard._();

  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> authenticate({
    String reason = 'Sensitive health data',
  }) async {
    try {
      final available = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (!available && !canCheck) {
        return false;
      }
      return _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
