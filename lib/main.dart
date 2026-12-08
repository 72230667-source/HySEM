import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'services/firebase_messaging_service.dart';

import 'screens/splash_screen.dart';
import 'screens/notification_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize Supabase.
  await Supabase.initialize(
    url: 'https://keotoewibbidilpmhxig.supabase.co',
    publishableKey: 'sb_publishable_MyxRlTI1e6-FUX1JA15K3g_QKUR4mv2',
  );

  // Initialize notification storage.
  await NotificationStore.instance.initialize();

  // Start the application.
  runApp(const HySEMApp());

  // Initialize Firebase Cloud Messaging.
  await FirebaseMessagingService.instance.initialize();
}

class HySEMApp extends StatelessWidget {
  const HySEMApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HySEM',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F9FC),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF17365D)),
      ),
      home: const SplashScreen(),
    );
  }
}
