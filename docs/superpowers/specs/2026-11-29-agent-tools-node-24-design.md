# Agent Tool Installer: Accept Node.js 24

## Intent

Allow `install-agent-tools` to use an already-installed, functional Node.js 24 runtime while preserving support for Node.js 22. This enables npm-backed tools such as Pi and Obsidian Headless on hosts where Node 24 is installed and avoids unnecessary downgrades.

## Goals

- Treat Node.js 22.x and 24.x as supported when npm is present and functional.
- Install npm-backed agent tools when the host reports Node.js 24.x.
- Preserve the existing NodeSource 22 bootstrap for hosts with no usable Node.js installation.
- Add regression coverage for Node.js 24 acceptance.
- Use accurate user-facing wording that does not imply Node.js 24 is invalid.

## Non-goals

- Do not change the system Node.js package or downgrade/upgrade existing installations.
- Do not broaden support to arbitrary future Node.js majors.
- Do not change the separate zoxide shell-startup issue.
- Do not alter npm package selection or Pi profile behavior.

## Approaches considered

1. Accept Node.js 22.x and 24.x — chosen. Minimal, explicit compatibility expansion that supports this host while retaining the existing baseline.
2. Require Node.js 24.x only — rejected because it would unnecessarily force changes on working Node.js 22 hosts.
3. Keep requiring Node.js 22.x — rejected because it requires an unnecessary downgrade on this host.

## Design

Rename the readiness predicate to represent supported Node.js versions rather than only Node.js 22. Require both `node` and `npm`, verify npm executes, and accept only semantic versions with major 22 or 24. Update related status and prompt text to refer to supported Node.js where the message applies to both majors. Keep the NodeSource 22 installation fallback unchanged for hosts without a usable supported runtime.

Add a test that starts with fake Node.js `v24.18.0`, verifies npm-backed tools are offered/installed, and verifies Pi profile reconciliation still runs. Preserve existing Node.js 22 and out-of-policy tests.

## Verification

- Run the focused installer test suite from the dotfiles repository root.
- Run the complete repository test suite if available.
- Inspect the final diff for unrelated changes and shell syntax errors.
