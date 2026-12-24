# D45 evidence (VM A/B trial, 2026-12-18)

Companion to `workshop/reports/d45-defer-imports-ab-vm-2026-12-18.md`. All runs on smarty's
D40-seeded copy `~/vxo-d40/rootfs.img` (QEMU TCG, `-snapshot` boots; guest timestamps
are guest-uptime seconds unless noted). Full artifacts stay on smarty under
`~/d45-results/` and `~/d45/`.

| Dir | Arm | Note |
|---|---|---|
| `run-A1-20261218T132028Z/` | A control | boot 1 |
| `run-B1-20261218T132314Z/` | B patched, **v1 patch** | the crash-loop run: `guest-shell.log` holds the `dbus.service` traceback that produced patch v2 (§3 of the report) |
| `run-B1-20261218T133725Z/` | B patched, v2 | boot 1 (the real B1) |
| `run-A2-20261218T133928Z/` | A control | boot 2 |
| `run-B2-20261218T134104Z/` | B patched, v2 | boot 2; `screen-post.png` = Journal fully rendered post-F5 |

Per-run key files: `guest-d35-times.log` (D35T anchors incl. SESSION-EXEC),
`guest-d35-windows.log` (WNEW census; first window = first `cls='main.pycMain.pyc'`;
Journal map = `bundle=org.laptop.JournalActivity`), `press.log` (PRE/POST-PRESS),
`pre-rows.txt` + `rows-loop.log` (AT-SPI walks), `guest-datastore.log` ("Trigger
index rebuild" epoch), `guest-shell.log`, `ds-state.txt`, `arm.txt`, `driver.log`.

Also: `d45-driver.log` (whole-run driver log), `orig/SHA256SUMS` (manifest of the 8
original module files backed up before injection — the copy was restored to these at
the end, sha-verified), `arm-state` (final state: `control`).