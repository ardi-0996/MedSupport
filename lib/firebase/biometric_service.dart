import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';

class BiometricService {
  static final LocalAuthentication _auth = LocalAuthentication();

  // 1. Cek apakah HP mendukung fitur sensor biometrik
  static Future<bool> isHardwareAvailable() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool isSupported = await _auth.isDeviceSupported();
      return canAuthenticateWithBiometrics || isSupported;
    } on PlatformException catch (e) {
      print("Error checking biometric hardware: $e");
      return false;
    }
  }

  // 2. Cek apakah user sudah mendaftarkan sidik jari/wajah di Pengaturan HP
  static Future<bool> isBiometricEnabledInSettings() async {
    try {
      final List<BiometricType> availableBiometrics = await _auth.getAvailableBiometrics();
      // Jika list tidak kosong, berarti ada minimal 1 biometrik yang aktif di HP
      return availableBiometrics.isNotEmpty;
    } on PlatformException catch (e) {
      print("Error checking enrolled biometrics: $e");
      return false;
    }
  }

  // 3. Memunculkan Pop-up Sensor Sidik Jari / Face ID
  static Future<bool> authenticateWithBiometric() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Scan your fingerprint or face to authenticate',
        options: const AuthenticationOptions(
          useErrorDialogs: true, // Tampilkan pesan error bawaan OS jika gagal
          stickyAuth: true,      // Tetap lanjutkan autentikasi meskipun aplikasi sempat masuk ke background
          biometricOnly: true,   // Paksa menggunakan biometrik (hindari jatuh ke PIN/Pola HP)
        ),
      );
    } on PlatformException catch (e) {
      print("Authentication error: $e");
      return false;
    }
  }
}