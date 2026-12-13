# Status validasi paket HAUS

Tanggal pembuatan: 13 November 2026.

## Sudah diperiksa di lingkungan pembuatan

- Paket berisi kode Flutter, migrations SQL, skrip bootstrap Android, dokumentasi, dan unit test.
- File konfigurasi YAML terbaca sebagai YAML yang valid.
- Pemeriksaan penyeimbangan tanda kurung/kurawal pada berkas Dart (pemeriksaan struktural ringan) tidak menemukan error.
- Skrip `setup_android.py` lolos Python syntax compile.
- Referensi plugin kritis seperti supabase_flutter, image_picker, dan flutter_local_notifications diperiksa pada pub.dev.

## Belum teruji, sehingga tidak diklaim berhasil

- `flutter pub get` / `flutter analyze` / `flutter test` / build APK: Flutter SDK tidak tersedia.
- Menjalankan SQL pada proyek Supabase nyata: proyek dan kredensial belum disediakan.
- Uji kamera langsung dan notifikasi Android: perangkat Android tidak tersedia.
- Uji sistem end-to-end multi-akun, upload foto/video, serta performa Realtime.

## Kriteria pengujian setelah diekstrak

1. Jalankan `python setup_android.py`, `flutter pub get`, `dart format lib test`, `flutter analyze`, `flutter test`.
2. Buat Supabase project lalu jalankan SQL migration.
3. Jalankan `flutter run` dengan `--dart-define` konfigurasi publik.
4. Uji dua akun dengan profil masing-masing dan pastikan RLS isolasi.
5. Uji penjadwalan manual dan rekomendasi, perubahan jadwal di hari yang sama.
6. Uji notifikasi di Android 13+, terutama saat cold start dan setelah restart.
7. Uji bukti kamera foto dan video, jaringan terputus, dan pengiriman ulang.
8. Periksa bahwa dashboard mencerminkan nilai yang berhasil dicatat dan data lama tetap ada.

Paket ini adalah **implementasi kode MVP siap disambungkan dan diuji**, bukan aplikasi produksi yang terbukti lolos QA. Jangan menganggap setiap pengujian berhasil sebelum dijalankan.
