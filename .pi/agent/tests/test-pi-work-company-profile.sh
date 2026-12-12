#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
launcher="$script_dir/../bin/pi-work"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

stub_bin="$tmp_dir/bin"
home_dir="$tmp_dir/home"
ai_eos_dir="$home_dir/.ai-eos"
mkdir -p "$stub_bin" "$home_dir/.pi/agent" "$ai_eos_dir/memory"
printf '%s\n' '{}' > "$home_dir/.pi/agent/settings.json"
for shared_file in AGENTS.md SOUL.md USER.md MEMORY.md; do
  printf '%s\n' "$shared_file" > "$ai_eos_dir/$shared_file"
done

cat > "$stub_bin/pi" <<'EOF'
#!/usr/bin/env bash
printf 'agent=%s\n' "$PI_CODING_AGENT_DIR"
printf 'env=%s\n' "$PI_ENV"
printf 'client=%s\n' "${PI_CLIENT-}"
for arg in "$@"; do
  printf 'arg=%s\n' "$arg"
done
EOF
chmod +x "$stub_bin/pi"

run_launcher() {
  HOME="$home_dir" PATH="$stub_bin:$PATH" "$launcher" "$@"
}

assert_contains() {
  local output="$1"
  local expected="$2"
  if [[ "$output" != *"$expected"* ]]; then
    printf 'Expected output to contain: %s\nActual output:\n%s\n' "$expected" "$output" >&2
    exit 1
  fi
}

output="$(run_launcher -- --hello 'hello world')"
assert_contains "$output" "agent=$home_dir/.pi-work"
assert_contains "$output" 'env=work'
assert_contains "$output" 'client=Cisco'
assert_contains "$output" 'arg=--hello'
assert_contains "$output" 'arg=hello world'

output="$(run_launcher --company PAEKMA01 -- --hello world)"
assert_contains "$output" "agent=$home_dir/.pi-work/companies/PAEKMA01"
assert_contains "$output" 'env=work'
assert_contains "$output" 'client=PAEKMA01'
assert_contains "$output" 'arg=--hello'
assert_contains "$output" 'arg=world'

for shared_file in AGENTS.md SOUL.md USER.md MEMORY.md memory settings.json; do
  if [[ ! -e "$home_dir/.pi-work/companies/PAEKMA01/$shared_file" ]]; then
    printf 'Missing shared link/file: %s\n' "$shared_file" >&2
    exit 1
  fi
done

if [[ "$(readlink "$home_dir/.pi-work/companies/PAEKMA01/AGENTS.md")" != "$ai_eos_dir/AGENTS.md" ]]; then
  printf 'AGENTS.md is not linked to the active AI-EOS root\n' >&2
  exit 1
fi

output="$(run_launcher --company PAEKMA01 --client RETIRE01 -- --check)"
assert_contains "$output" "agent=$home_dir/.pi-work/companies/PAEKMA01"
assert_contains "$output" 'client=RETIRE01'
assert_contains "$output" 'arg=--check'

if run_launcher --company '../escape' >/dev/null 2>&1; then
  printf 'Invalid company name was accepted\n' >&2
  exit 1
fi

printf 'test-pi-work-company-profile: PASS\n'
