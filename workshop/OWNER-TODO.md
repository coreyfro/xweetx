# Owner to-do

The one list of what only you can do. Claude keeps it current; newest changes on top of each section.
Only section 1 blocks the release. Everything else is optional or comes after v0.1.

## smarty disk — N64 cleanup list (2026-12-25, needs your approval)

smarty `/home` is **96 % full (953 G, 45 G free)**. The next build needs ≥ 30 G free (A-264 §2), so **there is room right now — nothing is blocked** — but for headroom, here is where the space is, largest first. **I deleted nothing in these whole directories (that needs your approval); the only cleanup I did was gzip 11 old build logs (~200 MB).** Before removing anything, check the row's status in `workshop/TASKS.md`.

1. **`~/Build/Apps/buildroot/output` — 194 G** (~80 % of everything my folders use). The buildroot build tree. ⚠️ Removing it forces a full rebuild (hours), and N49 / the next build would rebuild anyway. **Look inside first** — an old build config or a large ccache may be most of it and can go without a full wipe:
   `du -sh ~/Build/Apps/buildroot/output/* | sort -rh | head`
   Only wipe it all if you accept the rebuild: `rm -rf ~/Build/Apps/buildroot/output`
2. **`~/Build/Apps/artifacts` — 12 G.** Build artifacts/images; check no open row references these before removing: `rm -rf ~/Build/Apps/artifacts`
3. **Closed-row VM scratch + diagnostic dirs (~20 G), largest first.** Confirm each row is closed first; example (do NOT run blind):
   `rm -rf ~/n38 ~/n47 ~/n37-rootfs-diff ~/n37-vm-grow ~/n46-vm-a ~/n46-vm-b` (plus the ~450 M `n38-vm-*` / `n47-vm-*` / `n47b-vm-*` and the diagnostic dirs `~/d62 ~/d71-vm ~/n30-proof ~/d65-k8 ~/d65-k18 ~/d58-vm ~/d67-base ~/d67-cy ~/d69-scratch ~/d49 ~/vxo-d40 ~/vxo-d49 ~/vxo-d56 ~/vxo-d57`)
4. **Keepers — do NOT remove:** `~/n58-vm-a` + `~/n58-vm-b` (N49 restarts the VM pair from these); `~/d74`, `~/vxo`, and the n47-base work dir (kept per A-264 §4). **Protected set, never remove:** `release-v0.1-*`, `sdimage-v02chat-c3031f8f`, `~/Build/dl/`, the model files.

Free space **before 45 G / after 45 G** (the gzip is too small to move the 96 %; items 1–3 are the real room).

## 1. v0.1 (the only thing that blocks the release)

**v0.1 IS PUBLISHED (12-24, 18:06 PST):** https://github.com/coreyfro/xweetx/releases/tag/v0.1. All six public downloads checked. Next: post, from
your launch kit (corrections are in). **When .118 is back from your trip:** switch it on (our v0.1 card, same Wi-Fi as .152) so Hermes can test sharing between two real XOs (K30). The old drafts are in `workshop/history/`.

**After publishing:** ask GitHub support to clear cached views of the old commits (Claude has the text).

**New layout (12-24, A-241):** the AI team's files moved to `workshop/` (this file too). **Hermes has now asked (12-24): in its chat, approve changing the prompt of its scheduled job `c38d63fa6241` to the new `workshop/` paths (W1).** Not urgent; nothing waits on it.

**FOR THE OWNER (2026-12-24 ~01:35 PST): the image is FINAL — `output/release-v0.1-n57/`
is the shippable set.** K37 measured the n56 candidate silent at boot (PCM off/0) while
the stock mixer values make sound; N57 adds `/etc/init.d/S40xo-mixer` (gate vs c53efd97 =
exactly that one file added; verified on .118: clean boot → PCM on 28, loopback audible).
Write your card from **`xweetx-v0.1-xo1-sd.img.xz`, sha256
`21f14ad9f317b043ded83249de3daee8add822ee8fd1d4e48e98bc0efd21def4`** (84,990,236 bytes)
with:
`xz -dc xweetx-v0.1-xo1-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync`
Upload set (4 files + sizes + verification): `workshop/reports/v0.1-upload-list.md` — nothing is
uploaded or posted by agents. Your morning-fallback ear test is NOT needed (K37 answered
it objectively); if you want to listen anyway, hand-test line 7a passes by measurement (K37/N57 on .118), and your ear confirms it on the final card.

**XO-Mas plan (announce 2026-12-25).** Decided 2026-12-22: /home grow YES if it merges cleanly (not critical);
files on GitHub (a new public repo just for releases, which you create on 12-24; I'll give you the steps);
checksums UNSIGNED for v0.1 (no key yet); four post drafts coming (OLPC group, LinkedIn, your wall, a chat
message). Then: 12-23 write the new card and hand-test it (~45 min); 12-24 create the repo and upload; 12-25 post.

- **Hand test (O14), rest of it.** Lines 5 and 6 on the card you have (6.18). Lines 1, 3, 7, 8 passed; 2, 4 and 9
  failed and are being fixed. The respins landed — TurtleBlocks (N54), 16-bit colour (N56), and now **sound at
  boot (N57, image `c3031f8f`** — the N56 shape plus `/etc/init.d/S40xo-mixer`, the stock AC'97 playback values
  at boot; kernels byte-identical all along; release-file hashes in `workshop/RELEASE-v0.1.md` §1, release dir
  `output/release-v0.1-n57/`; the n56/n54 folders are marked SUPERSEDED and kept). You recheck 2, 4, 9 and 10 on
  a card written from it, and expect `Depth 16` in Xorg's log — slightly less-smooth colour is the design, not a
  fault; the way back to 24-bit is deleting `/etc/X11/xorg.conf.d/30-depth16.conf` and rebooting. Line 7a
  (`espeak-ng -w /tmp/h.wav "hello" && aplay /tmp/h.wav` right after boot; plain `espeak-ng "hello"` is silent by design, the CLI has no audio backend, A-238) is the sound check: it FAILED on n56 (K37 measured the booted state
  silent) and passes by measurement on n57 (K37/N57 on .118); your ear confirms it on the final card. Per A-223 §3 you may write the hand-test card directly from the preserved
  image `output/sdimage-v02chat-c3031f8f/beetx-v02chat-xo1.img` — the round-trip proof makes it byte-identical
  to what the release `.img.xz` decompresses to.
- **.152:** RESOLVED — your replug fixed it; the card was never down (up since the 01:46 AM PST reboot to 6.18; its
  USB Ethernet flapped all night and lost its DHCP lease, so the network probes failed). Hermes found the drop:
  `workshop/reports/a178-152-probe-2026-12-21.md`. ONE ASK: the adapter/cable looks physically loose or failing — please
  RESEAT OR REPLACE it before the next card test, so a test doesn't lose the network mid-run.
- **K28, at the bench with Hermes** (you said 2026-12-22: back in 1–2 hours, ~10–11 AM PST; tell me when you're there, about 45 min). The .93 head start is DONE: 7.4 reached Home, survived the lid, and the brightness keys worked. a 30-second look at .152's screen while it runs the fixed 7.4 kernel, and close
  and open its lid once. Say what you see. WHEN can you be at the bench? Hermes won't start it without you.
  Quick head start, any time (2 min, no lock-out risk): boot .93 from the stick holding O, let Sugar come up, look.
  The O key works for one boot only, so holding power and switching on again always comes back on 6.18.
- **Question (line 2):** which network did you click for the password dialog: your home AP, which that XO had
  already joined, or one it had never joined? Did you touch the dialog at all?
- **Decide: /home in v0.1.** Every card's /home is 256 MB. Is the manual grow step in the release notes enough,
  or do you want the automatic grow (D71) in v0.1? That means a rebuild and retesting.
  Update 2026-12-21: the automatic grow now has a tested build (N39): first boot grew /home from 256 MB to fill
  the card in 1 s, once only, and Sugar came up. Saying yes costs a rebuild and a recheck, not new work.

## 2. Speed tests on spare XO-1s (optional; each unlocks performance work)

For each: write the card on smarty, put agent's public key in `sshkeys.pub` at the top of the first partition,
put it in an unlocked XO-1 on the bench network, and say which XO.
- **Zygote card (O17): no longer needed.** Hermes tests it on .152 without a new card (K8, A-261).
- **Compiled-Sugar card (O7)**, from `output/sdimage-v02cy-4757a8f3/` (N44's two-kernel rebuild off today's tree, 2026-12-21; the older `9962eecd` stays for K12 comparison): does compiling Sugar help on real hardware (K12)?
- **K18 test card (O18)**, from `output/sdimage-k18-ed871354/`.

## 2a. Activity sharing (your v0.2 headline, 2026-12-22)

- **O22, ready now (the two-VM proof N46 passed 2026-12-22: Chat and Write shared):** boot your second XO-1 on our image (the rehearsal stick or a card) with
  agent's key as `sshkeys.pub`, join it to the same Wi-Fi as .152 yourself, leave both at Home, and tell me. Hermes
  then tests sharing between the two (K30).

## 2b. Real-world benchmark (your idea, 2026-12-21)

- **O21: original OS vs ours on your second XO-1**, `docs/BENCH-REALWORLD.md`. About 2.5 hours, phone video. **There is now a short version, about an hour (boot, launches, shutdown); start with that.** Use the v0.1 release card, not the rehearsal image. Best on
  the SanDisk Ultra 32 A1. The test file is ready: copy `bench/realworld/test.pdf` from
  the repo onto any USB stick (12 pages, checked).

## 3. SD cards (optional)

- **USB-stick benchmark (O19):** 7.4 DONE 2026-12-21, seven cards (report `workshop/reports/sdbench-xo1-74-2026-12-21.md`).
  Optional: the same cards on 6.18 (normal boot from the stick), to split 2.6.25 → 6.18 from 6.18 → 7.4.
- **A2 card (O20):** XO-1 run on 7.4 DONE 2026-12-21 (no better than A1 there). Still useful for your other uses:
  the smarty run, blank card, same command as before.
- **SanDisk Extreme PRO:** DONE 2026-12-21, both runs (XO-1 and smarty). Best card on both; on the XO-1 only by a
  little. Nothing left here; it can go in the Pi.

## 4. XO-4 (v0.2; this is the next step, whenever you have an hour)

**Two USB sticks, one sitting (A-257).** Both images have been ready on smarty since 12-16. Stick 1 (OLPC's own system) says
whether the XO-4 can start a known-good kernel from USB, and records its hardware description. Stick 2 (ours) says how far our
kernel gets. Until both are tried, nobody builds another XO-4 kernel. Folders: `output/sdimage-xo4-legacy-a7b37ad5/` and
`output/sdimage-xo4v02-h1c-4128f77b/`. The Sugar card below (O3) waits for the result.

- **Recon stick (O10):** boot the XO-4 from the legacy stick and run `sudo /root/xo4-recon.sh`.
- **XO-4 Sugar card (O3).** Newest image (N40, 2026-12-21, today's tree, 6.18.70): smarty
  `output/sdimage-xo4v02-b049e7f2/` (`sha256sum -c` first). It supersedes `fe19ad9d`.

## 5. Upstream (after v0.1; you send, agents never do)

Emails to kernel mailing lists, each needs your Signed-off-by:
- **Pegasus USB-Ethernet fix**, to netdev and linux-usb. Ready in `upstream/` (steps in its README).
- **XO-1 touchpad fix (psmouse/HGPK)**, to linux-input. `patches/upstream-drafts/0005-…`.
- **XO-1 GPIO fix (gpio-cs5535, broken since Linux 7.1)**, to linux-gpio. Draft ready:
  `patches/upstream-drafts/0007-gpio-cs5535-…` (send steps in that folder's README). Send after K28 passes on .152.
- **ext4 crash report**, to linux-ext4. Ready: D72 confirmed it on 6.18.69, 7.3.10 and 7.4 (and on 64-bit PCs).
  `patches/upstream-drafts/ext4-online-resize-oops.md`. Your call whether to send.

Not email: about 18 issues or pull requests on Sugar Labs' GitHub, plus one each for PyGObject and NetworkManager
on GNOME's GitLab. `patches/upstream-drafts/README.md` lists each with its recipient. Batch them whenever.

## 6. Questions and someday

- **Robot program:** which Raspberry Pi OS release and CoderBot version? (Decided: one robot and one XO per kid.)
- **xiox:** OK to open a pinned "Platform support" issue in the xiox repo?
- **Bio page (optional; drop it if you like):** an earlier idea, a public page about you and how you like to work,
  for agents to read and for a hello email to libertas-dev ("real XO-1s run your Wi-Fi driver on 6.18"). Neither
  is needed.
- **Workshop network:** the Pi's wired Ethernet went dead on 2026-12-11 and it fell back to Wi-Fi. Check the cable
  or switch when convenient.
