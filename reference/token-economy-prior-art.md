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
- **Search/command output compression** — token-optimizer's bash/search compression surfaces,
  reframed as a standing rule (prefer counts/`-l`/`head` at the call site) rather than a
  post-hoc interceptor.
- **Reconcile-before-dispatch, mechanical-first routing** — already this plugin's existing pattern
  (`kerrigan-reconcile.sh`, `kerrigan-slice-scan.sh`) before this survey; ruflo's "89% routing
  accuracy" claim and code-context-engine's retrieval-before-generation both reinforce the same
  shape (cheap mechanical check before an expensive model call), so it's called out here as
  validated, not changed.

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
- **Hook-based (`PreToolUse`/`PostToolUse`) automatic interception** (token-optimizer). Works well
  as a Claude Code project-level hook, but this plugin is meant to install cleanly into any
  project via a single `.claude/skills/kerrigan` checkout — wiring global tool-use hooks is a
  bigger, more invasive footprint than a plugin should take on by default. The equivalent behavior
  is expressed as standing rules in `reference/context-economy.md` instead: same effect, opt-in by
  being read rather than force-installed.
- **Queen-led swarm consensus / federation / 100+ role roster** (ruflo). Built for a much larger
  multi-machine, always-on agent fleet; this plugin's `/kerrigan:orchestrate` already covers
  single-project concurrent dispatch via git-worktree-isolated agents, and `/kerrigan:divide`
  already covers roster growth on demand — scaling either up to ruflo's shape isn't warranted for
  a single-project tool.
