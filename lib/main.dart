import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/dashboard_provider.dart';
import 'screens/dashboard_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
      ],
      child: const DipontoApp(),
    ),
  );
}

class DipontoApp extends StatelessWidget {
  const DipontoApp({super.key});

  // Paleta de Cores Diponto
  static const Color dipontoAmber = Color(0xFFFFC107);
  static const Color dipontoDarkBg = Color(0xFF121212);
  static const Color dipontoSurface = Color(0xFF1E1E1E);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Diponto Monitor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: dipontoAmber,
        scaffoldBackgroundColor: dipontoDarkBg,
        colorScheme: const ColorScheme.dark(
          primary: dipontoAmber,
          onPrimary: Colors.black,
          secondary: dipontoAmber,
          surface: dipontoSurface,
          background: dipontoDarkBg,
          error: Colors.redAccent,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: dipontoAmber),
          titleTextStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22, letterSpacing: 1.2),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: dipontoAmber,
            foregroundColor: Colors.black,
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF2C2C2C),
          labelStyle: const TextStyle(color: Colors.grey),
          prefixIconColor: dipontoAmber,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: dipontoAmber, width: 2)),
        ),
        iconTheme: const IconThemeData(color: dipontoAmber),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: dipontoAmber,
          linearTrackColor: Colors.black26,
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}