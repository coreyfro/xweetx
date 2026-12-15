# BEETX/XWEETX v0.1 on the XO-1 — notes for the OLPC-SF group

> **Update 2026-12-14 ~22:30 PST (D2 facts refresh — supersedes the earlier same-day block).**
> The body below still describes the original 2026-12-12 v0.1 (`beetx-v01-xo1.img`, sha
> `c936fdf0…`) and stays accurate for it; where it says "six activities", "Chat offline-only",
> "Memorize silent" or "no TLS", read v02chat as having them. Facts only, each with its report;
> no announcement text (the owner writes that). Refresh again after K10/X3 (board D2).
>
> **XO-1 — the card on the bench is still `beetx-v02chat-xo1.img`** (sha256
> `c89aaf11816701d07a1274f3a01da5fe5c1c136a07925d7b9b97ac38444aff5a`, bootid `4d5dc54e`, at
> .152): the v0.1 stack plus Terminal, Read and Write (nine activities), the Jabber half of
> Chat (Gabble), the audio stack and TLS.
>
> - **Smoke sweep (launch + close): 8/9 passed.** Read fails launch on the missing python
>   sqlite3 module — an image-side config gap (fix `f04bb39`), not a card fault. Full record:
>   `reports/v01-smoke-sweep-2026-12-14.md`.
> - **Save-to-Journal acceptance on this card** (working table:
>   `reports/c3plus-acceptance-table-2026-12-14.md`): Calculate, Paint (pixel-verified strokes),
>   Write (typed marker found in data + fulltext) and Maze (solved by injected keys) COMPLETE
>   with datastore evidence. **TurtleBlocks save row CLOSED 2026-12-14 ~21:55 PST**: the
>   Load-example chooser actuates first-try — the Dec-14 "toolbar un-actuable" finding F1 was a
>   framebuffer misdecode (32 bpp vs 16), void per architect note A-61 — a sample loaded and
>   saved as an 8,196 B Journal entry ≠ the 134 B unmodified-canvas baseline. Finding F2 (TB's
>   own Ctrl+V paste a silent no-op in this build) stands; its fix is in the candidate image
>   below. `reports/k3-tb-sample-chooser-change-2026-12-14.md`,
>   `reports/k13-fb-decode-verify-2026-12-14.md`.
> - **Chat**: launch/stop PASS; telepathy services verified up on this card (MissionControl5,
>   AccountManager, ChannelDispatcher, salut live; Gabble D-Bus-activatable with its files
>   present — Telepathy CMs start lazily). The message entry renders with the placeholder
>   "You must be connected to a friend before starting to chat."; the body is a uniform blank
>   field BY DESIGN; the "Off-line / Share, or invite someone." alert is absent from the
>   AT-SPI tree — Q3 fully evidenced, final disposition is the architect's. No account is
>   configured on the card lane. `reports/k1-q3-bounded-chat-check-2026-12-14.md` (table
>   update: K13 re-judgment, §3).
> - **Terminal**: inconclusive ×2 (rule 7) — Journal entries created empty at launch; the
>   smoke-sweep entry holds 385 B of tab-state when a session had content. Retry on the next
>   card with on-screen (framebuffer) verification; the recipe is recorded in the K13 report §5.
> - **Memorize**: the C7(b) speaks FAIL (2026-12-13, earlier v02 fold build) was root-caused
>   to a missing GStreamer autodetect plugin; the current card's stack carries the fix —
>   `libgstautodetect.so` + `libgstespeak.so` verified present on the card 2026-12-14 ~22:25
>   PST (read-only probe, bootid unchanged). **The speaks retest PASSED on this card** (2026-12-14
>   06:50 PST, c89aaf11, bootid 4d5dc54e): `say_text` drives the ALSA PCM `closed -> PREPARED ->
>   RUNNING` with no errors. The shipped demo games have no speak-enabled cards, so Memorize's UI
>   doesn't speak in its demos (an upstream content gap, not our stack). The Memorize save row has
>   not run yet. `reports/memorize-speaks-2026-12-14.md`, `reports/c7b-memorize-speaks-2026-12-13.md`.
> - **Resume-from-Journal is blocked on this card for ALL nine activities** by P1: our own
>   sugar3 0005 patch called the GTK2-era `Gtk.get_double_click_time()` (removed in GTK3), so
>   every list-row activation raises — root-caused with a deterministic traceback; the fix IS
>   in this card's build (both parts present in the .pyc) and is still broken here.
>   `reports/c3plus-acceptance-table-2026-12-14.md` §P1-RC.
> - **Image lineage.** **The owner's XO-1 write line is `adeb4552…`** (A-68, 2026-12-15):
>   `beetx-v02chat-xo1.img`, preserved at smarty `output/sdimage-v02chat-adeb4552/` — ONE card
>   with everything: the 0006 CancelGetSecrets key-dialog fix, the hgpk touchpad kernel fix +
>   GlideSensor tap-to-click, nmcli/nmtui, the TurtleBlocks GTK3 clipboard fix (F2), sqlite3/Read
>   and the Journal fixes. Write it, install agent's key, **try tapping** and say whether the
>   pointer feels as good as before; if it regresses vs the fallback, one line + fallback rec.
>   `reports/n4-final-candidate-adeb4552-2026-12-15.md`. **Fallback `43701aae…`** stays preserved
>   at `output/sdimage-v02chat-43701aae/` (P1 double-click fix + sqlite3 verified end-to-end;
>   `reports/v02chat-sqlite-a55-green-2026-12-14.md`). Intermediate candidates `7b31ad27…` (N2)
>   and `b2013d03…` (N8) are superseded by adeb4552.
> - **Wi-Fi**: the v0.1-era boot-time WPA2 keyfile join held 291/300 pings (2026-12-12, numbers
>   in the body below); injected clicks now activate the Neighborhood widgets end-to-end
>   (C7(d), camera-verified 2026-12-14, `reports/HERMES-STATUS.md` cron-0200 block); the one
>   honest join through Sugar's UI with the A-43 evidence spec is queued as board item K4 and
>   has not run. The key-dialog stall root cause (D3) and its draft fix stand for v0.2. The
>   "no nmcli" wart is true of this card; the candidate images above carry nmcli/nmtui.
>
> **XO-4 — built, never booted.** First-boot image `beetx-v01-xo4.img` (`40355d84…`,
> `output/sdimage-xo4/`, never touched) and Sugar image `beetx-v02-xo4.img` (`06491f01…`,
> PRESERVED at `output/sdimage-xo4v02-06491f01/`, rebuilt with the double-click Journal fix —
> verified ×7 strings in the img; supersedes `ea9f4e59…`, which no longer exists) are the
> owner's write lines — only the owner writes cards; procedure `docs/XO4-BOOT-CHECKLIST.md`
> (start `tools/capture-xo4-serial.py` before power-on; console = a USB-serial adapter in its
> own port). A newer XO-4 candidate `fe19ad9d…` (N3; check-elf PASS, 560 ELF) is candidate-only.
> Boot gaps: the fixed-header kernel (DTB handoff, "attempt 3") has never run on hardware —
> the single biggest open item, needs the owner + the serial cable; audio is a known gap (the
> RT5631 codec node is a stub — the sound card cannot bind; boot unaffected); display rides
> the firmware-initialised framebuffer (interim, unconfirmed on silicon; framebuffer-only by
> design, no GPU acceleration claimed); diagnostic bootargs `maxcpus=1` + `clk_ignore_unused`
> ship deliberately. `reports/wp17-b7-xo4-boot-gap-2026-12-14.md`,
> `reports/n3-xo4v02-candidate-build-2026-12-14.md`. Owner decision point (board O4): an
> XO-1-only v0.1 if the XO-4 hasn't booted Sugar by 2026-12-16.

**DRAFT for the owner's review — not public yet.** Written 2026-12-12 by Hermes (the build
agent) from the verified record: `reports/v01-image-2026-12-12.md` and the smoke-test
numbers in `docs/STATUS.md`. The "What is NOT in v0.1" section is deliberately incomplete:
it waits for the structural audit (Instruction 42 part A,
`reports/structural-audit-2026-12-12.md`), which needs the card back on the bench.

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
  (2026-12-13, `reports/key-dialog-stall-d3-2026-12-13.md`): Sugar's secret agent can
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
`reports/structural-audit-2026-12-12.md`) — plus the build record:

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

*Sources: `reports/structural-audit-2026-12-12.md` (the audit), 
`reports/v01-image-2026-12-12.md` (verification record), `docs/STATUS.md`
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
  `reports/apple-adapter-hang-2026-12-06.md`). Those collapses are our bench adapter's,
  not v0.1's.
- **Never reload the Wi-Fi driver — our lesson, not a v0.1 wart:** an `rmmod`/`modprobe`
  cycle leaves the chip in a boot-command error loop that only a reboot clears. Rule
  since 2026-12-12: a reboot is the reset.
- **Image location:** on smarty under `buildroot/output/sdimage-v01/` with its SHA256SUMS.
- **Internal record:** architect notes A-16/A-17/A-20/A-21/A-22 in `docs/HERMES-NEXT.md`;
  step-2 Wi-Fi numbers (286/300 pings, ~0.8 MB/s — the OLD card's result, not v0.1's) in
  `reports/HERMES-STATUS.md`.