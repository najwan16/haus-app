import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_constants.dart';
import '../models/haus_models.dart';
import '../services/haus_controller.dart';
import '../widgets/ui_bits.dart';
import '../core/theme.dart';

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});
  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  bool recommended = true;
  int target = 2000;
  int count = 8;
  TimeOfDay from = const TimeOfDay(hour: 7, minute: 0),
      to = const TimeOfDay(hour: 21, minute: 0);
  List<WaterSlot> manual = [
    const WaterSlot(time: '08:00', ml: 250),
    const WaterSlot(time: '10:00', ml: 250),
    const WaterSlot(time: '12:00', ml: 250),
    const WaterSlot(time: '14:00', ml: 250),
    const WaterSlot(time: '16:00', ml: 250),
    const WaterSlot(time: '18:00', ml: 250),
    const WaterSlot(time: '20:00', ml: 250),
    const WaterSlot(time: '21:00', ml: 250),
  ];
  int minutes(TimeOfDay t) => t.hour * 60 + t.minute;
  @override
  void initState() {
    super.initState();
    final c = context.read<HausController>();
    if (c.plan != null && c.slots.isNotEmpty) {
      // Existing slots are editable without regenerating or rounding their times.
      recommended = false;
      manual = List.of(c.slots);
      target = (c.plan!['target_ml'] as num).toInt().clamp(1000, 3500);
    }
  }

  String timeOf(int mins) =>
      '${(mins ~/ 60).toString().padLeft(2, '0')}:${(mins % 60).toString().padLeft(2, '0')}';
  List<WaterSlot> get generated {
    final start = minutes(from), end = minutes(to);
    if (end <= start || count < 2) return [];
    final spread = end - start;
    final base = target ~/ count, extra = target % count;
    return List.generate(
      count,
      (i) => WaterSlot(
        time: timeOf(start + (spread * i / (count - 1)).round()),
        ml: base + (i < extra ? 1 : 0),
      ),
    );
  }

  List<WaterSlot> get active => recommended ? generated : manual;
  bool get valid =>
      active.isNotEmpty &&
      active.every(
        (s) =>
            s.ml >= HausLimits.minIntakeVolumeMl &&
            s.ml <= HausLimits.maxIntakeVolumeMl &&
            s.time.isNotEmpty,
      ) &&
      active.map((x) => x.time).toSet().length == active.length &&
      active.length <= HausLimits.maxScheduleCount &&
      total >= HausLimits.minDailyTargetMl &&
      total <= HausLimits.maxDailyTargetMl;
  int get total => active.fold(0, (int a, WaterSlot b) => a + b.ml);
  Future<void> chooseTime(bool begin) async {
    final value = await showTimePicker(
      context: context,
      initialTime: begin ? from : to,
    );
    if (value != null) {
      setState(() {
        if (begin) {
          from = value;
        } else {
          to = value;
        }
      });
    }
  }

  Future<void> editSlot(int index) async {
    final original = manual[index];
    final bits = original.time.split(':');
    final nextTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(bits[0]),
        minute: int.parse(bits[1]),
      ),
    );
    if (!mounted || nextTime == null) return;
    final amount = TextEditingController(text: '${original.ml}');
    final selected = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Atur jumlah minum'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              children: [150, 200, 250, 500]
                  .map(
                    (v) => ActionChip(
                      label: Text('$v ml'),
                      onPressed: () => amount.text = '$v',
                    ),
                  )
                  .toList(),
            ),
            space(8),
            TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Volume (ml)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(amount.text)),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    amount.dispose();
    if (!mounted ||
        selected == null ||
        selected < HausLimits.minIntakeVolumeMl ||
        selected > HausLimits.maxIntakeVolumeMl) {
      return;
    }
    setState(
      () => manual[index] = WaterSlot(
        time: timeOf(minutes(nextTime)),
        ml: selected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<HausController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rencana minum'),
        actions: [
          if (c.plan != null)
            TextButton(
              onPressed: () => c.refreshStage(),
              child: const Text('Kembali'),
            ),
        ],
      ),
      body: PagePad(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  Text(
                    'Buat ritmemu sendiri',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  space(5),
                  const Text(
                    'Pilih jadwal rekomendasi atau sesuaikan setiap waktu minum.',
                  ),
                  space(20),
                  HausPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: true,
                              label: Text('Rekomendasi'),
                              icon: Icon(Icons.auto_awesome_outlined),
                            ),
                            ButtonSegment(
                              value: false,
                              label: Text('Atur sendiri'),
                              icon: Icon(Icons.tune),
                            ),
                          ],
                          selected: {recommended},
                          onSelectionChanged: (s) =>
                              setState(() => recommended = s.first),
                        ),
                        if (recommended) ...[
                          space(16),
                          const Text(
                            'Acuan target harian',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          space(5),
                          Text(
                            '$target ml / hari',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Slider(
                            value: target.toDouble(),
                            min: 1000,
                            max: 3500,
                            divisions: 10,
                            label: '$target ml',
                            onChanged: (v) =>
                                setState(() => target = v.round()),
                          ),
                          const Text(
                            'Acuan umum 2 L/hari, dapat disesuaikan. Bukan dosis medis personal.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                        if (recommended) ...[
                          space(15),
                          const Text(
                            'Waktu aktif',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          space(8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => chooseTime(true),
                                  icon: const Icon(Icons.wb_sunny_outlined),
                                  label: Text(from.format(context)),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Text('hingga'),
                              ),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => chooseTime(false),
                                  icon: const Icon(Icons.nights_stay_outlined),
                                  label: Text(to.format(context)),
                                ),
                              ),
                            ],
                          ),
                          space(12),
                          Text(
                            'Pengingat per hari: $count',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Slider(
                            value: count.toDouble(),
                            min: 2,
                            max: HausLimits.maxScheduleCount.toDouble(),
                            divisions: 10,
                            onChanged: (v) => setState(() => count = v.round()),
                          ),
                        ] else ...[
                          space(14),
                          const InfoNotice(
                            'Ketuk jadwal untuk mengubah jam dan jumlah air. Pengguna menentukan volumenya sendiri.',
                          ),
                        ],
                      ],
                    ),
                  ),
                  space(18),
                  const SectionHeader('Pratinjau jadwal'),
                  if (!valid)
                    const InfoNotice(
                      'Gunakan 1–12 jadwal unik, 50–2.000 ml per jadwal, total 500–6.000 ml. Periksa jam mulai dan akhir.',
                    ),
                  ...active.asMap().entries.map(
                    (row) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: HausPanel(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time_rounded, color: sea),
                            const SizedBox(width: 12),
                            Text(
                              row.value.time,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${row.value.ml} ml',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (!recommended) ...[
                              IconButton(
                                onPressed: () => editSlot(row.key),
                                tooltip: 'Ubah jadwal ${row.value.time}',
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                onPressed: manual.length > 1
                                    ? () => setState(
                                        () => manual.removeAt(row.key),
                                      )
                                    : null,
                                tooltip: 'Hapus jadwal ${row.value.time}',
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (!recommended)
                    OutlinedButton.icon(
                      onPressed: manual.length >= HausLimits.maxScheduleCount
                          ? null
                          : () => setState(
                              () => manual.add(
                                WaterSlot(
                                  time:
                                      '${(7 + manual.length).clamp(0, 23).toString().padLeft(2, '0')}:30',
                                  ml: 250,
                                ),
                              ),
                            ),
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah waktu minum'),
                    ),
                  space(14),
                  HausPanel(
                    child: Row(
                      children: [
                        const Icon(Icons.water_drop_outlined, color: sea),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Total terjadwal')),
                        Text(
                          '$total ml',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  space(14),
                  if (c.error != null) InfoNotice(c.error!),
                  space(8),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: (!valid || c.busy)
                  ? null
                  : () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Aktifkan jadwal?'),
                          content: Text(
                            '${active.length} pengingat dengan total $total ml setiap hari. Jadwal aktif sebelumnya akan diganti, tetapi riwayat tetap tersimpan.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Periksa lagi'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Aktifkan'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true && context.mounted) {
                        context.read<HausController>().savePlan(
                          recommended ? 'recommended' : 'manual',
                          total,
                          active,
                        );
                      }
                    },
              child: Text(c.busy ? 'Menyimpan...' : 'Aktifkan Jadwal'),
            ),
          ],
        ),
      ),
    );
  }
}
