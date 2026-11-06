COMPOSE = docker compose --env-file backend/.env -f backend/docker-compose.yml

.PHONY: up down seed

up:
	@test -f backend/.env || { echo 'Missing backend/.env; copy backend/.env.example first.' >&2; exit 1; }
	@if lsof -nP -iTCP:3000 -sTCP:LISTEN >/dev/null 2>&1 && \
	   test -z "$$($(COMPOSE) ps -q --status running backend)"; then \
	  echo 'Port 3000 is already in use.' >&2; exit 1; \
	fi
	@$(COMPOSE) up -d --build --wait

down:
	@test -f backend/.env || { echo 'Missing backend/.env; copy backend/.env.example first.' >&2; exit 1; }
	@$(COMPOSE) down

seed:
	@test -f backend/.env || { echo 'Missing backend/.env; copy backend/.env.example first.' >&2; exit 1; }
	@$(COMPOSE) exec backend node dist/prisma/seed.js
