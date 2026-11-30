import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/splash_screen.dart';
import 'screens/notification_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://keotoewibbidilpmhxig.supabase.co',
    publishableKey: 'sb_publishable_MyxRlTI1e6-FUX1JA15K3g_QKUR4mv2',
  );

  // Load saved notification statuses before opening the app.
  await NotificationStore.instance.initialize();

  runApp(const HySEMApp());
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
