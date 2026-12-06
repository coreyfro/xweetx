Instruction: 2
State: working
Updated: 2026-12-06 17:20 UTC
Step: steps 1+3 done (6166m deployed; geode trial -> MSR fixed but driver segfaults — evidence below); step 4 running (BENCH=1 kernel-ab 618d/6166m/73, tmux kernbench2); step 2 still blocked (evidence carried below)

## Done (newest first)
- step 3: geode trial on 6166m under lock systems — **the MSR fix works** (`/dev/cpu/0/msr` exists, crw------- 202:0) and geode_drv.so now loads and probes (matches PCI 1022:2081 @ 0@0:1:1, "AmdPciProbe", "Depth 24, framebuffer bpp 32") — but then prints **"No DCON is present"** and dies with **"(EE) Segmentation fault at address 0x0"** (signal 11, t=70.755) -> Xorg aborts. No screenshot possible (no display). Restored per instruction: 10-fbdev.conf back, rebooted to active 618d, X up on fbdev (16bpp, slot 0@0:1:1), xo-kernel status running=active=618d, lock released. Full evidence + hypothesis under "Blocked".
- step 1 (remainder): `tools/xo-kernel-deploy.sh 192.168.3.152 xo1 kernel-xo1-6166m.tar` — deployed `/boot/boot/k6166m.xo1` (sha256 f668e354...37, script-verified) + modules; new `/usr/sbin/xo-sugar-chroot` (chmod-644 fix) copied the usual way — sha256 34e19890...77 identical both ends, 755.
- step 2 (attempted, blocked): profile seeded per instruction (nick=XO-tester, color=#FF2B34,#005FE4), verified visible through gconfd — Sugar still shows the **About Me control-panel section** ("Click to change color:" + avatar + Back/Done) instead of the home view in 3 consecutive sessions (16:39, 16:50, 17:03 UTC); avatar color differs per session (not derived from the seeded color). Screenshots committed: `reports/sugar-aboutme-{1639,1650,1703}-2026-12-06.png`. Full forensics under "Blocked".
- step 1 (build half): 6166m built — "already in the tree" (Pegasus), no MISMATCH, CONFIG_X86_MSR=y, release 6.18.66-olpcmodern-k6166m.
- instruction 1: done (8ca6168) — bench report + screenshots.

## Blocked / problems
**Step 3 — geode segfaults on the trial kernel (driver-level; architect's call, rule 6):**
- Sequence on k6166m: `/dev/cpu/0/msr` exists -> geode_drv.so loads -> PCI probe ok (Geode LX 1022:2081 @ 0@0:1:1) -> "No DCON is present" -> `Segmentation fault at address 0x0` -> Xorg aborts. So the MSR wall is gone; the failure moved deeper into the probe.
- `geode_drv.so` strings: `/sys/devices/platform/dcon/freeze`, `/sys/devices/platform/dcon/sleep`, `No DCON is present`, `DCON detected.`, ` DCON: %s`.
- At probe time **both nodes existed** (`/sys/devices/platform/dcon/freeze` = 0, `sleep` rw, plus mode/monochrome/resumeline/backlight) — yet geode said "No DCON is present" and then NULL-derefs. Hypothesis: geode's DCON detection fails despite the nodes (check mismatch — value read, path/name difference, or probe ordering), and the "no DCON" path dereferences a NULL DCON pointer. The driver source will show it in seconds; I have not touched the driver.
- Related: Sugar's shell.log "Cannot unfreeze the DCON" is likely the same node with a permissions problem — `freeze` is root:root 644 and Sugar runs as olpc (write -> EACCES). Flagging for the architect (affects panel freeze/unfreeze management).
- **Questions**: patch geode_drv's DCON path (tolerate/fix detection), or change the kernel/driver interface? Should the dcon sysfs nodes be group-writable for Sugar?

**Step 2 — what actually gates the first-run panel (carried, still unanswered):**
- The screen is the **About Me CP section**, not jarabe.intro: "Click to change color:" lives in `/usr/share/sugar/extensions/cpsection/aboutme/view.pyo` (extension ships readable .py); `view.py` imports `jarabe.controlpanel.sectionview.SectionView`; Back/Done are CP chrome. `jarabe/intro/colorpicker.pyc` does NOT contain the string and **nothing imports `jarabe.intro`** (dead code in this build).
- Seed visibility verified 3 ways (`--direct --config-source xml:readwrite:/home/olpc/.gconf --get` -> XO-tester; via the gconf daemon -> XO-tester once written to `/home/olpc/.config/gconf`).
- **gconf source-location gotcha**: gconfd resolves `$(DEFAULTUSERSOURCE)` to `/home/olpc/.config/gconf` (XDG), NOT `~/.gconf` — the instruction's `--config-source xml:readwrite:/home/olpc/.gconf` writes where the daemon never reads. I seeded **both** locations; the panel still shows every session -> the gate is not (only) these two keys.
- No `first_run`/`firstrun` logic in any jarabe .pyc; nothing in jarabe/ or sugar/ auto-opens the control panel (only homebox/buddymenu import controlpanel.gui, for the gear menu); no CP process; `~/.sugar/default/` holds only logs/data/datastore — no completion marker, no owner.keys.
- `jarabe/intro/window.pyc` (unimported) is first-run identity provisioning: reads `/desktop/sugar/user/{nick,color}`, generates an SSH keypair ("Valid key pair found, skipping generation.", `ssh-keygen -q -t dsa`, owner.keys/.pubs) — the intended first-run flow apparently writes more than nick/color, but the module never runs here.
- No click tooling on the card (no xdotool/xte/xprop/xwininfo/python-Xlib) — cannot complete the panel as a user would.
- **Questions**: (1) what gates the panel in this Sugar version — another gconf key, a profile file, or unconditional on first session? (2) is the home view reachable at all in this build (no activities)? (3) should `xo-sugar-chroot` ship a completion step, or should the seed target a different location?
- Cosmetic: gconfd "Failed to load source xml:readonly:/etc/gconf/gconf.xml.system: Permission denied" every session (harmless); `~/.sugar/debug` root-owned 600 (inert template the `sugar` wrapper tries to source as olpc).

## Next (this cycle)
- step 4 (running): `BENCH=1 tools/kernel-ab.sh 192.168.3.152 xo1 618d 6166m 73` — report + raw committed after; bench_mem_* rows side by side in the next status
- step 5: report `reports/geode-and-home-view-2026-12-06.md` (step 2+3 results, step 4 table), commit, push, status done, `tools/wait-for-instructions.sh 2`

## Questions for the owner
- (carried) panel scan-out: what the physical XO-1 shows is still unverified remotely; the DCON freeze-node permission issue above makes an owner eyeball check valuable if convenient
