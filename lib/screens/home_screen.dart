import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_constants.dart';
import '../core/theme.dart';
import '../models/haus_models.dart';
import '../services/haus_controller.dart';
import '../widgets/ui_bits.dart';
import 'evidence_screen.dart';
import 'history_screen.dart';
import 'achievement_screen.dart';
import '../services/camera_recovery.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _opening = false;
  Timer? _clock;
  String _day = todayKey();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _recover());
    _clock = Timer.periodic(HausLimits.homeRefreshInterval, (_) {
      if (!mounted) return;
      if (_day != todayKey()) {
        _day = todayKey();
        context.read<HausController>().loadHome();
      }
      setState(() {});
    });
  }

  Future<void> _recover() async {
    if (!mounted || context.read<HausController>().demoMode) {
      _checkPending();
      return;
    }
    try {
      final recovered = await CameraRecovery.recover(
        context.read<HausController>().repo,
      );
      if (!mounted) return;
      if (recovered != null && !_opening) {
        _opening = true;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EvidenceScreen(
              event: recovered.event,
              recoveredFile: recovered.file,
              recoveredType: recovered.type,
            ),
          ),
        );
        _opening = false;
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Bukti kamera belum dapat dipulihkan. Silakan ambil ulang.',
            ),
          ),
        );
      }
    }
    _checkPending();
  }

  @override
  void dispose() {
    _clock?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<HausController>().loadHome();
    }
  }

  void _checkPending() {
    if (!mounted || _opening) return;
    final event = context.read<HausController>().pendingEvent;
    if (event == null) return;
    _open(event);
  }

  Future<void> _open(WaterEvent event) async {
    if (_opening) return;
    _opening = true;
    final c = context.read<HausController>();
    c.clearPending();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EvidenceScreen(event: event)),
    );
    _opening = false;
    if (mounted) await c.loadHome();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<HausController>();
    if (c.pendingEvent != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkPending());
    }
    final summary = c.summary;
    final currentStreak = (c.streak?['current_streak'] as num?)?.toInt();
    final longestStreak = (c.streak?['longest_streak'] as num?)?.toInt() ?? 0;
    final now = DateTime.now();
    final due = c.events
        .where((e) => eventIsDue(c.events, e, now: now))
        .toList();
    // Show the schedule immediately after the active/due slot.
    final next = nextScheduledSlot(c.slots, c.events, now: now);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const HausLogo(size: 36),
            const SizedBox(width: 10),
            const Text('HAUS', style: TextStyle(fontWeight: FontWeight.w900)),
          ],
        ),
        actions: [
          if (c.demoMode)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Chip(
                avatar: Icon(Icons.science_outlined, size: 16),
                label: Text('DEMO'),
              ),
            ),
          IconButton(
            tooltip: 'Riwayat konsumsi',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryScreen()),
            ),
            icon: const Icon(Icons.history),
          ),
          IconButton(
            tooltip: 'Ubah jadwal',
            onPressed: c.busy ? null : () => c.openPlanning(),
            icon: const Icon(Icons.tune_rounded),
          ),
          PopupMenuButton<String>(
            tooltip: 'Akun',
            onSelected: (v) {
              if (v == 'out') c.signOut();
              if (v == 'profile') c.openProfile();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'profile', child: Text('Ubah profil')),
              PopupMenuItem(
                value: 'out',
                child: Text(c.demoMode ? 'Keluar demo' : 'Keluar akun'),
              ),
            ],
          ),
        ],
      ),
      body: PagePad(
        child: RefreshIndicator(
          onRefresh: () => c.loadHome(),
          child: ListView(
            children: [
              space(10),
              if (c.demoMode) ...[
                const InfoNotice(
                  'Mode Demo aktif. Semua profil, jadwal, progres, dan riwayat di bawah adalah data sintetis lokal.',
                ),
                space(14),
              ],
              Text(
                'Halo, ${c.firstName}! 👋',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              space(4),
              const Text('Sedikit demi sedikit, jadi kebiasaan baik.'),
              space(22),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF147DA5), Color(0xFF36A6C1)],
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Air tercatat hari ini',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    space(6),
                    Text(
                      '${summary.consumedMl} ml',
                      style: const TextStyle(
                        fontSize: 37,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Target harian ${summary.targetMl} ml',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    space(18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Semantics(
                        label: 'Progress hidrasi hari ini',
                        value:
                            '${(summary.percent * 100).round()} persen dari target',
                        child: LinearProgressIndicator(
                          value: summary.percent,
                          minHeight: 11,
                          backgroundColor: Colors.white30,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    space(10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${(summary.percent * 100).round()}% target harian',
                          style: const TextStyle(color: Colors.white),
                        ),
                        Text(
                          '${summary.completeCount}/${summary.events.length} selesai',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              space(18),
              if (currentStreak != null) ...[
                HausPanel(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: Color(0xFFEF8A35),
                        size: 34,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$currentStreak hari streak',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              'Rekor pribadi $longestStreak hari',
                              style: const TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AchievementScreen(
                              currentStreak: currentStreak,
                              longestStreak: longestStreak,
                            ),
                          ),
                        ),
                        child: const Text('Bagikan'),
                      ),
                    ],
                  ),
                ),
                space(16),
              ],
              if (due.isNotEmpty) ...[
                HausPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.notifications_active_rounded,
                            color: sea,
                          ),
                          const SizedBox(width: 9),
                          Text(
                            'Saatnya minum!',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                      space(8),
                      Text('Jadwal ${due.first.time} • ${due.first.ml} ml'),
                      space(14),
                      ElevatedButton.icon(
                        onPressed: () => _open(due.first),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Ambil bukti minum'),
                      ),
                    ],
                  ),
                ),
                space(16),
              ],
              if (next != null) ...[
                HausPanel(
                  child: Row(
                    children: [
                      const Icon(Icons.schedule_rounded, color: sea, size: 29),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Jadwal berikutnya',
                              style: TextStyle(color: Colors.black54),
                            ),
                            Text(
                              '${next.time} • ${next.ml} ml',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                space(16),
              ],
              const SectionHeader('Jadwal hari ini'),
              if (c.events.isEmpty)
                const HausPanel(
                  child: Text(
                    'Jadwal belum tersedia. Tarik ke bawah untuk memperbarui.',
                  ),
                ),
              ...c.events.map((e) {
                final missed = eventIsMissed(c.events, e, now: now);
                final dueNow = eventIsDue(c.events, e, now: now);
                final statusText = e.completed
                    ? '${e.recordedMl} ml tercatat • ${e.completedLate ? 'Selesai terlambat' : 'Selesai'}'
                    : '${e.ml} ml • ${missed
                          ? 'Terlewat • belum dicatat'
                          : dueNow
                          ? 'Saatnya minum'
                          : 'Mendatang'}';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: HausPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 43,
                          height: 43,
                          decoration: BoxDecoration(
                            color: e.completed
                                ? const Color(0xFFE0F3EA)
                                : missed
                                ? const Color(0xFFFCE8E6)
                                : mint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            e.completed
                                ? Icons.check_circle_rounded
                                : missed
                                ? Icons.event_busy_rounded
                                : Icons.water_drop_outlined,
                            color: e.completed
                                ? const Color(0xFF26946D)
                                : missed
                                ? Colors.red.shade700
                                : sea,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.time,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                statusText,
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!e.completed && (dueNow || missed))
                          IconButton(
                            tooltip: missed
                                ? 'Catat konsumsi terlambat'
                                : 'Kirim bukti',
                            onPressed: () => _open(e),
                            icon: const Icon(
                              Icons.camera_alt_outlined,
                              color: sea,
                            ),
                          )
                        else if (e.completed)
                          const Icon(
                            Icons.check_rounded,
                            color: Color(0xFF26946D),
                          )
                        else
                          const Icon(
                            Icons.lock_clock_outlined,
                            color: Colors.black38,
                          ),
                      ],
                    ),
                  ),
                );
              }),
              if (summary.events.isNotEmpty && summary.percent >= 1) ...[
                space(8),
                const HausPanel(
                  child: Row(
                    children: [
                      Icon(Icons.celebration, color: sea),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Hebat! Konsumsi yang kamu catat sudah mencapai target harian.',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (c.error != null) ...[space(16), InfoNotice(c.error!)],
              space(28),
            ],
          ),
        ),
      ),
    );
  }
}
