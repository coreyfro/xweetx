# O12 status block — cron lane, 2026-12-16 ~15:30–17:40 PST

## Architect notes acknowledged

- **A-94** (86c84d8, latest note as of this run — no A-95+ exists; be559d1 touched tools/ only, not docs): D1 ACCEPTED — the zygote is the lever, not Cython (GI 51%, bytecode 6%); N24 ACCEPTED — `ceca82e3` is the v0.1 candidate, O13 writes it AFTER the TUI session finishes K14 on the current card; D19/N19 → P3; D25 docstring hunt opened (`gi/docstring.py::_generate_callable_info_doc` at 0.37s inside a 7s import). All noted; none require cron-lane action this cycle beyond V1, which is now done (below).

## V1 — VM pre-flight of the card session: DONE (two runs + diagnosis)

Task (TASKS.md row V1, per A-88/A-93): pre-flight the card session on the D24
virtual XO-1 with c1ddc867's rootfs; say which results carry to hardware and
which don't. Runner: `tools/v1-session/run-v1.sh` (55ebff6) — runs the SHARED
step files unmodified; VM adaptations live in the runner, never in
tools/o12-session/.

### Runs

- **Run 1** (16:46, pristine VM): evidence `workshop/reports/v1-evidence-20261216-1646/`.
  Result: everything non-GUI passed; every Atspi-name-driven GUI step failed.
  Root cause found below (a stray modal context menu + a double-click bug).
- **Diagnosis** (17:00–17:20): isolated the failure mechanism (see matrix).
- **Run 2** (17:12, VM left in list view after the diagnosis single-click;
  TUI session's uncommitted run-10 WIP in tree — find_node `--showing`, step
  hardening): evidence `workshop/reports/v1-evidence-20261216-1712/`. Steps 00b–04
  completed; K16 killed at 4/4 launch TIMEOUTs (pattern conclusive; remaining
  3 activities would add no new information).

### Result matrix (empirical, VM = same rootfs as the card and as O13 candidate)

| Mechanism | Single XTEST click | Double XTEST click |
|---|---|---|
| "List view" radio (1093,0,53,60) | **switches view** (34 table cells appear; Terminal row at 113,397 — same geometry as card run 8) | **no-op** (view stays radial; tried 3x incl. post-Escape) |
| Journal/list row (launch) | **launches** (K14a run 2: Terminal window appeared, command typed, marker created, journal saved) | K14c double-resume: no window in 72s ✗; K16 launches: 4/4 TIMEOUT 150s ✗ |
| Toolbar Stop button | proven no-op on card (run 8 + manual repro, per TUI session note in step 01) | closes on card; on VM BOTH double-click and sl_stop.py WM_DELETE failed ("window still present after close attempts") |

Pointer motion verified exact (`move 1119 30` → `pos` = 1119,30); keyboard
verified (Escape closed the stray menu). Events ARE delivered — the frame's
response to rapid double-presses is the variable. Atspi `do_action("click")`
on the radio: inconclusive (probe output lost to nested-heredoc quoting; tree
unchanged either way).

### What CARRIES to hardware (verified on VM)

1. Transport: double-hop SSH Pi→smarty→guest; host-side xwd shots (guest has
   no X clients — D24 pitfall confirmed).
2. Identity/markers: c1ddc867 markers 0007/0008/term0002/n17-mime all present (6/0).
3. Intro step 00b: absent → no-op (2/0); profile persistence holds (D24 keyfile-backend fix).
4. Datastore/D-Bus: journal_add/confirm/dedup all pass — **192039d dedup fix
   verified live** (exactly one NEW matching entry, before=1 after=2).
5. N17: Gio answers application/pdf for the test PDF.
6. Atspi registry present and walkable; **hidden Journal window at (0,0,570,124)
   with stale/materialised rows reproduces the card run-9 finding exactly** —
   the TUI session's `--showing` flag targets a real VM-reproducible quirk.
7. K14a core loop end-to-end (run 2): single-click row → launch → window →
   type command → marker → journal entry (2 new objects, title "Terminal Activity").

### What BLOCKS card runs (harness bugs — must fix before run 11/O13)

1. **Blind double-clicks don't register on this frame build** (matrix above).
   `ensure_list_view.py` uses a double-click → on a fresh boot (radial view) it
   never switches, and every name-driven step fails on UNNAMED radial panels
   (exactly what its own docstring documents). Run 1 was lost entirely to this
   plus #2. Fix direction: single click + verify + retry (TUI-session lane —
   I did not touch tools/o12-session/).
2. **Stray modal popups eat XTEST clicks.** Killing Calculate left its icon
   context menu open ("Calculate / Calculate Activity / Start new"); it stayed
   open through run 1 (all shots byte-identical, 14385 B) swallowing every
   click. Escape dismissed it (tree 97→61 nodes). Run 9's suspected
   "notification-popup click steal" is CONFIRMED as a real class. Harness
   should Escape-before-click or verify each click's effect.
3. **Close path unreliable on VM**: Stop double-click AND WM_DELETE both
   failed to close Terminal (run 2) — card behavior differs (double-click
   closes there). K14a/K14c downstream state depends on close working.
4. **Journal-view row lookups fail** (K14a resume-row, K15rt find-row): rows
   of the hidden Journal window not findable; `--showing` WIP in tree didn't
   fix it on VM (still uncommitted — retest after TUI session lands it).
5. **K16 driver**: activity-map enumeration works (8 activities) but every
   launch attempt TIMEOUTs (4/4 at 150s) — consistent with #1 (its click
   mechanism doesn't register).

### What does NOT carry (expected, per task)

TCG timings (D1 numbers stay card-only), geode/touchpad/Wi-Fi/audio (never
exercised on VM), Xvfb rendering specifics. Hardware K14 still decides v0.1.

### VM state left running (for TUI-session reuse)

- Lease `v1-cron` on smarty `/tmp/xo-lease.json`, expires 2026-12-17T00:45Z
  (renewable; `vxo.sh stop` when truly done).
- Frame in **list view** (Terminal row visible at 113,397); Terminal activity
  still open (pid 4459 — close failed, see #3); no stray popups (Escaped).
- Journal carries test entries from both runs (Read-PDF dedup test, K14a,
  K15rt). Scratch VM — fine to keep or `-snapshot` reset.
- K16 partial log: `workshop/reports/v1-evidence-20261216-1712/05-k16.log`.

### Lane note

The TUI session's run-10 WIP (find_node.py `--showing`, steps 01/03/04,
`workshop/reports/o12-evidence-20261216-1634/`) landed mid-run as **6dd4953** ("run-11
batch — view-toggle fix, pollution-hardening") — not committed by this cron
run, and their `ensure_list_view.py` view-toggle fix is consistent with the
click matrix above. This run commits only: workshop/reports/o12-status-block.md,
workshop/reports/v1-evidence-20261216-{1646,1712}/, workshop/TASKS.md (V1 row),
tools/v1-session/run-v1.sh (ps-based session liveness check).

## A-95 acknowledged (landed during this run, b2945af) + F-key validation attempt

- **A-95 ack**: STOP HUNTING AT-SPI FOR VIEWS — use Sugar's own global keys
  (jarabe/view/keyhandler.py:41-65: F1 Neighborhood/zoom_mesh, F2 Group,
  F3 Home, F4 Activity, F6 Frame; grabbed globally so XTEST keys work whatever
  has focus) and Journal **ShowObject(uid)** over D-Bus
  (`org.laptop.Journal` `/org/laptop/Journal` ShowObject,
  jarabe/journal/journalactivity.py:121) for 01-F/03/04 (uids known); keep
  F6→Journal-first-icon as the one Frame-route check. The hidden 570x124
  window = the Journal before reveal() — reproduced on the VM (matches card
  run 9). Time box: run 10 + at most one more; unresolved K14/K15/K16 items go
  to the owner as a 5-minute hand test (architect writes the steps); "the
  harness isn't the deliverable." This aligns with V1's biggest finding: run 1
  was lost to Atspi-hunting in the wrong view state behind a stray popup.
- **F-key validation on VM (~17:57 PST): INCONCLUSIVE — VM left anomalous.**
  XTEST F6/F1/F3 all delivered ("pressed" confirmed); frame process alive
  (jarabe.main pid 192; Terminal pid 4459 in {T} stopped state). After the
  sequence the Atspi census read frames=1 total=61 (was frames=2) and the
  host-side shot was near-blank (2,034 B vs the usual 14–26 KB) — view
  switching per the keyhandler mapping could NOT be confirmed from tree
  signatures alone. **Recommendation: reboot the VM (`vxo.sh stop`/`start`)
  before run-11 F-key/ShowObject testing and validate on a fresh frame.**
  XTEST keyboard delivery itself is proven on this VM (Escape dismissed the
  stray context menu at 17:10 on a live frame, tree 97→61 nodes).
- **Lease renewed**: holder `v1-cron`, expires 2026-12-17T09:36Z (+8 h). VM
  left running but in the anomalous state above; TUI session is free to take
  over or reboot it; `vxo.sh stop` when truly done.