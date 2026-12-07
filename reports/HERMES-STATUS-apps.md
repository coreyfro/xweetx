Instruction: 8 — DONE. WP-18 step 2 recon DONE, 5 decisions filed. Waiter armed for 9. Updated: 2026-12-07 07:30 UTC.

## Resume here
- Instruction 8 complete: M1+M2 fixed and proven on hardware. Attempt 9 tar 156,559,360 B sha256
  e113e6fe…a1ece5 (both ends); libffi endbr32=0 (0x90909090 imm ×1); check-elf 461/0/0 PASS;
  P6-only scan clean (zero endbr32/nopl/nopw in 461 ELFs; plain-nop control in the thousands).
- XO proof: ctypes closure OLD tree → SIGILL 132 (dmesg ip b7705008, anonymous) → NEW tree prints
  7; probe-gtk DRAWN+C_DONE; **5 modern runs: medians 5940 ms / 34444 KB / gl_maps 0** vs classic
  1270 / 22532 / 0 (4.68× draw, 1.53× RSS). Evidence: reports/apps-hello-window-xo1-2026-12-07.md.
- Card: lock free, bootid 86b9f89e-… unchanged, modern tree = faithful attempt-9 tar (151.1M),
  hello-window.py + probe-gtk.py in its /tmp. Waiter proc_08beb6d3be05 armed for Instruction 9.
- WP-18 step 2 recon filed: reports/apps-wp18-step2-recon-2026-12-07.md — Sugar v0.122 exists on
  GitHub tags only (no official tarballs past 0.99.4; fructose/ has activities, no core dirs);
  **0.122 shell is python3** (configure.ac PYTHON=python3, needs empy); repo sugar recipes are
  classic 0.96.3 and enabled by NO defconfig; modern tree has zero telepathy/gst/wnck/sugar;
  buildroot lacks libwnck; tp-glib recipe 0.18.2 predates introspection.
- **5 decisions awaiting the architect** (recon doc): (a) GitHub tag archives as pinned source;
  (b) layout — bump package/sugar* vs parallel dirs; (c) tp-glib bump vs parallel (coordinate
  systems' MC 5.12.3 + Salut findings); (d) libwnck3/metacity/empy scope + gstreamer plugin set;
  (e) drop python2/gtk2/gconf legacy from modern image now or after QEMU boot.
- Rule 6: no edits to external.mk/patches/.config/scripts/fragment. Owner messages always win.