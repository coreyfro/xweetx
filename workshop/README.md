# The workshop

XWEETX is built by one person and an AI team: Claude (Anthropic) as the architect, and Hermes, an agent running a
local model on the owner's own hardware, doing the builds and the testing on real XOs. This folder is where that team
works. It's kept in the open on purpose: every decision, test and mistake is here. For the product itself, start at
the [front page](../README.md) and [`../docs/`](../docs/README.md); for the story of the testing, read
[`../docs/HOW-WE-TESTED.md`](../docs/HOW-WE-TESTED.md); for who does what, [`../docs/AI-TEAM.md`](../docs/AI-TEAM.md).

| Path | What |
|---|---|
| [`TASKS.md`](TASKS.md) | the task board: every open job and who it waits on (`tools/next-task.py` reads it) |
| [`HERMES-NEXT.md`](HERMES-NEXT.md) | the mailbox: what is true now, and the architect's live notes to the agent |
| [`reports/HERMES-STATUS.md`](reports/HERMES-STATUS.md) | the agent's own status: what it's doing now, what it found |
| [`STATUS.md`](STATUS.md) | the project log for the owner, newest first |
| [`OWNER-TODO.md`](OWNER-TODO.md) | what only the owner can do (writing cards, anything public) |
| [`HERMES-START.md`](HERMES-START.md) | the agent's manual, and the briefing that starts a fresh agent chat |
| [`WORKPACKAGES.md`](WORKPACKAGES.md) | the work plan and the rules every agent follows: hardware safety, evidence, the XO lock |
| [`SMARTY.md`](SMARTY.md) | the build workstation and its rules |
| [`XO4-BOOT-CHECKLIST.md`](XO4-BOOT-CHECKLIST.md) | starting the XO-4 for the first time |
| [`reports/`](reports/) | every dated test and build report, with commands, raw output and conclusions |
| [`history/`](history/) | everything finished: [the done tasks](history/TASKS-done.md), older notes, status entries and reports, and the v0.1 release checklists |
| [`recon/`](recon/), [`logs/`](logs/) | the first survey of the original XO software, and raw serial captures |

The names are the team's own shorthand: task IDs such as K37 or N57 are rows in `TASKS.md`, and "A-240" is an
architect note: `tools/note.py A-240` prints it, `tools/next-task.py --show K37` prints a task.
