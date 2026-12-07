# Project standards

Standing rule: when a project has written standards, every command and every dispatched agent
follows them. Kerrigan's own defaults apply only where the standards are silent.

## Where standards come from (first match wins, per project)

1. The project's `CLAUDE.md` section on deviations (`## Отступления от общих правил` /
   `## Deviations`). A deviation listed there beats the shared rule and any kerrigan step (AI-10).
2. The project's own copy of shared rules: `docs/standards/rules/*.md` (NLS layout, synced by the
   standards repo's `bin/sync`), plus the files `CLAUDE.md` pulls in with `@` imports.
3. `standards_path` in `KERRIGAN_CONFIG.yaml`: a checkout of the shared standards repo (e.g.
   `nls-kz/standards`), used when a project has no local copy yet.
4. Nothing found: kerrigan defaults, and say once in the report that no standards were found.

`PROJECT_MAP.yaml` records which source each project uses (`/kerrigan:init`), so no command has
to search for it again.

## How to load them cheaply

- Never paste every rule file into a prompt. Rule files are short and numbered (`GIT-1 · MUST ·
  …`); give an agent the rule IDs and file paths that fit its task and let it `Read` them.
- Default set per task kind (NLS prefixes; map to the project's own if it uses others):
  - any code change: `SPEC`, `CHK`, `GIT`, `AI`, `LANG` + the stack's file (`BE`/`GO`/`FE`/`MOB`/`LINT`);
  - API work: + `API`, `INT`; DB work: + `DB`; infra: + `OPS` (AI-4: ask before touching it);
  - mobile release: + `REL`; dependency bumps: + `DEP`.
- If the project ships skills for a step (`.claude/skills/nls-spec`, `nls-commit`,
  `nls-pull-request`, `nls-review`, `nls-tdd`, `nls-migration`, …), route that step to the skill
  instead of improvising it.

## What changes in kerrigan's behavior

- **Spec first (SPEC-1/2).** A task that changes behavior gets a spec (`specs/KEY-####-name.md`)
  before code. `decompose`/`vibe`/`orchestrate` put "write spec → human approves → tests → code"
  as the step order, and stop at "human approves".
- **Done means checked (AI-7, CHK-1, PROC-1).** An agent's work is done only when the project's
  check command (`make check`, or the one in `CLAUDE.md`) is green. The report lists what was
  checked and what was not. A failed check is reported as failed, with output.
- **Commits (GIT-1, LANG-2).** When committing is allowed at all (`reference/commit-policy.md`),
  use the project's message format, e.g. `type(module): description #KEY-####`.
- **Never invent (AI-6, SPEC-3).** No made-up ticket keys, hosts, versions or business rules: ask.
- **Human confirmation (AI-4, GIT-5).** Push and merge need an explicit yes: the user's grant in
  the request, or a `git_permissions` level they set themselves (`reference/commit-policy.md`).
  Rebase, DB wipes, CI/infra edits and anything else sent to an external system need their own
  yes each time. AI-5 actions (force push, reading
  secrets, `--no-verify`) are never done.
- **Language.** Project deliverables follow the project's language rules
  (`reference/language.md`).

## Dispatch line

Every prompt for a code-writing or doc-writing agent carries one short block, in English:

```
Project: <path>. Read <path>/CLAUDE.md first; its deviations section overrides shared rules.
Rules for this task: <IDs> in <path>/docs/standards/rules/. Use project skills: <list or none>.
Done = `<check command>` green; report what was and was not checked.
```
