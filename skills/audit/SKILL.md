---
description: General audit of BACKLOG.md — finds weak/strong points, fixes ordering, flags content gaps, and splits every item into agent-doable vs operator-only. Use when the user wants the backlog reviewed/reorganized, or periodically to keep it honest.
user-invocable: true
argument-hint: ""
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

**Kanban only.** If `kerrigan-config-check.sh workflow` says `plain` (`${CLAUDE_PLUGIN_ROOT}/reference/modes.md`), say kanban is off and offer to turn it on via `/kerrigan:config`; stop unless the user says to go ahead.

A general audit of `BACKLOG.md`: finds weak/strong points, fixes ordering, flags content gaps,
and splits every item into agent-doable vs operator-only. Rewrites the file in place; the chat
reply is a terse summary, not the full analysis.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Assemble the payload cheaply before dispatching anything.** Full re-reads on every audit are
   the expensive default — most of what changed since the *last* audit is nothing, so send only
   what could plausibly have changed:
   - `BACKLOG.md` in full — it's the artifact being edited, always needed whole.
   - `PROJECT_PLAN.md`'s `## Next` section only (not the whole file).
   - For `docs/ROADMAP.md`: if `${CLAUDE_PLUGIN_ROOT}/.last_audit_sha` exists, `git diff
     <that-sha>..HEAD -- docs/ROADMAP.md` — the delta only. First run (no marker yet), send the
     full file.
   - For `docs/vision/*.md` and `docs/adr/*.md`: **headers only**, not full bodies — for each file,
     just the block up to and including its `**Смежные:**`/`---` line (title, `**Дата:**`,
     `**Статус:**`, `**Vision:**`, `**Смежные:**`). That's enough to judge staleness/contradiction
     without paying for the full doc; if the audit genuinely needs a specific doc's body (a
     content-gap check that the header can't resolve), read that one file in full, not the set.
   Dispatch `product-manager` (foreground) with that assembled payload. Ask it to assess every
   `NOW`/`BLOCKED`/`SPEC` item for:
   - **Strength**: well-scoped and actionable as written, or vague/underspecified?
   - **Ordering**: does it silently depend on another backlog item, an ADR that doesn't exist yet,
     or a decision that hasn't been made — without saying so on the line?
   - **Content gaps**: missing ADR, missing product/business vision, contradicts a stated
     non-goal, duplicates another item, or is stale (already shipped/superseded — flag for
     removal, this is a backlog not a changelog).
   - **Agentic vs operator** (see tag format below): can an AI agent complete this unattended
     (`AGENT`), or does it need the human user specifically — a business/product decision,
     provisioning an external credential/account, a legal/payment call, anything that isn't
     "write code" (`OPERATOR`)?
   If any item hinges on an external/legal/regulatory unknown, also dispatch `project-researcher`
   in parallel and merge its findings in before applying edits.

2. Apply the results to `BACKLOG.md`:
   - Keep the four buckets; within `NOW`/`BLOCKED`/`SPEC`, sort items with no unresolved
     prerequisite first.
   - Tag every `NOW`/`BLOCKED`/`SPEC` line `[AGENT]` or `[OPERATOR]` (prefix, right after the
     `- `). `DEFERRED` items are non-goals, not queued work — leave them untagged.
   - Remove anything found stale/duplicate/superseded — note the removal in the audit summary,
     don't leave dead weight in the file.
   - Append/refresh a `## Operator Summary` section at the very bottom: one line per distinct
     decision or action only the user can take, derived from every `[OPERATOR]` line across all
     three buckets — phrase it as the actual decision/action needed ("decide X", "provision Y"),
     not a restatement of the backlog line.

3. **Mark the audit point.** Write the current `git rev-parse HEAD` into
   `${CLAUDE_PLUGIN_ROOT}/.last_audit_sha` so the next audit's step 1 can diff from here instead of
   re-reading `docs/ROADMAP.md` whole again.

4. Report tersely: what moved, what got tagged `[OPERATOR]`, what's new in the Operator Summary,
   what got removed. The artifact is the updated `BACKLOG.md` — don't dump the agent's full
   reasoning into the chat.

Format/maintenance details: `${CLAUDE_PLUGIN_ROOT}/reference/backlog-format.md`.
