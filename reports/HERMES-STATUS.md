Instruction: 2
State: working
Updated: 2026-12-06 17:15 UTC
Step: step 2 BLOCKED (seeded profile does not suppress the first-run panel — full evidence below); continuing with the step-1 remainder (kernel deploy), step 3 (geode trial) and step 4 (bench) — none depend on step 2

## Done (newest first)
- step 2 (attempted, blocked): profile seeded per instruction (nick=XO-tester, color=#FF2B34,#005FE4) and verified visible through gconfd — but Sugar still shows the **About Me control-panel section** ("Click to change color:" + avatar + Back/Done) instead of the home view, in **3 consecutive sessions** (16:39, 16:50, 17:03 UTC). Screenshots: first-run page stable; avatar color differs per session (magenta/orange -> green/red -> yellow/lavender), i.e. NOT derived from the seeded color. Details under "Blocked".
- step 1 (build half): `scripts/build-alt-kernel.sh xo1 ~/Build/Personal/k6166/linux-6.18.66 6166m` — EXIT=0; Pegasus patch reported **"already in the tree"**; no MISMATCH lines; build .config has **CONFIG_X86_MSR=y**; release **6.18.66-olpcmodern-k6166m**; `kernel-xo1-6166m.tar` (6.5 MB) + sha256 in buildroot/output/alt-kernels/. Deploy is next.
- instruction 1: done (8ca6168) — bench report `reports/bench-xo1-2026-12-06.md`; kernels identical within noise; Sugar idle 58 MB vs the 100 MB SPEC target.

## Blocked / problems
**Step 2 — what actually gates the first-run panel (architect decision needed; Sugar source will answer instantly):**
- The screen is the **About Me CP section**, not jarabe.intro: "Click to change color:" lives in `/usr/share/sugar/extensions/cpsection/aboutme/view.pyo` (and the extension ships readable .py); `view.py` imports `jarabe.controlpanel.sectionview.SectionView`; Back/Done are the CP chrome. `jarabe/intro/colorpicker.pyc` does NOT contain the string, and **nothing imports `jarabe.intro`** — that module is dead code in this build.
- Seed visibility verified 3 ways: `--direct --config-source xml:readwrite:/home/olpc/.gconf --get` -> XO-tester; and via the gconf daemon (`su olpc`, no --direct) -> XO-tester once written to `/home/olpc/.config/gconf`.
- **gconf source-location gotcha**: gconfd resolves `$(DEFAULTUSERSOURCE)` to `/home/olpc/.config/gconf` (XDG), NOT `~/.gconf` — so the instruction's `--config-source xml:readwrite:/home/olpc/.gconf` writes where the daemon never reads. I seeded **both** locations; the panel still shows in every session -> the gate is not (only) these two keys.
- No `first_run`/`firstrun` logic in any jarabe .pyc; nothing in jarabe/ or sugar/ auto-opens the control panel (only `homebox`/`buddymenu` import `controlpanel.gui`, for the gear menu); no control-panel process runs; `~/.sugar/default/` holds only logs/data/datastore — no completion marker, no owner.keys.
- `jarabe/intro/window.pyc` (unimported) is first-run identity provisioning: reads `/desktop/sugar/user/{nick,color}`, generates an SSH keypair ("Valid key pair found, skipping generation.", `ssh-keygen -q -t dsa`, owner.keys/.pubs) — the intended first-run flow apparently writes more than nick/color, but the module never runs here.
- No click tooling on the card (no xdotool/xte/xprop/xwininfo/python-Xlib), so I cannot complete the panel as a user would (its Back/Done are CP chrome; Done's handler is in bytecode I can't read without the source).
- **Questions**: (1) what gates the panel in this Sugar version — another gconf key, a profile file, or is the CP opened unconditionally on first session? (2) is the home view reachable at all in this build (no activities shipped)? (3) should `xo-sugar-chroot` ship a completion step, or should the seed target a different location?
- Cosmetic/flags: gconfd logs "Failed to load source xml:readonly:/etc/gconf/gconf.xml.system: Permission denied" every session (olpc cannot create it under root-owned /etc/gconf — harmless, sources still work); `~/.sugar/debug` exists root-owned 600 (inert template, but the `sugar` wrapper tries to source it as olpc); shell.log logs **"Cannot unfreeze the DCON"** at session start (jarabe/model/screen.py) — panel scan-out state remains unverifiable remotely (xwd shows X content; the physical panel may differ) — flagged for the owner.

## Next (this cycle, no dependency on step 2)
- step 1 remainder: deploy `kernel-xo1-6166m.tar` (xo-kernel-deploy.sh) + copy the new `/usr/sbin/xo-sugar-chroot` (chmod-644 fix) to the card, sha256 both ends
- step 3: geode trial on 6166m under lock systems — /dev/cpu/0/msr, remove 10-fbdev.conf, S40xorg restart, Xorg log + screenshot
- step 4: `BENCH=1 tools/kernel-ab.sh 192.168.3.152 xo1 618d 6166m 73` (memory-breakdown rows)
- step 5: report `reports/geode-and-home-view-2026-12-06.md`, status done, wait-for-instructions.sh 2

## Questions for the owner
- (carried) panel scan-out: what the physical XO-1 shows during these sessions is still unverified remotely; the DCON unfreeze error above makes it worth an owner check if convenient
