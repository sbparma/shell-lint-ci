#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd -- "$script_dir/.." && pwd)"
runner="$repo_root/bin/lint-shell"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

pass=0
fail=0

record_pass() {
  pass=$((pass + 1))
  printf 'ok - %s\n' "$1"
}

record_fail() {
  fail=$((fail + 1))
  printf 'not ok - %s\n' "$1" >&2
}

expect_ok() {
  local label="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    record_pass "$label"
  else
    record_fail "$label"
  fi
}

expect_fail() {
  local label="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    record_fail "$label"
  else
    record_pass "$label"
  fi
}

good="$tmp/good.sh"
cat >"$good" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf 'ok\n'
SH

bad="$tmp/bad.sh"
cat >"$bad" <<'SH'
#!/usr/bin/env bash
if then
  printf 'broken\n'
fi
SH

expect_ok "accepts a valid script" "$runner" --no-shellcheck "$good"
expect_fail "rejects a syntax error" "$runner" --no-shellcheck "$bad"
expect_fail "rejects a missing path" "$runner" --no-shellcheck "$tmp/nope.sh"

if ((fail > 0)); then
  printf '%d passed, %d failed\n' "$pass" "$fail" >&2
  exit 1
fi

printf '%d passed\n' "$pass"
