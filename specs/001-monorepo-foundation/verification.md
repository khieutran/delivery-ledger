# Phase 0 verification

## T001 — Flutter 3.47.9 on macOS 13 Intel (blocked)

- Environment: macOS 13.7.8, x86_64; Docker server 29.5.2; Node v24.18.0.
- `git ls-remote --tags https://github.com/flutter/flutter.git refs/tags/3.47.9` — exit 0; tag `c197ca5199e9ee5661e865596c9c07294dfab51c` exists.
- `git clone --depth 1 --branch 3.47.9 https://github.com/flutter/flutter.git "$HOME/flutter-3.47.9"` — exit 0; installed separately from `~/flutter`.
- `$HOME/flutter-3.47.9/bin/flutter doctor -v` — Flutter tool initialization failed repeatedly with `VM initialization failed: Current Mac OS X version 13.0 is lower than minimum supported version 14.0`. The retry loop was interrupted after the failure was confirmed (exit 130).
- Android sample build: not run because Flutter could not initialize.
- Work was stopped after the first failed attempt, then resumed on the user's instruction.

The initial implementation request forbade editing `research.md`; the later review request explicitly allowed updating it and `plan.md` only for the Flutter version and macOS reason. Both documents now record the verified fallback.

## T001 — compatible Flutter selected

- Flutter 3.44.9, 3.44.0, and 3.41.9 were each installed in separate `~/flutter-<version>` directories and `bin/flutter doctor -v` failed with the same macOS 14 minimum Dart VM error.
- `git clone --depth 1 --branch 3.38.10 https://github.com/flutter/flutter.git "$HOME/flutter-3.38.10"` — exit 0.
- `$HOME/flutter-3.38.10/bin/flutter doctor -v` — exit 0; Flutter 3.38.10, Dart 3.10.9 on macOS 13.7.8 x64. Doctor reported missing Android cmdline-tools/licenses and unavailable Xcode, but the Flutter tool ran.
- `flutter create --platforms=android --project-name phase0_sample <temporary directory>` — exit 0.
- `$HOME/flutter-3.38.10/bin/flutter build apk --debug` in the sample directory — exit 0; `Built build/app/outputs/flutter-apk/app-debug.apk` in 174.2 seconds.
- Chosen Flutter version: **3.38.10**. `~/flutter` was not modified.

## T002 — tool versions

- `cat .tool-versions; node --version; "$HOME/flutter-3.38.10/bin/flutter" --version` — exit 0; file records Flutter 3.38.10 and Node 24.18.0, matching the installed tools.

## T003 — backend scaffold

- Prisma 7 documentation confirms `prisma.config.ts` for the migration URL and `@prisma/adapter-pg` for direct PostgreSQL connections: https://www.prisma.io/docs/orm/v7 and https://www.prisma.io/docs/orm/v7/core-concepts/supported-databases/postgresql.
- `npm install --package-lock-only --ignore-scripts` — exit 0; lockfile created.
- `npm ci --ignore-scripts` — exit 0; 626 packages installed. npm reported 14 dependency advisories (7 low, 7 moderate); no automatic upgrades were applied.
- `npm run build` — exit 0; strict TypeScript scaffold compiled.
- `npm ls @nestjs/common @nestjs/core @prisma/client @prisma/adapter-pg prisma --depth=0` — exit 0; NestJS packages are 12.3.3 and all Prisma packages are 7.10.1.

## T004–T005 — Jest, ESLint, ignore rules

- Initial `npm run lint` — exit 2 because the planned `test/` directory does not exist yet. The lint command now tolerates an unmatched path while checking both directories once tests exist.
- `npm run lint && npx jest --showConfig ...` — exit 0; ESLint passed and Jest loaded `jest.config.ts`.
- `git check-ignore backend/node_modules backend/dist backend/.env` — exit 0; all three paths are ignored.

## T006–T007 — environment validation

- RED: `npm test -- --runTestsByPath src/config/env.validation.spec.ts` — exit 1 because `./env.validation` did not exist. A signature stub was then added to let the assertions run.
- RED: same command — exit 1, 5/5 tests failed on `Not implemented` (including each missing variable name assertion).
- GREEN: `npm test -- --runTestsByPath src/config/env.validation.spec.ts` — exit 0, 5/5 passed.
- `npm run build` — exit 0. `npm run lint` — exit 0, no issues.

## T008 — sample environment

- `node --env-file=backend/.env.example -e "..."` — exit 0; all seven sample variables were present, including `CORS_ORIGINS=http://localhost:8080`.

## T009 — startup integration test (RED)

- `bash scripts/test-startup.sh` — exit 1. The script expected `make up` to name a missing `backend/.env`; it instead received `make: *** No rule to make target 'up'`, before T012 provided that target.
- Script scope adjustment: its baseline checks that the server accepts a request at `/` because `/health` is scheduled for T021; its failure case checks that no server accepts any request.

## T010 — backend Dockerfile

- First `docker build --target deps -t phase0-backend-deps:local backend` — exit 1 due to a Docker Hub TLS handshake timeout while fetching `node:24-alpine`.
- `docker pull node:24-alpine` — exit 0 on retry.
- `docker build --target deps -t phase0-backend-deps:local backend` — exit 0; image `31c8aa4f1f13` built. `docker image inspect phase0-backend-deps:local` confirmed Linux amd64. The full build and migration failure behavior remain covered by T015's startup integration run.

## T011 — Compose topology

- `docker compose --env-file backend/.env -f backend/docker-compose.yml config -q` — exit 0.
- Compose service listing without a profile: `postgres`, `backend`. With `--profile test`: `postgres`, `backend`, `postgres-test`.
- PostgreSQL 18 volume uses `/var/lib/postgresql`, matching the official image's PostgreSQL 18 mount point: https://hub.docker.com/_/postgres.
- `backend/.env` was copied from the fake `.env.example` for local verification and is ignored by git.

## T012 — Make targets and early errors

- `make up` with `backend/.env` temporarily removed — exit 2; output named `backend/.env` and told the operator to copy the example.
- `make up` while a temporary Python server occupied port 3000 — exit 2; output `Port 3000 is already in use.` The temporary server and environment backup were cleaned up.
- The successful `up`, `down`, and migration startup paths are checked by T015 after the schema and migration exist.

## T013 — users constraints (RED)

- `docker compose --env-file backend/.env -f backend/docker-compose.yml --profile test up -d postgres-test --wait` — exit 0 after pulling `postgres:18-alpine`; container healthy.
- Initial `node --env-file=.env ./node_modules/jest/bin/jest.js --runInBand --runTestsByPath test/user-schema.e2e-spec.ts` — exit 1 because host port 5433 belonged to an unrelated local PostgreSQL instance (`role "phase0" does not exist`). Test port changed to 55433.
- Same Jest command after recreating the test container on port 55433 — exit 1, 3/3 tests failed against the actual test database because relation `users` does not exist (SQLSTATE `42P01`). This is the intended red state before T014–T015.

## T014 — Prisma schema

- `node --env-file=.env ./node_modules/prisma/build/index.js validate` — exit 0; schema valid.
- `node --env-file=.env ./node_modules/prisma/build/index.js generate` — exit 0; Prisma Client 7.10.1 generated in `src/generated/prisma`. The generated directory is ignored by git.

## T015 — initial migration (partially verified; task remains unchecked)

- `DATABASE_URL=postgresql://phase0:phase0_dev_only@localhost:55433/phase0_test node --env-file=.env ./node_modules/prisma/build/index.js migrate dev --name init --create-only` — exit 0; created `20261106092857_init`.
- The migration includes `CHECK` constraints for ten numeric phone digits and a nonblank trimmed full name.
- `DATABASE_URL=postgresql://phase0:phase0_dev_only@localhost:55433/phase0_test node --env-file=.env ./node_modules/prisma/build/index.js migrate deploy` — exit 0; initial migration applied to the test PostgreSQL 18 database.
- `node --env-file=.env ./node_modules/jest/bin/jest.js --runInBand --runTestsByPath test/user-schema.e2e-spec.ts` — exit 0, 3/3 constraint tests passed.
- `bash scripts/test-startup.sh` — exit 1 after its missing `.env` check passed; healthy startup could not proceed because port 3000 is occupied by an unrelated long-running Node process from `/Users/khieutran/Documents/K2H-Teams/project-management-k2h/apps/api/dist/main`. The process was not stopped. Full Docker startup and migration failure behavior are unverified.
- Final scoped check while test PostgreSQL was running: `node --env-file=.env ./node_modules/jest/bin/jest.js --runInBand && npm run build && npm run lint` — exit 0; 2 suites, 8 tests passed; TypeScript build and ESLint passed.

## Review fixes before resuming T015

- RED: direct `npm test` in `backend/` — integration tests failed with `SASL: SCRAM-SERVER-FIRST-MESSAGE: client password must be a string` because `.env` was not loaded. The hanging test process was stopped after this result.
- GREEN: direct `npm test` with test PostgreSQL running — exit 0, 2 suites and 8 tests passed after switching the script to Node 24 `--env-file-if-exists=.env`.
- Missing `.env` / `TEST_DATABASE_URL` check: direct `npm test` with `.env` temporarily absent — exit 1, output `TEST_DATABASE_URL is required for PostgreSQL integration tests`; no SASL error. The local `.env` was restored.
- RED: `make test-backend` — exit 2, no such target.
- GREEN: `make test-backend` — exit 0, migrated PostgreSQL test database and passed 8/8 tests. A temporary failing Jest probe made it exit 2 with one failed suite; `postgres-test` was stopped in both cases. The probe file was removed.
- RED: `HOST_PORT=33001 docker compose ... config --format json` — published backend port was 3000, expected 33001.
- GREEN: same Compose config check — published port 33001. `HOST_PORT=33001 make up` while a temporary Python server occupied that port — exit 2 with `Port 33001 is already in use.` The server was stopped.
- Fresh check after these fixes: `make test-backend && cd backend && npm run lint && npm run build` — exit 0; 8/8 tests, lint, and TypeScript build passed.
- `plan.md` and `research.md` now record Flutter 3.38.10 and the verified macOS 14 limitation of the versions tried from 3.41.9 onward, under the user's explicit exception.

## T015 — startup integration GREEN

- `bash scripts/test-startup.sh` — exit 0. Reported `PASS` for missing `.env`, healthy stack startup, broken migration stopping backend, and occupied port 3000. The broken migration container exited with code 1; no server accepted requests. The script used its isolated Compose project and removed its test volume afterward.

## T016–T018 — health and CORS tests (RED)

- T016 first `npm test -- --runTestsByPath test/health.e2e-spec.ts` — exit 1 due to Jest 29 being unable to parse NestJS 12's ESM `@nestjs/testing`. The e2e harness was changed to spawn the compiled backend and use Supertest over HTTP; no contract expectation was weakened.
- T016 same command with the HTTP harness — exit 1; `GET /health` returned 404, expected 200.
- T017 `npm test -- --runTestsByPath src/health/health.service.spec.ts` — exit 1; probe could not load the nonexistent compiled `health.service.js`. Confirmed independently with `node -e "require('./dist/health/health.service.js')"`, which returned `MODULE_NOT_FOUND`.
- T018 `npm test -- --runTestsByPath test/cors.e2e-spec.ts` — exit 1; configured origin received no `Access-Control-Allow-Origin` header. Unknown origin correctly received none.
- The e2e tests run the real compiled backend in a child process. `pretest` builds it before direct `npm test` so they exercise current source.

## T019 — Prisma lifecycle

- `npm run build && npm run lint` — exit 0 after adding `PrismaService` with Prisma 7 PostgreSQL adapter and module init/destroy connection methods.
- Initial backend startup probe — failed with Nest `UnknownDependenciesException` because `APP_CONFIG` provided in `AppModule` was not visible to the imported `PrismaModule`. `npm test -- --runTestsByPath test/health.e2e-spec.ts` reproduced the same startup error.
- Configuration provider moved into `ConfigModule`, imported by `AppModule` and `PrismaModule`. The same e2e command then started the backend against test PostgreSQL successfully and failed only on the intended missing route (HTTP 404 rather than 200).

## T020–T021 — health service and controller

- `npm test -- --runTestsByPath src/health/health.service.spec.ts` — exit 0; service translated a failed database query into HTTP 503 with exactly `status: error`, version `0.1.0`, and `database: down`.
- `npm test -- --runTestsByPath test/health.e2e-spec.ts` — exit 0; real HTTP `GET /health` returned 200 with exactly `status`, `version`, and `database`, without authentication.
- Backend Compose healthcheck changed from a TCP port probe to an HTTP request for `/health`; `docker compose --env-file backend/.env -f backend/docker-compose.yml config -q` — exit 0. `npm run lint` — exit 0.

## T022 — CORS and backend suite

- First `npm test -- --runTestsByPath test/cors.e2e-spec.ts` after editing `main.ts` — TypeScript build failed (exit 2) because the CORS callback parameters needed explicit types under strict mode. Types were added without changing the test.
- Same CORS command — exit 0, 2/2 tests passed: configured origin allowed and unknown origin omitted.
- `make test-backend && cd backend && npm run lint && npm run build` — exit 0; 5 suites and 12 tests passed, ESLint clean, TypeScript build passed. Test PostgreSQL container was stopped by the target.

## T023 — quickstart scenarios 1, 2, 3, 6

- Scenario 1: `make up` — exit 0; PostgreSQL 18 and backend both became healthy. `curl -sS -i http://localhost:3000/health` — HTTP 200 and exact body `{"status":"ok","version":"0.1.0","database":"up"}`. The new PostgreSQL volume was initialized and the `users` table accepted a fake test row.
- Scenario 2: `docker compose --env-file backend/.env -f backend/docker-compose.yml stop postgres` — exit 0. The same curl returned HTTP 503 and exact body `{"status":"error","version":"0.1.0","database":"down"}`. `docker compose ... up -d postgres --wait` — exit 0; `/health` returned HTTP 200 again.
- Scenario 3: After `make down`, `APP_ENV` was temporarily removed from `backend/.env`; `make up` — exit 2, backend container exited 1, and backend logs said `Missing required environment variable: APP_ENV`. The original ignored `.env` was restored.
- Scenario 6: Inserted fake row with phone `0900000099` (count 1), ran `make down`, then `make up` — exit 0; `/health` returned HTTP 200 and the row count remained 1. The fake row was deleted (count 0), and `make down` stopped the project stack without deleting the named volume.

## Final checks through T023

- `bash scripts/test-startup.sh` after the health endpoint and HTTP Compose healthcheck were implemented — exit 0; all four checks passed: missing `.env`, healthy startup, broken migration, occupied default port 3000.
- RED: first `make test-backend` after `make down` — exit 2 before tests because the stopped `postgres-test` container referenced a deleted Compose network. Inspection confirmed its recorded network ID no longer existed.
- GREEN: `make test-backend && cd backend && npm run lint && npm run build` after the target was changed to recreate its own test container — exit 0; 5 suites and 12 tests passed, ESLint clean, TypeScript build passed.
- Failure cleanup retest: a temporary Jest probe failed intentionally; `make test-backend` exited 2 and `postgres-test` had no running container. The temporary probe was removed. A final clean `make test-backend && cd backend && npm run lint && npm run build` then exited 0 with 12/12 tests, lint, and build passing.
- `HOST_PORT=33001 bash scripts/test-startup.sh` — exit 0; all four startup checks passed, including occupied port 33001, confirming the script uses the configured host port.
- `make seed` is still directed at `dist/prisma/seed.js` while TypeScript `rootDir` is `src`; seed tasks T024 onward are outside this review stop and were not changed.

## Review fixes before T024 — graceful shutdown

- RED: after adding a shutdown assertion to `scripts/test-startup.sh`, `bash scripts/test-startup.sh` — exit 1; `docker stop --time 4` took 4.62 seconds and the backend container exited 137.
- GREEN: after `exec node dist/main.js` in the Docker command and `app.enableShutdownHooks()` in `main.ts`, `bash scripts/test-startup.sh` — exit 0; backend exited 0 in 0.43 seconds. Missing `.env`, healthy startup, broken migration, and occupied port checks also passed.
- `make test-backend` — exit 0; 5 suites and 12 tests passed after the shutdown change.

## Review fixes before T024

- Graceful shutdown RED: `bash scripts/test-startup.sh` exited 1 after adding the stop check: `docker stop --time 4` took 4.62 s and backend exited 137. GREEN after Dockerfile `exec` and Nest shutdown hooks: same command exited 0; stop took 0.43 s and container exit code was 0. `make test-backend` passed 12/12.
- Clean clone RED: `make test-backend` exited 2 with `Missing backend/.env`; Compose config also failed because backend required `.env`. A first clean clone after the initial fix reached tests but failed 3 tests because `APP_ENV` was absent. Final clean clone `/tmp/phase0-clean-final.1793977934`, with no `.env` or `node_modules`: `make test-backend` exited 0; `npm ci --ignore-scripts` installed 639 packages, Prisma 7.10.1 generated, migration deploy found no pending migrations, 12/12 tests passed. `npm` reported 14 dependency advisories; no unrequested upgrades were made.

## T024–T026 — seed TDD

- T024 RED: `make test-backend` exited 2, seed test failed (expected seed process exit 0, received 1); 12 other tests passed. Seed script did not exist.
- T025 RED: `make test-backend` exited 2, both seed tests failed; production test received `MODULE_NOT_FOUND` instead of a production refusal; 12 other tests passed.
- T026 GREEN: `make test-backend` exited 0, 6 suites and 14/14 tests passed. Seed compiled from `backend/src/seed/seed.ts` to `dist/seed/seed.js` and used Prisma upsert with the sample names and phones in data-model.md. Production guard runs before database connection.
- T026 path differs from original tasks.md: user explicitly required the source under `backend/src/seed/` because TypeScript rootDir is `src`; tasks.md path was updated as authorized.

## T027–T029 — seed command and data safety

Reviewed and continued after Codex stopped partway through T027. T028 and T029 used a temporary Compose project (`phase0_t028`, host port 33028) that was removed afterwards.

- T027: `make seed` runs `node dist/seed/seed.js` in the backend container — exit 0; `users` holds `ADMIN|Quản Lý Mẫu|0900000001` and `COURIER|Nhân Viên Mẫu|0900000002`.
- T029 scenario 4: `make seed` three times — each exit 0; `select count(*) from users` returned 2.
- T029 scenario 5: seed with `APP_ENV=production` — exit 1; users stayed at 2.
- T028: temporary migration `99999999999998_t028_probe` added column `t028_probe`, then `make up` — healthy; column present, users still 2, 2 finished migrations, `/health` returned 200. The temporary migration, volume, and containers were removed.

## T030–T037 — move app into the monorepo

- T030 baseline before moving, Flutter 3.24.5: 12/12 tests passed; analyze had 0 errors, 8 warnings, 70 infos.
- T031: tracked app files moved with `git mv` into `apps/mobile/`. Root `build/`, `.dart_tool/`, `assets/`, `.flutter-plugins*`, `do_cung_viet.iml` and stale Gradle state removed. `.gitignore` adjusted because `/build/` only matched the repo root.
- T032: SDK constraint set to `^3.10.0`. `hive_generator` and `build_runner` resolved on Flutter 3.38.10 and were kept. `flutter_lints` set to `^6.0.0` across the workspace.
- T033: tests still passed on 3.38.10 while `flutter analyze` found 2 compile errors in `app_theme.dart` (`CardTheme`, `DialogTheme`), because no test imports that file. Fixed with `CardThemeData` and `DialogThemeData`, and removed 9 warnings. Result: `flutter analyze --no-fatal-infos` exit 0, 0 errors, 0 warnings.
- T034–T036: created `packages/core`, then `apps/admin`, then the root pub workspace. `flutter pub get` exit 0 with a single root `pubspec.lock`.
- T037 emulator: `Pixel_6`, `-no-snapshot-load -no-snapshot-save -gpu host`. `mCurrentFocus` confirmed `com.tvkhieu98.sogiaohang`; Giao Hàng, Thu Nhập and Thêm tabs rendered with no fatal exception. First frames took 11–14 s on cold boot with the debug build.
- Emulator notes: `-gpu swiftshader_indirect` gave black frames. Without `-no-snapshot-load` the AVD restored a January snapshot showing another project's app, so launch failed and taps landed in that app; nothing was changed there.
- Footer bug found on the emulator: `BOTTOM OVERFLOWED BY 2.0 PIXELS` hid the third label. Added `test/app_footer_test.dart`; RED at 1.5x text scale, overflow 6 px. GREEN after icon size 24 and vertical padding 4. Confirmed on the emulator: warning gone, "Thêm" visible.
- Final mobile tests: 13/13 passed.

## T038–T048 — connection status

- RED: `flutter test` in `packages/core`, `apps/admin`, `apps/mobile` — each exit 1 because `ApiConfig`, `HealthClient`, `HealthResult`, `HomePage` and the `healthCheck` parameter did not exist.
- GREEN: core 16/16, admin 1/1, mobile 14/14; `flutter analyze --no-fatal-infos` exit 0 with no errors or warnings in all three.
- `android.permission.INTERNET` existed only in the debug and profile manifests, so a release build could not have reached the backend. Added to the main manifest. `usesCleartextTraffic` is enabled in the debug manifest only.
- Admin port moved from 8080 to 8090 because 8080 is held by an unrelated SSH tunnel on this machine. Updated `.env.example`, the CORS test, quickstart, and research.

## T049 — quickstart scenarios 7, 8, 9

- Scenario 7, admin: release web build served on 8090, opened in real Chrome. `GET /health` started at 1411 ms after navigation and took 11 ms, status 200; page showed connected and version 0.1.0. Response carried `Access-Control-Allow-Origin: http://localhost:8090`.
- Admin with PostgreSQL stopped: page showed `Máy chủ đang gặp sự cố` with version and retry.
- Scenario 9, admin: with the backend stopped, page showed `Mất kết nối tới máy chủ` and retry; `/health` failed in 2 ms with connection refused. After `make up`, clicking retry raised the `/health` request count from 1 to 2 and the page showed connected.
- Scenario 8, mobile: `API_BASE_URL=http://10.0.2.2:3000`, `Pixel_6` cold boot, focus confirmed as `com.tvkhieu98.sogiaohang` before each tap. Connection screen showed connected and version 0.1.0.
- Scenario 9, mobile: with the backend stopped, disconnected message and retry were on screen in the first sample, 1.3 s after the tap, and stayed stable. After `make up`, retry returned to connected.
- Scenario 9 retry on mobile: connected state was already on screen in the first sample, 1.2 s after the tap.
- SC-002: met, about 1.4 s on admin and within 1.2 s on mobile after the screen was open. Mobile cold-start first frames were slower, 11–14 s in a debug build on a freshly booted emulator. SC-003: met on both, under 2 s against a 10 s limit. No fatal exceptions.

## T050–T052 — whole-repo check

- T050 RED: `bash scripts/test-check.sh` exited 1 while only the mobile probe was present: `make: *** No rule to make target 'check'. Stop.` The test script reported `FAIL mobile: make check did not identify the failed package`. Its exit trap removed the temporary probe; `git status --short` showed only the newly written `scripts/test-check.sh`.
- T051 first GREEN: `make check` exited 0. Summary: PASS secrets, pub, mobile, admin, core, backend. It ran `flutter analyze --no-fatal-infos` and `flutter test` in all three Dart packages, plus backend lint, build, `make test-backend` (6 suites, 14 tests). The test PostgreSQL container was stopped by `make test-backend`.
- T050 GREEN: `bash scripts/test-check.sh` exited 0. For each of mobile, admin, core, and backend in turn, it created one intentionally failing test; `make check` exited 2 and printed `FAIL <package>` for that package. The script removed each probe and its temporary logs. `git status --short` after it finished showed only intended work in progress (`Makefile`, `scripts/test-check.sh`), with no probe file.
- T052: `gitleaks git --redact=100 .` exited 0; scanned all 21 reachable commits and about 1.16 MB, found no leaks. `.gitleaks.toml` extends the default rules without an allowlist; the sample `.env.example` caused no false positive.

## T053 — CI workflow

- `.github/workflows/ci.yml` uses full-history checkout (`fetch-depth: 0`), Node from `.tool-versions`, Flutter version read from the same file, Gitleaks 8.30.1, and `make check`. `make test-backend` starts PostgreSQL 18 through its Compose test profile and can use `.env.example` when no `.env` exists.
- `ruby -e "require 'yaml'; ... YAML.load_file('.github/workflows/ci.yml') ..."` exited 0 and found six workflow steps. `awk '$1 == "flutter" { print $2 }' .tool-versions` printed `3.38.10`.
- Downloaded the official Gitleaks 8.30.1 Linux x64 release archive; `shasum -a 256` matched the workflow's pinned SHA-256 `551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb`, and the archive contains `gitleaks`.
- The workflow has **not run on GitHub**; local YAML parsing and release checksum do not establish runner success.

## T054 — quickstart 11 and 12

- Scenario 11: `make check` exited 0 in **47 seconds** (measured with `date +%s` before and after), below SC-006's 10-minute limit. Summary: PASS secrets, pub, mobile, admin, core, backend. Backend: 6 suites, 14 tests passed. The intentionally failing test run from T050 was repeated for each of four packages: every `make check` exited 2 and named its failed package.
- Scenario 12: the Gitleaks step in that `make check` scanned **23 commits** across the full reachable git history and reported `no leaks found`; exit 0. No allowlist was needed.

## T055 — README

- Rewrote README in Vietnamese for the monorepo and exact tool versions. It documents backend startup and seed, `HOST_PORT`, admin on 8090, mobile with `API_BASE_URL=http://10.0.2.2:3000`, and `make check`.
- `rg -n 'Docker|Node|Flutter|Gitleaks|make up|make seed|web-port=8090|10.0.2.2:3000|make check|HOST_PORT|make down' README.md` found every requested instruction. `git diff --check` exited 0. Runtime verification from a clean clone is reserved for T057.

## T056 — project memory

- Replaced outdated single-app paths and Flutter 3.24.5 details with the current four-part monorepo, Flutter 3.38.10, backend health/seed, and current limits (no login, no business API, no Hive sync).
- A Python path check confirmed every path named in the revised memory exists and no old `~/flutter` or `3.24.5` reference remains. `/usr/bin/git diff --check` exited 0.

## T057 clean-clone preflight — backend bootstrap fix

- First clean clone `/tmp/phase0-t057.OPD1Vp` had no `backend/.env` and no `backend/node_modules`. `COMPOSE_PROJECT_NAME=phase0_t057 make check` exited 2: Dart packages passed and backend tests passed 14/14, but backend lint/build ran before `make test-backend` installed dependencies, so `eslint` and `tsc` were not found; summary said `FAIL backend`.
- Changed `make check` to run `make test-backend` first, which already bootstraps dependencies in a clean clone. Local `make check` after this change exited 0 with every component PASS. A second fresh clone will verify the no-`.env`, no-`node_modules` case.

## T057 — README from a clean clone

- Fresh local clone `/tmp/phase0-t057-clean.hFv9Wz` began without `backend/.env` and without `backend/node_modules`. `COMPOSE_PROJECT_NAME=phase0_t057b make check` exited 0: PASS secrets, pub, mobile, admin, core, backend. This locally verifies the CI path without `.env`; it does not verify GitHub Actions itself.
- SC-001, measured from `cp backend/.env.example backend/.env` through `make up`, `/health`, and `make seed`: **23 seconds**, below 10 minutes. `make up` exited 0; `curl -fsS http://localhost:3000/health` returned `{"status":"ok","version":"0.1.0","database":"up"}`; `make seed` exited 0 and the PostgreSQL `users` count was 2. Compose project name was set to `phase0_t057b` to isolate the temporary clone; host port stayed 3000. Docker image layers were cached on this machine, so this time is not a cold-download measurement.
- The initial README admin command (`flutter run -d chrome --web-port=8090`) failed with Flutter `AppConnectionException` while connecting its debug service. `flutter run -d web-server --web-port=8090 --dart-define=API_BASE_URL=http://localhost:3000` served HTTP 200. Chrome via Playwright showed “Đã kết nối máy chủ” and version 0.1.0. README was corrected to the verified command, and the clean clone was fast-forwarded to that commit; `make seed`, `/health`, admin HTTP 200 and `git status --short` were rechecked there with no tracked changes.
- Pixel_6 booted with the required `-no-snapshot-load -no-snapshot-save -no-audio -no-boot-anim -gpu host` command. `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:3000` exited 0 (Gradle 66.0 s). `adb -s emulator-5554 install -r ...` succeeded, and `am start` opened `com.tvkhieu98.sogiaohang/.MainActivity`. Android showed “System UI isn't responding”; a screenshot located “Wait”, which was selected. `mCurrentFocus` was then the project app before every app tap and screenshot. The app's connection screen showed “Đã kết nối máy chủ” and version 0.1.0.

## T058 — full quickstart rerun, review pending

All commands below ran on the isolated clean clone `phase0_t057b` unless noted. The clone's tracked worktree was clean after probes and shutdown. `/tmp/phase0-t058-*.log` and screenshots hold local run artifacts, not committed data.

| # | Actual command/action | Actual result |
|---|---|---|
| 1 | `cp backend/.env.example backend/.env; COMPOSE_PROJECT_NAME=phase0_t057b make up; curl -fsS http://localhost:3000/health` | Exit 0; HTTP 200, `status: ok`, `database: up`, version 0.1.0. First startup used a new isolated Compose volume. |
| 2 | `docker compose ... stop postgres`, curl `/health`, then `up -d postgres --wait` and curl again | HTTP 503 with `database: down`; after restart HTTP 200 with `database: up`. |
| 3 | `make down`; temporarily removed `APP_ENV=` from `.env`; `make up`; inspected backend logs; restored `.env` and restarted | `make up` exited 2; backend log named `Missing required environment variable: APP_ENV`; restored stack exited 0. |
| 4 | `make seed` three times, then PostgreSQL `select count(*) from users` | All three exited 0; count 2. |
| 5 | `docker compose ... exec -T -e APP_ENV=production backend node dist/seed/seed.js` and count before/after | Exit 1, `Seed is disabled in production`; count stayed 2. |
| 6 | `make down; make up`; PostgreSQL count and `/health` | Restart exited 0; count remained 2; health HTTP 200. |
| 7 | `flutter run -d web-server --web-port=8090 --dart-define=API_BASE_URL=http://localhost:3000`; opened in Chrome | HTTP 200 on 8090; browser screenshot showed “Đã kết nối máy chủ” and version 0.1.0. |
| 8 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:3000`; `adb -s emulator-5554 install -r ...`; `am start`; opened connection screen | APK built and installed; Pixel_6 focus was the project app; screenshot showed connected and version 0.1.0. |
| 9 | `make down`; reloaded admin and reopened mobile connection screen; pressed retry while down, then `make up` and pressed retry again | Both showed Vietnamese “Mất kết nối tới máy chủ” and retry; both stayed responsive. After backend recovery, both showed connected/version 0.1.0. Mobile focus was checked before every tap and screenshot; tap coordinates came from screenshots. |
| 10 | `flutter test` in `apps/mobile`; debug APK build; app open on Pixel_6 | 14/14 tests passed; APK built; app displayed its delivery screen. |
| 11 | `make check`; `bash scripts/test-check.sh`; temporary analyzer warning probe | Clean check exited 0. Four intentional failing tests made check exit 2 and name the correct package; probes were removed. An unused-local warning made check exit 2 with `FAIL mobile`; warning probe was removed. |
| 12 | Gitleaks step of final `make check` | Full reachable history: 29 commits scanned; no leaks found. No allowlist. |
| 13 | `bash scripts/test-startup.sh` occupied-port scenario | Exit 0; temporary server on port 3000 caused `make up` to report occupied port promptly. The script stopped only its own server. |
| 14 | `bash scripts/test-startup.sh` invalid-migration scenario | Exit 0; backend container exited nonzero and server accepted no connection. Temporary migration and isolated volume were removed. |

Final source-branch `make check` exited **0 in 54 seconds**: PASS secrets, pub, mobile (14 tests), admin (1), core (16), backend (6 suites, 14 tests), lint and build. `gitleaks git` reported 29 commits scanned, no leaks. `bash scripts/test-startup.sh` exited 0. The Pixel_6 emulator was shut down with `adb -s emulator-5554 emu kill`, then `make down` ran; `adb -s emulator-5554 get-state` subsequently reported device not found. Only project-owned processes were stopped.

### Constitution quality gates at T058

1. **Static analysis:** met locally. `make check` ran `flutter analyze --no-fatal-infos` in mobile, admin, core; all passed. An injected warning failed the check, while info messages were allowed.
2. **Tests:** met locally. Mobile 14, admin 1, core 16, backend 14 passed. Phase 0 has no login or financial backend API; their later-phase role and money cases are outside this phase.
3. **Acceptance and device:** all 14 quickstart scenarios were exercised. Pixel_6 app and Chrome admin were observed. T049 measured connection/disconnection timing; T058 reconfirmed both states without a new precise latency measurement.
4. **Documentation:** **not yet confirmed**. `README.md` and `MEMORY.md` now match the verified startup paths, but `plan.md` still describes `backend/prisma/` as containing `seed`; the source is `backend/src/seed/seed.ts` as required by the later review and corrected in `tasks.md`. The user instructed us to stop and report document inconsistencies rather than change them without review.
5. **Owner approval:** pending. No merge or push was performed.

T058 remains unchecked because gates 4 and 5 are pending review. CI workflow has not run on GitHub.
