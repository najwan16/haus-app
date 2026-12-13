# HAUS Feature Acceptance — PART 03

Tanggal validasi: 2026-12-13
Lingkungan: Windows 11, Flutter 3.47.8, Dart bawaan Flutter 3.13.7
Aturan: `PASS` hanya untuk pemeriksaan yang benar-benar dijalankan. `BLOCKED` berarti implementasi ada atau dapat diperiksa, tetapi bukti end-to-end membutuhkan Supabase demo/perangkat yang belum tersedia.

## Pemetaan implementasi

| Feature ID | Fitur | File utama |
|---|---|---|
| F03-01 | Registrasi, login, logout, session listener | `lib/screens/auth_screen.dart`, `lib/services/haus_controller.dart`, `lib/main.dart` |
| F03-02 | Profil dibuat dan diedit | `lib/screens/profile_screen.dart`, `lib/services/haus_repository.dart` |
| F03-03 | Rencana rekomendasi | `lib/screens/plan_screen.dart`, `lib/services/haus_repository.dart`, `supabase/migrations/001_haus.sql` |
| F03-04 | Rencana manual dan konfigurasi slot | `lib/screens/plan_screen.dart`, `lib/models/haus_models.dart` |
| F03-05 | Penyimpanan rencana atomik dan penggantian rencana | `lib/services/haus_controller.dart`, `supabase/migrations/001_haus.sql` |
| F03-06 | Progress harian dan target snapshot | `lib/screens/home_screen.dart`, `lib/models/haus_models.dart`, `lib/services/haus_controller.dart`, `supabase/migrations/002_flexible_tracking_streak.sql` |
| F03-07 | Pencatatan konsumsi aktual dan waktu terlambat | `lib/screens/evidence_screen.dart`, `lib/services/haus_controller.dart`, `supabase/migrations/002_flexible_tracking_streak.sql` |
| F03-08 | Bukti foto/video, retry, dan batas ukuran | `lib/screens/evidence_screen.dart`, `lib/services/camera_recovery.dart` |
| F03-09 | Riwayat konsumsi | `lib/screens/history_screen.dart`, `lib/services/haus_repository.dart` |
| F03-10 | Streak server dan kartu berbagi | `supabase/migrations/002_flexible_tracking_streak.sql`, `lib/screens/achievement_screen.dart` |
| F03-11 | Realtime dan refresh lifecycle | `lib/services/haus_controller.dart`, `lib/services/haus_repository.dart`, `lib/screens/home_screen.dart` |
| F03-12 | Pengingat lokal | `lib/services/notification_service.dart`, `android/`, `ios/Runner/Info.plist` |

## Acceptance matrix

| ID | Expected behavior | Actual behavior | Procedure | Status | Evidence | Known limitations |
|---|---|---|---|---|---|---|
| F03-01 | User dapat daftar, login, logout, dan session mengubah stage aplikasi | UI, controller, dan auth listener tersedia; remote auth belum dijalankan | Jalankan app dengan config demo, buat akun sintetis, konfirmasi email bila aktif, login/logout | BLOCKED | `auth_screen.dart`, `haus_controller.dart`; `flutter test` hanya menguji startup tanpa config | Memerlukan Supabase demo dan email/auth settings |
| F03-02 | Profil valid tersimpan dan dapat diedit | Validasi nama 1–120, berat 20–350 kg, aktivitas 0–24 jam tersedia | Isi profil valid/tidak valid lalu simpan dan buka ulang | BLOCKED | `profile_screen.dart`, constraints migration 001 | Memerlukan backend dan alur UI runtime |
| F03-03 | Rencana rekomendasi menghasilkan slot unik dengan total target | Generator membagi target ke jumlah slot dan memvalidasi batas/duplikasi | Pilih Rekomendasi, ubah target/waktu/jumlah, aktifkan | BLOCKED | `plan_screen.dart`; RPC `save_hydration_plan` | Belum ada widget test interaksi dan RPC live |
| F03-04 | Rencana manual dapat menambah, mengubah, menghapus slot | Editor slot dan validasi total tersedia | Pilih Atur sendiri, ubah jam/volume, simpan | BLOCKED | `plan_screen.dart`; test statis belum menjalankan dialog | Memerlukan runtime Flutter dan backend |
| F03-05 | Penggantian rencana tidak menghapus konsumsi selesai dan mencegah target tidak sama dengan total slot | RPC mengunci user, menonaktifkan rencana lama, dan menolak mismatch target; perilaku data lama diuji pada model | Jalankan migration 001/002 dan simpan dua rencana pada demo account | BLOCKED | `supabase/migrations/001_haus.sql`; regression test plan replacement | SQL live belum dijalankan |
| F03-06 | Progress memakai konsumsi aktual dan target harian snapshot | Target snapshot dari `daily_target_ml` kini diprioritaskan di dashboard; regression test lulus | Buat target, ubah rencana, bandingkan progress tanggal yang sama | PASS | `flutter test`: test “dashboard uses the daily target snapshot from the reminder” | Controller live/backend belum diuji |
| F03-07 | Slot yang terlewat masih dapat dicatat pada hari yang sama, dengan volume/waktu aktual | Validasi tanggal, volume 50–2.000 ml, waktu masa depan, dan duplicate completion ada | Buka slot terlewat, masukkan waktu aktual dan volume, kirim sekali | BLOCKED | `haus_controller.dart`, migration 002, regression test actual volume/time | Kamera, Storage, dan RPC belum live diuji |
| F03-08 | Foto/video kamera dapat dipreview, dibatasi 20 MiB, dan dipulihkan setelah interupsi | Implementasi capture, preview, retry, recovery, upload cleanup tersedia | Uji foto/video, izin ditolak, proses mati, jaringan putus, retry | BLOCKED | `evidence_screen.dart`, `camera_recovery.dart` | Tidak ada kamera/perangkat pada host ini |
| F03-09 | Riwayat menampilkan konsumsi selesai berdasarkan tanggal lokal | Query tanggal dan tampilan empty/error/retry tersedia | Pilih hari ini, tanggal kosong, dan tanggal dengan data | BLOCKED | `history_screen.dart`, `haus_repository.dart` | Memerlukan backend dan browser/device flow |
| F03-10 | Streak memakai total aktual terhadap target harian; kartu dapat dibagikan | RPC streak dan share card tersedia; belum diuji pada data backend/device | Siapkan data beberapa hari, buka streak, bagikan kartu | BLOCKED | migration 002, `achievement_screen.dart` | Realtime/backend/share sheet belum diverifikasi |
| F03-11 | Perubahan data menyegarkan dashboard; resume memuat ulang | Stream `daily_reminders`, lifecycle refresh, dan pull-to-refresh tersedia | Ubah data dari akun/device lain, resume app, tarik refresh | BLOCKED | `haus_controller.dart`, `home_screen.dart` | Realtime live belum diuji |
| F03-12 | Pengingat dijadwalkan setelah rencana tersimpan | Scheduler dan permission request tersedia untuk native; web dibatasi | Simpan jadwal, uji foreground/background/terminated/reboot | BLOCKED | `notification_service.dart`, platform config | Tidak ada Android/iOS device; web tidak setara native |

## Automated evidence

- `flutter pub get`: PASS.
- `dart format lib test`: PASS.
- `flutter analyze`: PASS — `No issues found!`.
- `flutter test`: PASS — 20 tests passed, 0 failed, 0 skipped.
- `powershell -NoProfile -File scripts/test_supabase.ps1 -Mode static`: PASS.
- Supabase migrations/RLS/Storage/Realtime live: BLOCKED; no authorized isolated demo project was provided.
- Android/iOS camera and notification acceptance: BLOCKED; no compatible device/Xcode environment is available.

## PART 07 QA evidence

- Domain/regression tests cover progress, target snapshots, date/leap-day handling, streak rules, malformed row parsing, late intake, plan replacement, and duplicate completion guards.
- Demo tests cover synthetic profile/plan/history, local intake updates, schedule changes, streak refresh, and reset behavior.
- Widget acceptance covers the authentication landing screen and Explore Demo entry point.
- CI workflow: [flutter-qa.yml](../.github/workflows/flutter-qa.yml); it requires no private backend credentials and runs format, analyze, test, and web build.
- Current test run is documented in [TEST_RESULTS.md](TEST_RESULTS.md).

## PART 03 decision

`PART_03_BLOCKED`: the target snapshot inconsistency was repaired and local deterministic checks pass, but the required end-to-end core flows cannot be marked complete without an isolated Supabase project and supported camera/notification device testing.
