/// Flutter application entry point for Smart Canteen.
///
/// Initializes the Supabase client for profile image storage
/// and launches the app with the [SplashScreen] as the initial route.
///
/// ## Architecture
/// ```
/// main() → MyApp → SplashScreen → LoginScreen / HomeScreen
/// ```
library;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';

/// Application entry point.
///
/// Initializes required services before launching the Flutter app:
/// - [WidgetsFlutterBinding] for platform channel communication
/// - [Supabase] client for profile image storage
/// - [NotificationService] for local push notifications
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase for profile image storage
  await Supabase.initialize(
    url: 'https://exoghoyybletempayhkc.supabase.co',
    anonKey: 'sb_publishable_knjixsVZ38-M805wgQtPmw_GLVYONJI',
  );

  // Initialize local notifications
  await NotificationService.initialize();

  runApp(const MyApp());
}

/// Root widget for the Smart Canteen application.
///
/// Configures the global [MaterialApp] with:
/// - Amrita brand colors (primary: #8B0037)
/// - Material 3 design system
/// - [SplashScreen] as the home route
///
/// This widget is stateless as all dynamic state is managed
/// by child widgets and their respective state management.
class MyApp extends StatelessWidget {
  /// Creates a [MyApp] instance.
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Canteen',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.pink,
        primaryColor: const Color(0xFF8B0037),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}