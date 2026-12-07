# Model tiers and agent cost

Default split: the main thread (the orchestrator) runs on whatever model the user started
(`opus`, `fable`); every dispatched worker runs on `haiku` or `sonnet`. `KERRIGAN_CONFIG.yaml`
`worker_models` lists the tiers workers may use (default `haiku,sonnet`). A worker never runs on
`opus`/`fable` unless the user adds it there.

## Picking the tier (cheapest that can do it)

- `haiku`: routing, picking a role from a shortlist, summaries, scans, formatting, mechanical
  edits across many files with a clear pattern, test runs and triage of their output, port
  modules that are a straight translation with a parity test already written.
- `sonnet`: writing or changing behavior, specs, tests, reviews, anything that needs judgment
  across more than one file, port modules without a ready parity test.
- The orchestrator: decomposition of a big or vague request, conflicts between agents, decisions
  that need the whole conversation. Keep these in the main thread, do not dispatch them.

Always pass `model:` explicitly on every `Agent` call. Never leave a worker to inherit the main
thread's model: that silently runs the whole swarm on the most expensive tier.

## Escalation instead of over-provisioning

Start a worker on the cheapest tier its role allows. If it fails the done gate
(`kerrigan-verify.sh` FAILED) or reports it could not finish, re-dispatch once on the next tier
up with the failure output attached. Record the escalation (`kerrigan-log.sh delegate ...` route
column: `haiku->sonnet`). A role that escalates on most of its tasks gets its default tier raised
by `/kerrigan:regroup`; a `sonnet` role whose tasks always pass first time is a candidate for
`haiku`.

## Measuring it

Note the start time (`date -u +%Y-%m-%dT%H:%M:%SZ`) before dispatching, and run
`kerrigan-usage.sh --since <start> --log "<task>"` when the task ends. It prints real tokens per
model and per subagent from Claude Code's own transcripts. `regroup` and the after-task review
(`reference/after-task.md`) read `TASK_USAGE.md` instead of guessing.
