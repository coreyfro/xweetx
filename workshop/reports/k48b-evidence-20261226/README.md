# K48(b) §1 busy-session evidence — 2026-12-26

Run: cron-0600 (scheduled run, authorized by A-290). Report:
`../k48b-busy-session-2026-12-26.md`. Card .152, bootid `ab3978a1…` throughout,
lock `cron-0600`.

- `k48b-round1.log` — round 1 of `tools/k46-round.sh` (List view): 4/4 launches,
  all closed cleanly. 14:04:34–14:07:39 UTC.
- `k48b-rounds-2-10.log` — rounds 2–10, back to back: 36/36 launches, every
  round rc=0, zero WARNING lines. 14:07:57–14:36:25 UTC.
  **Total: 40/40 launches, 0 warnings.**
- `k48b-card-files.txt` — card sha256 sweep of /bin /sbin /lib /usr AFTER the
  busy session, NO restart (BusyBox find -type f -print0 | sort -z | xargs -0
  sha256sum; path-sorted LC_ALL=C -k2). 7,581 files.
- `k48b-card-links.txt` — card symlinks (path -> target), same pass. 723.
- `k48b-files.diff` / `k48b-links.diff` — vs the committed published-image
  lists (`../k48-evidence-20261226/img-files.txt`, `img-links.txt`, both
  re-sorted LC_ALL=C -k2 for the comparison): **both empty — 0 diffs**.
  Extra: both new lists are **byte-identical (cmp)** to K48(a)'s pre-session
  `k48a-card-sweep-1.txt` / `k48a-card-symlinks-1.txt` — after 40 busy
  launches not one swept byte moved.
- `k48b-bootid-before.txt` / `k48b-bootid-after.txt` — boot_id identical
  (`ab3978a1-011d-4ffd-b215-e75a3b02e99e`): no restart happened.
- `k48b-dmesg.txt` — full dmesg after the session (430 lines): **0 segfaults,
  0 general-protection faults**. **Corrected per A-291 §2:** the first
  write-up's search also claimed "0 OOM, 0 ext4/I-O errors" and called the
  boot-time quirks the only error-ish lines — that missed line 339, at 11137 s
  during the hash sweep: `sha256sum: page allocation failure: order:0,
  GFP_ATOMIC` from `rx_submit` (USB network driver; retries by design, nothing
  damaged; verdict unchanged). The file always contained the line; the search
  was too narrow. Broad-pattern re-run (A-291 §2: `allocation failure|Oops|BUG|
  WARNING|segfault|protection|I/O error|EXT4-fs error`): 3 hits = that line +
  two boot-time (0.0 s) quirks. See the report's Correction section.

Method notes: the sweep command and comparison are exactly K48(a)'s (report
`../k48a-card-sha-sweep-2026-12-26.md`); the image side was NOT re-dumped —
the committed `img-files.txt`/`img-links.txt` (sha256 in
`../k48-evidence-20261226/README.sha256`) are the reference. The committed
file list is locale-sorted, so both sides were re-sorted by path (LC_ALL=C
-k2) before diffing — order-only difference, content identical.
