import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme.dart';
import 'services/haus_controller.dart';
import 'services/notification_service.dart';
import 'screens/auth_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/plan_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_ANON_KEY');
  final backendConfigured = url.isNotEmpty && key.isNotEmpty;
  SupabaseClient client;
  if (backendConfigured) {
    try {
      await Supabase.initialize(url: url, publishableKey: key);
      client = Supabase.instance.client;
    } catch (_) {
      runApp(
        MaterialApp(
          theme: hausTheme(),
          home: Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'HAUS belum dapat dimulai. Periksa koneksi dan konfigurasi Supabase.',
                  ),
                  TextButton(onPressed: main, child: const Text('Coba lagi')),
                ],
              ),
            ),
          ),
        ),
      );
      return;
    }
  } else {
    // The client is never called in Demo Mode. It only lets the normal auth
    // screen remain available while a reviewer explores the local fixture.
    client = SupabaseClient(
      'https://demo.invalid',
      'demo-local-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  }
  if (backendConfigured) {
    try {
      await HausNotifications.instance.init();
    } catch (_) {
      /* Retry when scheduling. */
    }
  }
  runApp(
    ChangeNotifierProvider(
      create: (_) =>
          HausController(client, notificationsEnabled: backendConfigured),
      child: HausApp(backendConfigured: backendConfigured),
    ),
  );
}

class HausApp extends StatelessWidget {
  final bool backendConfigured;
  const HausApp({super.key, required this.backendConfigured});
  @override
  Widget build(BuildContext context) {
    final stage = context.watch<HausController>().stage;
    return MaterialApp(
      title: 'HAUS',
      debugShowCheckedModeBanner: false,
      theme: hausTheme(),
      home: switch (stage) {
        HausStage.loading => Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [const CircularProgressIndicator()],
            ),
          ),
        ),
        HausStage.failure => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.watch<HausController>().error ??
                        'Tidak dapat memuat data.',
                  ),
                  TextButton(
                    onPressed: () =>
                        context.read<HausController>().refreshStage(),
                    child: const Text('Coba lagi'),
                  ),
                  TextButton(
                    onPressed: () => context.read<HausController>().signOut(),
                    child: const Text('Kembali ke login'),
                  ),
                ],
              ),
            ),
          ),
        ),
        HausStage.auth => AuthScreen(backendConfigured: backendConfigured),
        HausStage.profile => const ProfileScreen(),
        HausStage.plan => const PlanScreen(),
        HausStage.home => const HomeScreen(),
      },
    );
  }
}
