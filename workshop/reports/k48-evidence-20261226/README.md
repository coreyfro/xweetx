# K48(a) evidence — 2026-12-26

Card sha256 sweeps of .152 vs the published v0.1 image (`c3031f8f` rootfs). Report:
`../k48a-card-sha-sweep-2026-12-26.md`.

- `k48a-card-sweep-1.txt` — card, current running state (bootid `c8ca7053…`), 7,581 files
- `k48a-card-sweep-2.txt` — card, after reboot (bootid `ab3978a1…`), 7,581 files
- `k48a-card-symlinks-1.txt` / `-2.txt` — card symlinks (path -> target), 723 each
- `img-files.txt` / `img-links.txt` — published image side (debugfs rdump of
  `sdimage-v02chat-c3031f8f/input/xo1-rootfs.ext4`), 7,581 + 723
- `files.diff` / `files2.diff` — sweep 1 / sweep 2 vs image: **both empty (0 diffs)**
- `links.diff` / `links2.diff` — symlinks vs image: **both empty (0 diffs)**
- `pc-run1.log` / `pc-run2.log` — pagecross on .152 (A-286 §5), both **PASS, EXIT=0**
  (672,000 stores each, 0 bad; /tmp is tmpfs so nothing hit the card)
- `README.sha256` — sha256 of every file in this dir

The rdump tree (344 MB) stays on smarty at `~/k48-clean/` as the image-side evidence.