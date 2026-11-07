# Phase 1 verification

All commands run on branch `002-auth-roles`. Test results below are from actual command output. Only fake data is used.

## T001 — secure storage dependency

- `$HOME/flutter-3.38.10/bin/flutter pub get` at repo root — exit 0; resolved `flutter_secure_storage` 11.2.0 and updated root `pubspec.lock`.
- `make check` — exit 0; summary PASS secrets, pub, mobile, admin, core, backend.
- `$HOME/flutter-3.38.10/bin/flutter build apk --debug` in `apps/mobile` — exit 0; built `build/app/outputs/flutter-apk/app-debug.apk` (Gradle 42.0 s).
- `$HOME/flutter-3.38.10/bin/flutter build web` in `apps/admin` — exit 0; built `build/web` (51.3 s).
