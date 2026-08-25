# Token-economy prior art

Surveyed three external projects for token-saving techniques worth adopting into this plugin's own
context-economy rules (`reference/context-economy.md`). Recorded here so a later `/kerrigan:evolve`
pass — or anyone wondering "why doesn't this just use embeddings" — doesn't re-litigate the same
ground.

## Surveyed

- **ruvnet/ruflo** — 100+ agent roles behind a queen-led swarm, routed through a vector database
  (`AgentDB`) for cross-session trajectory memory and semantic retrieval, plus a federation layer
  for cross-machine agent comms.
- **elara-labs/code-context-engine** — an MCP server that indexes a codebase with `tree-sitter`
  (AST-aware chunking) into `sqlite-vec`, retrieves relevant chunks via hybrid vector+BM25 search
  instead of full files, then further compresses matched chunks down to signatures/docstrings.
  Reports large (~90%+) token savings on retrieval.
- **alexgreensh/token-optimizer** — a Claude Code hook-based system: intercepts every
  `PreToolUse`/`PostToolUse`, replaces unchanged-file re-reads with a "structure map" (signatures
  only), compresses bash/search output, and logs session metrics to a local SQLite pair for a
  dashboard.

## Adopted

- **Structural/skeleton extraction before a full read** (`scripts/kerrigan-skeleton.sh`) — the same
  underlying idea as code-context-engine's AST chunking and token-optimizer's structure map: don't
  hand a model a whole file when a symbol name and line number would answer the question. Adapted
  without a parser dependency by default (regex fallback; real `ctags` parsing when present)
  because this plugin has no Python/tree-sitter runtime requirement today and shouldn't gain one
  for this alone.
- **Diff-before-re-read** — token-optimizer's "delta mode" (only changed content on a re-read),
  reframed as a standing rule using `git diff`/`git status` directly rather than a hook that
  intercepts every read.
- **Search/command output compression** (`scripts/kerrigan-search-compress.sh`,
  `scripts/kerrigan-bash-compress.sh`) — token-optimizer's bash/search compression surfaces, built
  as real scripts a task explicitly runs rather than a hook that rewrites output after the fact
  (Claude Code hooks can gate/annotate a tool call but can't rewrite output already returned to the
  model — confirmed against the current hooks contract before deciding this).
- **Reconcile-before-dispatch, mechanical-first routing** — already this plugin's existing pattern
  (`kerrigan-reconcile.sh`, `kerrigan-slice-scan.sh`) before this survey; ruflo's "89% routing
  accuracy" claim and code-context-engine's retrieval-before-generation both reinforce the same
  shape (cheap mechanical check before an expensive model call), so it's called out here as
  validated, not changed.
- **Automatic enforcement for one specific, high-value rule** — token-optimizer's core insight that
  a hook enforces where a prose rule only hopes. Rather than a general hook framework, one narrow,
  opt-in `PreToolUse` hook (`scripts/hooks/kerrigan-read-skeleton-nudge.sh`) nudges toward
  `kerrigan-skeleton.sh` when `Read` is about to pull a large file whole — see README.md's Hooks
  section for why this is opt-in rather than forced on every install, and why it nudges instead of
  blocking.
- **Measured, not projected, savings** (`TOKEN_SAVINGS_LOG.md`, `/kerrigan:savings`) —
  code-context-engine's `cce savings` and token-optimizer's `measure.py savings` both answer "what
  did this actually save," not just "here's the technique." Reproduced as a flat, append-only log
  (the same shape as `DELEGATE_LOG.md`/`RESEARCH_LOG.md`) plus a mechanical aggregator script,
  instead of a database — see "Declined" below for why the SQLite half of that pattern didn't come
  along. The estimate itself is a chars/4 heuristic, not a real tokenizer count; it's accurate
  enough for relative before/after comparisons, not for billing.

## Declined, and why

- **Any vector database or embedding store** (ruflo's `AgentDB`, code-context-engine's
  `sqlite-vec`). Explicitly out of scope for this plugin — it targets a single project's `.claude/`
  install with `git pull`-style updates (see `README.md`'s "Code vs. state"); a vector index is
  persisted state that drifts from the code it indexes and needs its own staleness tracking,
  exactly the maintenance burden `SUMMARY.md`/`*.slice.md` already accept deliberately for *prose*
  architecture summaries but that a byte-exact code index shouldn't need — `kerrigan-skeleton.sh`
  gets most of the same benefit by being cheap enough to regenerate on every call instead.
- **SQLite session-metrics / dashboard** (token-optimizer). A measurement and reporting layer, not
  a token-saving technique itself — and a persisted database this plugin's "no DB, no generated
  state beyond flat files" posture already rules out.
- **A general hook framework intercepting every tool call** (token-optimizer's ~9 always-on
  compression surfaces across every `PreToolUse`/`PostToolUse` event). This plugin installs into
  arbitrary projects via a single `.claude/skills/kerrigan` checkout; wiring that many hooks by
  default is a bigger, more invasive footprint than a plugin should take on without being asked.
  What *was* adopted is narrower and opt-in: one hook, for one rule with a clear payoff (see
  "Adopted" above), that a project turns on deliberately in its own `.claude/settings.json` rather
  than getting silently on install.
- **Queen-led swarm consensus / federation / 100+ role roster** (ruflo). Built for a much larger
  multi-machine, always-on agent fleet; this plugin's `/kerrigan:orchestrate` already covers
  single-project concurrent dispatch via git-worktree-isolated agents, and `/kerrigan:divide`
  already covers roster growth on demand — scaling either up to ruflo's shape isn't warranted for
  a single-project tool.
