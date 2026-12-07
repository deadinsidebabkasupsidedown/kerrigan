# Workspace mode

Kerrigan can be installed one directory above several projects:

```
work/                      <- workspace root (not a git repo)
  .claude/skills/kerrigan  <- this plugin
  .claude/agents/          <- agents generated for the projects below
  CLAUDE.md                <- generated index of the projects (optional)
  ad/        (git repo, own CLAUDE.md, .claude/skills, docs/standards, ...)
  billing/   (git repo, ...)
```

`scripts/kerrigan-init.sh` detects this automatically: the root is not a git repo, but git repos
sit one or two levels below it. Set `KERRIGAN_ROOT=<dir>` to point the scripts at another root.

## Why init has to pull harnesses in

Claude Code started in `work/` does not load each project's `.claude/agents/`, and loads a
project's `CLAUDE.md` only when it touches files there. So kerrigan does it on purpose:

- `PROJECT_MAP.yaml` gets a `projects:` list. Per project: path, stack, instructions files and
  their `@` imports, deviations section (yes/no), project skills, project agents, standards
  source and version, specs/ADR folders, check command, what is missing.
- Commands that work on a project read that project's entry, then its `CLAUDE.md`, before
  dispatching anything (`reference/standards.md`, "Dispatch line").
- Project skills are used by path: a dispatched agent is told to `Read`
  `<project>/.claude/skills/<name>/SKILL.md` and follow it.

## Generated agents

Agents that the projects need are written to `work/.claude/agents/`, the folder Claude Code
actually loads, named `<project>-<role>` (e.g. `ad-backend`, `ad-mobile`). A project agent that
already exists in `<project>/.claude/agents/` is copied up under the prefixed name instead of
being regenerated. Each generated agent's body names its project path, its `CLAUDE.md`, its rule
IDs and its check command, in English (`reference/language.md`).

## Filling in missing config

Init lists what is missing per project (`settings: MISSING`, `standards: MISSING`, no
`CLAUDE.md`, no check target). It offers fixes, all inside the project and all only after an
explicit yes (AI-4):

- no `docs/standards/`: run `<standards_path>/bin/sync <project>`;
- no `CLAUDE.md`: draft one from `<standards_path>/templates/CLAUDE.md`, filled from the scan,
  with every unknown left as a visible `<placeholder>` (AI-6: never invent a lead, a Jira key);
- no `.claude/settings.json`: copy `<standards_path>/templates/.claude/settings.json`.

Never overwrite an existing file. Show the list, ask once, apply what was approved.
