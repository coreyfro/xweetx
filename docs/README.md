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
| [`M0-BOOT-TEST.md`](M0-BOOT-TEST.md) | how one card is meant to boot both XOs (the Open Firmware script), and testing it by hand |
| [`SDCARD-BY-HAND.md`](SDCARD-BY-HAND.md) | making a blank XO-1 card by hand (partitions, boot files, SSH keys) |

**Measuring**

| Document | For |
|---|---|
| [`BASELINE.md`](BASELINE.md) | the first comparisons against the original OLPC OS (December 2026), and the A/B protocol |
| [`BENCH-REALWORLD.md`](BENCH-REALWORLD.md) | the everyday-tasks benchmark: the original OS against ours on one XO-1 |
| [`SDBENCH.md`](SDBENCH.md) | the SD card benchmark (it erases the card) |

**Plans for after v0.1**

| Document | What |
|---|---|
| [`COLLABORATION.md`](COLLABORATION.md) | activity sharing between XOs, the v0.2 headline |
| [`OLPC-QOL.md`](OLPC-QOL.md) | OLPC's quality-of-life features: which v0.1 has, which come next |
| [`GEODE-PLAN.md`](GEODE-PLAN.md) | the XO-1 graphics driver: what's measured, what's next |
| [`COMPRESSED-ROOT.md`](COMPRESSED-ROOT.md) | a compressed root filesystem: the design study, and why the root stays ext4 |

**The workshop:** the AI team's working files (the task board, the architect's notes, the agent's status, every test
report) are in [`../workshop/`](../workshop/README.md), in the open.
