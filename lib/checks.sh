# shellcheck shell=bash

SHELLCHECK_SEVERITY="${SHELLCHECK_SEVERITY:-error}"
DISCOVER_SHEBANG="${DISCOVER_SHEBANG:-1}"

discover_shell_files() {
  local root="$1"
  local file
  local first_line

  while IFS= read -r -d '' file; do
    case "$file" in
      */.git/*|*/node_modules/*|*/vendor/*) continue ;;
    esac
    case "$file" in
      *.sh|*.bash)
        printf '%s\n' "$file"
        continue
        ;;
    esac
    if [[ "${DISCOVER_SHEBANG:-1}" != "1" ]]; then
      continue
    fi
    first_line="$(head -n 1 "$file" 2>/dev/null || true)"
    case "$first_line" in
      '#!'*bash*|'#!'*sh*) printf '%s\n' "$file" ;;
    esac
  done < <(find "$root" -type f -print0 2>/dev/null)
}

syntax_check() {
  local file="$1"
  if [[ ! -f "$file" ]]; then
    printf 'missing file: %s\n' "$file" >&2
    return 1
  fi
  if bash -n "$file" 2>/dev/null; then
    return 0
  fi
  if sh -n "$file" 2>/dev/null; then
    return 0
  fi
  printf 'syntax error: %s\n' "$file" >&2
  return 1
}

shellcheck_check() {
  local file="$1"
  local severity="${SHELLCHECK_SEVERITY:-error}"
  if shellcheck -S "$severity" "$file"; then
    return 0
  fi
  printf 'shellcheck failed: %s\n' "$file" >&2
  return 1
}

load_config() {
  local file="$1"
  local output
  if ! command -v python3 >/dev/null 2>&1; then
    return 0
  fi
  output="$(python3 - "$file" <<'PY'
import json
import sys

path = sys.argv[1]
try:
    with open(path, encoding='utf-8') as handle:
        data = json.load(handle)
except Exception:
    sys.exit(0)

if not isinstance(data, dict):
    sys.exit(0)

severity = data.get('shellcheck_severity', 'error')
if severity not in {'error', 'warning', 'info', 'style'}:
    severity = 'error'
print(f'SHELLCHECK_SEVERITY={severity}')
discover = data.get('discover_shebang', True)
print(f'DISCOVER_SHEBANG={1 if discover else 0}')
PY
)" || return 0

  while IFS='=' read -r key value; do
    case "$key" in
      SHELLCHECK_SEVERITY) SHELLCHECK_SEVERITY="$value" ;;
      DISCOVER_SHEBANG) DISCOVER_SHEBANG="$value" ;;
    esac
  done <<< "$output"
}
