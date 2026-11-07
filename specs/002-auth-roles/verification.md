# Phase 1 verification

All commands run on branch `002-auth-roles`. Test results below are from actual command output. Only fake data is used.

## T001 — secure storage dependency

- `$HOME/flutter-3.38.10/bin/flutter pub get` at repo root — exit 0; resolved `flutter_secure_storage` 11.2.0 and updated root `pubspec.lock`.
- `make check` — exit 0; summary PASS secrets, pub, mobile, admin, core, backend.
- `$HOME/flutter-3.38.10/bin/flutter build apk --debug` in `apps/mobile` — exit 0; built `build/app/outputs/flutter-apk/app-debug.apk` (Gradle 42.0 s).
- `$HOME/flutter-3.38.10/bin/flutter build web` in `apps/admin` — exit 0; built `build/web` (51.3 s).

## T002 — auth test helpers

- First Compose command from `backend/` failed because the compose path was incorrectly prefixed with `backend/`; retried from repo root.
- `COMPOSE_PROJECT_NAME=phase1_t002 docker compose --env-file backend/.env.example -f backend/docker-compose.yml --profile test up -d postgres-test --wait` — exit 0; PostgreSQL test container healthy. `DATABASE_URL=... node ./node_modules/prisma/build/index.js migrate deploy` in `backend/` — exit 0; Phase 0 migration applied to this isolated test volume.
- `node --env-file=.env.example -r ts-node/register -` with a fake user and a local HTTP server — exit 0; `clearAuthTestData()` removed the fake row (count 0), and `login()` sent POST `/auth/login` with the expected fake JSON body. The helper enumerates existing auth tables so it works before and after T013's migration.
- `npm run lint` — exit 0. Jest already uses `--runInBand` in `backend/package.json`, so shared test database operations remain sequential.
