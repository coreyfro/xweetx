# N48 evidence — cron-0630: the shared-editing demo (A-245 item 1)

2026-12-24 ~06:31–06:41 PST, cron run. The VM pair of N46/N48 (A=:2246 Alpha,
B=:2247 Bravo, smarty), Write room `e2eaf1518452d55e646f58565152d84cfc141808`,
both sides members ['1','2'] with tubes before and after the test.

**Question (A-245 item 1):** with both XOs joined to the shared Write, does
text typed on one appear on the other?

**Answer: NO — both directions negative.** Controlled test, full log in
`ATTEMPT-LOG.txt`:

| step | shot | result |
|---|---|---|
| baseline | `c0630-base-a.png` / `-base-b.png` | A canvas already held `cronA245` (cron-0500's undocumented attempt — record correction in the log); B blank |
| A types `cron0630A` | `c0630-a-typed.png` | A shows `cronA245cron0630A` — local echo works |
| +8 s, look at B | `c0630-b-after-a.png` (+`-zoom`) | B still BLANK; frame diff vs baseline = 56 px, all at the caret (`diff-b-base-vs-postA*.png`) |
| B types `cron0630B` | `c0630-b-typed.png` (+`-zoom`) | B shows `cron0630B` — local echo works |
| +8 s, look at A | `c0630-a-after-b.png` (+`-zoom`) | A unchanged (`cronA245cron0630A`); diff 54 px = caret/pointer noise |

The transport is not the failure — members ['1','2'] + tube channels present
on both sides before AND after (same probe class as the accepted join
evidence). What does not move is the document content itself: Write/AbiWord
in this image does not relay text between participants. Per A-245: **a v0.2
finding, not a v0.1 blocker.** No image change; freeze holds.

Harness: `n48-write-type.sh` (click into the AT-SPI drawing area
6,114,1253,680 at 640,400, then type); shots via `~/n46-vmharness.sh <A|B>
shot`; probes via `../cron0500-20261224/n48-roomprobe.sh`. Guest clock is UTC
(mislabeled "PST" by the script's date string); all logged times are Pi local.
