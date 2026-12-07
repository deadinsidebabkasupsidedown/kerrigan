# Init gate

Standing rule: every command in this plugin — except `init` itself (which produces the thing being
checked), `config` (must be runnable on a project `init` hasn't touched yet), and `compat` (a pure
syntax bridge that just re-dispatches to the real skill, which gates on its own) — checks whether
the project has been mapped before doing its own work.

- Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first, no model call. It reports
  `INITIALIZED` (exit 0, `PROJECT_MAP.yaml` exists) or `NOT_INITIALIZED` (exit 1).
- On `NOT_INITIALIZED`: stop before any other step and ask the user — run `/kerrigan:init` now
  (recommended), or proceed without it just this once. Never silently proceed on an unmapped
  project; that's exactly the "guessing on its first invocation" scenario `init` exists to prevent.
- `backlog` and `savings` are exempt too — both are pure "print the current file as-is, no model
  call" status checks that already degrade gracefully with no state at all (an empty/missing
  `BACKLOG.md` or `TOKEN_SAVINGS_LOG.md` is already handled as a normal case in each). Gating them
  would add friction with nothing real to protect.
- The common case (already initialized) costs exactly one script call — same discipline as
  `reference/context-economy.md`'s reconcile-first pattern, and `slice`'s own scan-first step.

This is a deliberate reversal of `init`'s own original framing ("nothing else in this plugin hard-
depends on init having run") — every gated command now hard-depends on it, or at minimum asks
before proceeding without it.

Under `autonomy: unattended` (`reference/autonomy.md`) there is nobody to ask: `NOT_INITIALIZED`
ends the run with `KERRIGAN_BLOCKED: not initialized`; `init` itself is attended-only.
