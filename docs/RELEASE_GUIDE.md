# HAUS Release Guide

## Current application version

- Version: `1.0.0+1`
- Release label: `HAUS 1.0.0+1` (pre-release/test artifact)
- Android application ID: `id.haus.haus.demo`
- iOS bundle identifier: `id.haus.haus.demo`
- Display name: `HAUS`

The application identifiers intentionally differ from the original `id.haus.haus` identifier so installing this copy does not replace an original installation. No GitHub Release has been published.

## Verified artifacts

| Artifact | Location | Result |
|---|---|---|
| Android debug APK | `build/app/outputs/flutter-apk/app-debug.apk` | Built successfully |
| Flutter Web release | `build/web/` | Built successfully |

Latest artifact evidence on 2026-12-13:

- APK size: 169,877,482 bytes.
- APK SHA-256: `AF8AC48BE9D49EB301F25E96F5A6B5735EC8B1571C5AE4291F18C2872BA186C1`.
- Web output: 39 files, 42,595,736 bytes total; `index.html` and `main.dart.js` present.
- Web output secret/placeholder scan: passed.

Build commands:

```powershell
flutter pub get
flutter build apk --debug
flutter build web --release
```

Build output is ignored by Git and should not be committed as a repository binary unless the owner explicitly chooses a release-artifact policy.

## Signing

The Android release build currently uses the debug signing configuration in `android/app/build.gradle.kts`. It is not production-ready and must not be distributed as a signed release. Configure a private keystore through a non-committed `key.properties` workflow before any release build. Never commit the keystore, passwords, or signing keys.

iOS distribution requires macOS/Xcode, Apple signing certificates, provisioning profiles, and an authorized Apple Developer account. None were changed or embedded here.

## Startup and device verification

Automated Flutter tests and the Web build passed. No Android device was connected, iOS cannot be built on this Windows host, and the shared browser page was not a stable running server during this pass. Camera, notification, permission, authenticated backend, and end-to-end startup flows therefore remain `BLOCKED`.

## GitHub release procedure

Only after explicit owner authorization:

1. Review the working tree and create a version tag matching `pubspec.yaml`.
2. Run `flutter analyze`, `flutter test`, `flutter build apk --release`, and `flutter build web --release` in the authorized environment.
3. Configure real release signing outside Git and verify the package identifier.
4. Recalculate artifact hashes and inspect the artifact contents for secrets/private data.
5. Create a GitHub pre-release first, attach only verified artifacts, and copy the matching [RELEASE_NOTES.md](RELEASE_NOTES.md).
6. Verify installation and startup on supported devices before calling the release production-ready.

Do not push, tag, publish, or deploy from this workspace without authorization.
