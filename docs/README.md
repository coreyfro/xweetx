# Documentation

**Using v0.1**

| Document | For |
|---|---|
| [`release/v0.1-RELEASE-PAGE.md`](release/v0.1-RELEASE-PAGE.md) | what v0.1 is, what's on the card, how to write it, what's not in it yet |
| [`HANDTEST-v0.1.md`](HANDTEST-v0.1.md) | a 15-minute check of a v0.1 card on a real XO-1, and the release card's results |
| [`AI-TEAM.md`](AI-TEAM.md) | who makes XWEETX: one person and two AIs, what each does, and how they work together |
| [`HOW-WE-TESTED.md`](HOW-WE-TESTED.md) | how XWEETX was tested: the bench camera, the XO's own microphone, a virtual XO, the original OS side by side |

**Building and developing**

| Document | For |
|---|---|
| [`WHATS-INSIDE.md`](WHATS-INSIDE.md) | the technical tour: what v0.1 does, the layers, the design priorities, and a map of the repository |
| [`BUILDING.md`](BUILDING.md) | building the v0.1 image from source, checking it, writing a card, booting |
| [`SPEC.md`](SPEC.md) | the design: the priorities (one build for every XO, Sugar compatibility, performance), the decisions and why, the lifecycle plan |
| [`ACTIVITY-INTERFACE.md`](ACTIVITY-INTERFACE.md) | the Sugar activity interface XWEETX keeps working (D-Bus services, bundles, the Journal) |
| [`M0-BOOT-TEST.md`](M0-BOOT-TEST.md) | how one card starts both XOs, and two traps of their firmware |
| [`XO-4.md`](XO-4.md) | the XO-4: what works today and what doesn't |
| [`../patches/README.md`](../patches/README.md) | what we change in other people's software; [in plain words](../patches/upstream-drafts/EXPLAINED.md): the faults we found in Linux |
| [`SDCARD-BY-HAND.md`](SDCARD-BY-HAND.md) | making a blank XO-1 card by hand (partitions, boot files, SSH keys) |

**Measuring**

| Document | For |
|---|---|
| [`PERFORMANCE.md`](PERFORMANCE.md) | what got faster, what got slower, and the dead ends; the table v0.2 has to fill before its release |
| [`BASELINE.md`](BASELINE.md) | the first comparisons against the original OLPC OS (December 2026), and the A/B protocol |
| [`BENCH-REALWORLD.md`](BENCH-REALWORLD.md) | the everyday-tasks benchmark: the original OS against ours on one XO-1 |
| [`SDBENCH.md`](SDBENCH.md) | the SD card benchmark (it erases the card) |

**Studies and plans**

| Document | What | State |
|---|---|---|
| [`SUGAR-COVERAGE.md`](SUGAR-COVERAGE.md) | everything a child can do with Sugar, and whether we have tried it on a real XO | in use, v0.2's work list |
| [`LOCALE-FROM-MFG.md`](LOCALE-FROM-MFG.md) | how an XO starts in the language and with the keyboard it was made with | built, not yet tried on an XO |
| [`POWER.md`](POWER.md) | what the lid, the power button and folding flat do | built, not yet tried on an XO |
| [`OLPC-QOL.md`](OLPC-QOL.md) | the comforts of OLPC's own system: which we have, which come next | in use |
| [`design/COLLABORATION.md`](design/COLLABORATION.md) | sharing between XOs | works between virtual XOs; real ones are next |
| [`design/READONLY-ROOT.md`](design/READONLY-ROOT.md) | a system that never changes while it runs | decided how; not built yet |
| [`design/COMPRESSED-ROOT.md`](design/COMPRESSED-ROOT.md) | a compressed system partition | decided: no, it saves almost no time |
| [`design/GEODE-PLAN.md`](design/GEODE-PLAN.md) | the XO-1's graphics driver | waits for more measurements |

**The workshop:** the AI team's working files (the task board, the architect's notes, the agent's status, every test
report) are in [`../workshop/`](../workshop/README.md), in the open.
