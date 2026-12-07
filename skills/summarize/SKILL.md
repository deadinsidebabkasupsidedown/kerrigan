---
description: Rebuilds docs/README.md, the documentation navigation head-file, from what's actually on disk. Use when the user wants the docs made navigable again, or after a research run adds a new file.
user-invocable: true
argument-hint: ""
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Rebuilds `docs/README.md` — the single navigation head-file over the whole documentation set —
from what's actually on disk. This is what keeps `/kerrigan:research`'s growing output (and
`docs/design`, `docs/api`, `docs/architecture.md`, etc.) findable without hand-maintaining a
second index per directory.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. Enumerate the doc tree: `docs/vision/*.md`, `docs/adr/*.md`, `docs/research/*.md`,
   `docs/design/*.md`, `docs/api/*.md`, plus `docs/architecture.md`, `docs/ROADMAP.md`,
   `docs/PROJECT_ANALYSIS.md`, `docs/mcp-setup.md` (written by `/kerrigan:mcp`, if present), and
   (outside `docs/`) `PROJECT_PLAN.md` and this plugin's `BACKLOG.md`.
2. `docs/vision/README.md` and `docs/adr/README.md` already curate their own descriptions — reuse
   those tables verbatim rather than re-summarizing from scratch (avoids drift between two
   descriptions of the same doc). For `docs/research/` and `docs/design/`, which have no index of
   their own, pull the title and `**Статус:**` line mechanically via `Bash`/`Grep` (e.g. `head -1
   <file>` for the title, `grep -m1 '^\*\*Статус:\*\*' <file>` for status) — never the `Read` tool,
   which loads the whole file just to extract two lines that can run tens of KB past what's needed.
3. Write/overwrite `docs/README.md`: a short intro, then one section per area (Vision / ADRs /
   Research / Design / API / Architecture & Roadmap), each a compact table or link list with a
   one-line description sourced from what's actually present — not padded, not aspirational, and
   nothing invented for a file whose header doesn't say what it's for (flag those instead of
   guessing).
4. Report tersely: how many docs got indexed, and anything conspicuously empty (e.g. an area with
   zero files, or a file with no usable header). Don't go hunting beyond what's already visible in
   headers to explain gaps — just flag them.

Natural trigger points: after a `research` run adds a new file, or whenever the user asks for it
directly. Not on a schedule — same reasoning as the backlog review cadence note
(`${CLAUDE_PLUGIN_ROOT}/reference/backlog-format.md`).
