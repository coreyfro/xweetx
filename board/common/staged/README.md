# Staged, not built

Files here are NOT in any image. Buildroot reads `board/common/rootfs-overlay/`, never this folder.
A file moves into the overlay only when an architect note says so, after its hardware proof.

| File | Destination when promoted | Waits on |
|---|---|---|
| `S40xo-mixer` | `rootfs-overlay/etc/init.d/S40xo-mixer` (mode 755) | K37: the acoustic loopback on .118 shows the stock playback values make sound and the shipped state doesn't (A-234) |

## Promoted

- **`S40xo-mixer` → `board/common/rootfs-overlay/etc/init.d/S40xo-mixer` (mode 755),
  2026-12-24**, per A-234 §4's gate, which K37 met on both legs (booted silent: tail RMS
  40–47 ≈ floor 46; stock values sound: 1428–1431 — report
  `workshop/reports/k37-acoustic-loopback-2026-12-24.md`). The overlay copy is canonical
  (sha256 `0e5a851899ca17188d783a79b5863c7ef31013a2ff62718f51397e6cc8f1b7f1`, verified
  identical at promotion); the staged copy stays here only because cron-mode deletes are
  walled — do not edit it; the overlay copy is what builds and ships. N57 is the respin.
