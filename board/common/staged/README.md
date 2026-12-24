# Staged, not built

Files here are NOT in any image. Buildroot reads `board/common/rootfs-overlay/`, never this folder.
A file moves into the overlay only when an architect note says so, after its hardware proof.

| File | Destination when promoted | Waits on |
|---|---|---|
| `S40xo-mixer` | `rootfs-overlay/etc/init.d/S40xo-mixer` (mode 755) | K37: the acoustic loopback on .118 shows the stock playback values make sound and the shipped state doesn't (A-234) |
