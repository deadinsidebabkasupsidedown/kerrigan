---
description: Interviews the user about what external tools/services they want Claude Code connected to (task trackers, dashboards, databases, issue trackers), finds and configures the real MCP server for each, and hands back a concrete TODO for whatever step only the user can do (getting a token, signing in via OAuth). Use when the user wants to connect an external tool/dashboard/service, mentions wanting Claude to talk to something outside the codebase, or names a specific integration (Notion, Linear, GitHub, Sentry, a database, etc.).
argument-hint: "<what you want connected>"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Turns "I want task-tracking in an external dashboard" into a working `.mcp.json` entry plus a
short, concrete list of what the user still has to do by hand (get a token, sign in). Never
invents a package name or URL from memory — MCP server details change, so every candidate is
verified before it's proposed. Never asks the user to paste a secret into chat — every credential
flows through `claude mcp login`, a masked CLI prompt, or an environment variable the user sets
themselves.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Capture the ask and apply the AC cache** — same engine `/kerrigan:clarify` uses, not a
   separate mechanism. Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-ac-lookup.sh "<the request,
   verbatim>"`. "Connect an external tool" is exactly the kind of task shape that recurs (a
   dashboard today, a database next month), so reuse pays off the same way it does for `clarify`:
   - `MATCH` → reuse that entry's `## Question template` (the shape of what to ask — which
     service, existing account or new, budget, access scope — reused as-is; only the answers are
     new this time).
   - `NO_MATCH` → derive the minimal question set below, then save it via
     `kerrigan-ac-save.sh new <slug> <keywords-csv> -` (slug names the *shape*, e.g.
     `external-tool-integration`, not the specific tool) so the next "I want X connected" request
     doesn't re-derive it.
   Either way, ask via `AskUserQuestion` (≤4 questions/≤4 options; conversationally otherwise):
   - **Which tool/service**, if not already named in the request.
   - **Existing account, or does one need to be created** — changes whether this is "connect" or
     "set up and connect."
   - **Free tier acceptable, or is a paid plan already in place** — some services' MCP servers are
     gated behind a paid tier; know this before proposing one that can't actually be used.
   - **Personal (just you) or team-shared (everyone who clones this project)** — decides the scope
     in step 4; a personal API key should default to `local`, a service the whole team already
     uses to `project`.
   Log the answers via `kerrigan-ac-save.sh log <slug> "<one-line summary>"` once you have them.

2. **Find the real candidate(s) — verified, not remembered.** For the named tool, check the
   [Anthropic Directory](https://claude.ai/directory) and the tool's own docs (`WebSearch`/
   `WebFetch`) for an official remote MCP server first — that's almost always the right answer
   when one exists: no local process, usually OAuth, maintained by the vendor. If none exists,
   look for a community/official stdio package (typically run via `npx`). Note for each real
   candidate found:
   - Official (vendor-hosted) or community-maintained.
   - Transport: `http` (preferred — OAuth-capable, most widely supported), `sse` (deprecated, only
     if that's genuinely all the service offers), or `stdio` (local process via `npx`/similar).
   - Auth: OAuth (nothing to configure now, sign-in happens after step 4), a static bearer
     token/API key (needs a value from the user later), or none.
   - The actual URL or package name, from the source just checked — never from memory.
   If nothing real exists for this tool, say so plainly. Don't propose a plausible-looking package
   name to fill the gap. Offer the honest alternatives instead: skip it, or scaffold a custom
   server with the official `mcp-server-dev` plugin (`/plugin install mcp-server-dev@claude-
   plugins-official`, then `/mcp-server-dev:build-mcp-server`) if a real integration is worth
   building.

3. **Present the pool for commitment, not for browsing.** One line per candidate: what it is,
   official/community, what's needed to activate it (token / OAuth sign-in / nothing). Ask the
   user to commit — yes/no per candidate, or pick-one where step 2 found more than one real option
   for the same need — via `AskUserQuestion` (≤4/≤4) or conversationally for a longer list. Do not
   configure anything the user hasn't explicitly approved here, even if it looked like the obvious
   choice in step 2.

4. **Configure via the real CLI, never by hand-editing `.mcp.json`.** `claude mcp add`/
   `claude mcp add-json` validates and formats the entry correctly; hand-editing risks a malformed
   config `claude mcp list` will just report as broken later. For each approved server:
   - **Scope**: `--scope project` (writes the committed `.mcp.json`) when step 1 said team-shared
     and the server needs no secret, or needs one only via `${VAR}` expansion (never a literal
     secret value in a file that gets committed). `--scope local` (private, `~/.claude.json`) when
     step 1 said personal, or when a real credential has to be supplied now and sharing it isn't
     appropriate. Say which scope you're using and why — this is a real tradeoff, not a default to
     bury.
   - **OAuth servers**: `claude mcp add --transport http <name> <url>` with no credential — that's
     the whole config. Authentication is step 5's job, not this one's.
   - **Bearer-token servers, project scope**: use `${VAR}` in the header
     (`claude mcp add-json <name> '{"type":"http","url":"...","headers":{"Authorization":"Bearer
     ${SERVICE_API_KEY}"}}'`) so the committed file never carries the real value. Never ask the
     user to paste the token into chat so you can embed it — that both pollutes the conversation
     and defeats the point of using `${VAR}` at all.
   - **Bearer-token servers, local scope**: `--env KEY=value` is fine here since `~/.claude.json`
     is per-machine and private — but still don't ask the user to paste the value into chat if
     `claude mcp add`'s prompt can take it directly; if it can't, tell them the exact command to
     run themselves rather than relaying the secret through you.
   - **Stdio servers**: `claude mcp add [--env KEY=value] --transport stdio <name> -- <command>
     [args...]` — the package/binary found and verified in step 2.

5. **Write the TODO — one file, committed, not chat-only.** Write/append
   `docs/mcp-setup.md` (project docs convention — indexed by `/kerrigan:summarize`, so a teammate
   who clones the repo can find it) with one section per server just added:
   ```markdown
   ## <server-name>
   Added: <date> · scope: <project|local> · transport: <http|stdio|...>

   To activate:
   1. <exact next action — "get an API token at https://…/settings/tokens" or "run `claude mcp
      login <name>` and sign in" or "nothing — it's ready">
   2. <where the value goes, if any — "set SERVICE_API_KEY in your shell profile" or "paste when
      `claude mcp add` prompted you" — never "paste it here">
   3. Verify: `claude mcp list` should show `<name>` as `✔ Connected` (or, for a project-scoped
      server, first approve it — run `claude` interactively and accept the prompt, or `/mcp`).
   ```
   Don't write a TODO entry for a server that's already fully working with nothing left to do —
   only list what genuinely still needs a human.

6. Report tersely: which servers got added and at what scope, and the TODO's path. Do not claim a
   server is "connected" — `claude mcp add` only writes configuration; whether it actually connects
   depends on the human step in `docs/mcp-setup.md` that hasn't happened yet.
