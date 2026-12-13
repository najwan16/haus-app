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
  if (url.isEmpty || key.isEmpty) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Konfigurasi Supabase belum tersedia. Pilih konfigurasi HAUS (Supabase) di Run and Debug atau jalankan aplikasi dengan --dart-define-from-file=config/supabase.local.json.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }
  try {
    await Supabase.initialize(url: url, publishableKey: key);
  } catch (_) {
    runApp(
      MaterialApp(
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
  try {
    await HausNotifications.instance.init();
  } catch (_) {
    /* Retry when scheduling. */
  }
  runApp(
    ChangeNotifierProvider(
      create: (_) => HausController(Supabase.instance.client),
      child: const HausApp(),
    ),
  );
}

class HausApp extends StatelessWidget {
  const HausApp({super.key});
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
        HausStage.auth => const AuthScreen(),
        HausStage.profile => const ProfileScreen(),
        HausStage.plan => const PlanScreen(),
        HausStage.home => const HomeScreen(),
      },
    );
  }
}
