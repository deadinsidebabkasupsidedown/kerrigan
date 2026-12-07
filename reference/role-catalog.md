# Role catalog (scales to 1000+ roles)

Claude Code puts the description of every agent in `.claude/agents/` into every session's
context. Fine for 5 roles, ruinous for 1000. So a big roster lives in a **catalog** instead:

- Catalog folders: `roles/` in the state folder (`kerrigan-config-check.sh state_dir`, gitignored, per install) and any folders in
  `roles_path` (`KERRIGAN_CONFIG.yaml`, colon-separated, e.g. a shared team repo of roles). Drop
  any number of role files there: same format as an agent file, plus optional `tags:`.
  ```markdown
  ---
  name: laravel-migration
  description: Writes and reviews PostgreSQL migrations for Laravel apps. Not for schema design.
  tags: [laravel, postgres, migration, database]
  model: haiku
  tools: Read, Edit, Write, Bash, Grep, Glob
  ---
  <system prompt>
  ```
- `.claude/agents/` keeps only the few roles used every day (keep it under ~20).
  `/kerrigan:spawn` writes new roles to the catalog once `.claude/agents/` has 20 or more.

## Picking a role (no big model involved)

1. `kerrigan-roles.sh match "<task in English>" 12`: BM25 over name, tags (weighted x2) and
   description, across every source, ~0.1 s for 1000 roles. The index rebuilds itself when a
   role file changes.
2. One `haiku` call gets only that shortlist plus the task and picks one name (or "none fits").
3. "None fits": closest broad role, or `/kerrigan:spawn` a new one into the catalog.

## Running a catalog role

A catalog role is not a registered agent type, so dispatch it as a general-purpose agent:
`Agent(subagent_type: "general-purpose", model: <role's model, per reference/model-tiers.md>,
prompt: <role body> + <task> + <standards dispatch block>)`. Read the body with
`kerrigan-roles.sh show <name>` → `Read` that path. The role's `tools:` line goes into the prompt
as the allowed tool list.

That `tools:` line is only a request in the prompt: a general-purpose agent still has every
tool. For a role that runs often, and always for unattended loops, `kerrigan-roles.sh install
<name>` copies it into `.claude/agents/`; from the next session it is a real agent type
(`subagent_type: <name>`) whose `tools:` and `model:` Claude Code enforces. Each session of
`kerrigan-loop.sh` is a new session, so a role installed in one is enforced in the next. Keep
`.claude/agents/` under ~20 roles: uninstall (delete the file) roles that stopped being used.

Tags are what make matching good at scale: when a role is added without tags, `spawn` adds 3-6
lowercase tags from its domain, stack and action.
