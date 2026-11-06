COMPOSE = docker compose --env-file backend/.env -f backend/docker-compose.yml
TEST_ENV_FILE = $(if $(wildcard backend/.env),backend/.env,backend/.env.example)
TEST_COMPOSE = docker compose --env-file $(TEST_ENV_FILE) -f backend/docker-compose.yml

.PHONY: up down seed test-backend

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
	@$(COMPOSE) exec backend node dist/prisma/seed.js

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
	  DATABASE_URL="$$test_url" node ./node_modules/prisma/build/index.js migrate deploy; \
	  TEST_DATABASE_URL="$$test_url" npm test
