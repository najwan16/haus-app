import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../core/app_constants.dart';
import '../services/camera_recovery.dart';
import '../core/theme.dart';
import '../models/haus_models.dart';
import '../services/haus_controller.dart';
import '../widgets/ui_bits.dart';

class EvidenceScreen extends StatefulWidget {
  final WaterEvent event;
  final XFile? recoveredFile;
  final String? recoveredType;
  const EvidenceScreen({
    super.key,
    required this.event,
    this.recoveredFile,
    this.recoveredType,
  });
  @override
  State<EvidenceScreen> createState() => _EvidenceScreenState();
}

class _EvidenceScreenState extends State<EvidenceScreen> {
  XFile? picked;
  String? type;
  bool picking = false;
  bool demoEvidenceReady = false;
  String? localError;
  late final TextEditingController volumeController;
  DateTime consumedAt = DateTime.now();
  bool _consumedTimeChosen = false;
  VideoPlayerController? player;
  @override
  void initState() {
    super.initState();
    volumeController = TextEditingController(text: '${widget.event.ml}');
    if (widget.recoveredFile != null) {
      picked = widget.recoveredFile;
      type = widget.recoveredType;
      if (type == 'video') initVideo();
    }
  }

  Future<void> initVideo() async {
    final next = kIsWeb
        ? VideoPlayerController.networkUrl(Uri.parse(picked!.path))
        : VideoPlayerController.file(File(picked!.path));
    await player?.dispose();
    player = next;
    try {
      await next.initialize();
      if (mounted && player == next) setState(() {});
    } catch (_) {
      if (mounted) {
        setState(
          () => localError = 'Video tidak dapat diputar. Silakan ambil ulang.',
        );
      }
    }
  }

  @override
  void dispose() {
    player?.dispose();
    volumeController.dispose();
    super.dispose();
  }

  Future<void> capture(bool video) async {
    setState(() => picking = true);
    try {
      final c = context.read<HausController>();
      await CameraRecovery.remember(
        c.repo.userId,
        widget.event.id,
        video ? 'video' : 'photo',
      );
      final picker = ImagePicker();
      final result = video
          ? await picker.pickVideo(
              source: ImageSource.camera,
              maxDuration: HausLimits.evidenceVideoDuration,
            )
          : await picker.pickImage(
              source: ImageSource.camera,
              imageQuality: 75,
              maxWidth: 1600,
            );
      if (mounted && result != null) {
        if (await result.length() > HausLimits.maxEvidenceBytes) {
          throw Exception('Bukti melebihi 20 MB. Rekam video lebih singkat.');
        }
        if (!mounted) return;
        setState(() {
          picked = result;
          type = video ? 'video' : 'photo';
          localError = null;
        });
        if (video) await initVideo();
      }
      await CameraRecovery.clear();
    } catch (e) {
      if (mounted) {
        setState(
          () => localError =
              'Kamera tidak dapat dibuka. Periksa izin lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> submit() async {
    final controller = context.read<HausController>();
    if (!controller.demoMode && (picked == null || type == null)) return;
    if (controller.demoMode && !demoEvidenceReady) return;
    final volume = int.tryParse(volumeController.text.trim());
    if (volume == null ||
        volume < HausLimits.minIntakeVolumeMl ||
        volume > HausLimits.maxIntakeVolumeMl) {
      setState(() => localError = 'Masukkan jumlah air 50–2.000 ml.');
      return;
    }
    await player?.pause();
    if (!mounted) return;
    final c = context.read<HausController>();
    if (!_consumedTimeChosen) consumedAt = DateTime.now();
    final saved = c.demoMode
        ? await _submitDemo(c, volume)
        : await c.record(
            widget.event,
            picked!,
            type!,
            actualVolumeMl: volume,
            consumedAt: consumedAt,
          );
    if (saved) await CameraRecovery.clear();
    if (mounted && saved) Navigator.of(context).pop(true);
  }

  Future<bool> _submitDemo(HausController controller, int volume) async {
    await controller.recordDemo(
      event: widget.event,
      actualVolumeMl: volume,
      consumedAt: consumedAt,
    );
    return true;
  }

  Future<void> chooseConsumedTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(consumedAt),
      helpText: 'Pilih waktu kamu minum',
    );
    if (selected == null || !mounted) return;
    final now = DateTime.now();
    setState(() {
      _consumedTimeChosen = true;
      consumedAt = DateTime(
        now.year,
        now.month,
        now.day,
        selected.hour,
        selected.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<HausController>();
    return PopScope(
      canPop: !c.busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Bukti minum')),
        body: PagePad(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              space(8),
              Text(
                'Yuk, catat air minummu!',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              space(8),
              Text('Jadwal ${widget.event.time} • ${widget.event.ml} ml'),
              space(18),
              const InfoNotice(
                'Foto/video adalah dokumentasi aktivitas yang kamu laporkan, bukan pengukuran otomatis volume air.',
              ),
              space(12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: volumeController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Jumlah yang diminum (ml)',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: chooseConsumedTime,
                    icon: const Icon(Icons.schedule),
                    label: Text(
                      TimeOfDay.fromDateTime(consumedAt).format(context),
                    ),
                  ),
                ],
              ),
              space(8),
              const Text(
                'Jadwal terlewat tetap bisa dicatat. Pilih waktu sebenarnya jika baru mencatat belakangan.',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
              space(18),
              Expanded(
                child: HausPanel(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (picked == null && !demoEvidenceReady) ...[
                        const Icon(
                          Icons.camera_alt_rounded,
                          size: 72,
                          color: sea,
                        ),
                        space(15),
                        const Text(
                          'Ambil bukti langsung dari kamera',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        space(9),
                        Text(
                          c.demoMode
                              ? 'Media kamera disimulasikan agar demo tetap aman dan mandiri.'
                              : 'Tidak ada opsi memilih dari galeri.',
                          textAlign: TextAlign.center,
                        ),
                      ] else if (c.demoMode && demoEvidenceReady) ...[
                        const Icon(
                          Icons.verified_outlined,
                          size: 72,
                          color: sea,
                        ),
                        space(15),
                        const Text(
                          'Bukti foto demo siap dikirim',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ] else if (type == 'photo') ...[
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: kIsWeb
                                ? Image.network(
                                    picked!.path,
                                    fit: BoxFit.contain,
                                  )
                                : Image.file(
                                    File(picked!.path),
                                    fit: BoxFit.contain,
                                  ),
                          ),
                        ),
                        space(8),
                        const Text(
                          'Foto siap dikirim',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ] else ...[
                        if (player?.value.isInitialized == true) ...[
                          Expanded(
                            child: AspectRatio(
                              aspectRatio: player!.value.aspectRatio,
                              child: VideoPlayer(player!),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                player!.value.isPlaying
                                    ? player!.pause()
                                    : player!.play();
                              });
                            },
                            icon: Icon(
                              player!.value.isPlaying
                                  ? Icons.pause
                                  : Icons.play_arrow,
                            ),
                          ),
                        ] else
                          const Icon(
                            Icons.videocam_rounded,
                            size: 70,
                            color: sea,
                          ),
                        space(12),
                        const Text(
                          'Video selesai direkam',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          picked!.name,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                      if (localError != null) ...[
                        space(),
                        InfoNotice(localError!),
                      ],
                    ],
                  ),
                ),
              ),
              space(16),
              if (picked == null && !demoEvidenceReady)
                Row(
                  children: c.demoMode
                      ? [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => setState(() {
                                demoEvidenceReady = true;
                                type = 'photo';
                              }),
                              icon: const Icon(Icons.science_outlined),
                              label: const Text('Gunakan bukti demo'),
                            ),
                          ),
                        ]
                      : [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: picking ? null : () => capture(false),
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: const Text('Foto'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: picking ? null : () => capture(true),
                              icon: const Icon(Icons.videocam_outlined),
                              label: const Text('Video'),
                            ),
                          ),
                        ],
                )
              else ...[
                OutlinedButton(
                  onPressed: c.busy
                      ? null
                      : () {
                          player?.pause();
                          setState(() {
                            picked = null;
                            demoEvidenceReady = false;
                            type = null;
                            localError = null;
                          });
                        },
                  child: const Text('Ambil ulang'),
                ),
                space(8),
                ElevatedButton.icon(
                  onPressed:
                      c.busy ||
                          (type == 'video' &&
                              player?.value.isInitialized != true)
                      ? null
                      : submit,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    c.busy ? 'Mengirim bukti...' : 'Kirim & Tandai Selesai',
                  ),
                ),
              ],
              if (c.error != null) ...[space(10), InfoNotice(c.error!)],
              space(6),
            ],
          ),
        ),
      ),
    );
  }
}
