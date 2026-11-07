#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo_root"
export COMPOSE_PROJECT_NAME="phase0_startup_test_$$"

temp_dir="$(mktemp -d)"
had_env=0
if [[ -f backend/.env ]]; then
  cp backend/.env "$temp_dir/original.env"
  had_env=1
fi

cleanup() {
  if [[ -f backend/.env ]]; then
    docker compose --env-file backend/.env -f backend/docker-compose.yml down -v --remove-orphans >/dev/null 2>&1 || true
  fi
  if [[ "$had_env" -eq 1 ]]; then
    cp "$temp_dir/original.env" backend/.env
  else
    rm -f backend/.env
  fi
  rm -rf backend/prisma/migrations/99999999999999_invalid_startup_test
  if [[ -n "${port_pid:-}" ]]; then
    kill "$port_pid" 2>/dev/null || true
  fi
  rm -rf "$temp_dir"
}
trap cleanup EXIT

# A missing environment file must fail with a useful message.
rm -f backend/.env
if make up >"$temp_dir/missing.log" 2>&1; then
  echo 'FAIL: make up succeeded without backend/.env' >&2
  exit 1
fi
if ! grep -q 'backend/.env' "$temp_dir/missing.log"; then
  echo 'FAIL: missing environment error did not name backend/.env' >&2
  cat "$temp_dir/missing.log" >&2
  exit 1
fi
echo 'PASS: missing backend/.env is reported'

if [[ "$had_env" -eq 1 ]]; then
  cp "$temp_dir/original.env" backend/.env
else
  cp backend/.env.example backend/.env
fi
host_port="$(node --env-file=backend/.env -p 'process.env.HOST_PORT || "3000"')"

make up >"$temp_dir/healthy.log" 2>&1 || {
  cat "$temp_dir/healthy.log" >&2
  exit 1
}
curl --silent --max-time 3 "http://localhost:${host_port}/" >"$temp_dir/root-response"
echo 'PASS: healthy stack starts'

# Chạy bằng Docker thì /health vẫn công khai, còn chức năng khác phải yêu cầu đăng nhập.
health_status="$(curl --silent --max-time 3 -o /dev/null -w '%{http_code}' "http://localhost:${host_port}/health")"
me_status="$(curl --silent --max-time 3 -o /dev/null -w '%{http_code}' "http://localhost:${host_port}/me")"
if [[ "$health_status" != 200 || "$me_status" != 401 ]]; then
  echo "FAIL: expected /health 200 and /me 401, got ${health_status} and ${me_status}" >&2
  exit 1
fi
echo 'PASS: /health is public and /me requires a session'
backend_id="$(docker compose --env-file backend/.env -f backend/docker-compose.yml ps -q backend)"
python3 - "$backend_id" <<'PY'
import subprocess
import sys
import time

started = time.monotonic()
subprocess.run(['docker', 'stop', '--time', '4', sys.argv[1]],
               check=True, stdout=subprocess.DEVNULL, timeout=6)
elapsed = time.monotonic() - started
exit_code = subprocess.check_output(
    ['docker', 'inspect', '-f', '{{.State.ExitCode}}', sys.argv[1]],
    text=True).strip()
if elapsed >= 5 or exit_code != '0':
    raise SystemExit(f'FAIL: backend shutdown took {elapsed:.2f}s, exit code {exit_code}')
print(f'PASS: backend stopped gracefully in {elapsed:.2f}s with exit code 0')
PY
docker compose --env-file backend/.env -f backend/docker-compose.yml down -v >/dev/null

# A broken migration must stop the backend before it can accept requests.
mkdir -p backend/prisma/migrations/99999999999999_invalid_startup_test
printf 'THIS IS NOT SQL;\n' >backend/prisma/migrations/99999999999999_invalid_startup_test/migration.sql
if make up >"$temp_dir/migration.log" 2>&1; then
  echo 'FAIL: make up succeeded with a broken migration' >&2
  exit 1
fi
container_id="$(docker compose --env-file backend/.env -f backend/docker-compose.yml ps -aq backend)"
if [[ -z "$container_id" || "$(docker inspect -f '{{.State.ExitCode}}' "$container_id")" -eq 0 ]]; then
  echo 'FAIL: backend did not exit with an error after migration failure' >&2
  exit 1
fi
if curl --silent --max-time 3 "http://localhost:${host_port}/" >/dev/null; then
  echo 'FAIL: backend accepted connections after migration failure' >&2
  exit 1
fi
echo 'PASS: broken migration stops backend'
docker compose --env-file backend/.env -f backend/docker-compose.yml down -v >/dev/null
rm -rf backend/prisma/migrations/99999999999999_invalid_startup_test

# A busy port must be reported promptly.
python3 -m http.server "$host_port" >"$temp_dir/port.log" 2>&1 &
port_pid=$!
sleep 1
python3 - "$temp_dir/busy.log" "$host_port" <<'PY'
import subprocess
import sys

try:
    result = subprocess.run(['make', 'up'], stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, timeout=30)
except subprocess.TimeoutExpired:
    raise SystemExit(f'FAIL: make up hung while port {sys.argv[2]} was occupied')
with open(sys.argv[1], 'w') as output:
    output.write(result.stdout)
if result.returncode == 0 or sys.argv[2] not in result.stdout:
    raise SystemExit('FAIL: busy port was not reported clearly')
PY
echo "PASS: occupied port ${host_port} is reported promptly"
