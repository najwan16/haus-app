import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/haus_controller.dart';
import '../widgets/ui_bits.dart';

class AuthScreen extends StatefulWidget {
  final bool backendConfigured;
  const AuthScreen({super.key, this.backendConfigured = true});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController(), pass = TextEditingController();
  final form = GlobalKey<FormState>();
  bool register = false, obscure = true;
  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<HausController>();
    return Scaffold(
      body: PagePad(
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                space(44),
                const HausLogo(),
                space(22),
                Text(
                  'Minum lebih teratur.\nHari lebih nyaman.',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                space(10),
                const Text(
                  'HAUS membantu membangun kebiasaan minum dengan jadwal yang kamu pilih.',
                ),
                space(34),
                HausPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!widget.backendConfigured) ...[
                        const InfoNotice(
                          'Supabase belum dikonfigurasi. Login dan pendaftaran memerlukan konfigurasi demo; mode Jelajahi Demo tetap bisa digunakan secara offline.',
                        ),
                        space(12),
                      ],
                      Text(
                        register ? 'Buat akun' : 'Selamat datang kembali',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      space(),
                      TextFormField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Masukkan email yang valid'
                            : null,
                      ),
                      space(12),
                      TextFormField(
                        controller: pass,
                        obscureText: obscure,
                        decoration: InputDecoration(
                          labelText: 'Kata sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => obscure = !obscure),
                            icon: Icon(
                              obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (v) =>
                            (v?.length ?? 0) < 6 ? 'Minimal 6 karakter' : null,
                      ),
                      if (c.error != null) ...[space(12), InfoNotice(c.error!)],
                      space(20),
                      ElevatedButton(
                        onPressed: c.busy
                            ? null
                            : () async {
                                if (!form.currentState!.validate()) return;
                                if (register) {
                                  await context.read<HausController>().signUp(
                                    email.text,
                                    pass.text,
                                  );
                                } else {
                                  await context.read<HausController>().signIn(
                                    email.text,
                                    pass.text,
                                  );
                                }
                              },
                        child: Text(
                          c.busy
                              ? 'Memproses...'
                              : (register ? 'Daftar' : 'Masuk'),
                        ),
                      ),
                      space(8),
                      Center(
                        child: TextButton(
                          onPressed: c.busy
                              ? null
                              : () => setState(() => register = !register),
                          child: Text(
                            register
                                ? 'Sudah punya akun? Masuk'
                                : 'Belum punya akun? Daftar',
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: c.busy
                            ? null
                            : () => context
                                  .read<HausController>()
                                  .enterDemoMode(),
                        icon: const Icon(Icons.explore_outlined),
                        label: const Text('Jelajahi Demo'),
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Tanpa akun • data sintetis lokal • aman untuk demo',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
