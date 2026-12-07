Instruction: 8 — DONE (steps 1-4). Step 5: push + waiter + WP-18 step 2 recon starting. Updated: 2026-12-07 07:16 UTC.

## Resume here
- M1+M2 FIXED and proven on hardware. Attempt 9: libffi patched (shipped .so endbr32=0,
  0x90909090 imm ×1, md5 f53d3bb1… identical in tar and on card); DejaVu 21 files in image;
  check-elf strict 461/0/0 PASS; rootfs.tar 156,559,360 B sha256 e113e6fe…a1ece5 (both ends).
- Step-2 P6 scan: zero endbr32/nopl/nopw in all 461 ELFs (control: plain nop in the thousands)
  → no further P6-only landmines. Report: "M1/M2 resolved?" section of
  reports/apps-hello-window-xo1-2026-12-07.md. check-elf extension = systems' WP-17 (reported).
- XO session (lock apps TTL45 released; bootid 86b9f89e-… unchanged; identity ✓): ctypes closure
  OLD tree → SIGILL 132 + dmesg ip b7705008 anonymous = cause confirmed; after reload → prints
  7; probe-gtk → DRAWN+C_DONE; **5 modern runs: medians first_draw_ms 5940, rss_kb 34444,
  gl_maps 0** vs classic 1270/22532/0 (4.68× draw, 1.53× RSS, tight variance).
- Card: modern tree = faithful attempt-9 tar (151.1M, workaround fonts gone); hello-window.py +
  probe-gtk.py in its /tmp; lock free. Attempt-9 log: smarty ~/Build/Apps/build-logs/…attempt9.log.
- Now: WP-18 step 2 (Sugar 0.12x, sugar-toolkit-gtk3, datastore, artwork recipes; QEMU first) —
  recon in progress; enabling pkgs in shared fragment/defconfig goes through the architect (rule 6).
- Rule 6: no edits to external.mk/patches/.config/scripts. Owner messages always win.