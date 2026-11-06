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
