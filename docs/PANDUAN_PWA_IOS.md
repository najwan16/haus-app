# Panduan sederhana: HAUS di iPhone melalui PWA

PWA adalah versi web yang bisa ditambahkan ke Layar Utama iPhone. Cara ini tidak memerlukan Mac atau Xcode. Aplikasi dibuka lewat internet menggunakan Safari.

## Gambaran langkah

1. Pastikan database Supabase siap.
2. Unggah paket web HAUS ke Vercel.
3. Atur alamat situs di Supabase.
4. Buka situs di Safari lalu tambahkan ke Layar Utama.

## 1. Siapkan Supabase

Migration `001_haus.sql` sebelumnya sudah dijalankan. Jalankan migration berikut karena fitur pencatatan minum fleksibel dan streak memerlukannya:

1. Buka proyek HAUS di [Supabase Dashboard](https://supabase.com/dashboard).
2. Buka **SQL Editor** lalu pilih **New query**.
3. Di komputer, buka `supabase/migrations/002_flexible_tracking_streak.sql`, salin seluruh isinya ke editor.
4. Tekan **Run**. Jika hasilnya `Success. No rows returned`, itu normal untuk perintah yang tidak menghasilkan tabel data.

Jangan masukkan **secret key** atau `service_role` key ke aplikasi web. Build HAUS memakai **publishable key**, yang memang ditujukan untuk aplikasi klien; akses data tetap harus dilindungi oleh kebijakan RLS.

## 2. Paket web yang sudah tersedia

Paket web yang sudah dibangun tersedia di:

`build/haus-pwa.zip`

Jika kode aplikasi berubah dan paket perlu dibuat ulang, buka PowerShell di folder proyek lalu jalankan:

```powershell
flutter pub get
flutter build web --release --dart-define-from-file=config/supabase.local.json
Compress-Archive -Path build/web/* -DestinationPath build/haus-pwa.zip -Force
```

File `config/supabase.local.json` berisi konfigurasi proyek Supabase lokal. Jangan tempel atau bagikan isi file itu di chat atau publik. Paket web perlu memakai URL proyek dan publishable key yang benar.

## 3. Unggah ke Vercel

Vercel memberi alamat HTTPS, syarat agar PWA dapat dipasang dari Safari. Cara paling sederhana adalah memakai Vercel Drop untuk mengunggah folder hasil build.

1. Masuk atau buat akun di [Vercel](https://vercel.com/).
2. Buka [vercel.com/drop](https://vercel.com/drop).
3. Dari komputer, seret folder `build/web` ke halaman Vercel Drop. Folder ini berisi `index.html` dan seluruh file aplikasi.
4. Pilih tim/akun Anda, beri nama proyek seperti `haus-app`, lalu tekan **Deploy**.
5. Setelah selesai, Vercel memberi alamat seperti `https://haus-app.vercel.app`. Simpan alamat yang benar-benar diberikan untuk proyek Anda.

Vercel Drop menerima folder situs statis dan menerbitkannya tanpa perlu Git atau perintah terminal. Baca [pengumuman Vercel Drop](https://vercel.com/changelog/vercel-drop).

## 4. Atur alamat autentikasi Supabase

Supabase perlu mengizinkan alamat situs agar tautan autentikasi kembali ke aplikasi:

1. Di Supabase, buka **Authentication** → **URL Configuration**.
2. Isi **Site URL** dengan alamat Vercel, misalnya `https://haus-app.vercel.app`.
3. Tambahkan alamat yang sama pada **Redirect URLs**. Jika dashboard memerlukan pola untuk rute, tambahkan `https://haus-app.vercel.app/**` juga.
4. Simpan perubahan.

Gunakan alamat Pages Anda sendiri, bukan contoh di atas. Lihat [dokumentasi URL redirect Supabase](https://supabase.com/docs/guides/auth/redirect-urls).

## 5. Pasang di iPhone

1. Di iPhone, buka **Safari**.
2. Ketik alamat HTTPS Vercel Anda.
3. Tekan tombol **Bagikan** (kotak dengan panah ke atas).
4. Pilih **Add to Home Screen** / **Tambahkan ke Layar Utama**. Jika tidak terlihat, gulir daftar pilihan ke bawah.
5. Jika tersedia, aktifkan **Open as Web App** / **Buka sebagai App Web**, lalu tekan **Add** / **Tambahkan**.
6. Buka ikon HAUS yang muncul di Layar Utama dan masuk ke akun Anda.

Panduan Apple: [menambahkan situs ke Layar Utama iPhone](https://support.apple.com/guide/iphone/bookmark-a-website-in-safari-iph42ab2f3a7/ios).

## 6. Uji fungsi utama

Di iPhone, coba masuk, buka jadwal, tandai pencatatan minum, dan unggah foto atau video bila fitur itu digunakan. Saat Safari meminta izin kamera atau mikrofon, izinkan hanya jika Anda sedang memakai fitur tersebut. Jika login atau tautan konfirmasi gagal, periksa kembali **Site URL** dan **Redirect URLs** di langkah 4.

## Batasan yang perlu diketahui

- HAUS tetap membutuhkan koneksi internet untuk mengakses Supabase.
- PWA ini belum menyediakan Web Push atau notifikasi terjadwal native iOS.
- Paket sudah berhasil dibangun untuk web, tetapi pemasangan dan pengujian langsung pada iPhone masih perlu dilakukan setelah situs diunggah.
- Jangan mengunggah `service_role` key. Gunakan hanya publishable key di aplikasi klien dan pastikan RLS Supabase aktif serta sesuai.
