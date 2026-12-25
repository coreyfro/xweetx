# N70 before-arm evidence — 2026-12-25

Raw evidence for `workshop/reports/n70-before-arm-2026-12-25.md` (N70 before arm, v0.1 c3031f8f
language behaviour in a VM; answers A-270 §2). Captured by CRON-1230 from the still-running
`~/n70-before/` VM on smarty (mgmt ssh 127.0.0.1:2274, no `-snapshot`).

## Provenance

- Guest rootfs: **v0.1 (c3031f8f-era)** — `/usr/share/locale` = en_US only, no `locale` binary, no
  `/usr/share/xweetx`. Confirmed at capture time over ssh.
- Guest kernel: `6.18.68-olpcmodern` (i686 VM test kernel; the benign `modprobe` mismatch lines in
  `vm-console.log` are the harness kernel/rootfs mismatch, irrelevant to the userspace test).
- The VM rebooted ~11:34 PST mid-task (an earlier interrupted run); the panel-attempt evidence is
  from the pre-reboot sessions `1798225880` / `1798226797`, preserved on the non-snapshot disk.
- `vision_analyze` was down during capture (connection errors); the five PNGs are committed per
  A-258 §3 marked **needs eyes**. The findings rest on the verbatim `shell.log` tracebacks, which
  need no vision.

## The decisive lines (session-1798226797-shell.log)

- Language panel, 3×: `cpsection/language/model.py:247 read_all_languages()` →
  `Popen(['locale','-av'])` → `FileNotFoundError: [Errno 2] No such file or directory: 'locale'`.
- Cancel/Close after the failure, 2×: `jarabe/controlpanel/gui.py:374 __cancel_clicked_cb` →
  `AttributeError: 'NoneType' object has no attribute 'undo'`.
- Error census across ALL session logs: no error for About Me or any other section → the other
  panels open cleanly.

## sha256 (computed at capture, 2026-12-25)

| file | sha256 |
|---|---|
| `n70b-aboutme3.png` | `9962d32405d478e8f9b962c3879ee318b041610503af899361388f544cf944ac` |
| `n70b-aboutme.png` | `53ea5c6cc212dc4594afce8ac68601825e48f75a0afecbb39fe1a13245ad6c7c` |
| `n70b-home2.png` | `ecb62b5d13d08ed0c8a52c7075f11f98f1597d4de4e1d1a3f4ba12a5569d3b42` |
| `n70b-panel-attempt1.png` | `f43c6a12bf43e0de23da27659b29e6919807a6c21ebcb2708ae51b9e3d0ff9d5` |
| `n70b-recheck.png` | `92eab4bf813fb0119abc4bd1aa244ce945a394c87c074ab2b6dd173cc8ca9d90` |
| `session-1798225880-shell.log` | `6ad7185cbabae63409d12ef8af3feb1f9467407d7575da3704181485e26e1e9c` |
| `session-1798226217-shell.log` | `ca5382cf65c2ca62a9fda0dcfd81afa233b87b59520e093a99072380e8c8dbb2` |
| `session-1798226797-shell.log` | `05a093677824eeb5f83de3c32dc487542ec0b9608535f418671ecb6ef3a94bc1` |
| `session-1798227300-shell.log` | `9e01657445548bb47c6b7675df4cdfa6ae52706f12769c94c3c79bae10738e3e` |
| `session-current-root-shell.log` | `b41fef74bc1e09fa05818a028058e058c753ddea46eb1fe662266980b9555fc6` |
| `vm-console.log` | `ade89a15019ee6134480fcb8d259345bbbba1c1bf4eb88bfd5b7e395f8c61427` |
