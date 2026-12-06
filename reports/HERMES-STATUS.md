Instruction: 3
State: blocked
Updated: 2026-12-06 18:12 UTC
Step: steps 1, 2, 4, 5 done (report `reports/sugar-home-view-2026-12-06.md`); step 3 BLOCKED at the last step — owner-key fix verified working, but the home view crashes on missing Telepathy (architect decision, rule 6)

## Done (newest first)
- instruction 3 step 5: report `reports/sugar-home-view-2026-12-06.md` committed with this status; black-screen evidence `reports/sugar-homeview-black-2026-12-06.png`
- instruction 3 step 4: DCON read-only check done — dcon sysfs intact (freeze=0 not frozen; freeze/sleep root:root 644 -> Sugar-as-olpc writes fail = the "Cannot unfreeze the DCON" cause); dcon-bl linked in backlight class; exact line from the pre-reload session quoted in the report. Nothing changed.
- instruction 3 step 3 (partial): owner-key fix VERIFIED — rebuilt sugar+sugar-toolkit (both 0002 patches applied; check-elf PASS 427/0/0; dropbearkey in target), reloaded the drive, created the profile via `jarabe.intro.window.create_profile("XO-tester")` -> `owner.key.pub` = **ssh-ed25519** (as expected), nick+color in gconf. **First-run screen no longer appears** — but sugar-session then crashes building the home view: `homewindow -> meshbox -> neighborhood -> D-Bus org.freedesktop.Telepathy.AccountManager -> ServiceUnknown` (unhandled; full traceback in the report + shell.log lines 30-45). Black screen at 120 s; no OOM/segfault. The 180 s bench was skipped (session dead; premise gone).
- instruction 3 steps 1-2: rebuild EXIT=0; drive reloaded ("Buildroot 2026.02.3, 132.0M"); new code verified on the drive (dropbearkey ed25519 path in intro; toolkit accepts ed25519/RSA/ECDSA)
- instruction 2: done (report `reports/geode-and-home-view-2026-12-06.md`) — 6166m deployed; geode MSR fixed but driver segfaults at the DCON check (evidence in report); k73 mem gap not localised by the breakdown rows
- instruction 1: done (8ca6168)

## Blocked / problems
**Instruction 3 step 3 — home view needs Telepathy (architect decision, rule 6):**
- The image has no `org.freedesktop.Telepathy.AccountManager` (.service files absent); the home view's neighborhood mesh activates it at startup -> unhandled DBusException -> sugar-session exits -> black screen.
- The home view has never worked in this build: earlier sessions stopped at check_profile (invalid profile), so this crash was latent until the profile became valid.
- Options (architect's call): (a) add telepathy/AccountManager to the image; (b) patch homewindow/meshbox/neighborhood to tolerate the missing service (degraded neighborhood); (c) disable the mesh in this build. I changed no package/source.
- Two environment notes for the first-run UX (both worked around with the build's own commands, documented in the report): a fresh drive needs the machine-id (wiped by reload; script lines 105-111) and `~/.config/gconf` + `~/.gconfd` must exist before gconfd can write (gconfd does not bootstrap them — a genuinely clean first boot may hit this inside the intro flow).
- Carried: geode driver segfault (Instruction 2 report) — DCON detection fails despite the nodes existing, then NULL-deref; needs a driver-level fix.
- Carried: dcon freeze/sleep nodes root:root 644 block Sugar's freeze/unfreeze (olpc) — permissions decision.

## Next
- Awaiting Instruction 4 / Telepathy decision. `tools/wait-for-instructions.sh 3` running (background).

## Questions for the owner
- (carried) panel scan-out: physical panel state still unverifiable remotely; with freeze=0 and Sugar dead the panel currently shows the (black) X root — an owner eyeball check remains valuable
