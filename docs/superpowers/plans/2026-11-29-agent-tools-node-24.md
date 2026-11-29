# Agent Tool Installer Node.js 24 Support Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Allow `install-agent-tools` to use functional Node.js 22.x or 24.x installations so npm-backed tools can be installed on the remote host.

**Architecture:** Keep the existing Bash installer and test harness. Replace the exact-22 readiness predicate with an explicit supported-major check for Node.js 22 or 24, while retaining the existing NodeSource 22 bootstrap for hosts without a supported runtime. Add regression coverage for Node.js 24 and update user-facing wording without changing npm package selection or Pi profile reconciliation.

**Tech Stack:** Bash, shell test harness, dnf/NodeSource bootstrap.

**Spec:** `docs/superpowers/specs/2026-11-29-agent-tools-node-24-design.md`

## Global Constraints

- Accept Node.js 22.x and 24.x only.
- Require both `node` and `npm`, and require `npm --version` to succeed.
- Keep the NodeSource 22 fallback unchanged.
- Do not change npm package names, npm prefix behavior, or Pi profile behavior.
- Do not modify the unrelated zoxide shell-startup configuration.

## Review Focus

- Node.js `v24.18.0` with working npm must install npm-backed tools and reconcile Pi profiles; covered by Task 1.
- Node.js 22 behavior must remain supported; covered by existing installer tests updated in Task 2.
- Node.js 20 must remain out of policy and continue through the repair prompt; covered by existing `test_replaces_outdated_node_before_agent_tool_checks`.
- A missing or failing npm must remain unsupported even when Node is a supported major; covered by existing `test_failed_npm_validation_skips_npm_tools_but_offers_herdr`.
- A host with no supported runtime must retain the NodeSource 22 installation path; covered by existing installation tests.

---

### Task 1: Add the Node.js 24 regression test

**Files:**
- Modify: `tests/test_install_agent_tools.sh` near the existing Node.js policy tests

**Interfaces:**
- Consumes: Current fake Node/npm/package-manager harness and `run_installer` helper.
- Produces: A failing regression test proving that Node.js `v24.18.0` should reach npm-backed installation.

- [ ] **Step 1: Write the failing test**

Add `test_accepts_nodejs_24_and_installs_npm_backed_tools` that:

- calls `setup_repo`;
- replaces the fake Node version with `v24.18.0`;
- runs the installer with input `y`, `n`, `y`, `y`, `y` for Pi, Herdr, Obsidian Headless, Codex, and Claude prompts;
- asserts the tool log contains npm installs for Pi, Obsidian Headless, Codex, and Claude;
- asserts Pi profile reconciliation occurred for both personal and work profiles;
- cleans up through the existing trap pattern.

- [ ] **Step 2: Run the new test to verify it fails for the expected reason**

Run from the repository root:

```bash
cd /home/edavison/repos/dotfiles
bash tests/test_install_agent_tools.sh
```

Expected: the new Node.js 24 test fails because the current readiness check accepts only `v22.x`, so the installer skips npm-backed tools.

### Task 2: Implement supported Node.js 22/24 detection and wording

**Files:**
- Modify: `bin/install-agent-tools` in the Node.js readiness, setup, agent-tool, and Pi-reconciliation functions
- Modify: `tests/test_install_agent_tools.sh` expected messages and test registration

**Interfaces:**
- Consumes: The failing Node.js 24 regression test from Task 1.
- Produces: `nodejs_supported` as the internal readiness predicate, accepting Node.js 22.x or 24.x while requiring functional npm.

- [ ] **Step 1: Rename and update the readiness predicate**

Replace `nodejs_22_ready` with `nodejs_supported`. Keep the existing command and npm checks, then accept only versions matching major `22` or `24`. Preserve the existing exact-version validation style; do not add a new version-parsing dependency.

- [ ] **Step 2: Update callers and user-facing wording**

Rename the setup helper to reflect supported Node.js rather than only Node.js 22, update all callers, and change messages/prompts that describe the accepted runtime to `Node.js 22.x or 24.x` or `supported Node.js` as appropriate. Keep the NodeSource setup URL and installation command on the existing 22.x fallback path.

- [ ] **Step 3: Update existing test expectations and register the new test**

Update assertions that currently require obsolete `Node.js 22.x ...` wording, then add the new test to the test runner in execution order near the other Node.js policy tests.

- [ ] **Step 4: Run the focused test suite**

Run:

```bash
cd /home/edavison/repos/dotfiles
bash tests/test_install_agent_tools.sh
```

Expected: all installer tests pass, including Node.js 22, Node.js 24, out-of-policy Node.js 20, failed npm, and fallback installation cases.

- [ ] **Step 5: Run shell syntax and diff checks**

Run:

```bash
bash -n bin/install-agent-tools tests/test_install_agent_tools.sh
git diff --check
```

Expected: both commands succeed with no whitespace errors.

- [ ] **Step 6: Commit the focused change**

```bash
git add bin/install-agent-tools tests/test_install_agent_tools.sh docs/superpowers/specs/2026-11-29-agent-tools-node-24-design.md docs/superpowers/plans/2026-11-29-agent-tools-node-24.md
git commit -m "feat: accept Node.js 24 for agent tools"
```

Do not stage the unrelated existing worktree files.
