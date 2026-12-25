# The workshop

XWEETX is built by one person and an AI team: Claude (Anthropic) as the architect, and Hermes, an agent running a
local model on the owner's own hardware, doing the builds and the testing on real XOs. This folder is where that team
works. It's kept in the open on purpose: every decision, test and mistake is here. For the product itself, start at
the [front page](../README.md) and [`../docs/`](../docs/README.md); for the story of the testing, read
[`../docs/HOW-WE-TESTED.md`](../docs/HOW-WE-TESTED.md); for who does what, [`../docs/AI-TEAM.md`](../docs/AI-TEAM.md).

| Path | What |
|---|---|
| [`TASKS.md`](TASKS.md) | the task board: every job, who it waits on, and its result (`tools/next-task.py` reads it) |
| [`HERMES-NEXT.md`](HERMES-NEXT.md) | the mailbox: the architect's numbered notes to the agent, newest first |
| [`reports/HERMES-STATUS.md`](reports/HERMES-STATUS.md) | the agent's own status: what it's doing now, what it found |
| [`STATUS.md`](STATUS.md) | the project log for the owner, newest first |
| [`OWNER-TODO.md`](OWNER-TODO.md) | what only the owner can do (writing cards, anything public) |
| [`HERMES-START.md`](HERMES-START.md) | the agent's manual, and the briefing that starts a fresh agent chat |
| [`WORKPACKAGES.md`](WORKPACKAGES.md) | the work plan and the rules every agent follows: hardware safety, evidence, the XO lock |
| [`SMARTY.md`](SMARTY.md) | the build workstation and its rules |
| [`RELEASE-v0.1.md`](RELEASE-v0.1.md), [`RELEASE-NOTES-v0.1.md`](RELEASE-NOTES-v0.1.md) | the owner's release checklist and release notes for v0.1 (the public text is [`../docs/release/`](../docs/release/)) |
| [`reports/`](reports/) | every dated test and build report, with commands, raw output and conclusions |
| [`history/`](history/) | older reports and archived mailbox notes (November 2026 onward) |
| [`recon/`](recon/), [`logs/`](logs/) | the first survey of the original XO software, and raw serial captures |
| the rest | one-off checklists and audits from along the way (`M2-STOCK-CHECKLIST.md`, `XO4-BOOT-CHECKLIST.md`, ...) |

The names are the team's own shorthand: task IDs such as K37 or N57 are rows in `TASKS.md`, and "A-240" is an
architect note in `HERMES-NEXT.md`.
