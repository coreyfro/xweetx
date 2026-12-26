# K48(a) — .152 card sha256 sweep vs the published v0.1 image — 2026-12-26

**Verdict: CLEAN. Zero diffs.** Every file under `/bin /sbin /lib /usr` on the .152 card is
sha256-identical to the published v0.1 image, in the current running state AND after a reboot.
There were no diffs to explain (K48(a)'s stop-condition never fired).

Run: desktop session, owner-directed ("then K48 (a) on .152", A-287 §4).

## Method

- **Card side (.152, root@192.168.3.152):** BusyBox v1.37.0 `find /bin /sbin /lib /usr -type f
  -print0 | sort -z | xargs -0 sha256sum` (regular files) and a second pass for symlinks
  (`-type l` + `readlink`, target recorded). Note: the card's `find` is BusyBox — no `-printf`
  (first symlink-sweep attempt returned 0 for that reason; re-run portably).
- **Image side (smarty):** the preserved published image's build rootfs —
  `output/sdimage-v02chat-c3031f8f/input/xo1-rootfs.ext4` (1,610,612,736 B, the rootfs that
  produced `beetx-v02chat-xo1.img`, sha256 `c3031f8f…`) — via `/sbin/debugfs` **rdump** of
  `/bin /sbin /lib /usr` into `~/k48-clean/` (344 MB, kept on smarty as evidence; rdump's
  chown warnings are non-fatal and symlinks are preserved as symlinks — verified on /sbin:
  33 files + 54 links, matching the card exactly). Then the same find+sha256sum over the dump.
- **Compare:** paths normalized to absolute, `LC_ALL=C sort` on both sides, `diff`. Locale-proof
  (re-sorted identically rather than trusting each side's sort order).

## Results

| Sweep | bootid | files | symlinks | vs image | vs sweep 1 |
|---|---|---|---|---|---|
| 1 — current running state | `c8ca7053-bf8d-407b-ac5a-025470c9892b` | 7,581 | 723 | **0 diffs** | — |
| 2 — after reboot | `ab3978a1-011d-4ffd-b215-e75a3b02e99e` | 7,581 | 723 | **0 diffs** | **0 diffs** |

- Counts per dir (both sides, identical): /bin 11 files + 69 links · /sbin 33 + 54 ·
  /lib 114 + 10 · /usr 7,423 + 590. No usrmerge on this image (/bin /sbin /lib are real dirs;
  /lib32 and /linuxrc are top-level symlinks, outside sweep scope).
- Card generation confirmed: `/etc/init.d/S40xo-mixer` present (n57/v0.1 line), kernel
  6.18.70-olpcmodern, BEETX.
- Reboot leg: `xo-lock take hermes-desktop` (120 min TTL) taken BEFORE the reboot — the lock
  lives on the boot partition and survived it — released after sweep 2. bootid recorded on both
  legs per the xo-lock discipline.

## Scope note

K48(a) as written sweeps `/bin /sbin /lib /usr`. `/etc`, `/home`, `/boot`, `/var`, `/root` are
outside that scope (runtime-writable areas: shadow re-salt, journal, K43 tools staging live
there — all expected and previously accounted for). Within the sweep scope the card is
bit-identical to the published image and stable across a reboot.

## State left

.152 at Home (Sugar/jarabe running), lock free, bootid `ab3978a1…`, nothing written to the card
(both sweeps read-only). Nothing deleted anywhere.

## pagecross on .152 (A-286 §5) — same session, same lock — BOTH PASS

After the sweeps, the A-286 §5 leg ran under the same lock hold:
`tools/pagecross.c` built with the **Buildroot compiler** (`i586-buildroot-linux-musl-gcc`
14.3.0 from `output/xo1-v02chat/host/bin/`, `-O1 -mmmx -static`, 52,768 B, sha256
`5da45263…4235c`, identical on smarty and the card), deployed to the card's **/tmp —
which is tmpfs (RAM)**, so nothing was written to the card. At Home (Sugar session up,
bootid `ab3978a1…` unchanged across both runs):

| Run | command | result |
|---|---|---|
| 1 | `./pagecross /tmp/pc-scratch 500 32` | **PASS, EXIT=0** — 672,000 stores, 0 bad |
| 2 | `./pagecross /tmp/pc-scratch 500 32` | **PASS, EXIT=0** — 672,000 stores, 0 bad |

Logs: `pc-run1.log` / `pc-run2.log` in this evidence dir. The program's own scratch file
cleaned itself up; the binary and logs were removed from the card's /tmp afterwards
(committed copies are the evidence), lock released, card left at Home, bootid unchanged.

**v0.1.1 gate note (A-286 §5):** "PASS there plus clean files is what lets v0.1.1 go on" —
both conditions are now met on .152: K48(a) clean files (0 diffs, pre- and post-reboot) and
pagecross PASS twice. The remaining deciders are the kernel-vs-machine ones: the N74 watch
on n70-after (running, A-287 §3a), pagecross on the N68 pair (A-287 §3c), and step 7's
fresh-machine a11y OFF→ON experiment (A-287 §3d).

## Evidence

`workshop/reports/k48-evidence-20261226/` — both card file lists, both card symlink lists, the
image-side lists, and the (empty) diff files. sha256 of every list in that dir's README.