#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="${REPO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
TEMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEMP_ROOT"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_line() {
  local expected="$1"
  local file="$2"
  grep -Fx -- "$expected" "$file" || fail "missing '$expected' in $file"
}

FAKE_BIN="$TEMP_ROOT/bin"
mkdir -p "$FAKE_BIN"
cat > "$FAKE_BIN/pi" <<'EOF'
#!/usr/bin/env bash
{
  printf 'PI_ENV=%s\n' "${PI_ENV-<unset>}"
  printf 'PI_CLIENT=%s\n' "${PI_CLIENT-<unset>}"
  printf 'PI_PROJECT=%s\n' "${PI_PROJECT-<unset>}"
  for arg in "$@"; do
    printf 'ARG=%s\n' "$arg"
  done
} > "$PI_CAPTURE"
EOF
chmod +x "$FAKE_BIN/pi"

run_wrapper() {
  local wrapper="$1"
  local name="$2"
  shift 2
  local home="$TEMP_ROOT/home-$name"
  local capture="$TEMP_ROOT/capture-$name"
  mkdir -p "$home"
  HOME="$home" PATH="$FAKE_BIN:$PATH" PI_CAPTURE="$capture" \
    "$REPO_ROOT/.pi/agent/bin/$wrapper" "$@"
  printf '%s\n' "$capture"
}

personal_capture="$(run_wrapper pi-personal personal -c OIC -p beta-readiness -- --project forwarded --client forwarded)"
assert_line 'PI_ENV=personal' "$personal_capture"
assert_line 'PI_CLIENT=OIC' "$personal_capture"
assert_line 'PI_PROJECT=beta-readiness' "$personal_capture"
assert_line 'ARG=--project' "$personal_capture"
assert_line 'ARG=forwarded' "$personal_capture"
assert_line 'ARG=--client' "$personal_capture"

personal_default_capture="$(run_wrapper pi-personal personal-default)"
assert_line 'PI_ENV=personal' "$personal_default_capture"
assert_line 'PI_CLIENT=<unset>' "$personal_default_capture"
assert_line 'PI_PROJECT=<unset>' "$personal_default_capture"

work_capture="$(run_wrapper pi-work work-default)"
assert_line 'PI_ENV=work' "$work_capture"
assert_line 'PI_CLIENT=Cisco' "$work_capture"
assert_line 'PI_PROJECT=<unset>' "$work_capture"

work_long_capture="$(run_wrapper pi-work work-long --client PAEKMA01 --project medallia-compaction)"
assert_line 'PI_ENV=work' "$work_long_capture"
assert_line 'PI_CLIENT=PAEKMA01' "$work_long_capture"
assert_line 'PI_PROJECT=medallia-compaction' "$work_long_capture"

echo "Pi wrapper client/project tagging tests passed"
