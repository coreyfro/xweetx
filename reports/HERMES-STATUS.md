Instruction: 1
State: working
Updated: 2026-12-06 16:10 UTC
Step: 0-3 done (verified from the previous session + bare-X screenshot added); step 4 (kernel benchmarks) starting

## Done (newest first)
- step 3 (gap filled): bare-X screenshot of the real screen after the fbdev restart — `reports/xorg-fbdev-root-2026-12-06.png` (uniform X root, as expected with no clients)
- step 3: X on the card — geode attempt died on `Unable to open /dev/cpu/0/msr` (drivers now LOAD: the -z lazy fix works; kernel has CONFIG_X86_MSR unset); fbdev attempt (once, as instructed) WORKS and is kept: Xorg up, zero (EE), FBDEV claimed PCI 0@0:1:1 on /dev/fb0 1200x900@16, keyboard+trackpad via libinput, X0 socket. Old drivers backed up on the card to /root/xorg-drivers-bindnow/. Evidence: `reports/sugar-first-session-working-2026-12-06.md` (commit 01c37e0)
- step 2: USB drive reloaded with the new build (Buildroot 2026.02.3, 132 MB, 59.6 s) — done in the previous session, same rootfs.tar as step 1 produced; drive verified mounted this session
- step 1: rebuild verified — readelf: no BIND_NOW/FLAGS on either driver; check-elf.sh PASS (427 ELF, 0 SSE); rootfs.tar regenerated 07:40 with the fixed drivers + new xo-sugar-chroot. Evidence: `reports/sugar-first-session-working-2026-12-06.md`
- step 0: previous report pushed (01c37e0); status file created and pushed with this commit
- (earlier, outside Instruction 1) serial console + kept log proven across two reboots; first Sugar session drew its first screen (first-run intro color-picker) in <=68 s — `reports/sugar-first-session-working-2026-12-06.md`, `reports/sugar-first-screen-2026-12-06.png`

## Blocked / problems
- none

## Questions for the owner
- (carried over, answered by screenshot now) What the panel showed during the fbdev X restart and the Sugar session — xwd evidence is committed instead; panel scan-out remains the one link not verifiable remotely
- geode on the XO-1 needs CONFIG_X86_MSR=y (kernel config = architect's call) or a driver build that tolerates the missing MSR
- xo-sugar-chroot: the machine-id cp inherits umask 0077 -> /etc/machine-id lands 600 -> cosmetic libdbus "Permission denied" warning every start; chmod 644 after the cp (dbus-uuidgen fallback is also 0600)
- this build ships no activities (/usr/share/sugar has only data+extensions): after the first-run intro the home view would be empty
