# Pi Session Client and Project Tagging Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add independent client/project options to the Pi wrappers and make AI-EOS checkpoints automatically retain the session tag, client, and project.

**Architecture:** Keep the shell wrappers responsible only for parsing and exporting session metadata. Make the AI-EOS extension the single normalization seam for checkpoint defaults, preserving explicit tool values and enriching only missing fields. Keep repository identity in `Repo:` and logical workstream identity in `Project:`.

**Tech Stack:** Bash, TypeScript, Node.js built-in test runner, Markdown.

**Spec:** `docs/superpowers/specs/2026-12-05-pi-session-client-project-tagging-design.md`

## Global Constraints

- Support `--client CLIENT`/`-c` and `--project PROJECT`/`-p` in `pi-personal` and `pi-work`.
- `PI_ENV=personal` maps to `Tag: Personal`; `PI_ENV=work` maps to `Tag: Work`.
- Explicit checkpoint metadata remains authoritative over environment defaults.
- `Repo:` continues to represent the actual repository path; `Project:` represents the logical workstream.
- `--` terminates wrapper-option parsing and all following arguments pass through to Pi.
- Do not modify historical memory entries or Pi's native session JSONL format.

## Review Focus

- A value after `--` must not be consumed as a wrapper option; test wrapper pass-through in the wrapper contract test.
- `pi-personal --client X` must export X while a personal session without `--client` must not inherit the work default; test personal/work defaults separately.
- Explicit `tag`, `client`, and `project` values must survive normalization; test each override in the checkpoint normalization test.
- Unknown or missing `PI_ENV` must retain the existing Personal fallback; test the fallback.
- Empty environment values must not render blank metadata lines; test empty `PI_CLIENT`/`PI_PROJECT` handling.

---

### Task 1: Add testable checkpoint metadata normalization

**Files:**
- Modify: `.pi/agent/extensions/ai-eos-context.ts` (`MemoryCheckpointInput`, `renderMemoryCheckpoint`, checkpoint tool execution)
- Test: `.pi/agent/tests/test-ai-eos-checkpointing.mjs`

**Interfaces:**
- Produces `normalizeMemoryCheckpoint(input, environment)` as an exported pure helper used by the checkpoint tool and tests.
- `environment` is an object containing optional `PI_ENV`, `PI_CLIENT`, and `PI_PROJECT` values; the helper returns checkpoint data with explicit non-empty fields preserved and missing values filled from the environment.

- [ ] **Step 1: Add failing source-contract tests**
  - Assert the extension defines a project checkpoint field and renders `Project:`.
  - Assert the extension defines normalization using `PI_ENV`, `PI_CLIENT`, and `PI_PROJECT`.
  - If Node 22 type stripping is available for the extension, import the helper and assert: work maps to `Work`, personal maps to `Personal`, unknown/empty environment falls back to `Personal`, explicit fields win, and empty environment values do not create blank client/project fields. Otherwise keep these as source-contract assertions and document the runtime limitation.

- [ ] **Step 2: Run the focused test and verify it fails**

  Run: `node .pi/agent/tests/test-ai-eos-checkpointing.mjs`

  Expected: FAIL because project/default-normalization behavior is not present.

- [ ] **Step 3: Implement normalization and rendering**
  - Make `project` optional on checkpoint input.
  - Add `normalizeMemoryCheckpoint` with the environment mapping above.
  - Keep `renderMemoryCheckpoint` output order as `Tag`, `Client`, `Project`, `Repo`, `Branch`, then task/context fields.
  - Normalize tool parameters before calling `appendMemoryCheckpoint`; do not overwrite explicit values.
  - Update the tool schema so `tag` is optional at the interface level while `title`, `task`, and `context` remain required.
  - Add active session metadata to the injected prompt so the model can see the defaults.

- [ ] **Step 4: Run the focused checkpoint test and verify it passes**

  Run: `node .pi/agent/tests/test-ai-eos-checkpointing.mjs`

  Expected: PASS.

### Task 2: Extend all Pi wrappers with client/project parsing

**Files:**
- Modify: `.pi/agent/bin/pi-env`
- Modify: `.pi/agent/bin/pi-personal`
- Modify: `.pi/agent/bin/pi-work`
- Test: `tests/test_pi_wrapper_tags.sh`

**Interfaces:**
- Wrapper options: `-c|--client VALUE`, `-p|--project VALUE`, and `--`.
- Environment outputs: `PI_ENV`, optional `PI_CLIENT`, and optional `PI_PROJECT`.
- Existing `pi-work` fallback remains `PI_CLIENT=Cisco` when no explicit/inherited client is provided.

- [ ] **Step 1: Add failing wrapper behavior tests**
  - Run each wrapper against a fake `pi` executable and temporary `HOME`.
  - Assert `--client` and `--project` reach the child environment as `PI_CLIENT` and `PI_PROJECT`.
  - Assert personal explicit client works, personal no-client does not get Cisco, and work no-client gets Cisco.
  - Assert arguments after `--` reach fake Pi unchanged, including values that look like wrapper options.

- [ ] **Step 2: Run the wrapper behavior test and verify it fails**

  Run: `bash tests/test_pi_wrapper_tags.sh`

  Expected: FAIL because project parsing and pass-through behavior are not present.

- [ ] **Step 3: Implement wrapper parsing and exports**
  - Add `project_arg` and parse `-p|--project` with the same missing-value error style as client.
  - Stop parsing at `--` and append the remaining arguments unchanged.
  - Export `PI_PROJECT` when the explicit project or inherited `PI_PROJECT` is non-empty; otherwise unset it to prevent stale metadata.
  - For work, preserve explicit client > inherited `PI_CLIENT` > `Cisco` precedence.
  - For personal, export `PI_CLIENT` only when `--client` or an explicitly usable inherited value is provided; otherwise unset it.
  - Keep the three wrappers behaviorally identical except for their launcher-name dispatch.

- [ ] **Step 4: Run shell syntax and wrapper tests**

  Run: `bash -n .pi/agent/bin/pi-env .pi/agent/bin/pi-personal .pi/agent/bin/pi-work && bash tests/test_pi_wrapper_tags.sh`

  Expected: syntax and wrapper behavior tests pass.

### Task 3: Document the public wrapper interface

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Add concise usage examples**
  - Document independent client/project values for both profiles.
  - Document the meaning of `Project:` versus `Repo:` in AI-EOS checkpoints.
  - Document `--` as the wrapper parsing terminator.

- [ ] **Step 2: Read back the documentation and run Markdown whitespace validation**

  Run: `git diff --check`

  Expected: no whitespace errors.

### Task 4: Run the merged verification set

**Files:**
- Test only: existing modified files from Tasks 1–3.

- [ ] **Step 1: Run focused tests**

  Run: `node .pi/agent/tests/test-ai-eos-checkpointing.mjs && bash -n .pi/agent/bin/pi-env .pi/agent/bin/pi-personal .pi/agent/bin/pi-work && bash tests/test_pi_wrapper_tags.sh && bash tests/test_pi_wrapper_content.sh`

  Expected: new focused checks pass; record the known status of the existing wrapper-content contract separately if its unrelated baseline assertions remain out of sync.

- [ ] **Step 2: Run the repository Pi sync tests**

  Run: `bash tests/test_pi_files_sync.sh && bash tests/test_pi_settings_portability.sh`

  Expected: managed-file pull/deploy behavior and settings portability remain passing.

- [ ] **Step 3: Inspect the final diff and status**

  Run: `git diff --check && git status --short && git diff --stat`

  Expected: only the approved design, plan, wrapper, extension, test, and documentation changes are attributable to this task; pre-existing dirty files remain untouched.
