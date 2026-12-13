# HAUS Explore Demo — PART 05

## Purpose

Explore Demo is a safe recruiter/reviewer walkthrough. It opens HAUS without registration, email confirmation, Supabase credentials, camera access, or production data.

The entry point is **Jelajahi Demo** on the authentication screen. Normal sign-in and registration remain available beside it.

## Isolation guarantee

- Demo data is created by [demo_data.dart](../lib/services/demo_data.dart).
- Demo state is held in memory by [HausController](../lib/services/haus_controller.dart).
- Demo mode does not call `HausRepository`, Supabase Auth, Supabase RPCs, Storage, Realtime, or local notification scheduling.
- Sample evidence uses `demo://` markers and never represents a real photo/video.
- No service-role key, secret, production URL, or user data is embedded.
- Exiting demo clears the in-memory fixture and returns to the normal authentication screen.

## Available walkthrough

1. Open **Jelajahi Demo**.
2. Review the clearly labeled synthetic profile, target, schedule, progress, streak, and reminder status.
3. Open the schedule editor and change the recommended/manual schedule. Changes remain local.
4. Open a due or missed reminder and choose **Gunakan bukti demo**. Enter a synthetic intake volume and submit.
5. Open history to inspect current, yesterday, and two-days-ago sample activity.
6. Open profile to edit the local demo profile.
7. Use the account menu and choose **Keluar demo** to return to authentication.
8. Re-enter Demo or change the schedule to reset the fixture. The DemoDataSource reset behavior is also covered by tests.

## Deliberate limitations

- Camera photo/video capture is not exercised in Demo Mode; it is a simulated evidence action. Test the real camera flow separately on a supported device.
- Native notifications are not scheduled in Demo Mode. Test them separately with an isolated Supabase configuration on Android/iOS.
- Demo history is in-memory and resets when Demo Mode is exited or recreated.
- Demo Mode is not a substitute for Supabase RLS, Storage, Realtime, Auth, or production-readiness testing.

## Validation

- `flutter analyze`: passed.
- `flutter test`: passed, including `test/demo_mode_test.dart`.
- `flutter build web --release`: passed for the current checkout without Supabase defines.
- Demo isolation tests verify synthetic identifiers, local intake updates, schedule changes, and reset behavior without a backend connection.
