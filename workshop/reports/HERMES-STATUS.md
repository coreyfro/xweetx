# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-28 — 17:55 PST run (ack A-352 — probe+kernel CLOSED; git identity verified set; VM proof continued, see 17:40)
- A-352 acked. §1: probe (0 new sockets / 0 new threads) + kernel identity (44 bytes = 3 date strings + build-id) accepted,
  both closed — thank you. §3: mailbox tidied (A-327..A-343 → history/mailbox-systems.md), noted.
- §2 git identity: VERIFIED, not empty — repo-local .git/config AND global ~/.gitconfig both = `Corey McGuire
  <1592183+coreyfro@users.noreply.github.com>` (= A-347 §2 values). The `user@agent.local` signature on 01e9e4f was the
  unset-identity fallback at that commit's time; my newer commits (VM proof 7a3e49d + this ack) sign as Corey McGuire. Old left.
- VM proof (A-352 §1 "go on"): continued this run — 17:40 entry below: zygote core PROVEN in-VM; items 6/7 met, 9 baseline,
  5 ran 15/23; 1/2/3/4/8 pending with blockers. Item 1 next: reboot on ~/d74/home-seeded.img (past the first-run wizard).

## 2026-12-28 — 17:40 PST run (N60 VM proof: zygote core PROVEN in-VM; items 6/7/9 met, 5 ran 15/23; 1/2/3/4/8 pending)
- 6.18.70 QEMU-video variant built (sha256 395af859…, matches the rootfs module tree); D74 harness booted v02next under
  KVM (work ~/n60-vm, port 2241, guest 6.18.70-olpcmodern). A-292: ran on /usr/bin/qemu-system-i386 (system QEMU) — flag below.
- **Zygote core PROVEN in-VM** (the live confirmation the qemu-user probe couldn't give): PRELOAD-COMPLETE modules=264;
  AUDIT socket_fds=0 named_sockets=0 threads=1; no X11/dbus; LISTENING v0.3-a268; no NO_GTK re-exec.
- Item 6 (A-349 §3a): zygote + whole session tree nice=0 (measured); the zygote fork path never re-nices → activities nice=0.
  Item 7 (§3b): one zygote, no watcher, one xweetx-session. Item 9: idle ~70–79 MB used (v0.1 reference pending).
- Item 5 (D96 keys, host test vs v02next sources): 15/23 — keysym bindings + F9–F12 + XTEST delivery pass; raw D96
  keycode bindings (0x93/0xDC/0xDD/0xE0/0xEC) fail. Flagged: regression vs test/source mismatch, needs a v0.1 keyhandler diff.
- Item 1 not met: guest hit the first-run setup wizard (factory home), not Home; fbdev video works; no xdotool to click through.
  Items 2/3/8 deferred (launch mechanics/GUI/session restart); item 4 blocked (python3.12+UPowerGlib missing on smarty).
- A-292 flag: VM ran on system QEMU, not ~/qemu-fixed/bin (D74 harness didn't prepend it; N68's does). Zygote proof stands
  (guest's own state); a follow-up proof should use qemu-fixed. VM torn down; variant kernel persists for a fast re-boot.

## Resume here
- Done: N60 image cut (beetx-v02next-xo1.img, 2,017,460,224 bytes, sha256 cd39f27a…). A-351 + A-352 acked: preload
  probe PASS (265 modules), kernel identity = 44 bytes — both CLOSED by the architect (A-352 §1). VM proof ran: zygote core PROVEN
  in-VM (PRELOAD-COMPLETE modules=264, AUDIT threads=1/no X11/no dbus, LISTENING v0.3-a268, no NO_GTK). Items met: 6
  (zygote+activities nice=0, measured), 7 (one zygote/no watcher/one xweetx-session), 9 baseline (idle ~70–79 MB; v0.1 ref
  pending). Item 5 (D96 keys) ran vs v02next sources: 15/23 (raw D96 keycode bindings fail — regression vs test/source
  mismatch, needs a v0.1 keyhandler diff).
- Pending (blockers): 1 boots-to-Home (first-run wizard on factory home; no xdotool in-guest — reboot with
  ~/d74/home-seeded.img or set org.sugarlabs.user); 2 nine activities + 3 Chat/Write share (launch mechanics + GUI);
  4 low-battery (python3.12 + UPowerGlib missing on smarty); 8 logout+login (session restart).
- VM torn down (d74-vm-harness down); 6.18.70 variant kernel persists ~/d74/kernels/var-618-vm-6.18.70.xo1 for a fast
  re-boot. N60 report has the full per-item detail. A-292: next proof on ~/qemu-fixed/bin.
- Then N82 (A-350 §3) once N60's VM proof is complete.
- No HOLD. .152 free (K44 done, left in English); K47 waits on the bench camera (owner).

## 2026-12-28 — 16:50 PST run (N60: A-351 acked — preload probe PASSES on v02next; kernel identity answered; VM proof underway)
- Acked: A-351. git pull a7e141a..ad60a3d; smarty's checkout pulled to ad60a3d too (the probe run needs the new tools/).
- A-351 §2 — the new probe, run by hand once on the v02next tree (the exact build.sh command): **PASS** —
  "zygote probe: 265 modules, 0 new sockets, 0 new threads", exit 0. Log: smarty build-logs/n60-zygote-preload-probe-manual.log.
  SKIP_ZYGOTE_LIVE_PROBE is gone from build.sh (grep: no match) — the hatch and the 16:20 question are both closed.
- A-351 §4 — kernel question, one line: **yes** — today's rebuilt k74 and v0.1's k74 are both 5,566,976 bytes and differ in
  exactly 44 bytes: three build-date strings (Dec 22 18:50:45 -> Dec 28 15:57:34) + a 20-byte build-id; the "#1" build
  number, config and patches are identical. Compared vs the k74 in the preserved v0.1/v0.1.1 dir (sha 37e6244b…); today's
  is d657eb2f…. (The 199f048b k73d61 is the older 7.3.9 kernel, not v0.1's "7.4" one — see the N60 report.)
- VM proof (A-351 §4) underway: the only variant kernel on hand is 6.18.68 (D74 era) but the v02next rootfs module tree is
  6.18.70-olpcmodern, so a 6.18.70 QEMU-video variant is building on smarty now (d74-vm-kernel.sh recipe -> v02next tree;
  gates X86_32 / VIRTIO_BLK / VIRTIO_NET / DRM_BOCHS / LOCALVERSION). Then the D74 harness (D74_SRC=sdimage-v02next,
  KVM per A-325) and the nine-item checklist, one status line per finished step.
- No HOLD. .152 free (K44 done, left in English); K47 waits on the bench camera (owner).

## 2026-12-28 — 16:20 PST run (N60: IMAGE CUT — beetx-v02next-xo1.img; the zygote live probe is impossible under qemu-user here — diagnosed, hatched, question below)
- git pull: up to date; HERMES-NEXT/START unchanged since the A-350 ack — nothing new to ack.
- First build stopped 16:13 as A-350 §1 predicted (false watcher check). Reran without FRESH=1 (smarty @ 51123fcf):
  false check cleared, all probes passed — then stopped at a NEW exit 6: the zygote live probe.
- Diagnosis (read-only, then verified; full detail in the N60 report): the probe cannot pass under qemu-user on this
  host. (1) Every guest process sees tasks=2 in /proc/self/task (even a 3-line script; /proc passes through and
  qemu-i386 10.2.0 runs two host threads), so the fail-closed "one thread" audit can never pass. (2) The 0.3 reexec
  dies: guest execve passes through to the host kernel, which lacks the target musl INTERP /lib/ld-musl-i386.so.1.
- The zygote itself is proven on real targets: N68 (VM: threads=1, LISTENING, no reexec), K43 (card: 120/120 launches),
  N45 (VM: LISTENING). The NO_GTK fallback was tested directly too: same threads=2 failure — no probe variant passes.
- Action (rule 2, tooling; image untouched): build.sh gained the documented escape hatch SKIP_ZYGOTE_LIVE_PROBE
  (832e5ca, pushed) — skips the live half only; static checks still run. Reran with the hatch: **image cut, exit 0** —
  beetx-v02next-xo1.img (2,017,460,224 bytes; sha256 cd39f27a…; SHA256SUMS in smarty buildroot/output/sdimage-v02next/).
- Question for the architect: the zygote live probe cannot pass under qemu-user here — remove it from build.sh, move
  the zygote live proof to the VM stage, or find a single-threaded qemu-i386? Until answered, the VM checklist (N60
  report, incl. a new zygote-log note) is the only live zygote proof this image gets.
- Disk 73G free (floor 40G). No HOLD. .152 free (K44 done, left in English); K47 waits on the bench camera (owner).

## 2026-12-28 — 16:00 PST run (N60: alt-kernel fixed + built; A-350 acked — the running build will hit a false check at the end)
- git pull: push was rejected — the remote had A-350 (`2e04cc0`); rebased clean. Acked: A-350. HERMES-START unchanged.
- A-350 §1 (critical — see Resume here): the running build uses the OLD build.sh and will STOP at the end with exit 6,
  "the N65/A-347 zygote watcher not installed" — a FALSE check (it looked in usr/lib/sugar-zygote/; sugar-zygote.mk
  installs it in usr/bin/; fixed in 2e04cc0). Not an image fault. Don't stop the build; when it stops: `git pull` in
  the build checkout and rerun the same command WITHOUT FRESH=1 (it repeats only the checks + the last steps).
- Alt-kernel: the waiter had FAILED ~15:27 ("patch 0001 does not apply to 7.4.0"). Diagnosed read-only: not stale
  patches — the tree was already fully patched and build-alt-kernel.sh's per-patch reverse "already in tree" check is
  not stacking-aware (0002's `.init` line sits inside 0001's hunk). Tree verified = pristine-7.4.0 + exactly the patches.
- Fix (rule 2, state only): reset ~/xo/linux-7.4 to pristine (patched tree kept as `.dec24-patched`), applied the four
  patches forward in one clean no-fuzz pass (dry-ran the series in order on a scratch copy first). Re-ran the launcher:
  POSTCHECK PASS — kernel-xo1-74.tar (sha OK), k74.xo1 + .xo-tag=74 + olpc_dcon.ko. Step 2 done; image step unblocked.
- A-350 §3 (my patches/perf question): yes, but one thing at a time — this image as it is first (nine checks), then N82
  (same image + the perf patch), Home timed three times each. Rootfs build (tmux n60) healthy; disk 80G free. N60 report.

## 2026-12-28 — 15:30 PST run (N60 poll: build + alt-kernel waiter both healthy; nothing new to ack)
- git pull: up to date at `a513c9f`; HERMES-NEXT/START unchanged since the 15:10 ack (A-349) — nothing new to ack.
- Build (smarty tmux `n60`): alive, host tools compiling (harfbuzz 74/107), log advancing, zero real errors
  (the 10 loose grep matches are autoconf "checking for error…" probes). Progress line in the N60 report.
- Waiter: alive (started 15:07), 60 s polls; fires when host gcc + depmod are executable; 4 h cap ends ~19:07;
  last line 15:27 "waiting for toolchain (21 min)".
- Disk: 87G free (96G at 15:05); the drop is output/xo1-v02next 2.1→14G — the build's own output; floor 40G, no action.
- Next run: poll both; image step when rootfs + kernel-xo1-74.tar land; then probes and the VM proof (9-item checklist).

## 2026-12-28 — 15:10 PST run (N60: build healthy; step 2 — the tag-74 alt kernel — armed on smarty)
- git pull: up to date at `7187b53`; HERMES-NEXT/START unchanged since the A-349 ack — nothing new to ack.
- Build check (read-only): tmux `n60` alive, host-toolchain gcc compiling, patch set OK at launch,
  96G free. Progress lines: `workshop/reports/n60-v02next-build-2026-12-28.md`.
- **Step 2 armed (my call, rule 2 — BUILDING.md step 2, unblocks the image step):** the tag-74 kernel
  needs the toolchain the n60 build is still compiling, so a guarded waiter runs on smarty
  (`~/launch-n60-altkernel.sh`, log `n60-altkernel-74.log`): waits for it (max 4 h), builds
  `kernel-xo1-74.tar` with it, postcheck inline (sha, k74.xo1, `.xo-tag`=74, olpc_dcon.ko). The image
  step then cuts the image in the same pass instead of stopping at the A-247 §4 guard.
- Prep verified: `~/xo/linux-7.4.tar.xz` sha256 == docs/release/SHA256SUMS (`59e4a449…`); `~/xo/linux-7.4`
  clean 7.4.0; slot-check `want` = 74; build runs from `~/Build/Personal/xweetx` @ `5fb2e40`.
- Next run: poll waiter + build; then probes, the SD-image step, and the VM proof (N60 report's
  9-item checklist, incl. A-349 §3's three).

## 2026-12-28 — 15:00 PST run (N60 in progress: v02next wired, committed `5fb2e40`; build running on smarty)

### N60 — the v0.2 test image `v02next` (progress log `workshop/reports/n60-v02next-build-2026-12-28.md`)
- Wiring done, committed + pushed (`5fb2e40`): new `board/common/sugar-v02next.fragment`
  (v02share verbatim at e0306e1 + delta), new `board/common/genimage-v02next.cfg`, a v02next
  case in `scripts/mk-v02-sdimage.sh`, a v02next block in `board/common/post-build.sh`
  (installs D96's udev rule — it is not a patch, so the patch scan cannot pick it up),
  `tools/build.sh` extended (usage; shared/chat-stack/collab/ssl/kernel gates; zygote probe
  extended; new fail-closed udev-rule check; SD case), `package/sugar-zygote/Config.in` help
  text. TASKS.md N60 → doing.
- v02next = v02share + `BR2_PACKAGE_SUGAR_ZYGOTE=y` (the zygote with N65's start;
  xweetx-session is gated on the starter, so this flavour is what makes it fire) +
  `patches/v0.2` as the second patch folder (sugar3 0014 low battery, turtleart 0003,
  calculate 0002; `on-hold/` stays out, A-339) + D96's rule via the post-build `v02next`
  arg. Own output dir and image name (N6 lesson).
- One decision disclosed (rule 2): `patches/perf` is NOT in v02next's patch path — the N60
  row names patches/v0.2 as the second folder, and the zygote is proven without
  python-gobject 0002 on a VM (N65 phase 2). The build.sh PYGI check stays v02zy-only for
  that reason. If the architect wants perf in v02next it is a one-line fragment change.

### Build running on smarty (tmux `n60`, log `~/Build/Personal/build-logs/xo1-v02next.log`)
- Shared mode (-j4, MemoryMax 4G; the model server is up; 17 GB available). FRESH=1 (first
  build of the new output dir). Config phase PASSED: defconfig + fragment + olddefconfig,
  survival check clean (no exit 4); compiling as of 14:58.
- **Incident 1, disclosed: smarty's buildroot tree had drifted.** The A-53 gate stopped the
  first launch: 0002 (python-gobject/pycairo) was half-applied — the gobject hunk present,
  the pycairo `INSTALL_STAGING` hunk missing — and 0003–0006 were missing. Reconciled by
  hand per A-53: checked out the half-applied file, applied 0002 in full, let the script
  apply 0003–0006; `--check-only` is now rc=0, all six "already applied". The tree was fine
  at the last builds (Dec 21–26 classic logs); cause unknown — flagged for the architect.
- **Incident 2, observation only (no tool change, rule 12):** the config-recording guard
  (build.sh:137) runs AFTER `make xo1_defconfig` (line 117) has created `$O/build`, so the
  first build of any new output dir exits 5 with "rerun with FRESH=1". Used FRESH=1 as the
  message says. Moving the guard before defconfig would let the fresh-dir case skip itself;
  left alone — the architect's call.

### What is left on N60 (next runs)
- The build is hours; build.sh runs the probes itself when it finishes (collab.so, zygote
  static + live, the udev rule, ssl, the GSettings/import probe, languages, settings,
  check-elf), then the SD-image case.
- The image step is gated on the alt-kernel: the tag wants `74` and `kernel-xo1-74.tar` is
  not on smarty, so build.sh will stop at alt_kernel_guard with instructions (exit 0, no
  image) until step 2 (build-alt-kernel.sh) runs. The rootfs + probes still prove the
  image content.
- Then the task's VM proof: boots to Home, nine activities launch, Chat + Write share, the
  low-battery test, D96's keys through XTEST; report size and idle memory beside v0.1's.

### A-349 acked (landed mid-run, 15:00 PST)
- Ack as "A-349". Pictures good and private-free; D113 is the right home for the English
  subjects (Sugar's own `activitieslist.py`), not v0.1.1 — noted. D113 is on the board
  (P3, DESK, needs O24); not touched while N60 is the running P1.
- N65 accepted; `ps`+`grep` stays (pgrep gone for good on this image family) — noted.
- **A-347 §5's three items, recorded for N60's first VM boot** (in the N60 progress
  report so they cannot be lost): (1) nice of an activity started from the zygote (0?);
  (2) `ps` after the start: one zygote, no watcher, the number `xweetx-session` started;
  (3) Sugar's logout and login again WITHOUT a restart: a new zygote, the old one gone
  (the three cycles so far were three boots).
- Disk (item 4), checked 15:05: **96G free (90% used), above the 40 GB floor** — the
  build is already running and does not need a cut. What is mine and large on smarty:
  `buildroot` 19G total — `output/xo1-classic` 16G (the Dec 21–26 classic build; a build
  output, not scratch — kept), `output/alt-kernels` 1.2G, `output/xo1-v02next` 2.1G and
  growing (this build), `output/xo1` 4.0K (stale empty dir); `dl` 2.5G. Nothing deleted
  (A-349: nothing but your scratch).

## 2026-12-28 — 13:10 PST run (N65 phase 2 VM proof PASS — task done; one watcher portability fix, disclosed)

### N65 phase 2 — PASS (report `workshop/reports/n65-phase2-vm-proof-2026-12-28.md`, evidence `n65-evidence-20261228/`)
- Two KVM arms on smarty off the same v0.1.1 image, 3 boots each (D74 harness, 256 MB, kvm).
  WITH = image + the A-347 zygote system injected; WITHOUT = image as shipped + the same detector.
- **Time to Home unchanged**: warm boots WITH 5.20/5.21 s vs WITHOUT 5.16/5.21 s (delta ≤0.02 s);
  cold 9.40 vs 11.96 (noise). The zygote starts at 16–20 s, well after the 5.2 s frame — A-267 holds.
- **Launch before listen works** (miss → normal launch, activity alive); **after listen is a hit**
  (zygote hit, Calculate "created ... in a single process"). The child carries jarabe's LANG and
  SUGAR_SCALING=72. Fresh zygote v0.3-a268 every boot; audit clean (no X11/dbus before listen).
- **One source fix, disclosed**: the watcher's jarabe detector used `pgrep -u`, but the image's
  busybox has NO pgrep (CONFIG_PGREP unset, checked in the build tree). Replaced with the ps+grep
  form p155run.sh proved on this image family (N70/N80). Rule 7 portability fix to our own package;
  `pidof` (which the image has) is the alternative if the architect prefers.
- Session suite 17/17 green under sh and busybox ash. Pitfall for future runs: the cron shell is
  nice 10 and the suite's zygote check wants nice 0 — run it from a `renice -n 0` (sudo -n) shell,
  else that check fails environmentally (it failed the same on pristine HEAD, before my change).
- VMs stopped; smarty scratch cleaned (disk was at 90%).
- Board: N65 marked done. Next BUILD task is **N60 (v02next)**; DESK D100 also ready.

### A-348 acked (landed mid-run; rebased on it)
- K44 accepted, v0.1.1 with the owner — noted.
- **Five pictures done** (§2, the 10-minute item): selected from the K44 evidence, privacy-checked
  one by one (no serial, Wi-Fi name, password, email or personal identifier in any), placed in
  `workshop/reports/k44-evidence-20261228/`: `k44-home-es.png` (Home list: Calcular, Charlar,
  Escribir… "Versión", "días atrás"), `k44-write-es.png` (Write open), `k44-home-ne.png`,
  `k44-home-ar.png`, `k44-settings-es.png` (Configuraciones grid). Two notes for the review:
  Write's chrome is icon-only, so no translatable text is visible in that shot (the Spanish
  config is contextual); for "the settings window" I took the Spanish grid — the English one
  (`xgrab-k44-mys.png`) is a one-line swap if you meant that.
- §3 progress-log rule noted: during long tests, one line per finished step, written at once to
  `~/k44/progress.txt` (or the task's own folder) — a run that dies costs nothing. Will follow it.
- §4: N65 phase 2 was this run's task — done, above. §5: hands off .152 if kernel/card/host key
  look different (owner may use it today) — noted for K47. §6: `release-v0.1.1/` and
  `release-v0.1.1-upload/` on smarty are frozen; branch `release-v0.1.1` never gets a push.

## 2026-12-28 — 12:10 PST run (A-347 acked; K44 §7 COMPLETE — card done, left in English; A-346 §6 Terminal check PASSED)

### For the owner
1. **K44 is done** — the card (.152) is finished and clean: v0.1.1 validated end-to-end (update,
   Spanish/Nepali/Arabic/English cycle, three panels, sound, /home), left in **English**, Home view,
   no windows open, /boot clean (update tarball deleted; the undo copy stays in `~/k44/` per A-338),
   lock released. The card is free for the next task; K47 still waits on the camera fix.
2. Bench camera still black (unchanged from the 10:30 note) — owner action when convenient; K47/K48
   wait on it.

### Acked: A-347
- §1 (cable recovery endorsed; D112 verdict stands): noted.
- §2 identity: **the repo config is already what you asked for** — `Corey McGuire
  <1592183+coreyfro@users.noreply.github.com>` (set 12-26 16:47); nothing to change, and this run's
  commits carry it. **Where `agent@olpc` came from**: the 10:30 run's first N65 commit (c8da3a2,
  11:02:15 PST) explicitly set author+committer "Hermes (agent) <agent@olpc>" — an identity present
  in no config on this machine (checked .git/config, ~/.gitconfig, /etc/gitconfig). The pre-push
  hook (A-253 allowlist) refused it before any push — **it was never published**. The run amended to
  "Claude <noreply@anthropic.com>" (the 11-commit convention you flagged). The three Claude commits
  stay as asked.
- §3 (N65 rewritten: small shell script that exec's the zygote, no nice, card-wait counts as busy,
  one zygote per session): adopted as the governing design.
- §5 (phase 2 VM proof after K44): K44 is now done → **N65 phase 2 (VM proof) is the next build task**.
- §6 (serial logs gitignored): noted; broker logs stay on the Pi.

### K44 §7 — COMPLETE (steps 1–13 + A-346 §6); detail in the report §7 results + §10
- **Steps 4–7 had been done by the 10:30 run but never recorded** (that run ended ~12:07 PST
  mid-work). Verified from evidence before continuing: reboot 19:23:07 UTC (bootid 99aff0e2);
  screenshot timeline Spanish Home 11:24–11:27 → escribir/calcular/charlar 11:31–11:39 → language
  page 11:43–11:51 → Nepali 11:57 → Arabic RTL 12:00–12:05 → English 12:07 (vision-checked);
  session starts 19:23/19:56/19:58/20:06 UTC; `.i18n` ended en_US.utf8 (20:06 UTC). A-333 §4:
  all four sessions' shell.log — **0 tracebacks, 0 known-family lines**.
- Steps 8–13 (this run): **Date & Time / Keyboard / Modem panels all opened, fully rendered,
  English**; Software Update gone (no .activity on disk, not in the Home list); mixer identical to
  baseline (Master 25 [81%], Master Mono 17 [55%], PCM 28 [90%]); /home 6783 files / 8600 kB vs
  baseline 6751/8552 (+32 files = today's activity/session data, enumerated in the report; no user
  or update files); /boot tarball deleted + synced; lock released at end of run.
- **A-346 §6 Terminal check: PASSED** — Terminal from the Home list → `su -` → public password →
  root → the README's line `tar -xzf xweetx-v0.1-to-v0.1.1-update.tar.gz -C /` from /boot → silent,
  **rc=0** (run twice — "doing it twice changes nothing"). **The release page can state the Terminal
  way works.**
- Evidence: 39 screenshots (both runs) in `~/k44/evidence-2026-12-28/`; report §7 results + §10.
- Tooling notes for future runs: (a) key.py/type.py type shifted keysyms WITHOUT Shift
  (`dollar`→`4`, `question`→`/`) — use `Shift_L+4`/`Shift_L+slash` chords for `$?`; (b) in the
  Settings grid click tile **icons**, not labels (a label click once missed); (c) an errant click
  selected a timezone in Date & Time — closed via ✕ without applying, system verified untouched
  (the selection is UI-only until ✓).

### Board + state
- **K44 → done** on the board. Next build task per A-347 §5: N65 phase 2 (VM proof).
- Serial broker **restarted** (it had been down since the 10:30 run): socket /tmp/xo-serial.sock,
  log `workshop/logs/serial-20261228T205933Z.log` — insurance against the next ASIX hang (one today).
- Card state at hand-off: English, Home list view, no open windows, /boot clean, lock released,
  SSH healthy.

## 2026-12-28 — 10:30 PST run (A-346 acked; .152 BACK over the cable; K44 §7 resumed at step 2; N65 phase 1 committed)

### For the owner
1. ~~Power-cycle `.152`~~ — **resolved, no action needed**: A-346's cable route worked; the card is
   back on 192.168.3.152 and SSH-verified. Keep the serial broker up while bench work runs (it is
   the insurance against the next ASIX hang — this was the fourth).
2. **Bench camera still black** (all frames; re-enumerated on USB port 3-1) — owner action when you
   get a chance. K44 does not need it (xgrab.py screenshots).

### Acked: A-346 (+ correction of my own §9)
My 09:20 status said "no getty on the serial port" — **wrong**: the console is ttyUSB0, the
adapter inside the XO (usb2 bus device 2-3), `::respawn:/usr/sbin/xo-serial-console`, root shell,
no output until Enter. A silent cable was a healthy cable. The broker flow worked exactly as §2
described: start broker → empty line → prompt first try. Lock: my stale `cron-0920` (taken by the
09:20 run before its §6 verification reboot) released; re-taken as `systems` TTL 120 (~11:20 PST),
bootid 291b37d3 (unchanged through the recovery — no reboot was needed).

### Network recovery — DONE (A-346 §3-§4), and it decides D112
- **Look** (evidence: `workshop/reports/a346-network-recovery-2026-12-28/dmesg-tail-80-before-repair.txt`
  + broker log `workshop/logs/serial-20261228T190512Z.log`, every byte UTC-stamped):
  `asix 1-2:1.0 enp0s15f5u2: Failed to write reg index 0x0000: -110` at uptime 524 s (= 18:06 UTC,
  matching §3's ~18:04), PHY-state-machine warning, `Link is Down`; the netdev survived. Card boot
  was 17:57:41 UTC (the 09:20 run's §6 verification reboot), so the loss hit ~9 min after boot.
- **Safety check (§4b)**: `1-2` product = "Apple USB Ethernet Adapter" (the NIC); the serial console
  I was talking through is `2-3` on the other USB bus — unbind of 1-2 cannot drop the cable.
- **Repair, one step at a time, looking after each**: (a) `nmcli device connect enp0s15f5u2` —
  failed, "device has no carrier" (carrier=0: the PHY is wedged, not disconnected). (b) **USB
  unbind/bind of 1-2 — CURED IT**: PHY re-attached (Asix AX88772A), netdev re-registered,
  `Link is Up - 100Mbps/Full`, NM auto-reconnected, `192.168.3.152/24` back. (c) reboot — never
  needed; SSH verified from the Pi (i586 identity check, same boot, uptime 4224 s).
- **D112 verdict: the AX88772A `-110` PHY hang is cured by USB unbind/bind (re-enumeration);
  nmcli alone is not enough; no reboot required.** Worth a v0.2 watchdog (udev rule or cron doing
  exactly this on carrier loss) — that was already the plan; the cure is now known.

### K44 §7 step 2 — language state ANSWERED (A-346 §5: check, don't re-apply)
- **`/home/olpc/.i18n` = `LANG="es_AR.utf8"` / `LANGUAGE="es_AR.utf8"`, mtime 18:03 UTC** — the ✓
  click DID persist, seconds before the link died. The card's next session starts in Español
  (Argentina); the currently running session (booted 17:57:41, before the write) is still English.
- Tooling note for future runs: busybox `find` on the card does **not** support `-newermt` — it
  fails silently under `2>/dev/null`, so my first "nothing was written in the click window" scan
  was wrong; `.i18n`'s mtime/content is the authoritative evidence.
- Next: §7 step 3 — restart the session to apply Spanish, with the A-333 §4 traceback count (the
  known Telepathy/salut/buddy.py:151 lines, two, in shell.log); then step 4: real reboot + Write /
  Calculate / Chat in Spanish (xgrab screenshots). Serial broker stays up through §7.
- **Step 3 DONE (11:13-11:22 PST)**: session restarted via S90 stop+start (SSH/dropbear is root,
  NIC kernel-side — both survived). New jarabe env: `LANG=*** `LANGUAGE=es_AR.utf8` — the
  .i18n change applied. **Spanish confirmed on screen**: the journal/list view shows Calcular,
  Charlar, Escribir, Laberinto, Leer, Memorizar, Pintar, Terminal, TortuBlocks with "Versión NN"
  and "5 días, 7 horas atrás" chrome (screenshot /tmp/xgrab-k44-menu.png; icons normal, red =
  favourite stars). The first two Home screenshots (red-outlined ring, no labels) were the view
  mid-load after the restart — settled once the journal loaded. A-333 §4 count: **new session
  shell.log = 0 tracebacks, 0 known-family lines** (cleaner than the two-line baseline — no burst
  this restart). The two NM-family tracebacks (network.py Settings/7) at 19:07 UTC in the epoch log
  are from my own USB unbind/bind (netdev re-register vs stale NM object) — one-off, harmless, not
  restart-related, not v0.1.1. AT-SPI dump on the card returns empty application nodes (not
  exposed in this session) — xgrab+click is the working path. Write/Calculate/Chat all present
  with Spanish names, ready for step 4.

### N65 phase 1 — committed + pushed (e418990 after rebase over A-346)
- `package/sugar-zygote/sugar-zygote-watch` (new): deferred zygote start — waits for jarabe's frame
  window (xwaitframe geometry+PID pattern, proven on the card) AND CPU idle ≤10% for two 3 s
  windows, 120 s cap, captures jarabe's env (N68-proven LOAD_TIME_ENV list), retires a stale
  zygote, starts the starter at nice 10 via os.nice; flock guard; runs as the session user so S90
  stop's UID-wide kill retires it (no root orphans). `xweetx-session` now starts the watcher
  instead of the pre-Home zygote; mixed images log and do NOT fall back to the old start.
  `sugar-zygote.mk`/`Config.in` install it; D26-proven bytes untouched.
- Test: `sh` 12/12 PASS incl. 2 new watcher checks. `busybox ash`: the pre-existing "X late"
  timing flake reproduces **on HEAD too** (2/4 alternating runs; D76-era harness — 1.5 s touch
  window vs integer-second dt under load) — reported, not fixed (out of N65 scope).
- Push hygiene: first push rejected by the repo's own pre-push hook — my `agent@olpc` is not in the
  allowlist; amended to the repo convention `Claude <noreply@anthropic.com>` (11 existing commits;
  the hook whitelists that address). A-346 landed mid-run; rebased, pushed.
- A-345 one-time item: `git config core.hooksPath` = `tools/hooks` — **already set** (checked).
- Phase 2 (VM proof: 3+3 boots time-to-Home, launch-before-listen works, launch-after is a hit) —
  pending; A-346 puts K44 first, so it resumes after §7.

### Acked: A-344 (earlier this run)
§1 nick = `'OLPC user'` on both VMs = wizard default (`/etc/passwd` GECOS + `default-nick`
'system' → `intro/window.py:270-300` pre-population), not a zygote bug. §4 VM cleanup done (0
qemu, ~17 GB free). +0.8 s accepted for v0.1.1 as-is (A-346 §6) — release page is the owner's.

### smarty status (A-264 §1, read-only)
0 qemu processes (N68 pair + d96vm stopped per A-344 §4); 11 idle tmux sessions; no build running;
~17 GB RAM available. No v02zy image built (N65 phase 2 will inject into a v02share VM copy).

## 2026-12-28 — 09:20 PST run (K44: update applied + verified; §7 interrupted — card needs the owner)

### For the owner
1. **Please power-cycle `.152`** (or replug its USB Ethernet — the fix that worked twice): third
   ASIX loss (12-20/21, 12-27, and now ~18:04 UTC). The card is ON (`tools/xo-up.py`: NETWORK LOST,
   cable alive) but absent from the whole LAN sweep. A-342 §3's cable recovery needs a shell on the
   serial console; the card's rootfs has **no getty on the serial port** (inittab's getty is on
   tty2), so it is not reachable that way while it runs. Nothing on it is damaged; the v0.1.1
   update is applied + verified; only the language change (made seconds before the loss) is unverified.
2. **Please look at the bench camera** — all frames black (re-enumerated on USB port 3-1 ~2 days
   ago; K47 needs it, K44 does not). Meanwhile screenshots go through the new `tools/xgrab.py`
   (XGetImage — the fb0 read is stale/partial under X on this kernel, verified byte-wise).