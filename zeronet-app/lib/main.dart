import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:zero_net_final/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'PlusjakartaSans',
        brightness: Brightness
            .dark, // Poori app ko dark mode mein set kiya
        // Background Colors
        scaffoldBackgroundColor: const Color(
          0xFF0F172A,
        ), // Deep Midnight Blue-Black

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(
            0xFF10B981,
          ), // Emerald Green
          brightness: Brightness.dark,
          primary: const Color(
            0xFF10B981,
          ), // Main Green Accent
          secondary: const Color(0xFF34D399), // Light Green
          surface: const Color(
            0xFF1E293B,
          ), // Cards and Dialogs background
        ),

        // AppBar Theme
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F172A),
          foregroundColor: Color(
            0xFF10B981,
          ), // Green Text/Icons in AppBar
          elevation: 0,
          centerTitle: true,
        ),

        // Elevated Button Theme (Green buttons with dark text)
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            foregroundColor: const Color(0xFF0F172A),
            textStyle: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        ),

        // Text Field Theme (Dark surfaces with green borders)
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1E293B),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: const BorderSide(
              color: Color(0xFF10B981),
              width: 2,
            ),
          ),
          prefixIconColor: const Color(0xFF10B981),
        ),
      ),
      home: WelcomeScreen(), // WelcomeScreen logic same hai
    );
  }
}
