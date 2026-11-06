COMPOSE = docker compose --env-file backend/.env -f backend/docker-compose.yml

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
	@test -f backend/.env || { echo 'Missing backend/.env; copy backend/.env.example first.' >&2; exit 1; }
	@set -eu; repo_root=$$(pwd); \
	  trap 'cd "$$repo_root"; $(COMPOSE) --profile test stop postgres-test >/dev/null 2>&1 || true' EXIT; \
	  $(COMPOSE) --profile test rm -sf postgres-test >/dev/null; \
	  $(COMPOSE) --profile test up -d postgres-test --wait; \
	  test_url=$$(node --env-file=backend/.env -p 'process.env.TEST_DATABASE_URL || ""'); \
	  test -n "$$test_url" || { echo 'Missing TEST_DATABASE_URL.' >&2; exit 1; }; \
	  cd backend; \
	  DATABASE_URL="$$test_url" node --env-file=.env ./node_modules/prisma/build/index.js migrate deploy; \
	  npm test
