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

## T003 — auth schema constraints (RED before migration)

- `TEST_DATABASE_URL=postgresql://phase0:phase0_dev_only@localhost:55433/phase0_test npm test -- --runTestsByPath test/auth-schema.e2e-spec.ts` — exit 1, 3/3 tests failed for the expected missing schema: `sessions` relation absent (`42P01`), `failed_login_count` column absent (`42703`). The tests assert duplicate token hash (`23505`), nonnegative login count (`23514`), and a session user foreign key (`23503`). No schema implementation had been written.

## T004 — password hash tests (RED)

- `npm test -- --runTestsByPath src/auth/password.spec.ts` — exit 1; 5/5 tests failed because `./password` did not yet exist. Tests cover correct/incorrect password, random salt, stored format without plaintext, and malformed hash returning false. No password implementation had been written.
- `npm run lint` — exit 0 for the new test file.

## T005 — auth validation tests (RED)

- `npm test -- --runTestsByPath src/auth/validation.spec.ts` — exit 1; 3/3 tests failed because `./validation` did not yet exist. The tests require a Vietnamese reason for weak/reused/phone passwords, phone normalization, and distinct 12-character temporary passwords without confusing characters.

## T006 — compiled SessionService integration tests (RED)

- `TEST_DATABASE_URL=postgresql://phase0:phase0_dev_only@localhost:55433/phase0_test npm test -- --runTestsByPath test/session-service.e2e-spec.ts` — exit 1; 5/5 tests failed. The child Node process reported `Cannot find module './dist/auth/session.service.js'`. The tests invoke compiled code in a separate process against the isolated PostgreSQL test database and cover SHA-256-only token storage, both inactivity limits, lookup refresh, one-session revocation, and revoking all except a current token. No SessionService implementation existed.

## T007 — compiled security log tests (RED)

- `TEST_DATABASE_URL=postgresql://phase0:phase0_dev_only@localhost:55433/phase0_test npm test -- --runTestsByPath test/security-log.e2e-spec.ts` — exit 1; 2/2 tests failed because the child process could not load missing `./dist/security-log/security-log.service.js`. The tests use PostgreSQL and assert event type, actor, target, timestamp, no secret-bearing columns, and null target for an unknown login. No log implementation existed.

## T008 — API error format tests (RED)

- `TEST_DATABASE_URL=postgresql://phase0:phase0_dev_only@localhost:55433/phase0_test npm test -- --runTestsByPath test/error-format.e2e-spec.ts` — exit 1; 3/3 failed. Real HTTP unknown route returned Nest's old `{statusCode,message,error}` rather than `{code,message}`; compiled exception filter was absent (`MODULE_NOT_FOUND`). Tests also require the filter not to leak an internal error string and to preserve the Phase 0 health 503 body.

## T009 — compiled AuthGuard tests (RED)

- `TEST_DATABASE_URL=postgresql://phase0:phase0_dev_only@localhost:55433/phase0_test npm test -- --runTestsByPath src/auth/auth.guard.spec.ts` — exit 1; 5 guard cases failed because compiled `dist/auth/auth.guard.js` did not exist. The separate real HTTP `/health` test passed (200 and exact Phase 0 body). Tests cover undeclared handler 403, public route, authenticated session and attached user, role acceptance/rejection, and fake/malformed token 401.
- `npm run lint` — exit 0.

## T010–T023 — Foundational, continued after Codex stopped

Reviewed the Codex tests for T002–T010; they are strict and were kept. Leftover test containers `phase1_t002`, `phase0_t057`, `phase0_t057b` held port 55433 and were removed.

- T011–T012 RED: `flutter test` in `packages/core` — exit 1, `SessionStatus`, `SessionController` and `session_store.dart` did not exist.
- T013: migration `auth_sessions` generated with `prisma migrate dev --create-only`; `users_failed_login_count_check` added by hand.
- GREEN: `make test-backend` — 13 suites, 41/41 passed; `npm run lint` clean.
- `backend/test/seed.e2e-spec.ts` now uses `TRUNCATE users CASCADE` because `sessions` references `users`. Its assertions did not change.
- `packages/core/test/api_client_test.dart` fixtures now use `http.Response.bytes(utf8.encode(...))`: `http.Response(...)` rejects Vietnamese text in the test itself before reaching the code. Assertions did not change.
- `INTERNAL_ERROR` added to the error list in `contracts/auth.openapi.yaml`, as required by the T008 test.

## T024–T038 — US1 login

- RED: `make test-backend` — exit 2, 5 suites failed, 23 of 64 tests failed. `flutter test` in core, admin, mobile — each exit 1, widgets did not exist.
- GREEN: `make test-backend` — 17 suites, 64/64 passed, including five simultaneous wrong passwords. core 40, admin 3, mobile 17 passed; analyze has no errors or warnings.
- Added beyond tasks.md: a small `SessionGate` in core shared by both `AuthGate` widgets, and a logout button in the delivery header, because the mobile profile screen comes later in US4. The button has its own test.

## T039–T044 — real runs and permissions

Backend ran in Docker with `make up`, `make seed`. Admin used a release web build on port 8090 in real Chrome. Mobile used `Pixel_6`, cold boot with `-no-snapshot-load -no-snapshot-save -gpu host`, focus confirmed as `com.tvkhieu98.sogiaohang` before each action.

- Scenario 1: both apps show only the login screen when signed out.
- Scenario 2: `0900000001` signed in on admin and `0900000002` signed in on mobile with the sample password. Admin showed the name `Quản Lý Mẫu`.
- Scenario 3: courier on `ADMIN_WEB` and admin on `COURIER_APP` returned HTTP 403 `WRONG_APP`.
- Scenario 4: wrong password and unknown phone returned the same HTTP 401 body. Admin showed `Số điện thoại hoặc mật khẩu không đúng`.
- Scenario 5: covered by `backend/test/auth-lockout.e2e-spec.ts` against real PostgreSQL, not repeated by hand.
- Scenario 6: admin kept the session after a page reload; mobile kept it after `am force-stop` and relaunch.
- Scenario 7: `curl` logout returned 204 and reusing the token on `/me` returned 401. Admin logout returned 204 and reload showed login. Mobile logout returned to login; the database then had 0 active sessions.
- Scenario 8 for existing routes: `/health` 200 for all; `/me` 401 anonymous, 200 courier, 200 admin; fake token 401. The `/staff` rows are added in US3.
- `flutter_secure_storage` worked on web at `localhost`.
- No fatal exceptions on the emulator.

US2 tests:

- T042 RED: `does not reflect arbitrary request headers` failed; 1 of 82. GREEN after explicit `methods` and `allowedHeaders`: 82/82.
- T040 and T041 passed on first run because the guard was built in Foundational, so they had no RED. Mutation check instead: removing `@Authenticated()` from `GET /me` failed the route scan, the permission matrix and the session tests, and `/me` was denied rather than exposed. Restored; 82/82.
- T040 uses `ModulesContainer` rather than `DiscoveryService`, to avoid adding a module only for a test.

## Final checks through T044

- `make check` first failed on `gitleaks`: `generic-api-key` at `backend/src/auth/validation.ts:5`. That line is the character set for temporary passwords, not a secret. `.gitleaksignore` lists that single finding by exact fingerprint; scan rules were not loosened.
- `make check` after the fix and `bash scripts/test-startup.sh` — see the commit that adds this note.

## Structure alignment

Applied `docs/structure-standard.md` before T045. Moves and deletions only, no behavior change.

- Backend: added `SecurityLogModule`, moved login input checks to `auth/dto/login.dto.ts`, gathered `me` and the user response into `users/`.
- `packages/core`: split `src/` into `network/`, `health/`, `auth/`; tests mirror it.
- `apps/admin`: added `app/` and `features/auth`, `features/home`.
- `apps/mobile`: moved `auth` and `connection` to `features/`. Removed unused `delivery_screen.dart`, `order_card.dart`, `order_card_v2.dart`, `section_card.dart`, `status_badge.dart`, `widgets.dart`.
- Remaining tasks in `tasks.md` and `plan.md` now point to the new paths.
- Test counts did not change: backend 82, core 40, admin 3, mobile 17.

## CI fix for route scan

- `backend/test/route-permissions.e2e-spec.ts` failed only on CI with an empty error: CI has no `backend/.env`, so `PORT` was missing, `validateEnv` refused to start, and `logger: false` hid the reason.
- RED, reproduced locally by removing `backend/.env`: `make test-backend` failed with the same `Route scan exited 1`.
- GREEN: the test now passes `PORT` and uses `abortOnError: false` so a startup error appears in the failure. 82/82 with and without `backend/.env`.

## T045–T053 — US4 profile and password

- RED: `make test-backend` — 3 suites failed, 11 of 95 tests. core, admin, mobile `flutter test` — each exit 1.
- GREEN: backend 95/95. Temporary passwords are blocked by the guard; checked in `backend/src/auth/auth.guard.spec.ts`, and with real routes in US3.
- Found while building: a pushed screen stayed on top of the gate when the session ended, so a locked user would not be removed. Test `packages/core/test/auth/session_gate_test.dart` failed first; `SessionGate` now closes pushed screens on sign-out.
- Mobile header: the logout button from US1 is replaced by a profile button; logout now lives in the profile screen. Its test moved to `apps/mobile/test/profile_entry_test.dart`.

## T054–T062 — US3 staff management

- RED: `make test-backend` — 6 suites failed, 35 of 138 tests. core and admin `flutter test` — each exit 1.
- GREEN: backend 138/138, core 54, admin 11, mobile 20; analyze has no errors or warnings; lint clean.
- `permission-matrix.e2e-spec.ts` now covers every route in FR-010, and `temporary-password.e2e-spec.ts` checks `PASSWORD_CHANGE_REQUIRED` on a real route.
- `StaffFormDialog` is a separate widget in `features/staff/presentation/widgets/` to keep `staff_page.dart` under the size limit.

## T063–T066 — real runs for US3, US4

Admin was a release web build in Chrome on port 8090. Mobile was `Pixel_6`, cold boot, focus checked before each action.

- Scenario 9: admin created `Nhân Viên Mới` on the staff page; the temporary password appeared once. Mobile sign-in with it opened the forced password screen, which also survived leaving and reopening the app. After the change the app reached the delivery screen and `mustChangePassword` was false.
- Scenario 10: locking the account through the API signed the app out 9.3 s later, with `Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại`. The wait depends on the 60 s check, so it can be up to 60 s; a resume checks at once. Locked login returned 401.
- Scenario 11: after unlock the same account signed in again on the app.
- Scenario 12: reset revoked the old session (401), the old password failed (401), the temporary password worked (200).
- Scenario 13: with the backend down for 75 s the app stayed signed in on the delivery screen.
- Scenario 14: `make reset-admin-password PHONE=0900000001` printed a temporary password, revoked the session, and required a change. Without `PHONE` it prints usage and fails. The sample password was restored afterwards.
- Scenario 15: the sample, new, and temporary passwords were not found in a `pg_dump` or in the backend log. The log covers the container started after scenario 13, not earlier ones. Session tokens appear only as hashes. `security_events` had 31 rows of the expected types.
- SC-006 was not timed cleanly because the emulator boot fell in between; the steps in the app took about a minute.
- A stray Back key press left the app during scenario 9. The focus check stopped the script before any tap went elsewhere.

## T067 — final gates

- `make check` first failed on `gitleaks`: `generic-api-key` at `staff_page_test.dart:24`, a fake password in a widget test. Added that single finding to `.gitleaksignore`; scan rules were not loosened.
- `bash scripts/test-startup.sh` — exit 0, all checks passed, including `/health` public and `/me` 401 in Docker.
- `bash scripts/test-check.sh` — exit 0, failures in mobile, admin, core, backend were each caught and named.
- `make test-backend` without `backend/.env`, matching CI — passed.
