# Menjalankan dan menguji HAUS

## Konfigurasi lokal
Konfigurasi Project URL dan publishable key ada di [config/supabase.local.json](../config/supabase.local.json).
Berkas ini diabaikan Git. Jangan memasukkan secret/service_role key.
Konfigurasi VS Code [launch.json](../.vscode/launch.json) membacanya saat F5.
Kunci publik disertakan di APK sesuai kebutuhan klien Supabase; keamanan data bergantung pada RLS.

## Menjalankan pada HP
1. Aktifkan Developer options dan USB debugging.
2. Hubungkan USB, izinkan debugging, lalu jalankan `flutter devices`.
3. Pilih perangkat Android di VS Code.
4. Pilih konfigurasi **HAUS Android (Supabase)** dan tekan F5.

Alternatif terminal:
```powershell
flutter run --dart-define-from-file=config/supabase.local.json
```

## Membuat APK pengujian
Jalankan task VS Code **HAUS: Build APK pengujian**, atau:
```powershell
flutter build apk --debug --dart-define-from-file=config/supabase.local.json
```
Output: [app-debug.apk](../build/app/outputs/flutter-apk/app-debug.apk).
APK debug untuk pengujian, bukan paket publikasi Play Store.

## Uji penerimaan di Android
- Daftar dengan email yang dapat diakses, konfirmasi email, lalu kembali ke aplikasi dan login.
  Konfigurasi server yang diperiksa mewajibkan konfirmasi email.
- Isi nama, berat, aktivitas; buat jadwal rekomendasi atau manual.
- Pastikan total jadwal sama dengan target yang disimpan.
- Izinkan notifikasi Android; jadwal tetap tersimpan jika izin ditolak, tetapi pengingat tidak tampil.
- Buat jadwal beberapa menit ke depan. Uji ketukan dari foreground, background, dan cold start.
- Foto/video harus membuka kamera; cek preview, ambil ulang, dan kirim.
- Video maksimum 20 detik dan ukuran unggahan maksimum 20 MiB.
- Setelah sukses: volume, jumlah selesai, serta riwayat pada tanggal yang tepat bertambah.
- Ganti rencana setelah mencatat minum: konsumsi lama hari ini harus tetap dihitung.
- Matikan jaringan saat upload dan saat penyelesaian. Muat ulang sebelum mencoba lagi;
  satu jadwal hanya boleh menghasilkan satu catatan konsumsi.
- Biarkan aplikasi melewati tengah malam: jadwal harus pindah ke hari baru.
- Ketuk notifikasi tanggal lampau: jangan membuka bukti jadwal hari ini.
- Reboot HP dan periksa pengingat, termasuk kondisi penghemat baterai.
- Uji akun kedua: tidak dapat membaca data/bukti akun pertama. Ini perlu akun nyata.

## Batasan yang perlu diketahui
- Notifikasi memakai inexact alarm. Android dapat menunda waktu tampil.
- Aplikasi menjadwalkan 30 hari ke depan dan memperbaruinya ketika dashboard dimuat.
  Buka aplikasi setidaknya setiap 30 hari; setelah pindah zona waktu, buka kembali aplikasi.
- Riwayat menampilkan konsumsi tersimpan dan jenis bukti, bukan pemutar bukti dari Storage.
- Pemulihan kamera setelah proses Android dimatikan tersedia, tetapi harus diuji di perangkat.
- Jika respons RPC hilang, aplikasi memeriksa status server sebelum mengulang.
  Jika status tidak dapat diperiksa, upload tidak dihapus secara membabi buta;
  objek tanpa referensi masih mungkin tertinggal dan perlu pembersihan terpisah.
- Tidak ada perubahan migrasi maupun data pengguna pada server selama pengerjaan ini.
