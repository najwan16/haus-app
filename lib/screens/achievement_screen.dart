import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../widgets/ui_bits.dart';

class AchievementScreen extends StatefulWidget {
  final int currentStreak;
  final int longestStreak;

  const AchievementScreen({
    super.key,
    required this.currentStreak,
    required this.longestStreak,
  });

  @override
  State<AchievementScreen> createState() => _AchievementScreenState();
}

class _AchievementScreenState extends State<AchievementScreen> {
  final GlobalKey _cardKey = GlobalKey();
  Uint8List? _photo;
  bool _sharing = false;

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1400,
      );
      if (file != null && mounted) {
        final bytes = await file.readAsBytes();
        if (mounted) setState(() => _photo = bytes);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto belum dapat dibuka. Periksa izin aplikasi.'),
          ),
        );
      }
    }
  }

  Future<void> _shareCard() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('Kartu belum siap.');
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) throw StateError('Kartu belum dapat dibuat.');
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              data.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'pencapaian-haus.png',
            ),
          ],
          fileNameOverrides: const ['pencapaian-haus.png'],
          subject: 'Pencapaian minum air di HAUS',
          text: 'Satu hari lebih konsisten bersama HAUS.',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kartu pencapaian belum dapat dibagikan.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pencapaian HAUS')),
    body: PagePad(
      child: ListView(
        children: [
          RepaintBoundary(
            key: _cardKey,
            child: AspectRatio(
              aspectRatio: 0.76,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF087C9D), Color(0xFF44B8A2)],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_photo != null)
                      Image.memory(_photo!, fit: BoxFit.cover)
                    else
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment(0.8, -0.7),
                            radius: 1.1,
                            colors: [Color(0x6639D4C2), Colors.transparent],
                          ),
                        ),
                      ),
                    if (_photo != null)
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.black12, Color(0xCC00384A)],
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.water_drop_rounded,
                                color: Colors.white,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'HAUS',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          const Text(
                            'KONSISTEN ITU BERARTI',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${widget.currentStreak}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 72,
                              height: 1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Text(
                            'hari berturut-turut',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Rekor pribadi ${widget.longestStreak} hari',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Satu kebiasaan baik, satu hari dalam satu waktu.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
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
          const SizedBox(height: 18),
          const Text(
            'Tambahkan foto',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galeri'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Kamera'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _sharing ? null : _shareCard,
            icon: const Icon(Icons.share_outlined),
            label: Text(_sharing ? 'Menyiapkan kartu…' : 'Bagikan pencapaian'),
          ),
          const SizedBox(height: 10),
          const InfoNotice(
            'Jumlah streak dihitung dari konsumsi harian yang tersimpan di akun. HAUS tidak menilai atau mengukur konsumsi melalui foto.',
          ),
        ],
      ),
    ),
  );
}
