# Pi Session Client and Project Tagging Design

## Intent

Allow `pi-personal` and `pi-work` to accept independent client and logical project values, and ensure AI-EOS checkpoint records retain both values reliably.

## Goals

- Support `--client CLIENT` and `--project PROJECT` in both Pi wrappers.
- Preserve `Repo:` for the actual repository path and add `Project:` for the logical workstream.
- Derive default `Tag` from `PI_ENV` (`Personal` or `Work`).
- Default missing checkpoint client/project values from `PI_CLIENT` and `PI_PROJECT`.
- Make wrapper parsing stop at `--` so Pi arguments are passed through unchanged.
- Add focused tests and update relevant usage documentation.

## Non-goals

- Changing Pi's native session JSONL format.
- Inferring logical project names from repository paths.
- Reclassifying historical memory entries.
- Changing explicit checkpoint metadata supplied by the agent.

## Approaches

1. Wrapper-only environment variables: rejected because checkpoint tagging would remain prompt-dependent.
2. Checkpoint-centric defaults: selected because the AI-EOS checkpoint tool is the single durable-memory seam; wrappers provide metadata and the extension normalizes it once.
3. Native Pi session metadata: rejected because it depends on Pi internals and would not update AI-EOS checkpoint records.

## Design

The shared wrapper implementation will parse `--client`/`-c` and `--project`/`-p`, retain existing work-client default behavior (`Cisco`), and export `PI_CLIENT`/`PI_PROJECT` when values are present. Personal sessions may now specify a client. `--` terminates wrapper-option parsing.

The AI-EOS extension will add an optional `project` checkpoint field and render `Project:` between `Client:` and `Repo:`. Before writing, it will normalize missing metadata from the environment: `PI_ENV` to `Tag`, `PI_CLIENT` to `Client`, and `PI_PROJECT` to `Project`. Explicit tool values remain authoritative. The injected prompt will display the active defaults so the agent can classify work correctly.

Tests will cover wrapper parsing/defaults/pass-through and checkpoint rendering/default enrichment. Documentation will show both-profile examples.
