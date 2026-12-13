import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/haus_models.dart';
import '../services/haus_controller.dart';
import '../widgets/ui_bits.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime day = DateTime.now();
  late Future<List<WaterEvent>> result;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    final controller = context.read<HausController>();
    result = controller.demoMode
        ? controller.demoHistory(todayKey(day))
        : controller.repo.history(todayKey(day));
  }

  Future<void> chooseDay() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) {
      setState(() {
        day = selected;
        reload();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riwayat konsumsi')),
    body: PagePad(
      child: Column(
        children: [
          OutlinedButton.icon(
            onPressed: chooseDay,
            icon: const Icon(Icons.calendar_month),
            label: Text(todayKey(day)),
          ),
          const InfoNotice(
            'Menampilkan konsumsi yang berhasil dicatat, termasuk dari rencana sebelumnya.',
          ),
          space(),
          Expanded(
            child: FutureBuilder<List<WaterEvent>>(
              future: result,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      InfoNotice(HausController.friendlyError(snapshot.error!)),
                      TextButton(
                        onPressed: () => setState(reload),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  );
                }
                final completed = (snapshot.data ?? [])
                    .where((e) => e.completed)
                    .toList();
                final total = DaySummary(completed).consumedMl;
                return ListView(
                  children: [
                    Text(
                      '$total ml tercatat',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text('${completed.length} aktivitas minum'),
                    space(),
                    if (completed.isEmpty)
                      const Text(
                        'Belum ada konsumsi tercatat pada tanggal ini.',
                      ),
                    ...completed.map(
                      (e) => ListTile(
                        leading: const Icon(Icons.check_circle_outline),
                        title: Text(
                          '${e.consumedAt?.toLocal().toString().substring(11, 16) ?? e.time} · ${e.recordedMl} ml',
                        ),
                        subtitle: Text(
                          'Jadwal ${e.time} · ${e.evidenceType == 'video' ? 'Bukti video tersimpan' : 'Bukti foto tersimpan'}',
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
