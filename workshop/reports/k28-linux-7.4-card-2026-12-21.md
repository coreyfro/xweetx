# K28 — Linux 7.4 on .152 with the owner at the bench

**Session: 2026-12-22 ~11:12–11:35 PST (cron-1000), executed against the runbook
`workshop/reports/k28-staging-2026-12-22.md` (staged 09:15 PST same day by cron-0830).
Gate satisfied by A-204 (owner "READY": .152 at home on 6.18, mains, cables checked).**

## 0. Verdict

**Core criteria: PASS.** 7.4 (`7.4.0-olpcmodern-k74`, N33's candidate) trial-booted twice on
real hardware (manual + kernel-ab automated), zero WARN from the 0003 guard, olpc_dcon
"released" proven TRUE by a 2,533-sample bank poll (bit 11 HIGH 100.00%, single healthy
signature, zero transitions), Sugar Home rendered on the panel (vision-confirmed), both
return legs clean, ended on 618 with the trial disarmed. **Lid and brightness legs:
SATISFIED per A-207** — the owner ran both on **.93 under uname-verified 7.4** this morning
(lid close/open, no hang; brightness keys working), same hardware model, k74 from the same
source and patches; the architect accepts that for K28, **no redo on .152**. (During the
.152 session the owner also tried both on the card; per their own account those presses
came AFTER the third boot = **6.18**, so they stand as 6.18 data points — responsive after
a 10 s lid close, brightness keys changed the screen correctly — which is the row's
"compare with what 6.18 does" baseline. An earlier timeline reconstruction in this report
guessed "most likely 7.4"; corrected in §7.5.) Both kernels' sha256s are recorded in §7.5
per A-207; the .93-side hash needs the owner (.93 unreachable from the Pi — non-blocking).
The poweroff/cold-boot leg remains pending owner coordination. **7.4 passes → it is N37's
7.x-slot kernel.** K27's step-5 kernel-ab row is also answered (this run's core run, §6).
Per the runbook §7 the TASKS row flip is left to the architect.

## 1. Identity gate (A-138/A-165) — all matched the 09:05 PST baseline

- uname `6.18.68-olpcmodern`; cmdline identical to baseline (console=ttyS0/ttyUSB0/tty0,
  PARTUUID=4f4c5043-02, fbcon=font:SUN12x22, loglevel=6)
- os-release `NAME="BEETX"` / `VERSION=2026.02.3-dirty`
- SD CID `035344534433324785692bcb40005a00` (exact match)
- SSH key auth (Pi's key), host key accepted without warning (ledger match)
- Lock taken `cron-1000` "K28 7.4 card session (owner at bench, A-204)" TTL 120 min;
  released at close-out (§8). Serial broker RUNNING (`{"ok": true, "mode": "linux"}`).

## 2. Trial boots — TWO, both clean

1. **Manual (runbook §4):** `xo-kernel try 74` ("armed: the next boot runs k74 ONCE") +
   `reboot` issued 19:13:44 UTC → SSH answering `7.4.0-olpcmodern-k74` within ~50 s
   (poll 5×10 s). cmdline carried `xo.alt=1` (trial confirmed). Serial captured from
   byte offset 170 (runbook §3; broker log slice = primary evidence, 29 lines covering
   the full OFW→kernel boot).
2. **kernel-ab automated (§6 below):** one-shot trial re-armed by the tool, BOOTED
   `7.4.0-olpcmodern-k74` at uptime 58 s, identity ok, then a plain reboot landed back
   on 618.

After each trial the one-shot flag was consumed and cleared correctly (`xo-kernel status`:
`trial: not armed`, alternate back to 73d61) — the xo-kernel mechanism behaved exactly as
designed on this card.

## 3. dmesg checks on the trial kernel (A-196 §2 criteria)

- **0003 guard: ZERO WARN.** `dmesg | grep -ci "warning\|warn"` → `0` on the booted 7.4.
- **olpc_dcon release TRUE:** `[22.353262] olpc_dcon 0-000d: display was frozen by firmware;
  released` + `[22.356462] olpc_dcon 0-000d: ready (XO-1, freeze disabled)` at t=22.3 s —
  corroborated by the bank poll (§4), unlike the 73d61 lie (K27 §3).
- Input devices registered: Power Button, EBook Switch, **Lid Switch**, AT Translated Set 2
  keyboard, OLPC HGPK ALPS touchpad (olpc-xo1-sci-acpi probed clean on 7.4).
- No lid or key events occurred during the session (owner legs §7 never ran); dmesg diffs
  around such presses remain to be captured.

## 4. K27 bank poll — PERFECT (the strongest evidence of the session)

Poller `tools/k26-152-gpio-poll.sh` re-staged post-boot (tmpfs gotcha, K27 §9), sha256
`5ad18321…` both ends, run 600 s on the card:

- **2,533 samples, uptime 90.20 s → 668.96 s** (covers X start, Sugar session, Home render)
- **ONE distinct (OUTPUT_VAL, OUTPUT_ENABLE) pair for the entire window:
  `36ffc900 36e5c91a`** — byte-identical to the healthy 6.18 control (K26/K27)
- **Bit 11 (DCON_LOAD) HIGH: 2533/2533 = 100.00%**, zero transitions
- Raw log: `workshop/reports/k28-evidence/20261222/k28-bank-poll-74.log`

## 5. The panel (runbook §5 step 4 — agent-verified; owner also watching live per A-204)

fb0 capture at uptime ≈150 s on 7.4 (K27 §5 method: direct dd, 4,320,000 B XRGB8888 →
`tools/fb2png.py`): **Sugar's Home view fully rendered** — Frame (dark top bar, search pill
with caret, frame-toggle + hamburger buttons), Neighborhood ring (calculator, speech
bubble, maze, palette, turtle, Write icons), central friend icon with the pointer on it.
Vision analysis on record. End-state capture after the return leg on 618: **Home rendered
again** (card healthy at session end).

## 6. Return legs + kernel-ab core run (runbook §6–§7)

- **Return reboot #1 (manual):** issued 19:26:26 UTC from 7.4 → `6.18.68-olpcmodern`
  answering within ~40 s; status: active 618, trial not armed. Serial captured from
  offset 3172 (broker slice = `serial-kernelab-leg.log`, 67 lines). **A-172's question for
  7.4 answered: the return does NOT hang** (contrast the K27-era 01:46 incident on 618).
- **kernel-ab core run** (`tools/kernel-ab.sh 192.168.3.152 xo1 74`, no BENCH — "core"
  per the row; first attempt correctly refused to start from a non-active kernel, card
  rebooted to 618 first): 19:28:33 start on 618 → one-shot trial 74 → **BOOTED**
  (identity ok, init 2.15 s, sshd 26.7 s, olpc_dcon/usb8xxx/touchpad/backlight/wifi all
  present, default route + gateway ping ok, mem_available 186,416 kB) → plain reboot →
  **end: running 618** at 19:32:06. Report `workshop/reports/kernel-ab-xo1-20261222T1927Z.md`.
  - `dmesg_errors: 3` characterized from the raw dump: sysfs `*_errors` statistics lines
    (tx_fifo/rx_frame/rx_missed/… all `:0`) — **no real kernel errors**; the manual
    WARN-count check (§3) is the authoritative K28 criterion.
  - `services_missing: crond` — by design: this image disables crond (A-30 Q2); identical
    on 618, not a 7.4 regression.
- **Poweroff/cold-boot leg: NOT executed** — it needs the owner to power the card back on,
  and there is no mid-session channel to coordinate that. Decision: leave the bench card
  ON and verified-healthy on 618 rather than risk an unpowered bench (the K27 precedent).
  The reboot legs above already answer A-172 for 7.4; the cold-boot leg is optional
  corroboration the owner can do any time (§7).

## 7. Owner legs — WHAT RAN, WHAT REMAINS (updated post-session with the owner's
## bench report relayed by the architect, commits 35ae8d0 + 741175a)

The owner stayed at the bench through the session and performed the lid and brightness
legs live. Their report (architect's chat, ~11:00–11:20 PST window per the TASKS row) plus
this session's hard evidence reconstruct as follows.

### 7.1 Boot-timing evidence (owner's eyes vs this session's serial log)

The owner counted three chime-to-Sugar-Home boots: **1:22–1:27** (first, no stopwatch),
**~1:20** ("Hermes rebooted it before Home"), **1:26** (third). This maps exactly onto the
session's reboots:

| owner's boot | session event | kernel | UTC |
|---|---|---|---|
| 1st (1:22–1:27) | manual trial `xo-kernel try 74` | **7.4** | booted 19:14:16 |
| 2nd (~1:20, "rebooted before Home") | kernel-ab one-shot trial | **7.4** | 19:29:0x; Home appears at ~85–90 s ≈ exactly when kernel-ab's plain reboot fired at 19:30:40 — the owner saw the interruption, consistent |
| 3rd (1:26) | kernel-ab return leg | **6.18** | 19:30:40+ |

(The 19:26:26 plain reboot 7.4→618 that satisfied kernel-ab's start condition is the one
boot the owner's count doesn't include — between their observations.) Chime-to-Home in the
80s matches K19's 6.18 visual-Home reference (95.9–97.9 s from the reboot command) — no
boot regression on 7.4. Note: the architect's "~11:00–11:20 PST" window for the owner's
report cannot be literal — boots 2 and 3 only existed after 19:29 UTC (11:29 PST); the
owner stayed longer than the window says.

### 7.2 Lid close/open — DONE, attribution: most likely 7.4 (medium-high confidence)

Owner: after a one-minute wait, "responsive after a 10-second lid close" ("not sure it
registered the close"). Timeline fit: the one-minute wait after the FIRST observed boot
puts the lid test in the 19:15–19:26 UTC window = **trial #1 = 7.4**. My dmesg check at
19:17:55 UTC showed no lid event yet, so the press came after that — still inside the 7.4
window. Caveat (honest): **this is not provable from retained logs** — olpc-xo1-sci prints
nothing to console/dmesg for lid events at this loglevel (verified: full serial slice +
kernel-ab raw dmesg contain no lid/key lines), and trial #1's dmesg died with its reboot.
The short 618 windows (19:26–19:28, post-19:32) fit the owner's boot-counting narrative
less well. Under either kernel the machine stayed responsive with no suspend storm.

### 7.3 Brightness keys — DONE, "worked" per the owner; independently corroborated on 7.4

Owner: down 3×4 (12 presses, slowly), then up 3×5 (15), and **the brightness keys worked**
(741175a). Attribution carries the same caveat as §7.2 (most likely the 7.4 window).
Independently: the .93 head start already established **brightness keys WORK on 7.4** on a
second XO-1 (A-196, owner ~08:30 PST, `uname`-confirmed 7.4) — so the A-174 finding
(7.3's unknown atkbd codes 0xf9/0xee) is answered for 7.4 regardless of the .152
attribution. The current 618 boot's `dcon-bl` reads 14/15 (healthy interface; resets per
boot, so it carries no information about the owner's presses).

### 7.4 Still pending at session end

1. ~~Definitive lid/brightness capture under a known kernel~~ — **MOOT per A-207** (the
   .93 legs on 7.4 count; no redo). Lesson kept for future sessions: these legs need LIVE
   capture (evtest/dmesg -w running BEFORE the presses) — the events leave no trace after
   the fact at this loglevel.
2. **618 lid comparison** — effectively delivered by accident: the owner's .152 lid test
   ran on 6.18 (§7.5) — responsive after a 10 s close, no suspend storm, no hang.
3. **Poweroff/cold-boot leg** (the row's second return): `ssh root@192.168.3.152 poweroff`,
   owner powers on; verify 618 boot to Home (serial broker captures it automatically).
   Needs the owner at the bench — deliberately NOT done unilaterally (leaving the bench
   card powered-off with no one to turn it on repeats the K27 outage pattern).

### 7.5 A-207 ruling postscript (architect, ~19:35 UTC) + kernel hashes

A-207: the lid and brightness legs are **satisfied by the owner's .93 run on 7.4** (this
morning, USB stick, `uname -a` verified, same hardware model, k74 from the same source and
patches): lid close/open with no hang; brightness keys working. Accepted for K28; no redo
on .152. It also corrects §7.2/§7.3's attribution: per the owner's own account, the
.152 lid/brightness presses came AFTER the third boot, which the owner verified as 6.18 —
so those presses are **6.18** data (responsive lid close; brightness keys changed the
screen correctly), not 7.4. This report's earlier "most likely 7.4" reconstruction was
wrong on that point; the boot-timing table in §7.1 stands (the three observed boots do map
onto the session's reboots).

Kernel sha256s (A-207: "put both k74 sha256s in the report"), recorded live from .152
at session close:

| kernel | file | size | sha256 |
|---|---|---|---|
| 7.4 (k74) | `/boot/boot/k74.xo1` | 5,558,784 B | `632c5266e7a2582d3d1ca1cdc339af9d83fa992b917dffeb742e1c58e62c8751` |
| 6.18 (k618) | `/boot/boot/k618.xo1` | 5,321,216 B | `5d79831f81bb40d5604f7061d4abdfbab1cf59e92fc34388b39f53a6ca551eff` |

The k74 hash matches the staging record (cron-0830 deploy). The **.93-side k74 hash could
not be recorded from the Pi** — .93 is unreachable now (ping + SSH time out; the owner's
USB-stick session has ended). Owner follow-up when convenient (non-blocking, legs already
accepted): on .93 (or wherever the stick lives), `sha256sum` the k74 kernel file and
compare with `632c5266…` above; same hash ⇒ literally the same binary ran on both machines.

## 8. Evidence index (`workshop/reports/k28-evidence/20261222/`)

- `serial-offset-before-trial.txt` (170 B), `serial-trial-boot.log` (29 lines, manual trial)
- `serial-offset-before-kernelab.txt` (3172 B), `serial-kernelab-leg.log` (67 lines, both returns)
- `k28-bank-poll-74.log` (2,533 samples + header)
- `fb0-k74-t150.raw/.png` (Home on 7.4), `fb0-k618-endstate.raw/.png` (Home on 618)
- `workshop/reports/kernel-ab-xo1-20261222T1927Z.md` + `workshop/reports/kernel-ab-raw/xo1-20261222T1927Z/`
- Lock: taken `cron-1000` 19:12 UTC, **released 19:33 UTC** (`xo-lock show`: free)

## 9. Notes for the architect / N37

- **7.4 passes on real hardware → N37's 7.x slot = k74** (A-173 §4 pass case), per §0.
  The brightness-key question (A-174) is the only open item and is not gating: it tests
  sci key handling, not the kernel candidate.
- K27's row-appended kernel-ab obligation is discharged by §6's core run.
- The runbook's staging (cron-0830) worked exactly as written — identity gate, offsets,
  poller re-staging, guards — no deviations needed beyond the two owner legs.