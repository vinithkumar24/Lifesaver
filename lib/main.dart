import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const LifeSaverApp());
}

class LifeSaverApp extends StatelessWidget {
  const LifeSaverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lifesaver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF003366),
          brightness: Brightness.light,
        ),
        fontFamily: 'Poppins',
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

// ─── Global color palette ────────────────────────────────────────────────────
class AppColors {
  static const primary    = Color(0xFF003366);
  static const secondary  = Color(0xFF0F52BA);
  static const accent     = Color(0xFF00C9FF);
  static const emergency  = Color(0xFFE53935);
  static const success    = Color(0xFF00C853);
  static const warning    = Color(0xFFFF6D00);
  static const surface    = Color(0xFFF4F7FF);
  static const cardBg     = Colors.white;
  static const textDark   = Color(0xFF0D1B3E);
  static const textMuted  = Color(0xFF6B7FA3);

  static const gradient = LinearGradient(
    colors: [Color(0xFF003366), Color(0xFF0F52BA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const emergencyGradient = LinearGradient(
    colors: [Color(0xFFB71C1C), Color(0xFFE53935)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
