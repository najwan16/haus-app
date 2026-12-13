# Menjalankan HAUS di iPhone dan membagikannya

## Persiapan build

Build iOS perlu komputer Mac dengan Flutter dan Xcode. Di root proyek, siapkan konfigurasi lokal Supabase (file ini tidak disertakan saat proyek dikirim):

```sh
cp config/supabase.example.json config/supabase.local.json
```

Isi URL proyek dan publishable key Supabase di file tersebut. Jangan gunakan secret/service-role key.

Sambungkan iPhone (aktifkan Developer Mode dan percayai Mac) atau buka iOS Simulator. Lihat device ID, lalu jalankan:

```sh
flutter doctor
flutter devices
bash scripts/ios.sh run <device-id>
```

Atau pilih **HAUS iOS (Supabase)** di Run and Debug VS Code. Saat pertama kali dijalankan di iPhone, izinkan akses kamera/mikrofon untuk bukti foto/video dan izinkan notifikasi agar pengingat lokal dapat tampil.

## Membuat IPA

Gunakan Xcode di Mac untuk menetapkan Team dan penandatanganan aplikasi. Lalu jalankan:

```sh
bash scripts/ios.sh ipa
```

Hasil build berada di `build/ios/ipa/`. Perintah ini tidak dapat dijalankan di Windows, dan perlu signing yang valid dari Apple.

## Cara membagikan

**Rekomendasi: TestFlight.** Di Xcode buka `ios/Runner.xcworkspace`, pilih perangkat **Any iOS Device**, lalu **Product > Archive > Distribute App > App Store Connect > Upload**. Setelah build tersedia di App Store Connect, undang tester melalui email atau tautan publik. Penerima memasang aplikasi TestFlight dari App Store, membuka undangan, lalu mengetuk Install. Ini adalah alur instalasi yang paling sederhana untuk orang lain.

**File IPA lewat Drive (Ad Hoc).** Bisa untuk perangkat yang sudah didaftarkan pada Apple Developer account. Daftarkan UDID setiap iPhone penerima, buat Ad Hoc provisioning profile yang memuat semua UDID tersebut, lalu di Xcode pilih **Product > Archive > Distribute App > Ad Hoc** dan ekspor IPA. Bagikan IPA lewat Drive, tetapi penerima tidak cukup mengetuk file dari Drive; instal file memakai Apple Configurator atau alat distribusi perangkat yang mendukung IPA Ad Hoc. IPA hanya akan berjalan pada perangkat yang tercantum dalam provisioning profile. Jangan bagikan file profil signing atau sertifikat privat.

Untuk satu atau beberapa orang, gunakan TestFlight kecuali memang membutuhkan instalasi privat dari IPA. TestFlight tetap mengharuskan app diunggah ke App Store Connect; pengguna memasang lewat aplikasi TestFlight, bukan menerima berkas IPA langsung.

## Catatan izin

- `ios/Runner/Info.plist` menjelaskan penggunaan kamera untuk foto/video dan mikrofon untuk merekam video.
- Notifikasi meminta izin saat pengguna menyimpan jadwal, bukan saat aplikasi baru dibuka.
- iOS dapat mengubah jadwal notifikasi jika pengguna menolak izin atau menonaktifkan notifikasi HAUS di Settings.
