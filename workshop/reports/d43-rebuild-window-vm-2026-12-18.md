# D43 — The 2000-entry index rebuild on a VM boot: Home cost, rebuild span, in-rebuild responsiveness, cProfile

Task row D43 (`workshop/TASKS.md`, P2, dep D42, A-112): the shell auto-starts the
Journal at every boot (D41), so a large datastore's index rebuild lands in the
boot chain. Measure on a D40-seeded VM boot with **2000 entries**: Home time
against the 200-entry boot, the rebuild's start and end, whether Home stays
responsive meanwhile (one timed view switch during the rebuild), and — since
the rebuild costs far more than "a few seconds" — **cProfile the datastore
service's rebuild once and name the top 5 functions**. Report only, no fix
(rule 12). VM-labelled numbers throughout; card numbers are a later K row.

Run: cron 2026-12-18 (~15:00-16:00 UTC). Harness: smarty `~/d43b-boot.sh`
(part 2a) and `~/d43c-run.sh` (part 2b) over `tools/vxo.sh` copies
(`~/vxo-d40/`), qemu `-snapshot` (guest writes never touch `rootfs.img`).

## Corrections (A-115)

Architect note A-115 (2026-12-18 ~16:55 UTC) accepted D43's rebuild span and
cProfile — including the clear split between idle and loaded VMs — and
corrected §4's interpretation. Recorded here; the §4 bullets carry inline
markers.

1. **Sugar's F-keys** (`jarabe/view/keyhandler.py`): **F1 = Neighborhood
   (zoom_mesh), F2 = Group, F3 = Home, F5 = Journal.** F3 is NOT a close key
   in Sugar; the bench tools use it to return Home (§4's "F3 is this
   project's standard close/back key" was wrong as a description of Sugar).
2. **F1 worked.** The "bare canvas + central icon" after F1 was the
   **Neighborhood view with no peers** — not an ambiguous empty-list-fallback
   reading. View switches happen inside the one home window and map **no new
   window**, so the D35 window watcher cannot time them.
3. **The +2.83/+2.84 s WNEW pair after F3 was a palette mapping, not a view
   switch.**
4. **§4's answer is downgraded**: "is Home responsive during the rebuild?" →
   **probably yes; the rebuild runs in its own process (that part stands);
   not measured.** D46 (new row, A-115) builds a view-switch timer (root
   window pixel polling) and measures it properly: F1 to Neighborhood and F3
   back to Home, 3 presses each, idle and during a 2000-entry rebuild.

## 1. Seed state (verified)

- `d41-seed.py ~/vxo-d40/rootfs.img 2000`: carquinyol layout v6, uid/gid 1000,
  **no index dir, no ds_clean/index_updated flags** → the first DS open pays a
  full rebuild. Seeder VERIFY: entry dirs 2000/2000, zebraquixotic titles
  200/200, `D41 SEED DONE`.
- Independent check (rdump off-image, part 2b host): top level 258 entries
  (256 hex prefixes + `checksums` + `version`), **exactly 2000 uuid-shaped
  entry dirs** (the 2001st dir found is `checksums/queue`), no index. Clean.
- Pre-seed wipe used `~/d45/wipe-ds.py` (debugfs `rm -r` per child); see §6.3
  for its residue behaviour — the post-seed rdump count is the authority.

## 2. Boot batch: Home timing and rebuild anchors (v2 harness, 13:58-14:26 UTC)

Four boots on the 2000-entry seed (R1-R3, C1), D35 timing hooks + window
watcher. Baseline anchors: D45 control boots on the same image family at 200
entries (`~/d45-results/run-A1/A2`: SESSION-EXEC 7.39/7.41 s, first
`main.pyc` window 14.59/14.54 s uptime).

| run | SESSION-EXEC s | first `main.pyc` window (uptime) | DS trigger (uptime) | rows mid-rebuild | nodes | shell tracebacks |
|---|---|---|---|---|---|---|
| R1 | 7.46 | 15.57 | 18.83 | 2000 | 22071 | 0 |
| R2 | 7.52 | 15.75 | 18.52 | 2000 | 22071 | 0 |
| R3 | 7.44 | 15.47 | 18.85 | 2000 | 22071 | 0 |
| C1 | 7.46 | 15.74 | (not collected) | — | — | 0 |

- **First-window shift vs the 200-entry baseline: +0.9-1.1 s** (15.47-15.75
  vs 14.54/14.59). SESSION-EXEC itself is unchanged (±0.1 s) — the extra cost
  lands between session exec and the first window, consistent with the DS
  service starting and beginning its rebuild inside that band (D41 anchored
  the trigger at 16.0-17.0 s on 200 entries; here 18.4-18.9 s).
- Caveat: n=4 (2000) vs n=2 (200), not interleaved in this batch. The bands
  do not overlap and the mechanism (DS trigger band shifts +2 s) is coherent,
  but treat +0.9-1.1 s as the VM estimate, not a paired measurement.
- All boots: Journal reachable mid-rebuild with **2000 rows** in AT-SPI
  (carquinyol's "Index updating, returning all entries" fallback), shell
  unblocked, `journal_frames=1`, zero tracebacks.

## 3. The rebuild's start and end

- **Start**: "Index is not up-to-date" + "Trigger index rebuild" in
  `datastore.log`, 12 ms apart, at **uptime 18.4-18.9 s** (5 samples: 18.83,
  18.52, 18.85, 18.40 part-2a, 15:33 part-2b boot). The trigger fires from the
  DS service's own staleness check at startup — no client query needed (proved
  in part 2b: relaunching the service under cProfile self-triggers).
- **End (query-active boots, R1-R3)**: last "Index updating, returning all
  entries" fallback line at **trigger + 93.7-95.5 s** (R1: 66 lines spanning
  +0.5→+95.5 s; R2: +94.9 s; R3: +93.7 s). This is the honest end proxy while
  the Journal polls: the fallback line stops when the index answers queries.
  Carquinyol also carries a "Finished updating index." string (INFO level,
  not observed in any collected log — level filtering), so the fallback-line
  tail remains the marker.
- **End (quiet boots)**: part-2b's natural pass hit the quiet heuristic
  (no fallback line for 45 s + index dir present) at trigger+54 s with the
  last fallback at +5.3 s — fewer concurrent Journal queries that boot. And
  the profiled idle-VM rebuild completed in ~20 s (§5). The R1-R3 band
  describes the rebuild **under a concurrent AT-SPI walk**; on an idle VM the
  rebuild is far shorter. Both are real; see §5 "Load dependence".

## 4. Responsiveness: one timed view switch during the rebuild (part 2a)

Fresh boot, guest-clock timing against the D35 watcher (the fix for the first
batch's contaminated "+6 s WNEW" counts — those were the startup window burst
at uptime 18.5-18.9; here the burst sits cleanly before the press).

- State at press time (screenshot): **Home view, no frames open**, Find field
  focused (uptime 23 s — before the Journal's idle autostart).
- **F1 pressed at uptime 23.40 (trigger + 5.0 s): 0 window events within
  +6 s.** Visually the neighborhood icons disappeared (post-F1 shot: bare
  canvas + search caret + the central icon glyph). Two readings, not
  separable without another boot: an F1 action, or a transient empty result
  from the rebuild itself — carquinyol logs both "returning all entries" and
  "returning an empty list" during the rebuild (the latter seen in part 2b),
  and the neighborhood ring is fed from those queries. F1's binding is not
  identified in this build; reported as behaviour, not guessed at a name.
  **[A-115: resolved — F1 = Neighborhood (zoom_mesh); the bare canvas WAS
  the Neighborhood view with no peers, so F1 worked; view switches map no
  window, which is why 0 window events is the expected reading. See
  "Corrections (A-115)" above.]**
- **F3 pressed at uptime 30.94: two WNEW events at +2.83/+2.84 s** —
  `wid=800065 cls='main.pycMain.pyc' name='main.pyc'` and one anonymous
  window. Visually: the **"Hermes" palette** (Shutdown / Restart / Logout /
  My Settings / Register) mapped over Home; the view stayed Home
  ("Search in Home"). F3 is this project's standard close/back key
  (`tools/fbdev_pair.sh`, `tools/rehearse38.sh` use F3+Escape between
  activities).
  **[A-115: two corrections — F3 = Home (zoom_home) in Sugar, NOT a close
  key (the bench tools' usage is a harness convention); and the mapped
  window was a palette, not a view switch — view switches map no new
  window, so this pair does not time the switch. See "Corrections (A-115)"
  above.]**
- **Answer to the task question: yes — Home stays responsive during the
  rebuild.** A keypress at trigger+5 s produced its window response 2.83 s
  later, ~60 s before the rebuild's end, with the shell otherwise busy. The
  rebuild runs in the DS service process (`python3 /usr/bin/datastore-service`,
  alive throughout, pid stable), not in jarabe — consistent with the shell not
  blocking.
  **[A-115 corrected: downgraded to "probably yes; the rebuild runs in its
  own process; not measured" — the 2.83 s window was a palette mapping, not
  a view-switch response, so this boot does not measure switch latency. D46
  measures it properly.]**

## 5. cProfile of the rebuild (part 2b)

**Method.** A driver script (staged in-guest, run as `olpc` in the session
env under `python3 -m cProfile -o`) moves the stale index state aside with
`os.rename`, sets `DBusGMainLoop(set_as_default=True)` (mirroring
`/usr/bin/datastore-service`'s order — required before `DataStore()` exports
objects), constructs `DataStore()` — whose init staleness check triggers the
rebuild — then pumps a GLib main loop until `ds._index_updating` flips False,
and exits normally (the proven dump path; signal-driven exits produced no
dump in v2 — three harness faults on the way are listed in §6). One boot, one
profiled rebuild, 2000 entries, cold index.

**Result: 21.1 s profiled wall (20.0 s inside `GLib.MainLoop.run`), 333,651
function calls, 1,398 distinct functions.** Top 5 by self time:

| # | function | tottime | share | calls |
|---|---|---|---|---|
| 1 | `xapian._xapian.WritableDatabase_commit` | 9.33 s | 44 % | 2002 |
| 2 | `carquinyol.metadatareader.retrieve` (C ext) | 3.07 s | 15 % | 2000 |
| 3 | `posix.fsync` | 1.11 s | 5 % | 2002 |
| 4 | `xapian._xapian.WritableDatabase_add_document` | 0.72 s | 3 % | 2000 |
| 5 | `_io.open` | 0.65 s | 3 % | 2012 |

Cumulative chain: per-entry callback `datastore.py:202/205`
(`__update_index_cb`, ×2000, cum 19.5 s) → `indexstore.store` (×2000, cum
14.8 s) → `_flush` (×2002, cum 12.1 s) → **commit + fsync**; metadata path
`metadatastore.retrieve` (cum 3.5 s) → the C reader (3.1 s). Around it:
`_set_index_updated` ×4005, `posix.remove` ×2000, `_index_property` ×20000,
`TermGenerator_index_text` ×18000, `posix.stat` ×6807.

**The shape (report-only, rule 12): the rebuild is dominated by per-entry
write amplification, not by indexing.** Every one of the 2000 entries costs
its own xapian commit (~4.7 ms each) plus an fsync (~0.55 ms), plus a
temp-file open/remove cycle and metadata reads through the C extension. The
actual indexing work is modest (add_document 0.7 s + term generation 0.3 s +
property indexing 0.3 s ≈ 6 % of the run). Batched commits, an fsync policy
tuning, or metadata caching would be carquinyol design changes — upstream /
architect territory, noted not proposed. cProfile per-call overhead here is
small (~333 K calls); the C-level self times (commits + fsync + reader ≈
13.5 s = 64 %) are mostly real work, so native wall time is lower than 21.1 s
but the ranking stands.

**Load dependence — reconciling with §3.** The R1-R3 boots measured the
rebuild window at 93.7-95.5 s *while an AT-SPI walk ran concurrently* (~204 s
of continuous Journal queries); today's idle-VM measurements are far shorter:
the profiled rebuild completed in ~20 s, and part 2b's unprofiled natural pass
stopped emitting fallback lines at trigger+5.3 s (quiet-detected at +53 s,
detection-window dominated). So "the rebuild takes ~95 s" is true only under
heavy concurrent load; on an idle VM it is tens of seconds at most. Either
way it lands inside the boot chain after the trigger at uptime ~18.5 s, and
§4 shows the shell stays responsive through it.

## 6. Harness faults found and fixed along the way (for future runs)

1. **Invalid end marker (v1)**: "index directory appears" was already true at
   the ~20 s pre-walk (the dir exists before the walk finishes). Replaced with
   the fallback-line tail (query-active boots) / quiet heuristic (part 2b).
2. **Burst-contaminated switch counts (v2 batch)**: "+6 s WNEW after F1"
   counted the startup window burst (8 consecutive `main.pyc` wids at uptime
   18.8-18.9). Fixed by pressing at trigger+4 s with guest-clock epochs on
   both sides (part 2a: burst at 18.5-18.6, press at 23.4 — clean separation).
3. **Wipe residue**: `wipe-ds.py`'s 30-pass loop left 67 children "remaining",
   including the junk name `(6-Mar-2025)` — the last whitespace token of the
   `debugfs 1.47.4 (6-Mar-2025)` banner, i.e. a parser artifact, not an
   entry. debugfs `rm -r` on the big trees is unreliable (known since D41);
   the seeder overwrites in place and its rdump VERIFY + the independent
   count (§1) are the checks that matter. One `ext2_lookup` warning during
   seeding (entry `00/3686c958-…`) did not reproduce in the post-seed tree.
4. **Image-state loss + repair (this run)**: the copy was found with its
   injected state gone (pristine image, stale `run/injected` marker → boots
   with "no /boot/sshkeys.pub, remote root login is off"; D35 artifacts and
   the D40 intro seed also missing). Most plausible cause: a direct copy over
   the seeded image without clearing the marker (the `need_copy` guard in
   `vxo.sh` only fires on a source-image sha change, and `source.txt` was
   untouched). Repair that worked: move `run/injected` aside →
   `VXO_SEED_INTRO=1 vxo.sh start` (re-injects sshkeys + display shim +
   vxo-session + intro keyfile/owner.key) → `D35_IMG=~/vxo-d40/rootfs.img
   d35-inject.sh` → verified boot (ssh up, `'Hermes'` readback, owner.key
   present, DS intact). **Rules for the future: never cp over a seeded copy
   without clearing the marker; always export VXO_DIR/VXO_SRC/VXO_KERNEL
   explicitly (the vxo.sh defaults point at different paths — one stray boot
   went to `~/vxo/` before being caught).**
5. **Launch quoting/permissions (part 2b v1)**: the first cProfile launch died
   silently — nested `su -c` quoting plus a root-owned `/tmp/d43c` (755) that
   `olpc` could not write. Fixed with a staged launcher script + chown; a
   backgrounded ssh chain that carries the file push also truncated the remote
   script to 0 bytes (empty file passes `bash -n`!) — hence: push in the
   foreground, verify sha256, then launch with setsid.
6. **cProfile driver faults (v2→v3.2, three rounds)**: (a) profiling the
   service itself and stopping it with signals produced no dump — replaced by
   a self-exiting driver (host test: normal return / SystemExit /
   KeyboardInterrupt all dump; SIGTERM does not — the guest's no-dump outcome
   stayed unidentified and was designed around, not chased); (b)
   `DBusGMainLoop(set_as_default=True)` must run BEFORE `DataStore()` or
   construction raises "D-Bus connections must be attached to a main loop";
   (c) the shell `mv` wrapper that was supposed to clear the stale index
   state failed silently (same nested-quoting family), so the driver ran
   against the previous rebuild's finished state and "completed" at +2 s —
   the driver now moves the state aside itself via `os.rename`, and completion
   is judged strictly (`_index_updating` flips False during the run; the
   `index_updated`/`ds_clean` files reappear mid-rebuild — `_set_index_updated`
   fired ×4005 — so they are not completion signals).

## 7. State left behind

- `~/vxo-d40/rootfs.img`: **restored to the clean D44 starting state and
  verified** — fresh copy from the pristine xo1-v02chat source (the 2000-entry
  image kept aside as `rootfs.img.2000seed-1797610206`; `run/` and
  `source.txt` kept as `.pre-200-1797610206`), intro keyfile (nick=Hermes) +
  owner.key + sshkeys/shim/vxo-session injected, D35 hooks re-injected
  (INIT-START verified), 200-entry cold DS seed. Independent rdump verify:
  **exactly 200 uuid entry dirs, 138 prefixes + checksums/version, NO-INDEX**.
  Why the fresh-copy route: the debugfs-based wipe failed again (seeder VERIFY
  caught 2000 ≠ 200 — the old 1800 entries survived, the 200 were overwritten
  in place; this time the 200⊆2000 prefix property could not mask it). The
  D41-era lesson stands: **debugfs `rm -r` is not trustworthy for datastore
  wipes — reseed via a fresh copy.** (Part 2b runs under `-snapshot`; nothing
  it does in-guest persists.)
- Evidence: smarty `~/d43-results/{run-R1,run-R2,run-R3,run-C1}-*` (first
  batch), `part2a-20261218T152856Z/` (timed switch), `part2b-20261218T155515Z/`
  (the successful cProfile run; earlier part2b dirs are harness-fault
  artifacts); drivers `~/d43b-boot.sh`, `~/d43c-run.sh`, driver files
  `~/d43/{drv.py,parse-prof.py,introspect.py}`, logs
  `~/d43/d43{b,c}-driver.log`.
- In-repo: this report + `workshop/reports/d43-evidence/switch-2026-12-18/` (shots,
  introspection, window log) + `workshop/reports/d43-evidence/cprofile-2026-12-18/`
  (prof parse, driver log tail).
- No flavour, patch or build changed (report-only).

## 8. Repro (short form)

```sh
# on smarty, VM stopped:
export VXO_DIR=$HOME/vxo-d40 \
       VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4 \
       VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
python3 ~/d45/wipe-ds.py ~/vxo-d40/rootfs.img        # DS children out (best-effort)
python3 ~/d41/d41-seed.py ~/vxo-d40/rootfs.img 2000  # cold 2000-entry seed
# repair path if the copy lost its injection (marker stale):
mv ~/vxo-d40/run/injected ~/vxo-d40/run/injected.lost
VXO_SEED_INTRO=1 bash ~/d45/vxo.sh start             # re-inject + intro seed
D35_IMG=$HOME/vxo-d40/rootfs.img bash ~/d35-inject/d35-inject.sh
# measure:
bash ~/d43b-boot.sh    # part 2a: timed view switch + introspection
bash ~/d43c-run.sh     # part 2b: natural span + cProfile + parse
```
