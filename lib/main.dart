import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';

import 'navigation/app_routes.dart';
import 'firebase/firebase_options.dart';
import 'firebase/notification_service.dart';
import 'screens/login_screen.dart';
import 'widgets/navigation_bar.dart';
import 'firebase/biometric_service.dart';
import 'utils/theme_notifier.dart'; // 🔥 IMPORT DARI FILE TERPISAH

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

// 🔥 FUNGSI UNTUK DETEKSI EMULATOR
bool isEmulator() {
  if (Platform.isAndroid) {
    try {
      if (Platform.environment.containsKey('ANDROID_EMULATOR') ||
          Platform.environment.containsKey('EMULATOR')) {
        return true;
      }
      
      List<String> emulatorFiles = [
        '/system/app/Superuser.apk',
        '/system/xbin/su',
        '/system/bin/su',
        '/system/bin/qemu-props',
        '/dev/socket/qemud',
        '/dev/qemu_pipe',
      ];
      
      for (String file in emulatorFiles) {
        if (File(file).existsSync()) {
          return true;
        }
      }
      
      File buildProp = File('/system/build.prop');
      if (buildProp.existsSync()) {
        String content = buildProp.readAsStringSync();
        if (content.contains('ro.kernel.qemu=1') ||
            content.contains('ro.product.model=sdk') ||
            content.contains('ro.product.model=google_sdk') ||
            content.contains('ro.product.model=Android SDK')) {
          return true;
        }
      }
    } catch (e) {
      print('⚠️ Error detecting emulator: $e');
    }
    return false;
  }
  
  if (Platform.isIOS) {
    return Platform.environment.containsKey('SIMULATOR') ||
           Platform.environment.containsKey('IOS_SIMULATOR');
  }
  
  return false;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificationService.init();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('isDarkMode') ?? false;
  
  darkModeNotifier.value = isDarkMode;

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: darkModeNotifier,
      builder: (context, isDarkMode, child) {
        return MaterialApp(
          title: 'Medical Support',
          debugShowCheckedModeBanner: false,
          themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
          
          theme: ThemeData(
            brightness: Brightness.light,
            primarySwatch: Colors.blue,
            scaffoldBackgroundColor: Colors.grey[50],
            appBarTheme: AppBarTheme(
              backgroundColor: Colors.grey[50],
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.black),
              titleTextStyle: const TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.w600
              ),
            ),
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            primarySwatch: Colors.blue,
            scaffoldBackgroundColor: Colors.grey[900],
            appBarTheme: AppBarTheme(
              backgroundColor: Colors.grey[900],
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.white),
              titleTextStyle: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600
              ),
            ),
          ),
          
          home: const SplashScreen(),
          onGenerateRoute: (settings) {
            if (settings.name == '/') {
              return MaterialPageRoute(builder: (_) => const SplashScreen());
            } else if (settings.name == '/login') {
              return MaterialPageRoute(builder: (_) => const LoginScreen());
            }
            return AppRoutes.generateRoute(settings);
          },
        );
      },
    );
  }
}

// ============================================================================
// SPLASH SCREEN
// ============================================================================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkUserSession();
  }

  Future<void> _checkUserSession() async {
    // 1. Beri jeda agar animasi Splash Screen berjalan mulus
    await Future.delayed(const Duration(milliseconds: 1500));

    final prefs = await SharedPreferences.getInstance();
    
    print('========== SHARED PREFERENCES DATA ==========');
    Set<String> keys = prefs.getKeys();
    for (String key in keys) {
      print('📌 $key: ${prefs.get(key)}');
    }
    print('==============================================');
    
    bool isRunningOnEmulator = isEmulator();
    print('🔍 Is Emulator? $isRunningOnEmulator');
    
    if (isRunningOnEmulator) {
      await prefs.setBool('isBiometricEnabled', false);
      print('🔥 Emulator: Biometric DISABLED');
    }
    
    // 🔥 PERBAIKAN UTAMA DI SINI 🔥
    // Jangan gunakan .currentUser secara instan karena sering null saat awal aplikasi dibuka.
    // Gunakan authStateChanges().first untuk memaksa Flutter menunggu sampai 
    // Firebase selesai mengambil token sesi dari memori aman HP.
    User? firebaseUser = await FirebaseAuth.instance.authStateChanges().first;
    print('📌 Firebase currentUser (Stream): ${firebaseUser?.uid ?? 'null'}');
    
    if (!mounted) return;

    if (firebaseUser != null) {
      print('✅ Sesi Firebase ditemukan! Menyamakan data ke SharedPreferences...');
      
      // Sinkronisasikan ulang SharedPreferences agar selalu update
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('userId', firebaseUser.uid);
      if (firebaseUser.email != null) {
        await prefs.setString('userEmail', firebaseUser.email!);
      }
      if (firebaseUser.displayName != null) {
        await prefs.setString('userName', firebaseUser.displayName!);
      }
      if (firebaseUser.photoURL != null) {
        await prefs.setString('userPhoto', firebaseUser.photoURL!);
      }
      
      bool isBiometricEnabled = prefs.getBool('isBiometricEnabled') ?? false;
      bool hardware = await BiometricService.isHardwareAvailable();
      
      print('📌 Biometric Enabled: $isBiometricEnabled');
      print('📌 Hardware Available: $hardware');
      
      if (!isRunningOnEmulator && isBiometricEnabled && hardware) {
        print('🔐 Biometric Gate ACTIVATED');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const BiometricGate())
        );
      } else {
        print('🚀 Direct to Dashboard');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const CustomBottomNavBar())
        );
      }
    } else {
      // 2. Jika Firebase user benar-benar null setelah ditunggu, berarti sesi memang habis
      print('❌ Sesi Firebase TIDAK ditemukan - Paksa ke Halaman Login');
      
      // Bersihkan sisa data lama di SharedPreferences agar sinkron
      await prefs.setBool('isLoggedIn', false);
      await prefs.remove('userId');
      await prefs.remove('userEmail');
      await prefs.remove('userName');
      await prefs.remove('userPhoto');
      
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen())
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.medical_services, size: 80, color: Colors.white),
            SizedBox(height: 20),
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 20),
            Text(
              'Memuat data pasien...',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// BIOMETRIC GATE
// ============================================================================
class BiometricGate extends StatefulWidget {
  const BiometricGate({super.key});

  @override
  State<BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends State<BiometricGate> {
  bool _isBiometricLocked = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _verifyBiometric();
  }

  Future<void> _verifyBiometric() async {
    final prefs = await SharedPreferences.getInstance();
    
    bool isRunningOnEmulator = isEmulator();
    
    if (isRunningOnEmulator) {
      await prefs.setBool('isBiometricEnabled', false);
      print('🔥 Emulator: Biometric Gate SKIPPED');
      setState(() {
        _isBiometricLocked = false;
        _isLoading = false;
      });
      return;
    }
    
    bool isEnabled = prefs.getBool('isBiometricEnabled') ?? false;
    bool hardware = await BiometricService.isHardwareAvailable();

    if (isEnabled && hardware) {
      bool auth = await BiometricService.authenticateWithBiometric();
      if (auth) {
        setState(() => _isBiometricLocked = false);
      }
    } else {
      setState(() => _isBiometricLocked = false);
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator())
      );
    }

    if (_isBiometricLocked) {
      final isDark = darkModeNotifier.value;
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 80,
                color: isDark ? Colors.blue[300] : Colors.blue,
              ),
              const SizedBox(height: 16),
              Text(
                'Aplikasi Terkunci',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Verifikasi sidik jari untuk membuka',
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () async {
                  bool auth = await BiometricService.authenticateWithBiometric();
                  if (auth) {
                    setState(() => _isBiometricLocked = false);
                  }
                },
                icon: const Icon(Icons.fingerprint, color: Colors.white),
                label: const Text(
                  'Buka Kunci',
                  style: TextStyle(color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('isLoggedIn');
                  await prefs.remove('userId');
                  await prefs.remove('userEmail');
                  await prefs.remove('userName');
                  await prefs.remove('userPhoto');
                  
                  if (context.mounted) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen())
                    );
                  }
                },
                child: const Text(
                  'Ganti Akun (Log Out)',
                  style: TextStyle(color: Colors.red),
                ),
              )
            ],
          ),
        ),
      );
    }

    return const CustomBottomNavBar();
  }
}