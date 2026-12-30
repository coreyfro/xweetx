# N49 scope assessment — 4 of the 9 named activities are not on the N46 VM pair

**Cron run 2026-12-30 09:00 PST. Task: N49 (top BUILD; dep N48 done). Verdict: scope gap — the missing activities need an architect decision to stage. N49 marked `ask`.**

## What N49 asks
Measure which activities share (A-195) on the VM pair through N48's UI path, one row each: **Paint, TurtleArt, Memorize, Read, Pippy, Speak, Calculate, one v0.3 bundle** (+ TurtleBlocks per A-226). For each: does the Share button exist, does B see it in the Neighborhood, does the join complete (members + tube), does shared state move. One line each in a table, screenshot per pass, table goes into D85. "No fixes in this row."

## What is actually on the pair
The N46 pair (n46-vm-a :2246 / n46-vm-b :2247, kernel 6.18.70-olpcmodern, multicast route live on both) carries **9** activities: Calculate, Chat, Maze, Memorize, Paint, Read, Terminal, TurtleBlocks, Write.

| N49 names | Installed? | Note |
|---|---|---|
| Paint | yes | |
| Memorize | yes | |
| Read | yes | |
| Calculate | yes | |
| TurtleBlocks | yes | A-226 add |
| TurtleArt | **no** | buildroot pkg `sugar-activity-turtleart` exists in the repo but is not installed |
| Pippy | **no** | no buildroot package anywhere |
| Speak | **no** | no buildroot package anywhere |
| v0.3 bundle | **no** | no v0.3 image built (N61 is todo) |

**5 of 9 are measurable now; 4 are not.**

## Why this is an architect decision
Completing N49 as written needs either the 4 staged or the row rescoped:
- TurtleArt is buildable from the existing package, but installing it is a package/image change and N49 says "no fixes in this row."
- Pippy and Speak have no package — they would need OLPC upstream sourcing and packaging.
- The v0.3 bundle is undefined until N61 produces an image.

## Question for the architect
Stage the four missing activities (and how), **or** rescope N49 to the five installed? Either way the five installed are measurable on the pair as it stands.

## Environment verified (ready whichever way this goes)
- Both guests answer SSH from smarty; kernel 6.18.70-olpcmodern; multicast `224.0.0.0/4 dev eth0` live on both.
- Guest A has a Sugar session up — the **original**, running since the 12-29 boot (frame `jarabe.main`, zygote, telepathy-salut all alive).
- **Cleanup note:** this run briefly started a *second* Sugar session on guest A by mistake (the pair already had one up since boot). It was stopped and removed; the original session is intact and no leftover processes remain. Guest B untouched.

## Not done this run
No activity was measured (the gap makes the row un-completable as written, and it is a multi-hour measurement). No image/package change (that is the decision being asked for). Repo up to date; no new architect notes to ack (A-407 acked 07:45).