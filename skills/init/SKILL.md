---
description: First-run bootstrap that maps a project's docs/roster/history without overwriting any of them. Use when the user wants the project mapped for the first time, or before any other /kerrigan command on a project that has never used this plugin before.
user-invocable: true
argument-hint: ""
---

First-run bootstrap: gathers the project's existing structure and relationships so every other
command has real grounding instead of guessing on its first invocation. **Never writes to, nor
overwrites, any project documentation** — its output lives entirely inside `${CLAUDE_PLUGIN_ROOT}`.

Nothing else in this plugin hard-depends on `init` having run — every command already tolerates a
missing state file — but it's the thing to run first on a project that's never used this plugin
before.

1. **Scan mechanically, no model call.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init.sh` — it
   walks `docs/` (or equivalent), checks for `README.md`/`PRODUCT.md`/a roadmap or plan file, lists
   the `.claude/agents/*.md` roster, pulls the last ~30 `git log --oneline` entries, and notes
   which state files this plugin has already written. None of that needs judgment, so none of it
   should burn a model call to produce — the script is the entire cost of this step.
2. **Synthesize on the cheap tier.** Dispatch a single `Agent` call with `model: "haiku"`
   (foreground) carrying the script's output. This step is naming/summarizing, not deep reasoning
   — a compact digest in, a compact digest out, so the junior tier is the right fit (same reasoning
   as `/kerrigan:delegate` step 2's routing call). Ask it to produce the `PROJECT_MAP.yaml` content:
   a doc inventory (path + one-line purpose, not content), a roster summary, and one source-of-truth
   pointer per concern (backlog, vision/product docs, roadmap).
3. Where the digest leaves something a later command will need genuinely missing or ambiguous — no
   clear backlog source, no roster at all, more than one file that could be "the roadmap" — ask the
   user rather than letting the haiku pass guess. `AskUserQuestion` for ≤4 questions/≤4 options,
   conversationally otherwise. Fold any answers into the synthesis before writing.
4. Write `${CLAUDE_PLUGIN_ROOT}/PROJECT_MAP.yaml` (gitignored like every other state file) as plain
   YAML — `docs:` (list of `{path, purpose}`), `roster:` (list of `{name, summary}`), `sources:`
   (map of concern → path). This is what `helicopter`/`audit`/`decompose` orient from — never a
   copy of any doc's content, just where to look. **Never writes to, nor overwrites, any project
   documentation** — its output lives entirely inside `${CLAUDE_PLUGIN_ROOT}`.
5. The one exception to "never writes project files": if `${CLAUDE_PLUGIN_ROOT}/BACKLOG.md` doesn't
   exist yet, offer to scaffold it empty — that's this plugin's file, not project documentation.
6. Report tersely: what got mapped, what got asked, the path written.
