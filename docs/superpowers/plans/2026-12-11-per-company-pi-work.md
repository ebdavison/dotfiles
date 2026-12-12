# Per-Company pi-work Profiles Implementation Plan

**Goal:** Add explicit per-company Pi agent directories to `pi-work` without changing the existing default work profile.

**Architecture:** Keep `~/.pi-work` as the default profile. When `--company CODE` is supplied, use `~/.pi-work/companies/CODE` as `PI_CODING_AGENT_DIR`; link the shared AI-EOS context and settings into that directory. Preserve `--client` as an explicit metadata override.

**Tech Stack:** Bash launcher, POSIX shell assertions, Pi agent-directory environment variable.

**Spec:** User-approved recommendation from the preceding conversation.

## Global Constraints

- Existing `pi-work` invocations without `--company` must retain current behavior.
- Company/profile names must not permit path traversal.
- Credentials must remain in the selected profile's `auth.json`; no credentials are copied.
- Shared AI-EOS files remain linked from `$HOME/.ai-eos`, and shared settings remain linked from `$HOME/.pi/agent/settings.json`.
- Existing standalone launcher is outside version control; preserve a timestamped backup before editing.

## Review Focus

- Default invocation still uses `~/.pi-work`.
- Company invocation uses a distinct agent directory and defaults `PI_CLIENT` to the company code.
- Explicit `--client` overrides the company-derived client metadata.
- Invalid company names are rejected before Pi starts.
- Existing arguments after `--` pass through unchanged.

### Task 1: Add launcher behavior tests

- [x] Write a temporary-home test that stubs `pi`, invokes the real launcher, and asserts default and company environment behavior.
- [x] Run the test and confirm the company case fails because the option is not yet implemented.

### Task 2: Implement company profile selection

- [x] Add `--company` parsing and safe-name validation to `/home/edavison/.pi/agent/bin/pi-work`.
- [x] Use the active `$HOME/.ai-eos` root for shared context links.
- [x] Select `~/.pi-work/companies/<company>` only when requested.
- [x] Default `PI_CLIENT` to the company code unless `--client` is explicit.
- [x] Run the launcher tests and confirm they pass.

### Task 3: Verify compatibility

- [x] Run shell syntax validation.
- [x] Run default and company smoke tests.
- [x] Confirm no credential files were copied or modified.
