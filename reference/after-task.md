# After every task: a short critical review

Standing rule for every command that did real work (not `backlog`/`savings` status checks).
The last thing in the report, in the user's language, at most 5 bullets, only items that apply:

- **The request itself.** Be direct when the input cost more than it should have: vague scope
  that forced a clarify round, several unrelated asks in one message, a request that fights the
  project's standards or an earlier decision, a task that a script would do better than a model.
  Say what a better request would have looked like, in one line.
- **Context.** What was loaded that was not needed (whole files where a skeleton would do, docs
  re-read that are already in `PROJECT_MAP.yaml`), and what should be written down so the next
  run does not re-derive it.
- **Models.** A step that ran on a bigger model than it needed, or a cheap model that failed and
  had to be escalated (`reference/model-tiers.md`). Name the role and the tier to use next time.
- **Time.** Steps that could have run in parallel, or been batched into one agent.
- **Repeats.** The same mechanical step done for the 2nd+ time: offer `/kerrigan:routinize`.

Back each point with something concrete from this run (the real usage from
`kerrigan-usage.sh` when it was taken, a file name, a step). No generic advice, and nothing at all
when the run was already lean: then say "nothing to optimize" in one line.
