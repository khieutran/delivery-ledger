#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo_root"

probe=''
log_dir=$(mktemp -d "${TMPDIR:-/tmp}/phase0-test-check.XXXXXX")
cleanup() {
  if [[ -n "$probe" ]]; then rm -f -- "$probe"; fi
  rm -rf -- "$log_dir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

for part in mobile admin core backend; do
  case "$part" in
    mobile|admin) probe="apps/$part/test/phase0_check_probe_test.dart" ;;
    core) probe="packages/core/test/phase0_check_probe_test.dart" ;;
    backend) probe="backend/test/phase0_check_probe.spec.ts" ;;
  esac
  if [[ -e "$probe" ]]; then
    echo "Refusing to replace existing $probe" >&2
    exit 1
  fi
  if [[ "$part" == backend ]]; then
    cat > "$probe" <<'EOF'
describe('phase0 check probe', () => {
  it('fails intentionally', () => expect(1).toBe(2));
});
EOF
  else
    cat > "$probe" <<'EOF'
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('phase0 check probe fails intentionally', () => expect(1, 2));
}
EOF
  fi

  result=0
  make check > "$log_dir/$part.log" 2>&1 || result=$?
  if [[ "$result" -eq 0 ]]; then
    echo "FAIL $part: make check passed despite a failing test" >&2
    tail -n 30 "$log_dir/$part.log" >&2
    exit 1
  fi
  if ! grep -Eq "FAIL[[:space:]]+$part([[:space:]]|$)" "$log_dir/$part.log"; then
    echo "FAIL $part: make check did not identify the failed package" >&2
    tail -n 30 "$log_dir/$part.log" >&2
    exit 1
  fi
  echo "PASS $part: make check exited $result and identified the package"
  rm -- "$probe"
  probe=''
done
