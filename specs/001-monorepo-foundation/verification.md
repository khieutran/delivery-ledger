# Phase 0 verification

## T001 — Flutter 3.47.9 on macOS 13 Intel (blocked)

- Environment: macOS 13.7.8, x86_64; Docker server 29.5.2; Node v24.18.0.
- `git ls-remote --tags https://github.com/flutter/flutter.git refs/tags/3.47.9` — exit 0; tag `c197ca5199e9ee5661e865596c9c07294dfab51c` exists.
- `git clone --depth 1 --branch 3.47.9 https://github.com/flutter/flutter.git "$HOME/flutter-3.47.9"` — exit 0; installed separately from `~/flutter`.
- `$HOME/flutter-3.47.9/bin/flutter doctor -v` — Flutter tool initialization failed repeatedly with `VM initialization failed: Current Mac OS X version 13.0 is lower than minimum supported version 14.0`. The retry loop was interrupted after the failure was confirmed (exit 130).
- Android sample build: not run because Flutter could not initialize.
- Work was stopped after the first failed attempt, then resumed on the user's instruction.

The research document suggests selecting a compatible fallback version, while the implementation request explicitly forbids editing `research.md`. After the user asked to continue, the compatible version was recorded here instead.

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
