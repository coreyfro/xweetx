# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-28 — 23:50 PST run (A-360 acked: N83 build STARTED on smarty; item-3 multicast route made persistent + guests staged)
- A-360 acked (pulled 38f51b5). **N83 build STARTED** per A-360 §1 (quiet time begins 12-29 noon, so build now). tmux
  `n83` on smarty, Apps lane (~/Build/Apps/buildroot, output/xo4-v02), FRESH=1 shared mode (-j4, MemoryMax=4G, nice 19;
  16 GB avail > 10 GB gate). Log `~/Build/Apps/build-logs/n83-xo4-20261228.log`; at last check host-gcc was building,
  `make O=output/xo4-v02` running. On completion: `scripts/mk-xo4-sdimage.sh ~/Build/Apps/buildroot xo4v02`, preserve
  as `sdimage-xo4v02-<imgsha8>/`, run the N83 checks, report path/size/sha256. Full recipe in Resume here.
- **Item 3 route fix made persistent (A-359 §3 "cannot be forgotten").** Committed NM dispatcher hook
  `tools/n46-mcast-route-dispatcher.sh` re-pins `224.0.0.0/4 dev eth0` on every eth0-up; installed in BOTH live guests
  (755) + route re-applied/verified (A `src 169.254.46.1`, B `169.254.46.2`, both `dev eth0 scope link`).
  `~/n46-guest-setup.sh` (smarty) now installs it on every fresh guest (step 4; sh -n clean). Survives restarts now.
- Item-3 guests STAGED + test-ready: `/tmp/.n46-session.env` regenerated (DISPLAY=:0 + bus), `xo-xtest.py` +
  `n60-launch.sh` + `session_env.py` pushed to both, jarabe up on both. The share itself (new id + Chat/Write round
  trip) is the next action. NOTE: the membership probe `n60-members.py` lived in guest /tmp (tmpfs) and was wiped by
  the 23:00 reboot -- rebuild it, or prove federation with the functional Chat round trip.
- Order per A-360 §3: N83 (build, running) -> item 3 (share, staged) -> D114 (needs the N83 image) -> D110 (a)+(b) ->
  N82. D110 (a)+(b) and N82 not reached this run. No card writes, no locks, nothing deleted; the :2242 orphan and the
  11 pre-existing tmux sessions left untouched. Build left running in tmux (not stopped); it does not need this run.

## 2026-12-28 — 23:00 PST run (A-359 acked: item 3 UNBLOCKED + network fix applied; D110 three-logout proof DONE on v02next)
- A-359 acked (pulled 0cc9830 mid-run). XO-4 black screen explained: the firmware freezes the display before the jump,
  OLPC's kernel releases it, ours only when a module loads; `boot/olpc.fth` now releases it (`om-show-screen`); proven on
  the virtual XO-4 (`tools/xo4-vm/`), not yet on a real one. A-358 §3 corrected (serial-port-3 debug stays off). Item 9
  accepted. **Order now: N60 item 3, N83, D114, D110, N82.**
- **Item 3 UNBLOCKED; A-359 §3 network fix applied + verified in BOTH guests.** The `GetMembers=['1']` silent join is the
  12-22 fault re-surfacing: multicast/group traffic left through eth1 (mgmt NIC), not eth0 (the shared nLan). My guests
  were freshly rebooted this run (the route does not survive a restart), so it was gone. Pasted raw: BEFORE (A and B)
  `ip route get 224.0.0.251` -> `multicast 224.0.0.251 dev eth1  src 10.0.2.15`; `ip route add 224.0.0.0/4 dev eth0` ->
  ROUTE-ADDED (both); AFTER A `dev eth0  src 169.254.46.1`, B `dev eth0  src 169.254.46.2`; `ip route show` ->
  `224.0.0.0/4 dev eth0 scope link`. NEXT (not done this run): put the route into the pair's start script, share afresh
  with a new id, then the Chat + Write round trip; if it still fails with the route in place, repeat on v0.1.1 and report.
- **D110 three-logout proof DONE on v02next.** The A-357 fix (`dbus-run-session --`) hand-installed in both guests'
  `/etc/default/xweetx-session` (sha256 `ae0a8af...`, the `export GSETTINGS_BACKEND=keyfile` line preserved), both
  rebooted; the session bus is now a child of `dbus-run-session`. Three XO-menu logouts (Logout row y=548; Shutdown 485 /
  Restart 517 / Logout 548 / My Settings 580, matching A-355): every old-session PID gone each time, exactly one fresh
  zygote / dbus-run-session / session-bus / jarabe / mission-control / salut / datastore-service, MemAvailable 286380 /
  298440 / 286112 kB, and `grep -c "Failed to open index" datastore.log` = **0 at baseline and after all three** — the
  A-357 fault (index locked -> deleted -> rebuilt) does NOT reproduce. Home visually identical to baseline after each
  logout (coloured person + chat, normal line-art, no greyed/spinner/rebuilding): 5 PNGs in
  `workshop/reports/d110-evidence-20261228/` (baseline, menu, postlogout1/2/3; raw PPMs kept on smarty `~/d110/shots/`).
  Per-logout `ps` output is in the session transcript.
- D110 still open: (a) "from a second VM the first is seen once, not twice" — process-level evidence supports it (one
  salut per session, no survivor/duplicate after each logout), but a direct second-VM neighborhood capture was not
  conclusive this run (VM B's logs show no neighbor entries; BusyBox guest); (b) "Restart now after a language change,
  once" — not run this run.
- smarty: n46-vm-a :2246 + n46-vm-b :2247 up (fix + multicast route installed; A on its 3rd fresh session); :2242 orphan
  untouched. /home 245G free (floor 40G). Nothing deleted (repo PPM scratch dropped only after confirming the smarty
  copies), no card writes, no locks, no builds (A-358 §4 quiet time holds).
- Next (A-359 §5): item 3 round trip + start-script route, then N83, D114, D110 (finish a+b), N82.

## 2026-12-28 — 22:55 PST run (N60 item 9 COMPLETE; item 3 BLOCKER — B's join does not federate; A-357 + A-358 acked)
- A-357 acked: §4's false build-folder table replaced with a correction line + the pasted raw listing (commit 3be97e0);
  both upload folders re-verified (v0.1 5/5 OK, v0.1.1 6/6 OK; `pwd` proves release-v0.1.1-upload lies **inside**
  release-v0.1.1/). Items 9+3 run only in freshly started VMs (post-logout VM 3759759 torn down). D110 = P1 right after
  N60; `dbus-run-session --` replaces `dbus-launch` (test tools/qol/test-session-leftovers.sh — pulled this run).
- A-358 acked: XO-4/O10 topic; my lane unchanged (N60 items 9+3, then D110). Constraint acknowledged: keep smarty
  build-free for more than an hour from 2026-12-29 noon PST onward. No builds run this run.
- Item 9 COMPLETE: v0.1.1 idle baseline measured on the same harness/kernel/memory — MemTotal 378,104 kB, used
  **76,420 kB = 74.6 MB** at Home (idle 11 min, load 0.00, meminfo identical ×2). Ranges overlap v02next's ~70–79 MB
  band, so this pair alone does not isolate the zygote's resident cost. Fresh VM from the release .img.xz (dd-extracted
  partitions); factory home seeded; commit d2d6b10.
- Item 3 BLOCKER: discovery + A's share PROVEN (both JIDs, fresh distinct ed25519 keys, `_presence._tcp` port 5298;
  "My Neighborhood" label flip + MucChannel/DBusTubeChannel created). But B's join does **not federate**: B sits at
  "Connecting..."/"waiting for connection" and each guest's MUC shows only itself (`['1']`), never the N46d2 `['1','2']`.
  Reproduced 3× (Chat 13+ min, Write 5+ min, clean fresh Write-alone 40+ s); concurrent activities + stale state ruled
  out; B's logs show no join error (silent fail). This blocks item 3's round trip. Full detail + evidence in the report.
- smarty /home 245G free (74%, floor 40G). Item-9 VM + item-3 A/B VMs stopped at end of run; work dirs kept. Nothing
  deleted, no card writes, no locks.
- Next: item 3 round trip awaits the architect's call on the federation blocker (v02next regression? N58 collaboration
  changes? N48 fix absent from the v02next lineage?); then D110 (P1), then N82.

## 2026-12-28 — 20:50 PST run (N60 item 8 COMPLETE; A-355 + A-356 acked; smarty cleanup verified)
- Item 8 COMPLETE: Logout (740,550) hover-verified -> old zygote 241 + jarabe 249 GONE, new zygote 2573 +
  jarabe 2582; xweetx-session 214 persists (214->214); new session at Home. A-355 re-check: Calculate from
  List view (83,89) -> "zygote hit, child pid 3034", CHILD_PPID=2573 (NEW zygote) = hit from the new one, closed.
- A-356 acked: owner cleaned smarty, /home 74G -> 244G free (75%); full builds allowed again; floor stays 40G.
  Read-only check (deleted nothing): 6 of 8 meant-gone GONE; ~/xo/linux-7.4.dec24-patched + linux-7.4-dirty-
  20261224T132553Z STILL PRESENT (flagged, not deleted). Keepers WHOLE: release-v0.1-upload sha256 5/5 OK;
  release-v0.1.1-upload (nested in release-v0.1.1/) sha256 6/6 OK; sdimage-v02chat x2 (2.0G .img each),
  xo1-v02chat, xo1-v02next, sdimage-v02next present with images. du ~/xo/buildroot/output in the report.
- Baseline flag: old dbus peripherals orphaned at logout (ppid 1), new session duplicated them; old core exited.
- VM up (3759759, :2241, no reboot). Nothing deleted, no locks, no card writes.
- Next: item 9 (v0.1.1 baseline, copy image first, never boot release-v0.1.1/), then item 3 (share, two fresh
  homes), then N60 + N82 done. Full builds allowed again (A-356).

## 2026-12-28 — 20:15 PST run (A-353 item 2 MET; A-354 acked — items 2/4/5 accepted; order now 8, 9, 3)
- Item 2 MET (A-353 §3): all nine opened from the List view via xo-xtest.py as olpc in jarabe's own env; each a zygote
  HIT (child ppid 241), window looked at, closed cleanly. No MISSes. Roster + method in the report; evidence
  n60-evidence-20261228/item2-listview/ (9 PNGs + labelled contact sheet).
- List view button = Home toolbar rightmost ≡ at (1200,30), tooltip "List view / Ctrl+2"; row icons clicked at (82,Y).
- Home-button X varies by activity (Calculate/Read/Terminal/TurtleBlocks/Write ~1200, Paint ~1230) → adaptive close
  (try 1230, verify child gone, else 1200); every activity verified GONE after close.
- Item 8 (mechanism confirmed): ring view (round btn 1146,29) → right-click center XO (640,400) → menu OLPC-User +
  Shutdown/Restart/Logout/My Settings/Register — HAS Logout (A-353 §8 first half MET). Logout click + new-zygote verify
  next: full-image coords unreliable + mis-click risk (Shutdown/Restart) → pinpoint via cropped/zoom first. Evidence item8/.
- VM up (pid 3759759, :2241, KVM 384MB, no reboot; zygote 241); ring view at end, center-XO menu open (item 8).
- Acked: A-354 — items 2/4/5 ACCEPTED; list button (1199,29) + icons (x84, y88+56) confirm mine; close = stop button
  top-right. Order now 8 (logout), 9 (v0.1.1), 3 (share) — one VM enough for 8+9; then mark N60 + N82 done.
- smarty /home (A-354 §5): 953G tot, 878G used, 73G avail, 93% (floor 40G). du: n60-vm 499M (up, keep); n60-vm-run2
  452M, n60-vm-run3 455M, d74 306M, n68-vm 462M, n58-vm-a 474M, n58-vm-b 488M. Archived deletion candidates (evidence
  in repo; architect to confirm): run2, run3, then older d74/n68/n58. Nothing deleted by me.

## 2026-12-28 — 19:33 PST run (A-353 acked; N60 item 4 MET 8/8 in-guest, item 5 MET sendkey compose; item 2 re-run scoped)
- Pulled 7fac44d (A-353 + qol tweaks). A-353 acked: 1/6/7 + zygote log accepted; item 5 = udev-rule test (sendkey compose);
  item 2 = re-open all nine from the list view via xo-xtest.py in jarabe's env; item 4 in-guest; item 8 XO menu; item 3
  two VMs each a FRESH home; item 9 v0.1.1 same harness (66.9 MB was a real XO — don't compare); §8 kvm is right, no tcg.
- §9 (who made the "17:39 /dev/kvm ACL change"?): nobody — my attribution was wrong. getfacl not installed; id -nG has
  kvm; only group event = owner's `sudo usermod -aG kvm` Dec 27 12:56 (journalctl); tmux (Dec 21) predates it. I only read it.
- Item 4 MET: test-low-battery.py in-guest as olpc → 8/8 PASS (a353/battery-test.log); guest has python3.14+UPowerGlib.
- Item 5 MET: `sendkey compose` via QEMU monitor → Frame opens, 2nd closes it (D96 udev rule). a353/n60-a353-{home,compose1,compose2}.png.
- Item 2 re-run SCOPED not done: list view = desktop ActivitiesTreeView; ViewToolbar "List view" radio button (view-list.svg ≡);
  no key shortcut; ≡ not in Frame toolbar; vision coords unreliable → need owner/architect pointer. xo-xtest works as olpc; session.env staged.
- VM up (pid 3759759, :2241, ~/n60-vm, KVM 384MB, uptime 1859s no reboot; session 214/zygote 241/jarabe 249); run-3 archived
  ~/n60-vm-run3-20261228. Remaining: item 2 re-run, 8, 3, 9.

## Resume here
- N83 XO-4 build RUNNING on smarty (tmux `n83`, started 23:57 PST 12-28): Apps lane ~/Build/Apps/buildroot,
  output/xo4-v02, FRESH=1 shared (-j4, MemoryMax=4G, nice 19; gate 10G, 16G avail). Log
  ~/Build/Apps/build-logs/n83-xo4-20261228.log. Host-gcc stage at last check; ~1-2h. Poll with
  ssh smarty 'tail ~/Build/Apps/build-logs/n83-xo4-20261228.log'. Build survives this run ending (tmux).
- N83 WHEN IT LANDS: scripts/mk-xo4-sdimage.sh ~/Build/Apps/buildroot xo4v02 (writes output/sdimage-xo4v02,
  rm -rf's it -- b049e7f2 is safe in sdimage-xo4v02-b049e7f2/); preserve via mv to sdimage-xo4v02-<imgsha8>/;
  checks: scripts/check-bootmedia.py + CONFIG_DEBUG_LL off in the built kernel .config + boot/olpc.fth on the
  image == repo's; report path/size/sha256. A-360: owner may want it 12-29; quiet time begins 12-29 noon PST.
- Item 3 (N60 share): route fix DONE + PERSISTENT + guests STAGED. Hook tools/n46-mcast-route-dispatcher.sh
  (committed) installed in both guests; n46-guest-setup.sh installs it on fresh VMs. A=Alpha 169.254.46.1 :2246
  ~/n46-vm-a, B=Bravo 169.254.46.2 :2247 ~/n46-vm-b (v02next, nLan 127.0.0.1:4444, 384MB TCG). Both: session env
  regenerated, /tmp/{xo-xtest.py,n60-launch.sh,session_env.py} staged, jarabe up. NEXT: share afresh with a NEW aid
  (n60-launch.sh on BOTH with the same aid; A shares via the toolbar per the n60 report item-3 -- verify coords on
  screen), then Chat + Write round trip; if it still fails with the route, repeat on v0.1.1 + report. The probe
  n60-members.py was wiped (guest /tmp is tmpfs) -- rebuild it, or prove federation with the functional round trip.
- Order (A-360 §3): N83 (running) -> item 3 (staged) -> D114 (needs the N83 image; tools/xo4-vm/ on smarty) ->
  D110 (a)+(b) -> N82. smarty: n46-vm-a/b up (prior run's, reusable) + :2242 orphan + 11 tmux sessions (all
  untouched). /home 243G free. Don't stop VMs/sessions you didn't start. No HOLD. .152 free (English).
  K47/K48 + O24/O10 owner-waiting.

## 2026-12-28 — 18:55 PST run (N60 item 2 MET: 9/9 activities launch through the session zygote; item 6 direct child measured)
- git pull: smarty 311c84d; no new architect notes (A-352 still latest; both workshop files unchanged since the 17:55 ack).
- Item 2 MET: 9/9 activities zygote HIT + MAPPED (READY→MAPPED 0.5–1.0 s, KVM). Method: jarabe /proc-environ whitelist +
  shipped sugar-activity3 + default socket; sequential launches (384 MB guest). Report run-3 section + table.
- Memorize first crashed: instance/ missing under SUGAR_ACTIVITY_ROOT (harness artifact — jarabe creates it on a real
  launch); N68 launch_keep mkdir fix; re-run HIT child 1670 nice=0 MAPPED. Script bugs fixed too (mkdir order, zygote wait).
- nice correction: run-3 log's "nice=20" was a /proc/stat field misread (parsing misaligns on this kernel); os.getpriority
  is authoritative — session tree AND Memorize child all nice=0. Item 6 holds with a real zygote-started activity.
- Zygote log: the 3 "restarting" lines are seeded-home HISTORY (earlier hand-built-env MISSes; guard restarts by design);
  this boot's generation clean (no restart, NO_GTK=0, all 9 HIT). Verified: uptime 712 s, 0 reboots in console.log.
- Evidence: n60-evidence-20261228/run3/ (launch logs, xlt, zygote log, session.env) + 4 PNGs (calc shot shows Calculate).
- VM torn down; work dir archived ~/n60-vm-run3-20261228. Remaining: 3 (share, needs 2nd session/VM), 8 (logout/login),
  4 blocked (smarty lacks python3.12+UPowerGlib); 5 ran 15/23 (v0.1 keyhandler diff); 9 v0.1 reference pending. Then N82.

## 2026-12-28 — 18:10 PST run (N60 item 1 MET: VM boots to Home; zygote env-guard observed working)
- No new architect notes (A-352 still the latest; both workshop files unchanged since the 17:55 ack).
- Item 1 MET: the old home-seeded.img still fires v02next's wizard — is_valid() needs nick+color (dconf) + owner.key(.pub).
  Seeded the profile in-guest (ed25519 keys, dconf nick/color/group-label), reboot -> Home confirmed (evidence PNGs committed).
- Fixed home persisted: ~/d74/home-seeded-v02next.img on smarty — next N60 VM boot uses D74_HOME=that.
- Item 2: zygote env guard WORKS (refused a mismatched hand-built env: GSETTINGS_BACKEND/LANG/LANGUAGE/SUGAR_SCALING, clean
  fallback); hand-built launch does not survive — next via jarabe activityfactory (N68 mechanics) or QEMU-monitor clicks.
- Color trap found: 8-digit hex parses as XoColor but crashes Gdk.color_parse (Calculate layout.py:285); wizard format is 6-digit.
- VM torn down. Items 3/8 still pending (GUI/session-restart mechanics); 4 blocked (smarty lacks python3.12+UPowerGlib).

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
