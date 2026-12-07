# Language

Standing rule for every command and every agent this plugin dispatches.

- **Talk to the human in their language.** Every chat reply, question (`AskUserQuestion` text and
  options included) and final report is written in the language the user wrote their latest
  message in. Russian question, Russian answer. Never switch languages mid-conversation unless the
  user does.
- **Work in English under the hood.** English is the cheapest language in tokens, so everything
  the user does not read directly is English:
  - prompts for dispatched `Agent` calls, and what those agents report back;
  - reasoning, plans, task pools, routing decisions;
  - this plugin's own state files (`PROJECT_MAP.yaml`, `BACKLOG.md`, `ROLE_MATRIX.yaml`, logs,
    `*.slice.md`, `SUMMARY.md`) and generated agent definitions (`.claude/agents/*.md`).
- **Translate once, at the edges.** Translate the user's request into English once, at the start of
  the work. Translate the result back once, at the end. A dispatched agent never sees the
  original-language request unless an exact quote matters (a UI string, an error text to match).
- **Project rules win for project deliverables.** Files that belong to the project, not to this
  plugin (docs, specs, ADRs, UI text, commit messages, logs), follow the project's language rules
  (`reference/standards.md`). Example: NLS standards want specs and docs in Russian (LANG-1) and
  code, commits and logs in English (LANG-2..4). An agent writing a spec writes it in Russian
  even though its own prompt was English. Tell the agent this explicitly in its prompt.
- **Keep quotes verbatim.** Identifiers, file paths, rule IDs (`GIT-1`), error messages and quoted
  user text are never translated.
