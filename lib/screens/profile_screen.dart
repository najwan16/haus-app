import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/haus_controller.dart';
import '../widgets/ui_bits.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final name = TextEditingController(),
      weight = TextEditingController(),
      hours = TextEditingController();
  final form = GlobalKey<FormState>();
  @override
  void initState() {
    super.initState();
    final profile = context.read<HausController>().userProfile;
    if (profile != null) {
      name.text = '${profile['name']}';
      weight.text = '${profile['weight_kg']}';
      hours.text = '${profile['activity_hours']}';
    }
  }

  @override
  void dispose() {
    name.dispose();
    weight.dispose();
    hours.dispose();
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
                space(28),
                const HausLogo(size: 58),
                space(22),
                Text(
                  'Kenalan dulu, yuk!',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                space(8),
                const Text(
                  'Informasi ini membantu menyiapkan rencana minummu. Kamu bisa mengubahnya nanti.',
                ),
                space(26),
                HausPanel(
                  child: Column(
                    children: [
                      TextFormField(
                        controller: name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama panggilan atau nama lengkap',
                        ),
                        validator: (s) => (s?.trim().isEmpty ?? true)
                            ? 'Nama perlu diisi'
                            : s!.trim().length > 120
                            ? 'Nama maksimal 120 karakter'
                            : null,
                      ),
                      space(12),
                      TextFormField(
                        controller: weight,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Berat badan (kg)',
                          suffixText: 'kg',
                        ),
                        validator: (s) {
                          final n = double.tryParse(
                            (s ?? '').replaceAll(',', '.'),
                          );
                          return n == null || !n.isFinite || n < 20 || n > 350
                              ? 'Masukkan berat badan 20–350 kg'
                              : null;
                        },
                      ),
                      space(12),
                      TextFormField(
                        controller: hours,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Durasi aktivitas harian',
                          suffixText: 'jam',
                        ),
                        validator: (s) {
                          final n = double.tryParse(
                            (s ?? '').replaceAll(',', '.'),
                          );
                          return n == null || !n.isFinite || n < 0 || n > 24
                              ? 'Masukkan durasi 0–24 jam'
                              : null;
                        },
                      ),
                      space(),
                      const InfoNotice(
                        'Aplikasi bukan pengganti nasihat medis. Rekomendasi awal bukan perhitungan personal berdasarkan berat badan.',
                      ),
                      if (c.error != null) ...[
                        space(10),
                        Text(
                          c.error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                      space(),
                      ElevatedButton(
                        onPressed: c.busy
                            ? null
                            : () {
                                if (!form.currentState!.validate()) return;
                                context.read<HausController>().saveProfile(
                                  name.text,
                                  double.parse(
                                    weight.text.replaceAll(',', '.'),
                                  ),
                                  double.parse(hours.text.replaceAll(',', '.')),
                                );
                              },
                        child: Text(c.busy ? 'Menyimpan...' : 'Lanjutkan'),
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
