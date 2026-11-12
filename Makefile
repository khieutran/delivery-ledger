COMPOSE = docker compose --env-file backend/.env -f backend/docker-compose.yml
TEST_ENV_FILE = $(if $(wildcard backend/.env),backend/.env,backend/.env.example)
TEST_COMPOSE = docker compose --env-file $(TEST_ENV_FILE) -f backend/docker-compose.yml
FLUTTER = $(HOME)/flutter-3.38.10/bin/flutter

.PHONY: up down seed reset-admin-password test-backend check apk apk-profile perf

up:
	@test -f backend/.env || { echo 'Missing backend/.env; copy backend/.env.example first.' >&2; exit 1; }
	@host_port=$$(node --env-file=backend/.env -p 'process.env.HOST_PORT || "3000"'); \
	 if lsof -nP -iTCP:$$host_port -sTCP:LISTEN >/dev/null 2>&1 && \
	   test -z "$$($(COMPOSE) ps -q --status running backend)"; then \
	  echo "Port $$host_port is already in use." >&2; exit 1; \
	fi
	@$(COMPOSE) up -d --build --wait

down:
	@test -f backend/.env || { echo 'Missing backend/.env; copy backend/.env.example first.' >&2; exit 1; }
	@$(COMPOSE) down

seed:
	@test -f backend/.env || { echo 'Missing backend/.env; copy backend/.env.example first.' >&2; exit 1; }
	@$(COMPOSE) exec backend node dist/seed/seed.js

reset-admin-password:
	@test -f backend/.env || { echo 'Missing backend/.env; copy backend/.env.example first.' >&2; exit 1; }
	@test -n "$(PHONE)" || { echo 'Usage: make reset-admin-password PHONE=0900000001' >&2; exit 1; }
	@$(COMPOSE) exec backend node dist/cli/reset-admin-password.js "$(PHONE)"

test-backend:
	@set -eu; repo_root=$$(pwd); \
	  trap 'cd "$$repo_root"; $(TEST_COMPOSE) --profile test stop postgres-test >/dev/null 2>&1 || true' EXIT; \
	  if [ ! -d backend/node_modules ]; then cd backend && npm ci --ignore-scripts && cd "$$repo_root"; fi; \
	  test_url=$$(node --env-file=$(TEST_ENV_FILE) -p 'process.env.TEST_DATABASE_URL || ""'); \
	  test -n "$$test_url" || { echo 'Missing TEST_DATABASE_URL.' >&2; exit 1; }; \
	  APP_ENV=$$(node --env-file=$(TEST_ENV_FILE) -p 'process.env.APP_ENV || ""'); export APP_ENV; \
	  CORS_ORIGINS=$$(node --env-file=$(TEST_ENV_FILE) -p 'process.env.CORS_ORIGINS || ""'); export CORS_ORIGINS; \
	  cd backend; \
	  DATABASE_URL="$$test_url" node ./node_modules/prisma/build/index.js generate; \
	  cd "$$repo_root"; \
	  $(TEST_COMPOSE) --profile test rm -sf postgres-test >/dev/null; \
	  $(TEST_COMPOSE) --profile test up -d postgres-test --wait; \
	  cd backend; \
	  node test/wait-for-db.mjs "$$test_url"; \
	  DATABASE_URL="$$test_url" node ./node_modules/prisma/build/index.js migrate deploy; \
	  TEST_DATABASE_URL="$$test_url" npm test

check:
	@set +e; result=0; summary=''; \
	  run_part() { label="$$1"; shift; echo "==> $$label"; "$$@"; code=$$?; \
	    if [ "$$code" -eq 0 ]; then summary="$$summary\nPASS $$label"; \
	    else summary="$$summary\nFAIL $$label (exit $$code)"; result=1; fi; }; \
	  run_part secrets gitleaks git --redact=100 .; \
	  run_part pub $(FLUTTER) pub get; \
	  run_part mobile bash -c 'cd apps/mobile; "$$1" analyze --no-fatal-infos; analyze=$$?; "$$1" test; tests=$$?; test $$analyze -eq 0 -a $$tests -eq 0' _ '$(FLUTTER)'; \
	  run_part admin bash -c 'cd apps/admin; "$$1" analyze --no-fatal-infos; analyze=$$?; "$$1" test; tests=$$?; test $$analyze -eq 0 -a $$tests -eq 0' _ '$(FLUTTER)'; \
	  run_part core bash -c 'cd packages/core; "$$1" analyze --no-fatal-infos; analyze=$$?; "$$1" test; tests=$$?; test $$analyze -eq 0 -a $$tests -eq 0' _ '$(FLUTTER)'; \
	  run_part backend bash -c 'make test-backend; tests=$$?; cd backend; npm run lint; lint=$$?; npm run build; build=$$?; test $$lint -eq 0 -a $$build -eq 0 -a $$tests -eq 0'; \
	  printf '\nCheck summary:%b\n' "$$summary"; exit $$result

# Bản cài thật (apk) và bản đo (apk-profile) của app nhân viên, trỏ tới máy chủ trong mạng nhà.
# Dùng: make apk HOST=192.168.1.10   (IP của máy chạy backend, xem: ipconfig getifaddr en0)
apk:
	@$(MAKE) --no-print-directory _apk MODE=release OUT=so-giao-hang.apk

apk-profile:
	@$(MAKE) --no-print-directory _apk MODE=profile OUT=so-giao-hang-profile.apk

_apk:
	@test -n "$(HOST)" || { echo 'Usage: make apk HOST=<IP máy chạy backend>' >&2; exit 1; }
	@cd apps/mobile && $(FLUTTER) build apk --$(MODE) --dart-define=API_BASE_URL=http://$(HOST):3000
	@cp apps/mobile/build/app/outputs/flutter-apk/app-$(MODE).apk "$(HOME)/Downloads/$(OUT)"
	@ls -lh "$(HOME)/Downloads/$(OUT)" | awk '{print "Đã chép " $$9 " (" $$5 ")"}'

# Đo độ mượt khi vuốt trên máy đang nối adb (bản đo, không nằm trong check). Mật khẩu đọc từ file, không in ra.
# Dùng: make perf HOST=<IP máy chạy backend> PHONE=<số nhân viên thử> PASSWORD_FILE=<file> [DEVICE=<adb id>]
perf:
	@test -n "$(HOST)" && test -n "$(PHONE)" && test -n "$(PASSWORD_FILE)" || { echo 'Usage: make perf HOST=<ip> PHONE=<số> PASSWORD_FILE=<file> [DEVICE=<id>]' >&2; exit 1; }
	@cd apps/mobile && mkdir -p build && $(FLUTTER) drive --profile --no-dds $(if $(DEVICE),-d $(DEVICE),) \
	  --driver=test_driver/integration_test.dart --target=integration_test/scroll_perf_test.dart \
	  --dart-define=API_BASE_URL=http://$(HOST):3000 --dart-define=PERF_PHONE=$(PHONE) \
	  --dart-define=PERF_PASSWORD="$$(cat "$(PASSWORD_FILE)")" > build/perf.log 2>&1 \
	  || { tail -20 build/perf.log; exit 1; }
	@node scripts/perf-summary.mjs apps/mobile/build/integration_response_data.json
