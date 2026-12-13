# Menjalankan HAUS di iPhone dan membagikannya

## Batasan penting

Build, signing, archive, dan IPA iOS **harus dijalankan di macOS dengan Xcode**. Windows tidak dapat menghasilkan IPA iOS karena tidak memiliki Xcode dan Apple toolchain.

Panduan ini menggunakan checkout HAUS dan Supabase demo/development. Jangan gunakan project production atau service-role key.

## 1. Persiapan Mac

Pasang Flutter dan Xcode, lalu jalankan:

```sh
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
flutter doctor -v
```

Semua masalah Flutter, Xcode, CocoaPods/Swift Package, dan signing yang dilaporkan `flutter doctor` harus diselesaikan sebelum build.

## 2. Konfigurasi Supabase lokal

Di root repository:

```sh
cp config/supabase.example.json config/supabase.local.json
```

Isi file tersebut dengan URL project Supabase demo dan **publishable/anon key**. Jangan isi dengan `service_role`, secret key, password database, atau private key.

Script [scripts/ios.sh](../scripts/ios.sh) akan menghentikan proses jika file belum ada atau masih berisi placeholder.

Validasi konfigurasi tanpa menampilkan nilainya:

```sh
test -f config/supabase.local.json
! grep -q 'YOUR_PROJECT\|YOUR_PUBLISHABLE_KEY' config/supabase.local.json
```

## 3. Siapkan project iOS dan signing

```sh
flutter pub get
open ios/Runner.xcworkspace
```

Di Xcode:

1. Pilih project **Runner**, lalu target **Runner**.
2. Buka **Signing & Capabilities**.
3. Pilih Apple Developer **Team** yang benar.
4. Aktifkan **Automatically manage signing**.
5. Pastikan Bundle Identifier unik. Nilai awal project adalah `id.haus.haus`; ganti jika ID tersebut bukan milik Team Anda.
6. Pastikan target deployment iOS sesuai dengan project, saat ini iOS 15.0.

Jangan membuka `ios/Runner.xcodeproj` untuk build utama jika `Runner.xcworkspace` tersedia.

## 4. Jalankan pada Simulator atau iPhone

Untuk iPhone, aktifkan Developer Mode, hubungkan perangkat ke Mac, dan tekan **Trust** jika diminta.

```sh
flutter devices
bash scripts/ios.sh run <device-id>
```

Jika hanya ada satu device yang tersedia:

```sh
bash scripts/ios.sh run
```

Saat pertama kali digunakan, izinkan kamera/mikrofon untuk bukti foto/video dan notifikasi untuk pengingat lokal. Jika izin ditolak, buka **Settings > HAUS** dan aktifkan izin yang diperlukan.

## 5. Verifikasi minimum sebelum archive

Sebelum menguji aplikasi iOS, jalankan validasi lokal dari root repository:

```powershell
powershell -NoProfile -File scripts/test_supabase.ps1 -Mode static
```

Jika sudah memiliki project Supabase demo yang terisolasi, dua akun sintetis, dan dua profil sintetis, jalankan smoke test live dengan environment variable `HAUS_TEST_EMAIL_A`, `HAUS_TEST_PASSWORD_A`, `HAUS_TEST_EMAIL_B`, dan `HAUS_TEST_PASSWORD_B`, lalu gunakan `-Mode live`. Jangan gunakan URL production atau service-role key.

Uji dengan data sintetis:

- sign-up/sign-in dan sign-out;
- membuat profil dan rencana minum;
- menerima notifikasi lokal;
- mengambil foto/video dari kamera;
- mengirim bukti dan melihat riwayat;
- mencoba jaringan terputus saat upload;
- memastikan akun kedua tidak dapat melihat data/media akun pertama.

Jangan menganggap build berhasil sebagai bukti bahwa kamera, notifikasi, Storage, RLS, dan Realtime sudah lolos pengujian.

## 6. Membuat IPA

Untuk distribusi TestFlight/App Store:

```sh
bash scripts/ios.sh ipa
```

Atau langsung:

```sh
flutter build ipa \
  --release \
  --dart-define-from-file=config/supabase.local.json
```

Hasilnya berada di `build/ios/ipa/`.

Jika perlu menetapkan versi secara eksplisit:

```sh
flutter build ipa --release \
  --build-name 1.0.1 \
  --build-number 2 \
  --dart-define-from-file=config/supabase.local.json
```

## 7. Distribusi yang benar

### TestFlight — rekomendasi

Di Xcode:

1. Pilih **Any iOS Device (arm64)** atau generic iOS device.
2. Pilih **Product > Archive**.
3. Buka Organizer dan pilih **Distribute App**.
4. Pilih **App Store Connect > Upload**.
5. Tambahkan tester melalui App Store Connect.

Tester memasang aplikasi melalui aplikasi TestFlight, bukan dengan membuka file IPA dari Drive.

### Ad Hoc IPA

Gunakan hanya jika instalasi privat diperlukan:

1. Daftarkan UDID setiap iPhone di Apple Developer.
2. Buat Ad Hoc provisioning profile yang memuat semua UDID.
3. Archive dengan **Product > Archive > Distribute App > Ad Hoc**.
4. Distribusikan IPA melalui Apple Configurator atau alat distribusi yang mendukung Ad Hoc.

Jangan membagikan sertifikat privat, provisioning profile privat, atau signing key.

## 8. Diagnosis error umum

| Error | Perbaikan |
|---|---|
| `Config belum ada` | Jalankan `cp config/supabase.example.json config/supabase.local.json` lalu isi config demo |
| `YOUR_PROJECT` / `YOUR_PUBLISHABLE_KEY` | Ganti placeholder dengan URL dan publishable key demo |
| `No signing certificate` / `No provisioning profile` | Pilih Team, Bundle Identifier unik, dan Automatic Signing di Xcode |
| `Bundle identifier is already in use` | Ganti `id.haus.haus` dengan identifier yang tersedia di Team Anda |
| `No profiles for ... were found` | Aktifkan Automatic Signing atau buat App ID/profile di Apple Developer |
| `No such module Flutter` | Jalankan `flutter clean`, `flutter pub get`, buka `ios/Runner.xcworkspace`, lalu build ulang |
| iPhone tidak muncul | Trust Mac, aktifkan Developer Mode, buka Xcode sekali, lalu ulangi `flutter devices` |
| IPA gagal di Windows | Pindahkan build ke Mac; ini bukan error yang dapat diperbaiki di Windows |
| Kamera/mikrofon tidak bekerja | Periksa izin di `ios/Runner/Info.plist` dan Settings perangkat |

## 9. Konfigurasi permission yang tersedia

[ios/Runner/Info.plist](../ios/Runner/Info.plist) sudah berisi permission description untuk kamera, mikrofon, dan photo library. Notifikasi diminta ketika pengguna menyimpan jadwal, bukan saat startup.

## Status verifikasi di repository ini

- Dokumentasi dan script iOS sudah diperiksa secara lokal.
- Flutter analyze/test dan Android/Web build telah diverifikasi pada Windows.
- IPA iOS dan signing Apple belum dapat diverifikasi karena workspace ini berjalan di Windows tanpa Xcode.
