# HAUS - Habit Air Putih Untuk Hidup Sehat

Aplikasi Flutter untuk jadwal minum, pengingat, bukti kamera foto/video, dan riwayat konsumsi dengan Supabase. Android dapat dibangun di Windows; build dan distribusi iOS memerlukan Mac dan Xcode.

## Menjalankan
- Flutter minimal 3.47 / Dart 3.13; Android SDK dan Java yang kompatibel.
- Runner Android sudah tersedia. Tidak perlu menjalankan bootstrap Python.
- Siapkan proyek Supabase dengan [migrasi awal](supabase/migrations/001_haus.sql).
  Pada proyek pengguna saat ini, migrasi dilaporkan berhasil dan keenam endpoint tabel telah diperiksa.
- Konfigurasi lokal berada di [config/supabase.local.json](config/supabase.local.json), diabaikan Git.
  Untuk checkout lain, salin [contoh](config/supabase.example.json) dan isi URL + publishable key.
  Jangan gunakan secret/service_role key.
- Hubungkan HP dengan USB debugging, lalu jalankan:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/android.ps1 -Action Run
```

Atau pilih **HAUS Android (Supabase)** di Run and Debug VS Code dan tekan F5.

## Pemeriksaan dan APK
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/android.ps1 -Action Check
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/android.ps1 -Action Build
```
Skrip memakai folder sementara dan cache Gradle di dalam folder build proyek untuk menghindari drive C yang penuh.
Task VS Code **HAUS: Build APK pengujian** juga tersedia.
APK pengujian: [app-debug.apk](build/app/outputs/flutter-apk/app-debug.apk).

Lihat [status validasi](docs/VALIDATION_STATUS.md) dan [panduan uji HP](docs/PANDUAN_UJI_ANDROID.md).

## iOS dan distribusi
- Izin kamera/mikrofon dan notifikasi iOS sudah dikonfigurasi di proyek.
- Dari Mac, siapkan file konfigurasi lokal yang sama seperti untuk Android, lalu lihat [panduan iOS dan distribusi](docs/PANDUAN_IOS_DAN_DISTRIBUSI.md).
- Jalankan `bash scripts/ios.sh run` untuk simulator/perangkat atau `bash scripts/ios.sh ipa` untuk membuat IPA setelah Apple signing diatur.
- Untuk membagikan aplikasi ke pengguna, gunakan TestFlight. Instalasi IPA lewat Drive memerlukan distribusi Ad Hoc dan UDID perangkat penerima yang didaftarkan.
Build APK bukan bukti bahwa kamera, notifikasi, upload, dan isolasi dua akun telah lolos uji perangkat.
- PWA bisa dibangun dengan `flutter build web --release --dart-define-from-file=config/supabase.local.json` dan perlu di-host melalui HTTPS. Pengingat latar belakang/Web Push belum diimplementasikan pada web; pengingat terjadwal tetap tersedia pada Android/iOS native.

## Perilaku utama
- Auth email/password, profil, rekomendasi pembagian volume dan jadwal manual.
- Target harian yang disimpan sama dengan total volume rencana (500?6.000 ml).
- Mengedit jadwal memuat slot aktif, lalu menyimpan rencana pengganti; data konsumsi lama dipertahankan.
- Dashboard menghitung semua konsumsi selesai pada hari ini, termasuk dari rencana sebelumnya,
  dan hanya menawarkan jadwal pending dari rencana aktif.
- Riwayat memilih tanggal dan menampilkan konsumsi tersimpan.
- Foto/video hanya dari kamera, preview foto dan pemutar video, ambil ulang, lalu kirim.
- Batas video 20 detik dan upload 20 MiB. Bukti adalah laporan pengguna, bukan pengukuran otomatis volume.
- RPC menyelesaikan konsumsi dan metadata secara atomik; upload Storage tetap langkah terpisah.
- Refresh langsung setelah submit dan subscription Realtime pada daily_reminders.
- Notifikasi inexact bertanggal untuk 30 hari ke depan, diperbarui ketika dashboard dimuat.
  Buka aplikasi setidaknya setiap 30 hari; buka kembali setelah berpindah zona waktu.
- Tidak ada leaderboard, poin, komunitas, chatbot, atau formula medis personal.

## Pencatatan fleksibel dan streak
- Jadwal terlewat tetap dapat dibuka dan dicatat; pengguna dapat memasukkan volume serta waktu konsumsi aktual pada hari yang sama.
- Target rencana menjadi saran per sesi; total harian memakai volume aktual yang tercatat.
- Streak dihitung di Supabase dari total aktual dibanding target harian yang disimpan per tanggal.
- Kartu pencapaian bisa diberi foto dari kamera/galeri dan dibagikan lewat share sheet perangkat.
- Fitur fleksibel/streak membutuhkan migrasi tambahan [002_flexible_tracking_streak.sql](supabase/migrations/002_flexible_tracking_streak.sql), dijalankan setelah 001. Migrasi ini belum otomatis diterapkan ke proyek Supabase pengguna.

## Struktur
- [lib/screens](lib/screens): tampilan dan navigasi.
- [lib/services](lib/services): controller ChangeNotifier, repository, notifikasi, pemulihan kamera.
- [lib/models](lib/models): pemetaan tabel, ringkasan dan tanggal.
- [test](test): tes model dan kontrak pembacaan repository.
- [supabase/migrations](supabase/migrations): skema, RLS, bucket privat dan RPC.
