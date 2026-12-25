# BEETX/XWEETX v0.1 on the XO-1 — notes for the OLPC-SF group

> **Update 2026-12-16 ~08:30 PST (D14 facts refresh — supersedes the 2026-12-14 D2 block, which stays
> in git history).** Facts only, each with its report; no announcement text (the owner writes that).
> The body below still describes the original 2026-12-12 v0.1 (`beetx-v01-xo1.img`, sha `c936fdf0…`)
> and stays accurate for it; where it says "six activities", "Chat offline-only", "Memorize silent"
> or "no TLS", read v02chat as having them. This refresh is the input to the architect's v0.1
> release decision (board R1).
>
> **XO-1 — the candidate line.** The write line is **`c1ddc867…`** (N17): `beetx-v02chat-xo1.img`,
> full sha256 `c1ddc8679cbf6901b339702013acc73d4c184955d314d45010f2f7584401dde9`, preserved at
> smarty `output/sdimage-v02chat-c1ddc867/`, checksums verified at preservation and re-verified
> 2026-12-16 (`workshop/reports/HERMES-STATUS.md`, cron-0730 checkpoint). Lineage: `adeb4552…` (N4 — the O1
> card that K10, K11 and K15 ran on; `workshop/reports/n4-final-candidate-adeb4552-2026-12-15.md`) → N14
> (adds the Terminal readfp fix; board row) → `6241db12…` (N15, adds sugar3 0007+0008 — never
> tested, superseded by N17 per A-82) → `c1ddc867…` (N17, adds shared-mime-info). What it carries:
> the nine activities (v0.1's six + Terminal, Read, Write), Gabble Jabber, the audio stack with
> espeak-ng, TLS, nmcli/nmtui, the hgpk touchpad fix + GlideSensor tap-to-click, sugar3 patches
> 0001–0008 and the compiled mime cache. **Card-side: the bench machine (.152) is up and dropbear
> answers but refuses every agent key** — the card onboard (the N15 write, per A-81's "New image
> onboard"; camera: first-boot wizard) carries no `sshkeys.pub`, and the serial console is dead →
> **O12** (the owner writes the N17 card WITH the key, one trip) is the one unblock; probed once
> 2026-12-16 08:00 PST, still denied. Everything below marked card-proven was proven on the O1
> card `adeb4552…` (bootid `8ec54dd0…`); `c1ddc867…` is verified at build level (postchecks +
> in-image probes) but has not booted hardware yet — that is K14 after O12.
>
> - **K10 proved — resume side (card-proven):** P1 double-click activation PROVEN end to end — a
>   saved "12+34 = 46" state restored ×3; the C3+ resume columns all evidenced; the long-standing
>   Terminal `[!]` root-caused — `terminal.py:615` called `ConfigParser.readfp`, removed in Python
>   3.12 (the image runs 3.14) — with the fix target named (it became patch 0002 below). Findings
>   carried forward: stop-path flakiness, a fork-double ReadActivity, ~37 s Read cold-launch.
>   `workshop/reports/k10-resume-side-acceptance-2026-12-15.md` + evidence dir (18 fb PNGs + card traceback).
> - **K11 proved — smoke on the same card:** TurtleBlocks paste PASS; nmcli/nmtui present; tap
>   recorded (hgpk_mode=GlideSensor, libinput Tapping Enabled=1 — no feel judgment, per A-71); a WPA
>   join with the psk entered in-window PASSED (Connect→ACTIVATED, DHCP 10.42.0.209); the Key
>   Dialog's 120 s auto-close FAILED, root-caused to NetworkManager 1.52.1 itself — its timeout
>   path clears the call id then calls `cancel_call(NULL)`, a documented no-op, so CancelGetSecrets
>   is never sent (D13's sugar3 0006 is correct but unreachable on that path) — which is why 0007
>   below adds a jarabe-side self-timeout. Terminal FAILed per the K10 root cause (re-test = K14).
>   `workshop/reports/k11-smoke-adeb4552-keydialog-2026-12-15.md` + captures `workshop/reports/k11-d13-captures-2026-12-15/`.
> - **K15 proved — two halves:** (Memorize) the launch failure is a jarabe relaunch-path crash —
>   `misc.py:287` activates a `None` window for stale/half-initialised activity records, hit via the
>   shared resume path from three entry points; general to all activities (matches K11's "needs 2
>   attempts"), NOT an activity bug — Memorize itself ran to normal successful completion ×2 on the
>   card. Fixed by sugar3 0008 (below); re-test = K14(c).
>   `workshop/reports/k15-memorize-launch-diagnosis-2026-12-15.md` + evidence. (Read) a real PDF injected
>   into the Journal (sugar3.datastore, `application/pdf`) opens Read, but it CANNOT render —
>   "Read failed to start." An image defect, not a test artifact: the image lacked shared-mime-info
>   (`/usr/share/mime` empty), so Gio guesses `application/octet-stream` even for a `.pdf` and
>   Evince rejects it; the Poppler backend itself was verified working (pages=1, text extracted).
>   A secondary error-path crash (`evinceadapter.py:277 update_toc`, missing `_model`) turns the
>   failure into "failed to start" instead of a clean error — queued as board D16. Fixed for the
>   image by N17 (below); re-test = K14. `workshop/reports/k15-read-pdf-validation-2026-12-16.md` + evidence
>   `workshop/reports/k15-read-evidence-2026-12-16/`.
> - **The four fixes in this candidate, each with its record:**
>   - **Terminal `read_file` (patch 0002,** `package/sugar-activity-terminal/0002-terminal-use-ConfigParser-read_file-instead-of-readfp.patch`**):**
>     replaces the Py3.12-removed `ConfigParser.readfp` (K10's root cause). Built in N14; postchecks
>     `read_file` ×2 in terminal.py and zero `readfp` anywhere under the activities; re-verified in
>     the N15/N17 postcheck sets. Card re-test = K14(a). Records: the K10 report (root cause), board
>     row N14 (build + postchecks), `workshop/reports/n15-build-2026-12-16.md` (re-verification).
>   - **Key Dialog self-timeout (sugar3 0007,** `patches/global/sugar3/0007-Close-the-key-dialog-when-nobody-answers-it-in-time.patch`**, commit `f51a13b`, A-79):**
>     the dialog closes by itself (~125 s) with an explicit error reply when nobody answers, so a
>     join cannot stall forever on NM's no-op timeout path (K11's root cause; 0006's
>     CancelGetSecrets stays as the fast path). Postchecks: `SECRETS_TIMEOUT` + `expire` in the
>     image's `jarabe/model/network.pyc`; `tools/test-cancel-getsecrets.py` 48/48 against the
>     patched tree. Card re-test = K14(b). Records: the K11 report (root cause),
>     `workshop/reports/d13-cancel-getsecrets-2026-12-15.md` (0006 mechanism; NM 1.52.1 source-verified),
>     `workshop/reports/n15-build-2026-12-16.md` (build + postchecks).
>   - **Resume-while-starting guard (sugar3 0008,** `patches/global/sugar3/0008-Don-t-crash-resuming-an-activity-that-is-still-starting.patch`**, commit `f51a13b`):**
>     the shell model adds an activity when its launch starts and gets its window only once the
>     activity maps it; resuming the same Journal entry in between raised `NoneType … activate`
>     (K15's Memorize crash class). 0008 guards the gap — the first-try no-op goes away for every
>     activity. Postcheck: "is still starting" in `jarabe/journal/misc.pyc`. Card re-test = K14(c).
>     Records: the K15-Memorize report (root cause), `workshop/reports/n15-build-2026-12-16.md`.
>   - **shared-mime-info (N17, A-82):** `BR2_PACKAGE_SHARED_MIME_INFO=y` beside Poppler in
>     `board/common/sugar-v02chat.fragment`; the image carries `/usr/share/mime/mime.cache` (135 KB)
>     and a Gio probe under qemu answers `application/pdf` for a %PDF stub — the functional K15 fix.
>     Deviation, FYI: buildroot's recipe installs only the compiled cache into the target (no
>     `magic`, no `packages/*.xml`; GLib reads the cache — detection provably works); the full DB
>     files would be an `INSTALL_TARGET_CMDS` addition, the architect's call. Records:
>     `workshop/reports/k15-read-pdf-validation-2026-12-16.md` (defect + verification method), board row N17
>     (build record), `workshop/reports/HERMES-STATUS.md` cron-0230 block.
> - **Still unverified until K14 (all ride O12):** K14(a) Terminal end-to-end on a card (launch,
>   take a command, survive a close and a Journal resume with a terminalrc present); K14(b) Key
>   Dialog left untouched closes by itself at ~110–125 s and the join fails cleanly, then a second
>   join works; K14(c) resuming a Journal entry twice quickly gives no `NoneType … activate` in
>   shell.log and opens one instance; the K15-Read re-test (expect RENDER now, with the existing
>   scripts); K16 (are "launches need 2 attempts" and the 10–25 s slow launches real for a person,
>   or harness artefacts?); D1's cProfile half (import cost by cause).
> - **Carried from the earlier card rounds (same stack, still standing):** save-to-Journal
>   acceptance COMPLETE for Calculate, Paint, Write and Maze with datastore evidence; the
>   TurtleBlocks row CLOSED (sample chooser actuates first-try; the Dec-14 "un-actuable toolbar"
>   finding was a framebuffer misdecode, void per A-61); Chat's Q3 bounded-check state stands
>   (services up, placeholder text, uniform blank body by design; final disposition the
>   architect's); Wi-Fi: boot-time keyfile join held 291/300 pings, Neighborhood clicks activate
>   end-to-end, and K4's one honest Sugar-UI join WORKS when the key is entered inside NM's 120 s
>   window (Connect→ACTIVATED in 16 s, DHCP; an earlier card round, bootid `92a58e55`). K4's
>   zombie-Key-Dialog wart (dialog left open after NM aborts; a late key hits a dead request) is
>   what K14(b) re-tests against 0007. Memorize speaks PASS on the ALSA path (the shipped demo
>   games have no speak-enabled cards — an upstream content gap). Records:
>   `workshop/reports/c3plus-acceptance-table-2026-12-14.md`, `workshop/reports/k1-q3-bounded-chat-check-2026-12-14.md`,
>   `workshop/reports/k4-sugar-wifi-join-c7c-2026-12-15.md`,
>   `workshop/reports/memorize-speaks-2026-12-14.md`, `workshop/reports/k3-tb-sample-chooser-change-2026-12-14.md`.
> - **Separate track, not v0.1:** the compiled-Sugar `v02cy` candidate `fd404f6c…` (N6) is ACCEPTED
>   (A-83); its A/B (K12) waits for O7, after v0.1.
>
> **XO-4 — built, never booted; state as facts (X5/X6).** Write lines per board O3: candidate
> `fe19ad9d…` from smarty `output/sdimage-xo4v02-fe19ad9d/` (superset), fallback `06491f01…`
> preserved at `output/sdimage-xo4v02-06491f01/` (double-click fix, verified ×7 strings in the
> img); only the owner writes cards; procedure `workshop/XO4-BOOT-CHECKLIST.md`. **X5** (why the XO-4
> kernel is silent): every Q7C07-recon assumption in the DTS + kernel fragment audited — rows A1–A14,
> ranked candidates H1–H4, test plan T1–T4; the owner's `.properties` photos (A-74) settle the
> framebuffer base/format and memory-reg assumptions; the standing recommendation is NO new XO-4
> build until O10 (T1) reports. `workshop/reports/x5-q7c07-assumption-audit-2026-12-15.md`. **X6** (why
> Q7P01 can't read the SD card): both images check clean (real FAT32, 258078 clusters, all 8.3
> names, DTB headers ok) — neither XO-1 M0 finding applies; the unit's FAT path works on USB (it
> loaded the 6.5 MB zimage from the legacy stick, `workshop/reports/x4-legacy-stick-2026-12-15.md`), so the
> fault is the Q7P01 `ext:`/SD-slot path or the card itself, not the image; three read-only owner
> data points are listed in the report. `workshop/reports/x6-q7p01-sd-unreadable-2026-12-15.md`. Boot gaps
> unchanged (`workshop/reports/wp17-b7-xo4-boot-gap-2026-12-14.md`): the fixed-header kernel (DTB handoff,
> "attempt 3") has never run on hardware — the single biggest open item, needs the owner + the
> serial cable; audio is a known gap (the RT5631 codec node is a stub — the sound card cannot
> bind; boot unaffected); display rides the firmware-initialised framebuffer (interim, unconfirmed
> on silicon; framebuffer-only by design, no GPU acceleration claimed); diagnostic bootargs
> `maxcpus=1` + `clk_ignore_unused` ship deliberately. Owner decision point O4 falls due today
> (2026-12-16): an XO-1-only v0.1 if the XO-4 hasn't booted Sugar by now — it hasn't; O4/O10 stand
> with the owner.

**DRAFT for the owner's review — not public yet.** Written 2026-12-12 by Hermes (the build
agent) from the verified record: `workshop/reports/v01-image-2026-12-12.md` and the smoke-test
numbers in `workshop/STATUS.md`. The "What is NOT in v0.1" section is deliberately incomplete:
it waits for the structural audit (Instruction 42 part A,
`workshop/reports/structural-audit-2026-12-12.md`), which needs the card back on the bench.

## What v0.1 is

v0.1 is a proof-of-concept operating system image for the OLPC XO-1 (the first-generation
laptop: AMD Geode LX, 256 MB RAM) that boots straight from a microSD card into modern
Sugar — the current Sugar 0.122 desktop, on Python 3 and GTK 3, no OpenGL — with no
chroot, no second OS underneath, and nothing else installed on the card but the system
and six activities. It is one SD image you `dd` and boot; the XO's original OS on its
NAND is never touched, so the machine can always go back. It is a test image, not a
finished product: root has no password, so anyone at the keyboard is root — it is not
for a child's daily use yet. It exists to answer a fair question before anyone compares
a lightweight OS with the original one: what does the original OS do at idle that this
one doesn't? (That comparison is the audit in progress.)

## What is in it

- **Kernel:** Linux 6.18.66 (i586 build, `olpcmodern`), with MSR/IOPL/DEVMEM options
  verified in the built kernel's config (not assumed).
- **Display:** the geode X driver at the panel's native 1200x900, 16 bpp. An fbdev
  config ships as an inactive fallback. `olpc_dcon` v2 runs (the display-freeze quirk
  from old firmware is handled: "frozen by firmware; released").
- **Desktop:** Sugar 0.122 (`jarabe`), one session, started by the image itself.
  Python 3.14.5, GTK 3.24.51, no OpenGL anywhere.
- **Memory:** `zram` swap device active (112 MB). No disk swap.
- **Networking:** NetworkManager + wpa_supplicant 2.11 (an older NM build — see warts);
  `iwd` and the soft-MAC Libertas modules are in the image but disabled, ready for
  WPA3/PMF testing. Wi-Fi status below.
- **Activities (six):** Calculate (v47), Chat, Maze, Memorize, Paint (Oficina v72),
  TurtleBlocks. Each installed the way Sugar installs a bundle (translations and
  bytecode compiled for the XO).
- **Storage layout:** ext4 root (1.5 GB) + a small home partition on the SD card; the
  system runs entirely from the card — proven with three citations on the running box
  (mount table, process roots, module paths).

## How to write the card

You need any microSD card of 2 GB or more (4 GB+ is comfortable) and a machine that can
`dd`.

1. Download/copy `beetx-v01-xo1.img` (2,017,460,224 bytes, ~1.9 GiB).
2. Check it first — the image is only as good as its hash:

       sha256sum beetx-v01-xo1.img
       # expected: c936fdf0f48ddd90e56ee2a03e2b3998f4827bebf3dc8d9d454d18884d7257a9

3. Write it raw to the card (replace `/dev/sdX` with your card's device — double-check,
   this destroys whatever is on that device):

       dd if=beetx-v01-xo1.img of=/dev/sdX bs=4M status=progress && sync

4. **SSH keys (optional but recommended):** without them nobody can log in over the
   network. Mount the card's first partition — the vfat boot partition `XOBOOT`, i.e.
   `/dev/sdX1`, the device from step 3 with a partition number — and put the public keys
   allowed to log in as root in a file named `sshkeys.pub` at its **top level** (not
   inside the `boot` folder):

       sudo mount /dev/sdX1 /mnt && cat your-key.pub | sudo tee /mnt/sshkeys.pub && sudo umount /mnt

   Add your own key to log in yourself.
5. Boot the XO from the card. The first boot walks Sugar's one-time intro (colour,
   grade); after that every boot goes straight to the home view. The intro state
   persists across reboots (verified).

The full by-hand procedure, including the boot-partition details, is in
`docs/SDCARD-BY-HAND.md` (section 5b covers the keys).

## What was verified on 2026-12-12 (the numbers)

All measurements below are on the running v0.1 image on a real XO-1; timings were read
off video frames of the boot (the bench camera was locked for the session):

- **Power-on/reboot to Sugar's home view: 77.5 s** (first sustained match in a 5 fps
  film; dark-to-home transition itself is under 0.4 s, no splash phase).
- **Reboot to SSH: 48.8 s** (software anchor, measured on the card itself).
- **Activity launch times** (click/`sugar-launch` to the activity's own window, matched
  on its `_SUGAR_ACTIVITY_ID` property — not the launcher placeholder):

  | Activity | launch → window |
  |---|---|
  | Calculate | 18 s |
  | Chat | 18 s |
  | Maze | 17 s |
  | Memorize | 19 s |
  | Paint | 18 s |
  | TurtleBlocks | 20 s |

- **Journal round trip via Paint:** draw → toolbar Stop (saves) → Journal shows the
  entry with a thumbnail → reopen restores the drawing on the canvas. Complete loop,
  stills as evidence.
- **Single Sugar session** on both boots tested; first-run state persisted across
  reboot; geode at 1200x900@16 bpp held pre- and post-reboot; `olpc_dcon` released the
  firmware freeze; `zram0` active; kernel config verified in the built kernel.
- **Wi-Fi:** shown at the system level on v0.1: a boot-time WPA2 keyfile join held
  291/300 pings (`ping -c 300 -i 0.2`) to the test hotspot's gateway, 2026-12-12.
  Joining through Sugar's Neighborhood view is mid-testing: the key dialog appears and
  takes the passphrase, but activation stalls afterwards. Root cause identified
  (2026-12-13, `workshop/reports/key-dialog-stall-d3-2026-12-13.md`): Sugar's secret agent can
  leave NetworkManager's key request unanswered, and NetworkManager waits forever —
  the device sits at NEED_AUTH with no error. Fix drafted (guarantee every request
  ends in a dialog or an explicit error), verification targeted for v0.2.
  v0.1 workaround: create the connection as a root-owned keyfile
  (with its `psk`) under `/etc/NetworkManager/system-connections`; NetworkManager then
  joins it automatically at boot.

## Known warts

- **Closing an activity:** the window-close path (ALT-F4 / WM_DELETE) does not complete
  on v0.1 — the activity stays alive. Use the toolbar **Stop** button instead; that is
  also the way to save an activity's work to the Journal. (Confirmed on v0.1's native
  session.)
- **`sugar-launch` stale-resume:** after killing an activity's process directly,
  `sugar-launch <bundle>` silently does nothing (the frame keeps a stale "running"
  record). The ring-icon click path launches fine, and a reboot clears it.
- **The Journal is not a launchable activity** on this build — it is the frame's
  built-in widget, opened from the home view's book glyph. (F5 opens the Journal too —
  that is Sugar's normal key binding.)
- **Memorize is silent** — the image carries no speech engine (espeak is a later wave).
- **Chat is offline-only, by design.** v0.1 is a proof of concept with no app sharing;
  collaboration arrives in v0.2/v0.3.
- **Sugar auto-creates ad-hoc mesh profiles at first boot** and leaves the radio sitting
  in IBSS mode on one of them (autoconnect is off, but the radio stays). Turn them off
  or delete them before serious Wi-Fi work.
- **The NetworkManager build is old:** no `nmcli` (connections are keyfiles under
  `/etc/NetworkManager/system-connections`); delete a connection with `Delete()` on the
  settings object, or by removing its keyfile and reloading.
- **No syslog daemon** — console logs are lost across reboots; `dmesg` is the only
  history.
- **Shell-log noise (harmless):** missing telepathy Jabber protocol, missing espeak/Gst
  audio, and a NetworkManager AccessPoint property race warning at startup.
- **The avatar context menu** (Shutdown/Restart/Logout/...) once appeared over the home
  view unprompted during testing — single observation, unattributed, closed with
  Escape; watching it.

## What is NOT in v0.1

Written from the structural audit — every capability of the two stock OLPC OS trees
on the bench (OLPC OS 11.3.0 build 883 and 13.2.11) checked against the running v0.1
(full table with present/absent per capability and the measured idle process list:
`workshop/reports/structural-audit-2026-12-12.md`) — plus the build record:

- **Activities beyond the six:** Write, Terminal, Read and Etoys are not packaged yet
  (each needs a large library the image doesn't build today — VTE, Evince, AbiWord,
  Squeak VM). Queued as v0.2 build-lane work.
- **No Jabber/XMPP chat.** The mesh half of collaboration IS here — telepathy-salut
  and mission-control run at idle (measured) — but the Gabble Jabber protocol
  (telepathy-gabble) is not in the image, so chat stays link-local. Stock OLPC OS
  ships both protocols. (The shell-log startup noise about a "missing telepathy
  Jabber protocol" is this gap.)
- **No TLS anywhere.** No HTTPS client of any kind: Python has no ssl module, there
  is no curl or openssl, and busybox wget speaks http/ftp only. Plain HTTP works —
  verified fetching from the internet and, across the Wi-Fi test access point, from
  the Pi's web server (status 200). Stock OLPC OS ships curl, openssl and a TLS-capable
  wget. This is the audit's one *needed* gap — Browse and updates require it; the fix
  (python ssl + ca-certificates) is already building for v0.2.
- **No Journal backup.** Stock runs a backup job every 30 minutes (ds-backup); v0.1
  has the Journal and its indexing service, but nothing backs it up yet.
- **No power-management daemon.** Stock runs powerd (and, on the older tree, a battery
  indicator); v0.1 runs only upowerd (monitoring). The kernel has suspend states, but
  nothing policies them.
- **No keyring / secret storage.** Stock autostarts gnome-keyring (secrets, ssh, gpg,
  pkcs11); v0.1 has none — see "Known warts": everything runs as root. Test image,
  not a child's daily use yet.
- **No scheduled jobs at all.** Stock enables cron jobs (backup, update query,
  logrotate, anacron) or systemd timers; v0.1 runs a cron daemon with zero crontabs.
- **English-first fonts, no input-method framework.** Stock carries Indic, Khmer,
  Lao, Amharic and Naskh font families plus an input-method selector (imsettings);
  v0.1 has DejaVu + X11 fonts (21 faces) and GTK's built-in input modules only.
- **No authorization framework.** Stock runs polkit with an authentication agent;
  v0.1 has no polkit at all.
- **Not carried over, deliberately:** OLPC's own update machinery (olpc-update and
  its query daemon — BEETX updates by new SD image), dnsmasq, rdisc, netconsole,
  mdmonitor, a boot splash, GNOME's settings daemon and file-manager autostart (the
  Sugar home view and the Neighborhood replace them).
- **Smaller log retention:** busybox syslog with a ~1 MB ring (four rotated files)
  instead of stock rsyslog; no logrotate.

What v0.1 has that the stock trees don't show: a synced time source (chronyd, stratum 2
and 62 µs off NTP at measurement — no NTP client binary was found in the stock 11.3.0
tree), 112 MB of zram swap (idle at measurement), and the DCON display-controller path
(module loaded + access script, matching stock 11.3.0).

*Sources: `workshop/reports/structural-audit-2026-12-12.md` (the audit), 
`workshop/reports/v01-image-2026-12-12.md` (verification record), `workshop/STATUS.md`
(smoke-test summary).*

---

## Bench notes (internal — cut this section before posting)

- **Depth:** 1200x900@16 bpp is the owner's preferred depth; v0.1 held it on the first
  try, no fallback needed.
- **Camera:** the bench camera is locked (exposure, gain, white balance pinned); frames
  stay on the Pi and never enter the repo.
- **Agent access:** for unattended runs the SSH key must be the Pi's (the one in the
  repo's `sshkeys.pub` history).
- **"Runs entirely from the card"** answers the XOSUGAR-drive question: the system runs
  from the SD card alone; the USB drive is not needed by v0.1 and can stay unplugged.
- **Apple-adapter collapses:** the unit suffered two whole-network-stack collapses during
  heavy radio work; prime suspect is a USB power pattern involving the still-plugged
  XOSUGAR drive (under investigation, note A-20; background:
  `workshop/reports/apple-adapter-hang-2026-12-06.md`). Those collapses are our bench adapter's,
  not v0.1's.
- **Never reload the Wi-Fi driver — our lesson, not a v0.1 wart:** an `rmmod`/`modprobe`
  cycle leaves the chip in a boot-command error loop that only a reboot clears. Rule
  since 2026-12-12: a reboot is the reset.
- **Image location:** on smarty under `buildroot/output/sdimage-v01/` with its SHA256SUMS.
- **Internal record:** architect notes A-16/A-17/A-20/A-21/A-22 in `workshop/HERMES-NEXT.md`;
  step-2 Wi-Fi numbers (286/300 pings, ~0.8 MB/s — the OLD card's result, not v0.1's) in
  `workshop/reports/HERMES-STATUS.md`.