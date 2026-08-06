---
name: kerrigan
description: Kanban-style backlog management, swarm orchestration, agent-roster management, and documentation research. Triggers on `/kerrigan init` (first-run bootstrap — maps the project's docs/roster/history without overwriting any of them), `/kerrigan backlog` (prints the compact pending-work list), `/kerrigan audit` (general audit that re-sorts BACKLOG.md), `/kerrigan helicopter` (birds-eye snapshot — role matrix + task-relationship model), `/kerrigan regroup` (rebalances the roster against the latest helicopter snapshot), `/kerrigan evolve` (reconciles this skill's own behavior against every other installed skill, marking redundant capability), `/kerrigan spawn <description>` (adds a new, clearly-scoped agent to the roster), `/kerrigan metamorphose` (rebuilds the roster from a tag cloud extracted across every current agent), `/kerrigan divide [role]` (writes the lazily-consulted role-fission graph), `/kerrigan decompose <item>` (breaks one task into atomic steps or a user questionnaire), `/kerrigan mvp <feature description>` (scopes a minimal viable configuration plus a brief roadmap), `/kerrigan orchestrate [description]` (swarm-executes selected tasks), `/kerrigan delegate <task>` (routes + files + executes one task end to end), `/kerrigan research <topic>` (swarm-researches a topic into a doc), and `/kerrigan summarize` (rebuilds the docs navigation head-file). Use whenever the user asks "what's left", wants the project mapped for the first time, wants the backlog reviewed, wants a birds-eye snapshot, wants the roster reconciled against other skills or rebuilt from its actual competencies, wants a new agent added, wants a big task broken down, wants an MVP scoped, wants several tasks worked in parallel, wants one task handed off, wants a topic researched, or wants the docs made navigable again.
user-invocable: true
argument-hint: "init | backlog | audit | helicopter | regroup | evolve | spawn <description> | metamorphose | divide [role] | decompose <item> | mvp <feature description> | orchestrate [free-text description] | delegate <task> | research <topic> | summarize"
---

Fifteen subcommands, in five groups:

- **Setup** — `init` (first-run bootstrap: maps the project without overwriting any of its docs).
- **Status/analysis** — `backlog` (status check), `audit` (analyze & reformat `BACKLOG.md`),
  `helicopter` (birds-eye project snapshot → role matrix + task-relationship model), `regroup`
  (rebalance the roster's competency matrix against the latest helicopter snapshot).
- **Self-management** — `evolve` (reconcile this skill's own behavior against every other
  installed skill, so it stops covering ground something else already owns).
- **Roster management** — `spawn` (add a clearly-scoped agent to the roster), `metamorphose`
  (rebuild the whole roster from a tag cloud extracted across every current agent), `divide`
  (write the lazily-consulted role-fission graph).
- **Task planning** — `decompose` (break one task into atomic steps or a user questionnaire),
  `mvp` (scope a minimal viable configuration + brief roadmap for a fed-in feature description).
- **Execution & knowledge** — `orchestrate` (swarm-execute selected tasks), `delegate` (route +
  file + execute one task end to end), `research` (swarm-research a topic into a doc),
  `summarize` (rebuild the docs navigation head-file).

`orchestrate` calls `decompose` internally when given a free-text description — see its step 2.
`regroup` requires `helicopter` to have run at least once — see its step 1. `init` is the thing to
run before any of the above on a project that's never used this skill before, but nothing else
hard-depends on it — every command already tolerates a missing state file.

## `/kerrigan init`

First-run bootstrap: gathers the project's existing structure and relationships so every other
command has real grounding instead of guessing on its first invocation. **Never writes to, nor
overwrites, any project documentation** — its output lives entirely inside this skill's own
directory.

1. Scan: the `docs/` tree (or equivalent), `README.md`/`PRODUCT.md`/a roadmap or plan file if
   present, the `.claude/agents/*.md` roster, the last ~30 `git log --oneline` entries, and any
   state files this skill has already written.
2. Where something a later command will need is genuinely missing or ambiguous — no clear backlog
   source, no roster at all, more than one file that could be "the roadmap" — ask the user rather
   than guessing. `AskUserQuestion` for ≤4 questions/≤4 options, conversationally otherwise.
3. Write `PROJECT_MAP.md` (this skill's directory, gitignored like every other state file): a doc
   inventory (path + one-line purpose, not content), a roster summary, and one source-of-truth
   pointer per concern (backlog, vision/product docs, roadmap). This is what `helicopter`/`audit`/
   `decompose` orient from — never a copy of any doc's content, just where to look.
4. The one exception to "never writes project files": if this skill's own `BACKLOG.md` doesn't
   exist yet, offer to scaffold it empty — that's this skill's file, not project documentation.
5. Report tersely: what got mapped, what got asked, the path written.

## `/kerrigan backlog`

1. Read `BACKLOG.md` in this skill's directory.
2. Print it to the user as-is (it's already the summary — don't re-expand it into prose, don't
   re-fetch ROADMAP.md/PROJECT_PLAN.md to cross-check unless the user asks for detail on a
   specific line).
3. If the user asks for more on one item, only then pull the relevant section from
   `docs/ROADMAP.md`, `PROJECT_PLAN.md`, or the referenced ADR/vision doc.

Keep responses terse — this is a status-check command, not a report.

## `/kerrigan audit`

A general audit of `BACKLOG.md`: finds weak/strong points, fixes ordering, flags content gaps,
and splits every item into agent-doable vs operator-only. Rewrites the file in place; the chat
reply is a terse summary, not the full analysis.

1. Dispatch `product-manager` (foreground) with the full text of `BACKLOG.md`, `docs/ROADMAP.md`,
   `PROJECT_PLAN.md`'s `## Next`, and pointers to `docs/vision/` and `docs/adr/`. Ask it to assess
   every `NOW`/`BLOCKED`/`SPEC` item for:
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

3. Report tersely: what moved, what got tagged `[OPERATOR]`, what's new in the Operator Summary,
   what got removed. The artifact is the updated `BACKLOG.md` — don't dump the agent's full
   reasoning into the chat.

## `/kerrigan helicopter`

A birds-eye snapshot: what's actually happening on the project right now, not what the docs
claim. Feeds `regroup`; also the thing to run before a big planning conversation when nobody's
sure what state things are actually in.

1. Dispatch `product-manager` (foreground) with: `BACKLOG.md`, `docs/ROADMAP.md`,
   `PROJECT_PLAN.md`, pointers to `docs/vision/` and `docs/adr/`, the current agent roster
   (`.claude/agents/*.md` — name + description of each), `ROLE_MATRIX.md` if it already exists
   (for continuity — what did the last snapshot say), and the last ~20 entries of `git log
   --oneline` (real current state, not just what the docs say the state is). Ask it to produce
   three things:
   - **State summary**: 3-5 sentences, genuinely synthesized — what's actually moving, what's
     stalled, what phase the project is really in. Not a re-dump of `BACKLOG.md`.
   - **Role matrix**: for each current roster role (base five + anything `spawn` added), what
     share/category of the *actual current* `BACKLOG.md` contents falls to it — grounded in what
     the backlog says today, not aspirational. Flag any role with nothing currently assigned to
     it, and any backlog item that doesn't clearly belong to any current role.
   - **Task relationship model**: which `NOW`/`BLOCKED`/`SPEC` items actually depend on or relate
     to each other — a plain adjacency list is enough, this doesn't need a diagram. For each
     cluster of related items, name the minimal set of docs actually needed to execute them
     (pointers, not copies — e.g. "artel-conversion cluster: `organizations.md`,
     `reputation-and-consensus.md`, ADR 0003" — nothing more).

2. Write the result to two files in this skill's directory:
   - `ROLE_MATRIX.md` — overwritten each run (it's a snapshot, not a log): the state summary,
     then the role→workload table.
   - `TASK_MAP.md` — overwritten each run: the relationship adjacency list + minimal-docs-per-
     cluster.

3. Report tersely: snapshot date, the state summary (1-2 sentences), how many roles got an entry,
   how many task clusters. Point at the two files rather than reprinting them.

## `/kerrigan regroup`

Rebalances the agent-roster competency matrix against the latest `helicopter` snapshot — catches
roles that drifted out of sync with what the project actually needs right now.

1. **Precondition.** Requires `ROLE_MATRIX.md` and `TASK_MAP.md` to exist. If either is missing
   or looks stale (check its snapshot date against recent `BACKLOG.md`/git activity — more than a
   handful of shipped/changed items since the last snapshot is stale), say so and offer to run
   `/kerrigan helicopter` first rather than regrouping against outdated data.

2. Dispatch `product-manager` (foreground) with `ROLE_MATRIX.md`, `TASK_MAP.md`, every
   `.claude/agents/*.md` description in full, and `COMPETENCY_GRAPH.md` if it exists. Ask it to
   identify concrete mismatches, not vague dissatisfaction:
   - A role is meaningfully over- or under-loaded relative to the current backlog reality.
   - A role's written description no longer matches what it's actually being asked to do (the
     project moved on, the description didn't).
   - A `spawn`d role turned out redundant with an existing one, or an existing role's scope grew
     to where it should be split (candidate for `divide`).
   - A backlog cluster in `TASK_MAP.md` has no role that clearly owns it.

3. **Apply what's safe to apply automatically; flag the rest.** Wording/scope-drift fixes to an
   existing `.claude/agents/*.md` description (the role still exists, its written brief just
   needs updating to match reality) — apply directly. Anything that would **remove, merge, or
   fundamentally redefine** a role is not regroup's call to make unilaterally — surface it to the
   user as a recommendation instead of applying it. Refresh `ROLE_MATRIX.md` to reflect whatever
   was actually applied.

4. Report tersely: which agent files got updated and why (one line each), what got flagged for
   the user instead, and whether `ROLE_MATRIX.md` was refreshed.

## `/kerrigan evolve`

Reconciles this skill's own behavior against the *other* skills installed in the project, so it
stops covering ground something else already owns more specifically.

1. Enumerate other installed skills (everything under `.claude/skills/` besides this one) — read
   each one's own frontmatter `description` only, not its full body; that's their scope, not this
   command's business.
2. For each of this skill's own routing behaviors (e.g. UI/design work routing to a generic role),
   check whether another skill already claims that ground more specifically (e.g. a dedicated
   design skill). Where one does, that's redundant capability to route around, not a gap to fill.
3. Write `SKILL_TRAITS.md` (this skill's directory, gitignored): one line per trait/behavior,
   status `active` / `redundant-with-<skill>` / `dormant`, one-line reason.
4. `decompose`/`orchestrate`/`delegate` consult this the same way they consult
   `COMPETENCY_GRAPH.md` (see "Managing the agent roster" below): before routing a task to a
   generic role, check for a `redundant-with-X` entry and prefer invoking that skill directly.
5. Report tersely: what's marked redundant and with what, what's active.

## `/kerrigan spawn <description>`

Adds a new, clearly-scoped agent to the roster from a free-text description — the standing way to
grow the team without hand-editing agent files from scratch each time.

1. **Parse the description** into the same shape every existing `.claude/agents/*.md` file uses:
   a kebab-case `name`, a one-paragraph `description` that states what the role is *for*, what it
   explicitly does **not** do, and how it relates to the existing roster (mirror the voice of
   `product-manager.md`/`dev-linear.md` — concrete, not marketing copy), a `tools` allowlist,
   and a `model` tier.
   - If the description doesn't give you enough to write a real, non-vague competency pool —
     genuinely ambiguous domain, no sense of what it should *not* do — ask one round of
     clarifying questions rather than inventing scope. A well-specified description (most of
     them) doesn't need this.

2. **Infer tools conservatively**, from what the role actually needs to do, following the
   existing roster's own pattern as precedent (don't invent a new convention):
   - Pure analysis/planning, no code, no file writes → `Read, Grep, Glob, WebSearch, WebFetch,
     TaskCreate, TaskUpdate, TaskList, TaskGet` (the `product-manager` pattern).
   - Research that should produce written findings/docs → `WebSearch, WebFetch, Read, Grep, Glob,
     Write` (the `project-researcher` pattern).
   - Code-writing, no external research needed → `Read, Edit, Write, Bash, Grep, Glob` (the
     `dev-linear`/`ux-designer` pattern).
   - Code-writing that also needs to evaluate external libraries/approaches → add `WebSearch,
     WebFetch` to the above (the `dev-rnd` pattern).
   Never grant `Agent`, `Artifact`, `ExitPlanMode`, or `NotebookEdit` to a spawned role unless the
   description explicitly calls for it (none of the base five have them). When genuinely unsure,
   grant less and note in your report that the user may want to widen it.

3. **Infer the model tier**: `sonnet` is the default (four of the five base roles use it).
   `opus` only for roles described as needing deep, open-ended reasoning across unclear
   architecture (the `dev-rnd` precedent). `haiku` only for roles explicitly described as
   narrow, mechanical, high-volume, or cost-sensitive — this is also the tier `divide`'s fission
   graph reaches for, so a spawned role that's clearly a *narrow specialist* rather than a
   generalist is a candidate for `haiku` from the start.

4. **Write `.claude/agents/<name>.md`** in the exact frontmatter format the existing five use
   (`name`, `description`, `tools`, `model`, then a system-prompt body establishing source-of-
   truth docs and standing constraints, matching their structure).

5. **Register it** so routing actually finds it: add one line to `ROLE_MATRIX.md` (create the
   file with just this entry if `helicopter` hasn't run yet) recording the name, one-line
   competency summary, spawn date, and what prompted the spawn. `orchestrate`/`decompose`'s role-
   mapping lists (see their sections) already say to check `.claude/agents/*.md` for the full
   current roster rather than assuming a fixed five — a spawned role needs no further wiring to
   become selectable.

6. Report tersely: name, one-line competency summary, tools granted, model tier, file path.

## `/kerrigan metamorphose`

Rebuilds the agent roster from its actual competencies rather than its current names — the
aggressive sibling of `regroup` (which only nudges descriptions; this can restructure the roster
itself).

1. Read every `.claude/agents/*.md`; extract a tag cloud per role — the domain nouns/verbs it
   actually claims (e.g. "backend", "UX", "research", "product decision"), not a copy of the prose.
2. Cluster tags across the whole roster: two or more roles sharing a dense cluster flag a merge
   candidate; one role whose tags span clearly disjoint clusters flags a split candidate (hand
   that one straight to `divide`'s fission format rather than duplicating its logic).
3. Propose the restructuring plan. Same rule as `regroup` step 3: apply pure wording/scope fixes
   directly; anything that removes, merges, or renames a role is surfaced to the user, never
   applied unilaterally.
4. Refresh `ROLE_MATRIX.md` if the user approves changes.
5. Report tersely: tag clusters found, merge/split candidates, what got applied vs. flagged.

## `/kerrigan divide [role]`

Writes the **lazily-consulted** role-fission graph: for a role whose stated competency is too
broad or too expensive for a specific narrow task, what finer-grained (and often cheaper) sub-
roles it could split into. This is not part of normal routing — `decompose`/`orchestrate` only
open `COMPETENCY_GRAPH.md` when the current roster genuinely doesn't fit, or when economizing is
explicitly worth it (see "Managing the agent roster" below for the exact trigger). Keeping it
separate is the point: routing stays cheap and fast for the common case, and this detail exists
without being loaded into every decision.

1. **Target**: one named existing role (base or spawned), or — if none given — every role currently
   in `.claude/agents/*.md`.

2. For each targeted role, reason about real fission candidates, not padding: narrower
   competencies genuinely nested inside its current scope that would be worth splitting off as an
   independent sub-agent for a specific narrow task — either because the broad role is
   over-qualified (a cheaper model could do this narrow slice) or because running two narrow
   specialists in parallel beats one generalist serializing the work. A role with no honest
   fission candidates gets no entry — don't invent one to fill space.

3. **Write/update `COMPETENCY_GRAPH.md`** (create if missing), one section per role with a fission
   entry, each candidate split listing: a short id, the narrower competency in one sentence, a
   suggested model tier, and the trigger condition restated concretely for this specific split
   (e.g. "use when the task touches only `apps/web/src/pages/messenger/` and nothing else in the
   frontend" or "use when three or more narrow dev-linear tasks could run in parallel instead
   of one serialized pass").

4. Report tersely: which roles got fission entries, how many candidate splits each.

## `/kerrigan decompose <item or free-text task>`

Turns one large/ambiguous task into either a set of short atomic agent-ready steps, or — if it's
actually a business decision rather than an engineering one — a questionnaire for the user.
`orchestrate` calls this internally for free-text descriptions (its step 2); it's also usable
standalone against any single backlog line or ad-hoc idea.

1. Dispatch `product-manager` (foreground) with the task text plus the same doc set `audit` step 1
   uses (`ROADMAP.md`, `PROJECT_PLAN.md`, `docs/vision/`, relevant ADRs). Ask it to decide: is
   there enough grounding (product vision + prior decisions already on record) to break this into
   concrete engineering steps, or does it hinge on a call only the user can make?

2. **If decomposable** → produce a numbered list of atomic subtasks. Each one should be
   completable by a single agent in one pass — roughly one file/module, one clear behavior,
   independently verifiable. Tag each with the agent role it belongs to. The current roster starts
   with `dev-linear` / `dev-rnd` / `ux-designer` / `project-researcher` /
   `product-manager` (see `orchestrate` step 4 for the selection heuristic) but is not capped at
   these five — check `.claude/agents/*.md` for what `spawn` has added since. If nothing in the
   current roster fits, or the task is narrow/high-volume enough that economizing is worth it,
   consult `COMPETENCY_GRAPH.md` (see "Managing the agent roster" below) before defaulting to the
   closest broad role. This list is exactly what feeds `orchestrate`'s task pool — don't produce a
   different shape depending on caller.

3. **If business-blocked** → do not invent an engineering plan for a decision that hasn't been
   made. Produce a short questionnaire: the specific open questions, framed so the user can answer
   them (concrete options where they exist, not "what should we do about X" in the abstract). Ask
   via `AskUserQuestion` when it's ≤4 clear options across ≤4 questions; otherwise ask
   conversationally. If the task traces back to a `BACKLOG.md` line that isn't already tagged
   `[OPERATOR]`, tag it now (see `audit`).

4. If the user answers the questionnaire with an actual decision, that's new grounding — offer to
   re-run step 1 immediately so the task can move from questionnaire to atomic steps in the same
   turn, rather than leaving it stuck.

## `/kerrigan mvp <feature description>`

Takes a fed-in text description of a feature and scopes it down to a minimal viable
configuration, plus a brief roadmap for what comes after. Not a full decompose — the output is a
scope decision and a short staged outline, not an atomic task list (run `decompose` afterward on
whatever the MVP scope turns out to be, if it's ready to build).

1. Dispatch `product-manager` (foreground) with the feature description plus the standard doc set
   (`ROADMAP.md`, `PROJECT_PLAN.md`, `docs/vision/`, relevant ADRs — same set `decompose`/`audit`
   use). Ask it for two things, held to a hard line between them:
   - **Minimal viable configuration**: the smallest slice that's actually coherent and useful on
     its own — not "everything except the hard part," a real shippable core. State explicitly what
     is *in* and what is deliberately cut, and why each cut thing is safe to defer (not just
     "later").
   - **Roadmap after MVP**: a short staged outline, 3-5 stages, terse — each stage is what the MVP
     grows into next, not a full spec. This is direction, not a commitment; `decompose` is what
     turns an approved stage into real engineering steps when its turn comes.

2. Check the cut against standing non-goals (`docs/ROADMAP.md`'s Non-goals table, `PRODUCT.md` if
   the project has one) the same way `audit`/`decompose` do — an MVP that quietly assumes a
   permanent non-goal (e.g. payments) is a plan for something that isn't happening, not an MVP.

3. Write the result to `docs/design/<slug>-mvp.md`, matching the project's concept-doc convention
   (see `research` step 2's doc-type framework): `# <Feature> — MVP`, `**Дата:**`, `**Статус:**
   MVP scope, не начато`, `## Минимальная жизнеспособная конфигурация` (in/out, explicit), `##
   Роадмап после MVP` (staged, terse).

4. Report tersely: path written, one-line MVP summary, stage count in the roadmap.

## `/kerrigan orchestrate [free-text description]`

Spawns a swarm of specialized agents that work multiple tasks **concurrently**, each in its own
isolated git worktree. This is the only subcommand that executes work — everything below happens
via delegated agents, never by editing project files directly in the main thread.

1. **Refresh the pool first.** Task execution is the trigger point for keeping `BACKLOG.md`
   honest (there is no cron for this — see the note in "Maintaining `BACKLOG.md`" below). Before
   building the task pool, dispatch a `product-manager` agent (foreground, brief — "reconcile
   BACKLOG.md against ROADMAP.md and PROJECT_PLAN.md's `## Next`, report drift, update
   BACKLOG.md if stale, under 150 words") and wait for it. This is a lightweight reconcile, not a
   full pass — use `/kerrigan audit` for the structural/ordering/operator-tagging rework. Skip
   this step only if the user's description makes no reference to backlog items at all (a fully
   self-contained ad-hoc request).

2. **Build the task pool.**
   - No description given → the pool is `BACKLOG.md`'s `NOW` section, **`[AGENT]`-tagged items
     only**. `[OPERATOR]` items can't be run by a swarm — list them to the user instead of
     silently dropping them (point at `## Operator Summary` for what's needed). If items aren't
     tagged yet (file predates an `audit` pass), run `/kerrigan audit` first.
   - Description given → run `/kerrigan decompose` on it. If decompose returns atomic steps, that
     numbered list is the pool. If decompose returns a questionnaire instead, stop here — ask the
     user before spawning anything; a swarm cannot execute a decision it hasn't been given.

3. **Let the user pick.** Print the pool as a numbered list and ask which items to run. Pools can
   exceed 4 items (AskUserQuestion caps at 4 options), so ask conversationally rather than forcing
   the AskUserQuestion tool — e.g. "which of these should I run concurrently? (numbers, or 'all')".
   Never auto-select and start burning agent runs without this confirmation — swarms are
   expensive and touch real code.

4. **Assign one agent role per selected task**, by task nature:
   - Well-specified well-specified backend work following existing patterns → `dev-linear`
   - Exploratory/spike/new-dependency/unclear-architecture work → `dev-rnd`
   - Navigation, layout, interaction, design-system work → `ux-designer`
   - Needs external/market/legal/library research → `project-researcher`
   - Needs prioritization or "what/why", not "how" → `product-manager`
   That's the base five, not the ceiling — check `.claude/agents/*.md` for what `spawn` has added
   and route to a better-fitting spawned role when one exists. If a task doesn't clearly fit any
   current role, or it's narrow/high-volume enough that a cheaper split is worth it, consult
   `COMPETENCY_GRAPH.md` before forcing it into the closest broad role (see "Managing the agent
   roster" below for the exact trigger and format). If nothing fits even after checking both, say
   so and ask rather than guessing.

5. **Launch the swarm.** One message, one `Agent` tool call per selected task, all in parallel,
   each with `isolation: "worktree"` and `run_in_background: true` (per-agent isolation is required
   — multiple agents editing the same working tree concurrently will corrupt each other's edits).
   Each prompt must be fully self-contained (the agent has no memory of this conversation): state
   the goal, the specific files/context already known, and why the task matters. Do not write
   "based on the backlog, fix X" — write what X actually is.

6. **Report and don't fabricate.** Tell the user the swarm is running and roughly what each agent
   is doing. Do not predict or invent results — each agent's completion notification arrives later,
   in its own turn. When an agent isolated to a worktree finishes with changes, it reports back a
   branch/path; surface those to the user for review/merge, don't merge unilaterally.

7. **Close the loop.** Once the user has merged (or explicitly abandoned) a swarm member's branch,
   dispatch `product-manager` once more to update `BACKLOG.md`/`PROJECT_PLAN.md` for what shipped
   — same reasoning as step 1, applied to the outcome instead of the input.

## `/kerrigan delegate <task>`

Hands off **one** task end to end: figures out the cheapest good route to do it, files it in
`BACKLOG.md`, executes via that route, and logs it in one line. Unlike `orchestrate`, this is
single-task and not a swarm — no user pick-list, it just goes, but it still asks before doing
anything `[OPERATOR]`.

1. **Capture the task.** Free text after `delegate` is the task. If empty, take the first
   `[AGENT]`-tagged item in `BACKLOG.md`'s `NOW` section (run `/kerrigan audit` first if items
   aren't tagged yet). If `NOW` has no `[AGENT]` item, say so and stop.

2. **Route-find cheaply, under supervision.** This step exists to save tokens: don't burn your own
   (larger) context matching skills/agents by hand. Dispatch an `Agent` call with `model: "haiku"`
   (foreground, junior instance, you supervise its output) carrying: the task text, the list of
   available skills (from the skill listing), and the list of available agent types (the full
   current `.claude/agents/*.md` roster, not just the base five). Ask it to recommend exactly one
   route — an existing skill (e.g. `impeccable` for UI work), a specific agent role, or, if
   neither obviously fits, a `WebSearch` query to find the standard/efficient approach first —
   plus one sentence why, under 80 words. If it recommends a websearch, run that `WebSearch`
   yourself and fold the result into the plan; don't hand the junior agent open-ended research on
   its own token budget. If the task is narrow/high-volume enough that a `COMPETENCY_GRAPH.md`
   split beats the closest broad role, that's also a valid recommendation for the junior to make.

3. **Confirm the route yourself.** Sanity-check the junior's pick against what you actually know
   about the project (e.g. never route anything toward payments/escrow — permanent non-goal, see
   `BACKLOG.md`'s `DEFERRED` bucket). Overrule it if wrong; note the override when you log (step 6).

4. **File it in the backlog.** Add one line to `BACKLOG.md`'s `NOW` section, tagged `[AGENT]` or
   `[OPERATOR]` per `audit`'s criteria, with the chosen route noted in parentheses (e.g. "(via
   impeccable)"). If it turns out `[OPERATOR]`-only, stop here and surface it to the user instead
   of executing — delegate never makes a call that isn't yours to make.

5. **Execute via the confirmed route.**
   - Route is an existing skill → invoke it directly (`Skill` tool) with the task as its argument.
   - Route is an agent role → dispatch it (`Agent` tool, normal model tier — the junior/haiku
     instance was only for routing, not for doing the work). Use `isolation: "worktree"` for
     code-writing roles so an unattended change stays reversible; skip isolation for roles that
     need the live dev server (e.g. `ux-designer` iterating in a browser) or that only produce a
     standalone doc (e.g. a research-only role writing to `docs/`, nothing tracked at risk).

6. **Log — one line, nothing else.** Append a single line to `DELEGATE_LOG.md` in this skill's
   directory:
   `YYYY-MM-DD HH:MM | <task, ≤10 words> | <route used> | <duration> | tokens: <n/a or reported>`
   No prose recap, no reasoning dump — this is a cost ledger, not a report. Token figures are
   best-effort: no tool in this environment exposes exact per-agent usage, so record a figure only
   if an agent actually self-reports one, otherwise write `n/a` — never invent a number. Duration
   is real: note the wall-clock time between step 2 starting and step 5 finishing.

7. **Close the loop.** Once execution finishes (or a branch is ready for review), update/remove
   the `BACKLOG.md` line — don't leave a stale entry claiming something is still `NOW`.

## `/kerrigan research <topic>`

Spawns a small swarm of research angles on one topic and writes the result up as a vision,
concept, or research doc — matching the conventions already used in `docs/vision/`, `docs/design/`,
and `docs/research/`.

1. **Clarify if the topic is unclear.** If it's too broad, multi-directional, or it's ambiguous
   what decision the research is meant to inform, ask leading questions before spawning anything
   — `AskUserQuestion` if it boils down to ≤4 questions with ≤4 options each, conversationally
   otherwise. Don't guess scope for a vague topic; a swarm run is expensive to waste on the wrong
   question.

2. **Pick the doc type and target path up front** — this frames every researcher's brief:
   - **Vision** — product-direction/principles/non-goals level, not already covered by an existing
     `docs/vision/*.md` → target `docs/vision/<slug>.md`; add a row to `docs/vision/README.md`'s
     "Карта документов" table once written.
   - **Concept** — one feature's shape, concrete enough to specify but not yet ADR-worthy →
     target `docs/design/<slug>.md`.
   - **Research** — open questions/option-space to investigate before any decision can be made
     (the common case — see the existing files under `docs/research/`) → target
     `docs/research/<slug>.md`.
   If genuinely unsure which bucket fits, fold that into step 1's questions rather than guessing.
   Match the header convention already used across `docs/research/*.md`: `# Title`, then
   `**Дата:**`, `**Статус:**`, `**Vision:**` (link the relevant vision doc if one exists),
   `**Смежные:**` (related doc links), a `---`, then sectioned body content, and a sources list
   for anything pulled from the web.

3. **Spawn only the research angles this topic actually needs** — not a fixed roster:
   - Technical feasibility / prior art → `project-researcher` (or `dev-rnd` if it's more
     "can this be built" than "what exists")
   - Market/competitor landscape → `project-researcher`
   - Legal/regulatory/compliance → `project-researcher`
   - UX/user-need angle → `ux-designer`
   - Business/monetization/prioritization angle → `product-manager`
   A narrow technical topic might need one agent; a phase-9-scale topic might need four. One
   message, one `Agent` call per angle, `run_in_background: true`. Instruct every one of them
   explicitly: **return findings as your final message text — do not write any files.** The swarm
   investigates; it doesn't author the doc. That's what keeps multiple angles from racing to edit
   the same file.

4. **Wait for every angle, then synthesize once.** Do not fabricate or predict any angle's
   findings before its completion notification actually arrives. Once all have reported back,
   write the single target doc yourself, following the header convention from step 2 and citing
   sources the way existing research docs do. If angles genuinely contradict each other, that's
   real judgment work — dispatch one more `product-manager` pass to reconcile rather than silently
   picking one.

5. **Wire it into navigation.** Vision docs get their row added to `docs/vision/README.md` (see
   step 2). Everything else: leave cross-doc navigation to `/kerrigan summarize` — don't
   hand-maintain a second index.

6. **Log tersely.** One line in `RESEARCH_LOG.md` (this skill's directory): date, topic, doc type
   + path written, which agent angles were used, duration. Same discipline as `DELEGATE_LOG.md` —
   no prose, no reasoning dump, and no fabricated token/cost figures (see `delegate` step 6).

## `/kerrigan summarize`

Rebuilds `docs/README.md` — the single navigation head-file over the whole documentation set —
from what's actually on disk. This is what keeps `research`'s growing output (and `docs/design`,
`docs/api`, `docs/architecture.md`, etc.) findable without hand-maintaining a second index per
directory.

1. Enumerate the doc tree: `docs/vision/*.md`, `docs/adr/*.md`, `docs/research/*.md`,
   `docs/design/*.md`, `docs/api/*.md`, plus `docs/architecture.md`, `docs/ROADMAP.md`,
   `docs/PROJECT_ANALYSIS.md`, and (outside `docs/`) `PROJECT_PLAN.md` and this skill's
   `BACKLOG.md`.
2. `docs/vision/README.md` and `docs/adr/README.md` already curate their own descriptions — reuse
   those tables verbatim rather than re-summarizing from scratch (avoids drift between two
   descriptions of the same doc). For `docs/research/` and `docs/design/`, which have no index of
   their own, derive a one-line summary per file from its title and `**Статус:**` line — don't
   re-read full files that can run tens of KB just to write one line.
3. Write/overwrite `docs/README.md`: a short intro, then one section per area (Vision / ADRs /
   Research / Design / API / Architecture & Roadmap), each a compact table or link list with a
   one-line description sourced from what's actually present — not padded, not aspirational, and
   nothing invented for a file whose header doesn't say what it's for (flag those instead of
   guessing).
4. Report tersely: how many docs got indexed, and anything conspicuously empty (e.g. an area with
   zero files, or a file with no usable header). Don't go hunting beyond what's already visible in
   headers to explain gaps — just flag them.

Natural trigger points: after a `research` run adds a new file, or whenever the user asks for it
directly. Not on a schedule — same reasoning as the backlog review cadence note below.

## Maintaining `BACKLOG.md`

This file is a hand-curated distillation of two sources: `docs/ROADMAP.md` (phase tables,
Deferred/Spec markers, non-goals) and `PROJECT_PLAN.md`'s `## Next` section (active follow-ups).
It intentionally omits everything marked `Done` — this is a backlog, not a changelog.

**Format:** one line per item, no sub-bullets, grouped under the four buckets. Every
`NOW`/`BLOCKED`/`SPEC` line is prefixed `[AGENT]` or `[OPERATOR]` right after the `- ` (see
`audit`); `DEFERRED` lines are untagged since they're non-goals, not queued work. The file ends
with a `## Operator Summary` section — one line per distinct decision/action only the user can
take, kept in sync with every `[OPERATOR]` tag in the file.

Refresh it (don't just append) whenever:
- A `NOW`/`BLOCKED` item ships or gets picked up — remove it.
- `PROJECT_PLAN.md`'s `## Next` section changes.
- A ROADMAP.md phase's Deferred/Spec status flips (e.g. an ADR lands for phase 9, a non-goal
  gets reversed).
- Run `/kerrigan audit` periodically (see cadence note below) to re-check ordering, tags, and
  the Operator Summary as a whole, not just line-by-line as changes land.

If a bucket grows past ~8 lines, that's a signal the roadmap has drifted further than a one-line
summary can carry — flag it to the user rather than padding the format.

**Review cadence:** there is deliberately no cron/scheduled job for this yet — refresh happens
only when `orchestrate` or `audit` executes, triggered by a live `/kerrigan` or skill
invocation, not wall-clock time. A future upgrade to a real recurring schedule (cron calling into
Claude on an interval) is tracked as a NOW backlog item — see `BACKLOG.md`.

## Managing the agent roster & competency graph

Six files, all in this skill's directory, all per-project state (gitignored from this skill's
own repo — see "Updating this skill" below):

- **`.claude/agents/*.md`** (not in this skill's directory — the project's actual agent
  definitions) is the roster itself. `spawn` adds to it; `regroup`/`metamorphose` may edit an
  existing entry; nothing here ever removes or merges an entry unilaterally (`regroup` step 3,
  `metamorphose` step 3).
- **`PROJECT_MAP.md`** — written once by `init`, not refreshed automatically after: doc inventory
  and source-of-truth pointers. Re-run `init` by hand if the project's structure changes enough to
  make it stale; nothing else overwrites it.
- **`ROLE_MATRIX.md`** — a snapshot, not a log: what each current role's actual current workload
  looks like, per the last `helicopter` run. Overwritten each time `helicopter`, `regroup`, or
  `metamorphose` runs, never appended to. `spawn` adds a lightweight entry immediately (step 5) so
  a newly spawned role is visible even before the next full `helicopter` pass.
- **`TASK_MAP.md`** — the task-relationship adjacency list + minimal-docs-per-cluster, written by
  `helicopter`. Also overwritten each run.
- **`COMPETENCY_GRAPH.md`** — the role-fission graph written by `divide`. Deliberately **not**
  part of normal routing (see the consultation rule below).
- **`SKILL_TRAITS.md`** — written by `evolve`: which of this skill's own behaviors are redundant
  with another installed skill. Same deliberately-separate treatment as `COMPETENCY_GRAPH.md`.

**The consultation rule** (referenced from `decompose`, `orchestrate`, and `delegate`): normal
routing checks only `.claude/agents/*.md` — the current roster, full stop. `COMPETENCY_GRAPH.md`
gets opened only when one of two things is true:
1. **Insufficient competency** — the task genuinely doesn't fit any current role's stated scope,
   even the closest one, well enough to hand it over honestly.
2. **Economize** — the task is narrow/mechanical/high-volume enough, or the user explicitly asks
   to economize, that a cheaper/narrower split beats the closest broad (and likely more expensive)
   role.
`SKILL_TRAITS.md` gets checked on every routing decision, but it's a cheap glance, not a
consultation — a task only reroutes when it has a `redundant-with-X` entry naming a specific
installed skill for that exact ground.

If either file doesn't exist yet, or has no relevant entry, that's not an error: fall back to
normal roster routing, same as if `divide`/`evolve` had never run. Both populate lazily; they're
optimizations available when useful, never a hard dependency.

## Updating this skill

This skill's code (`SKILL.md`, `scripts/`) lives in its own repository, separate from any project
that installs it — the same relationship `impeccable` has to the projects that use it. What's
installed at `.claude/skills/kerrigan/` in a given project is a git checkout of that repo; the
state files above (`BACKLOG.md`, `DELEGATE_LOG.md`, `RESEARCH_LOG.md`, `ROLE_MATRIX.md`,
`TASK_MAP.md`, `COMPETENCY_GRAPH.md`) are gitignored in the source repo and untouched by an
update, exactly like `impeccable` leaves `.impeccable/config.json` alone.

To pull the latest skill code: `.claude/skills/kerrigan/scripts/update.sh` — a real `git pull
--ff-only` against whatever remote the installed copy was cloned from. This is the working,
credential-free equivalent of `npx impeccable update`; an actual npm-published `npx kerrigan
update` needs a real npm account/publish decision and isn't wired up yet — treat that as a
follow-up, not a gap in this mechanism.
