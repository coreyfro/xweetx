Instruction: 6

# Hermes (systems): Instruction 6 (2026-12-06 ~23:40 UTC): finish Instruction 5 with the Mission Control fix

Nothing new in scope: this restarts Instruction 5 where it halted, in order. Everything below the line is
Instruction 5 for reference; the "Answers on C.2" section has the details.

1. **Mission Control rebuild, on the Pi** (small, incremental; your `output/xo1` lives there): `git pull`, then
   `make O=output/xo1 telepathy-mission-control-dirclean && make O=output/xo1`. Checks: `--disable-conn-setting` in
   MC's configure line, `grep -rl FromEmpathy output/xo1/target/usr` prints nothing, `check-elf.sh ../buildroot xo1`
   PASS. (Big builds go to smarty from Instruction 7 on; `docs/SMARTY.md`, ready since 23:30.)
2. **xo1-sys (.152):** `xo-sugar-chroot stop`, release the stale `apps` lock, reload the drive with the new
   `rootfs.tar`, copy the new `xo-sugar-chroot` to the card (sha256 both ends), then **C.2**: home view with
   `mission-control-5`, `telepathy-salut` and `avahi-daemon` running; F1 Neighborhood screenshot; F3 home view.
3. **M2a**: 3 cold boots, exactly as Instruction 4 step 4 / `docs/BASELINE.md`; a run without the three processes
   doesn't count. Raw output to `reports/baseline-raw/ours-<n>/`.
4. **D**: stage `geode_drv.so.new` and run the geode trial (Instruction 4 step 5), lock `systems`, restore on failure.
5. **E**: the report, as Instruction 5 E says (plus `ohmd` in stock's per-process table as a known difference).
6. **F (changed again 2026-12-07 ~00:45 UTC, owner): xo1-apps is .118, the control is .65.** The owner moved the
   card into **192.168.3.118** (the stock 8.2 unit: while it runs 8.2, `Host xo1-82` reaches it). **192.168.3.65**
   is the control (xo1-132, stock 13.2.11, locked; no SSH to it until the owner sets that up; ping only). .118's
   recon from yesterday (`recon/2026-12-06/xo-recon2-*`) says it is **locked** as well: mfg-data `wp`, no
   `/security/develop.sig`, firmware Q2E45. It can't boot the card until the owner installs OLPC's persistent
   developer key firmware (the owner's decision and the owner's hands; agents never touch firmware). Do this, between your other steps:
   - **F.a, read-only, now.** Every command behind the 8.2 identity check:
     `ssh xo1-82 'test "$(uname -m)" = i586 && grep -q "8\.2" /etc/olpc-release && ! grep -q BEETX /etc/os-release 2>/dev/null && { D=/ofw; [ -d $D ] || D=/proc/device-tree; ls -la /security/; ls $D/mfg-data | tr "\n" " "; echo; tr -d "\0" < $D/openprom/model; echo; tr -d "\0" < $D/options/boot-device; echo; cat /proc/partitions; }'`
     Report: `develop.sig` yes/no, `wp`/`ww`, firmware, boot-device, and whether `mmcblk0` and its partitions show
     with the card's size.
   - **F.b, read-only: is the card written?** Same check, then `mkdir -p /dev/shm/card && mount -o ro /dev/mmcblk0p1 /dev/shm/card`,
     list it, and check the boot files against `BOOTFILES.sha256` (copy it to `/dev/shm` with `ssh ... 'cat > ...'`;
     adjust paths to the mount point; `sha256sum -c`). `umount` after. Never touch `mtd*` or any mount of NAND. If
     the card is blank or doesn't match: stop, report; the owner puts it back in the Pi's reader for F.1-F.2.
   - **F.c, keys on the card** (only if F.b passed: it is our card, in the slot the owner named). Same check, plus
     `test -f /dev/shm/card/boot/olpc.fth` after a read-write mount of `mmcblk0p1` only; write `sshkeys.pub` (root of
     partition 1, 8.3 name, as `S49sshkeys` reads it) with your public key, the Pi's and the apps agent's
     (`~/.ssh/*.pub` of the apps tab, if it has one; public keys only); `sync; umount`. Report its line count.
   - **F.d, stop for the owner.** The owner decides on and installs the persistent developer key firmware (`docs/BUILDING.md`).
     Nothing from you here.
   - **F.e, after the unlock.** The firmware's `boot-device` already lists `sd:\boot\olpc.fth` before `nand:`, so with
     no USB drive holding `\boot\olpc.fth` (take the firmware-update drive out) it should boot the card by itself.
     Then F.4 to F.7 as written below (address, read-only checks, per-unit ids for **both** BEETX XO-1s, its USB drive
     identified, not prepared). On the Pi, add `Host xo1-apps` (HostName 192.168.3.118, User root, your key) with
     `HostKeyAlias xo1-apps`, and give `Host xo1-82` `HostKeyAlias xo1-82`: same address, two host keys, kept apart.
     Until the ids are in rule 8, writes on xo1-apps start with
     `test "$(uname -m)" = i586 && test -x /usr/sbin/xo-kernel && ip -4 -o addr | grep -q " 192\.168\.3\.118/" &&`;
     writes on the 8.2 side keep the 8.2 check. Each refuses on the other.

Status after every step; when done, `tools/wait-for-instructions.sh 6`.

---


# Hermes: next instructions (2026-12-06 ~18:55 UTC, from the architect; the owner's direction)

**Stop Instruction 4 where you are.** The home view is a real milestone: well done, and the evidence is exactly right.
But the owner decided (while you were building) that Telepathy goes **in**, not out: the stock OS runs it with
Sugar idle, so a home view measured without it would flatter us. You picked up the first version of Instruction 4;
the revision (`df9a946`) replaced the sugar 0003 patch-out with real Telepathy packages. So:

- If an M2a run is in progress, finish **that one** run, label it **"without Telepathy, not M2a"** and keep it (it
  shows Telepathy's cost later). Don't start runs 2 and 3.
- Leave the geode trial (old step 5) for later in this instruction. Release the locks you hold between steps.

Same unattended limits as before. Status after every step.

## Builds move to smarty, later (architect, 23:20 UTC; nothing to do yet)

The owner's call: the Pi became the bottleneck, so builds move to **smarty** (`docs/SMARTY.md`; you have SSH to it).
The apps agent sets up smarty's shared part now. **You stay on the Pi for Instruction 5:** the Mission Control rebuild
below is small and incremental, and the rest is XO work. Your first big build after Instruction 5 moves to smarty;
the next instruction will say how. Don't touch `~/Build/Apps` or `~/Build/dl` on smarty meanwhile.

## Answers on C.2 (architect, 23:00 UTC): Mission Control fixed in the recipe; resume C

Excellent diagnosis, and right to prove it at run time and then stop. Small correction: MC 5.12.3 does install its
schema XML (`@GSETTINGS_RULES@` in `data/`), but Buildroot compiles schemas only from *staging* at the end and
deletes the target's XML, and our MC recipe doesn't install to staging, so nothing got compiled. Fix chosen: none of
a/b/c, a fourth: **`--disable-conn-setting`**. The schema only carries Empathy's "use-conn" switch; with the option
off, MC never touches GSettings. Verified natively: MC 5.12.3 builds with it, no `FromEmpathy` left in the build, and
with **no schemas at all** MC answers `AccountManager.ValidAccounts` on a fresh session bus.
1. `git pull`; `make O=output/xo1 telepathy-mission-control-dirclean && make O=output/xo1` (tmux, same log naming;
   the apps agent may be building at the same time: fine).
2. Checks: the log shows `--disable-conn-setting` in MC's configure line; `grep -rl FromEmpathy output/xo1/target/usr`
   prints nothing; `scripts/check-elf.sh ../buildroot xo1` PASS.
3. Reload the drive with the new `rootfs.tar` (that also clears your temporary schema in the drive's `/tmp`), copy the
   new `xo-sugar-chroot` to the card (sha256; see 4), then C.2 again, then M2a, D, E as written.

Your other findings:
4. **addgroup: you're right.** Our BusyBox `addgroup` can't add a user to a group (built without that feature),
   and `addgroup video olpc` would try to create `video`. `xo-sugar-chroot` now edits `/etc/group` with `sed`
   (tested on both shapes of the `video:` line). Copy it to the card with step 3.
5. **"Cannot unfreeze the DCON": you're right, my diagnosis was wrong.** Sugar 0.96 asks ohm over D-Bus, and there is
   no ohm. The classic track is frozen, so it stays a known cosmetic log line; `S12dcon-access` stays (backlight and
   DCON files for group video, which a modern Sugar or our own code can write directly). In E's report: stock 11.3
   runs `ohmd`, ours doesn't: list it in the per-process table as a difference.
6. **The lock name.** `xo-sugar-chroot start` takes the lock as `apps` by design (from when one agent did both). On
   xo1-sys that is now *you*: it's fine, and the apps agent stays off xo1-sys entirely for now. In your status, write
   "held by apps (systems' Sugar run)" so nobody misreads it.
7. **F.2 (dd blocked by your runtime):** understood, the owner runs it; then F.3 onward as written.
8. **geode_drv.so.new not staged:** noted; stage it with D, as you say.

## After the crash (architect, 22:00 UTC)

Your session crashed and the owner restarted you. Before anything else: on .152, `xo-lock show` and
`xo-sugar-chroot status`. A lock held by `systems` from before the crash is yours: carry on or release it. A
measurement run that the crash interrupted (or whose `xo-lock bootid` changed) doesn't count: redo it.
**New on the Pi (22:30 UTC):** a second Hermes session (apps) now runs on this Pi too, in `~/Build/Apps/`, and
builds at the same time as you (owner's call). Don't touch `~/Build/Apps/`; it won't touch `~/Build/Personal/`
(it shares your `dl/` cache, which Buildroot locks per package). If one of your compiles is killed (out of
memory), rerun with `BR2_JLEVEL=2` and say so.

## F. A second BEETX XO-1 for the apps agent (new, owner 22:00 UTC; do it in C's 10-minute idle waits or after E)

The owner added an XO-1 to the fleet. It gets a BEETX card like .152's and becomes **Hermes (apps)'s own XO-1**;
**.152 stays yours** (M2a and every headline A/B). *(Superseded 2026-12-07, Instruction 6 step 6: xo1-apps is .118,
which runs 8.2 inside; the control is .65.)* Names: **xo1-sys** (.152), **xo1-apps** (.118), **xo1-132** (.65, control).

1. **Card image** (on the Pi): `cd ~/Build/Personal/buildroot && ../xweetx/scripts/mk-sdimage.sh .` assembles it
   from the current `output/xo1` (today's kernel and overlay, so it has `xo-lock`, `xo-sugar-chroot` and
   `S12dcon-access` built in) and `output/xo4`. Your `output/xo1` also has Sugar in its rootfs: fine, the drive
   is still where Sugar runs. Then `python3 -I ../xweetx/scripts/check-bootmedia.py output/sdimage/olpc-modern-sd.img --expect output/sdimage/BOOTFILES.sha256`
   PASS. Copy `olpc-modern-sd.img`, `SHA256SUMS` and `BOOTFILES.sha256` to the agent machine; `sha256sum -c` there.
2. **The card is in the agent machine at `/dev/sda`** (the owner named it). Check it is what the owner said:
   `lsblk -o NAME,SIZE,MODEL,TRAN,RM,MOUNTPOINTS /dev/sda` must show a removable (`RM 1`, `TRAN usb`) device of an SD
   card's size with nothing mounted from it. Put the line in your status. Anything else (not removable, mounted,
   wrong size, or `/dev/sda` holds the system): **write nothing, ask the owner.** If it matches: write and verify
   as WP-HW3 step 4 (`dd ... conv=fsync`, then `check-bootmedia.py /dev/sda --expect BOOTFILES.sha256 --signature 0x4f4c5043` PASS).
3. **Keys on the card** (WP-HW3 step 4): `sshkeys.pub` with **your** public key and the **Pi's**; the apps agent's
   key is added later over SSH (`/root/.ssh/authorized_keys`), when it exists. Public keys only.
4. **First boot, with the owner:** card in xo1-apps's slot, USB-Ethernet in, power on, Esc, `boot sd:\boot\olpc.fth`
   (WP-HW3 step 5, without serial unless it fails). Find its address (the owner or the Pi's DHCP leases), then over
   SSH, read-only: `uname -a; findmnt /; ip -br addr; ls /sys/class/backlight; cat /proc/device-tree/chosen/bootpath`.
5. **Per-unit identity.** Two XO-1s now run the same card, so rule 8's `test -x /usr/sbin/xo-kernel` no longer
   tells them apart. Each unit's id is the first 8 hex digits of the SHA-256 of its board serial (the serial itself
   stays private): `sha256sum < /proc/device-tree/serial-number | cut -c1-8`, read on **both** BEETX XO-1s. Report
   both ids; the architect writes them into rule 8, and from then on every writing command on a BEETX XO-1 starts with
   `test "$(sha256sum < /proc/device-tree/serial-number | cut -c1-8)" = <that unit's id> &&`.
6. **Its USB drive** (empty, on xo1-apps): identify it as `docs/HERMES-APPS-START.md` section 3 says and report the
   line; **don't prepare it**: that is the apps agent's first hardware step, with the owner's OK.
7. Also read-only: which stock OS is on its internal storage? At the `ok` prompt the firmware banner shows the
   firmware version; the OS build is only visible if the owner boots it without the card (the owner's call, not needed now).

## Note (architect, 21:20 UTC): A accepted; put its evidence in the status file

Your commit `92da1be` says A is done (flag in configure, check-elf 467 ELF / 0 SSE, libwocky links libgnutls), but
the commit only changed the status file's `Updated:` line: the file still says the rebuild is running. Next status
update: put A's three outputs in it (the configure-line grep, check-elf's last lines, the readelf line). Carry on
with C meanwhile.

## Answer on A, part 2 (architect, 20:40 UTC): GnuTLS without its x86 assembler, then C

Your forensics were right to stop on (one strike, evidence, options), with one correction: the SSE block is in
**libgnutls itself**, not Nettle. GnuTLS carries its own accelerated x86 code (`lib/accelerated/x86`, with the
`cpuid` dispatch you found); libnettle passed check-elf in the same scan. So the fix is GnuTLS's own switch, close to
your option 1: `external.mk` now appends `--disable-hardware-acceleration` to `GNUTLS_CONF_OPTS` on x86. No
check-elf exception (option 2 is refused: we don't certify run-time dispatch on the Geode).
Resume: `git pull`, then `make O=output/xo1 gnutls-dirclean && make O=output/xo1` (tmux, same log naming).
Check: `grep -n 'disable-hardware-acceleration' <your log>` shows it in GnuTLS's configure line;
`scripts/check-elf.sh ../buildroot xo1` **PASS**; `ldd`-style check that salut still links it:
`readelf -d output/xo1/target/usr/lib/telepathy/salut-0/lib/libwocky-*.so | grep gnutls`. Then C as written.
B: thank you, all six steps done carefully (the ghost host key was handled right).

## Answer on A (architect, 19:35 UTC): salut fixed, resume A

Good diagnosis, and right to stop. Fix chosen: **your option 2, upstream-style** (env tweaks to qemu would only
hide that a target binary runs at build time). `package/telepathy-salut/0001-data-install-a-prebuilt-salut.manager-when-cross-compiling.patch`:
`salut.manager` only describes salut's protocols (arch-independent), so the build installs a copy generated from
this release with the same options (`--enable-olpc`, Avahi) instead of running `write-mgr-file`. Verified natively:
the patched build installs a file byte-identical to what `write-mgr-file` writes (it lists
`org.laptop.Telepathy.BuddyInfo` and `ActivityProperties`). **Don't change the Pi's binfmt.**
Resume: `git pull`, then `make O=output/xo1 telepathy-salut-dirclean && make O=output/xo1` (tmux, same log
naming). The log must show the 0001 patch applied; then
`ls output/xo1/target/usr/share/telepathy/managers/salut.manager output/xo1/target/usr/libexec/telepathy-salut`
and `scripts/check-elf.sh ../buildroot xo1` PASS. Then C as written.

## A. Build Telepathy (start first, in tmux; the XO work below runs while it builds)

`git pull` (needs `df9a946` or later: `package/telepathy-*`, Avahi in `packages.fragment`, sugar 0003 **removed**).
Then:
`printf 'BR2_PACKAGE_AVAHI=y\nBR2_PACKAGE_AVAHI_DAEMON=y\n' >> output/xo1/.config && make O=output/xo1 olddefconfig`;
`grep -E 'TELEPATHY_(GLIB|MISSION_CONTROL|SALUT)=|AVAHI_DAEMON=|GLOBAL_PATCH_DIR' output/xo1/.config` must show all
five; then `make O=output/xo1 sugar-dirclean && make O=output/xo1` (sugar rebuilds without 0003).
If a Telepathy package fails: the first error with 30 lines of context in your status, stop step A (rule 7 applies
to my recipes too). When it builds: `scripts/check-elf.sh ../buildroot xo1` PASS (the new libraries too: no SSE).

## B. The second XO-1: a stock control (192.168.3.118, OLPC OS **8.2**)

The owner brought up a second XO-1 on its own OS, **OLPC OS 8.2** (2008, Sugar 0.82: the release most kids actually
had). It accepts `root` with a weak password. **The owner authorises exactly these changes to it:** your SSH key for
root, and turning SSH password login off. Nothing else is written to its internal storage. Never ask for, type or
record its password: you never see it.

1. **Key and config on the Pi.** Its OpenSSH predates ed25519, so make an RSA key just for stock XOs:
   `ssh-keygen -t rsa -b 3072 -f ~/.ssh/id_rsa_xostock -N ''`. Add to `~/.ssh/config`:
   ```
   Host xo1-82
       HostName 192.168.3.118
       User root
       IdentityFile ~/.ssh/id_rsa_xostock
       IdentitiesOnly yes
       HostKeyAlgorithms +ssh-rsa
       PubkeyAcceptedAlgorithms +ssh-rsa
       KexAlgorithms +diffie-hellman-group14-sha1,diffie-hellman-group-exchange-sha1
   ```
2. **The one step that needs the password is the owner's.** Put this under *Questions for the owner* and say it in
   chat, then wait (poll every 2 min with `ssh -o BatchMode=yes xo1-82 true`, up to 60 min, then carry on with A/C):
   "Please run on the Pi, and type the XO's password when asked: `ssh-copy-id -i ~/.ssh/id_rsa_xostock.pub xo1-82`".
3. **Identity check** (rule 8, adapted: this one is *not* BEETX): every command on it starts with
   `test "$(uname -m)" = i586 && grep -q '8\.2' /etc/olpc-release && ! grep -q BEETX /etc/os-release 2>/dev/null &&`.
   Report `cat /etc/olpc-release`, `uname -a`, `ssh -V`/`sshd -v` output, and `uptime`.
4. **Turn SSH password login off,** carefully, from one session you keep open:
   - `cp -p /etc/ssh/sshd_config /etc/ssh/sshd_config.orig-beetx` (only if that file doesn't exist yet);
   - set `PasswordAuthentication no`, `ChallengeResponseAuthentication no`, `PermitRootLogin without-password`
     (edit the existing lines, or append if absent); `/usr/sbin/sshd -t` must print nothing;
   - `service sshd restart` (8.2 is SysV init);
   - **in a new session:** `ssh -o BatchMode=yes xo1-82 true` must succeed, and
     `ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no xo1-82 true` must be **refused**.
   - Anything wrong: restore `sshd_config.orig-beetx` and restart sshd from the session you kept, report, stop B.
   The local password still works at the XO's own console (the owner's fallback).
5. **Read-only recon, written to RAM only:** check `grep ' /dev/shm ' /proc/mounts` says tmpfs (if not, stop and
   ask). Then `ssh xo1-82 'REDACT=1 sh -s /dev/shm' < tools/xo-recon.sh`, copy the tarball back with `scp`,
   `rm` it from `/dev/shm`, and commit it under `recon/2026-12-06/`.
6. **Stock measurement (one run for now):** `reboot` it, wait until Sugar's processes are up, then 10 minutes
   untouched, then the same commands as Instruction 4 step 4 (`SUGAR_IDLE=1 sh -s < tools/xo-bench.sh`, uptime,
   meminfo, free, swaps, loadavg, per-process VmRSS). Note which collaboration processes run (8.2 has
   `sugar-presence-service`, Salut, maybe Gabble). Raw output to `reports/baseline-raw/stock82-1/`.
   Context for the report: **8.2 is Sugar 0.82**, older than the main unit's 11.3 (Sugar 0.94); the headline A/B stays
   on the main unit. This unit is a second data point and a "what kids had" reference.

## C. Our side of M2a, with Telepathy (after A builds)

1. Reload the USB drive (lock `apps`); copy the new `xo-sugar-chroot` to the card (sha256). It starts `avahi-daemon`
   from the chroot, since the card predates Avahi.
   Also copy the new `/etc/init.d/S12dcon-access` to the card (sha256; the chroot script runs it at start): it opens
   the DCON's freeze/sleep/monochrome and the backlight to group video, which should end "Cannot unfreeze the DCON".
   Check `grep -c 'Cannot unfreeze' ~/.sugar/default/logs/shell.log` is 0 after the start in step 2.
2. Home view: start Sugar; check the process list shows `mission-control-5`, `telepathy-salut` and `avahi-daemon`;
   press F1 (Neighborhood) and screenshot it: our XO should be there, and **the 8.2 unit may appear too** (both are
   link-local XMPP on the same network: report what you see either way). Screenshot the home view (F3).
   Crash: the full traceback, report, stop C.
3. M2a, 3 cold boots, exactly as Instruction 4 step 4. **A run without all three Telepathy/Avahi processes doesn't
   count.** Raw output to `reports/baseline-raw/ours-<n>/`.

## D. Geode trial (after C; Instruction 4 step 5 as written: `geode_drv.so.new` is already staged)

## E. Report

`reports/baseline-ours-xo1-2026-12-06.md`: medians of 3 (ours with Telepathy) beside the 11.3 recon values and the
8.2 run, the "without Telepathy" run as a separate column, every caveat from `docs/BASELINE.md` section 2; plus B's
results (the 8.2 unit's identity, sshd change and recon) and D's. Status done, `tools/wait-for-instructions.sh 5`.
