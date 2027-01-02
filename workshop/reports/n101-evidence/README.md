# n101-evidence — N101 v02next image, the A-471 §2–3 evidence

Date: 2027-01-02, cron run. Image: `sdimage-v02both-v02next-0102`
(SD image sha256 `59137c24…`, per the 00:36 battery run's `runs.json` on
smarty), built from the `xo1-v02next-n112` and `xo4-v02next` build folders.

| File | What it is |
|---|---|
| `same-software-1.log` | the battery's `same-software` run, 2027-01-02 00:36 (the older script): 130 differences. sha256 `463bf354…`, the sha the battery's `runs.json` recorded. |
| `same-software-rerun-a471.log` | A-471 §3: the same comparison re-run with the updated `scripts/compare-images.py` (the XO-1 folder's `host/bin/python3`) on the two unpacked roots `battery-unpack/n101-v02next-0102/{xo1,xo4}-root`: **15 differences remain**, exit 1. sha256 `53fe77ec…`. |
| `py-sources-sha256.txt` | A-471 §2: sha256 of every `.py` under `build/sugar3-0*`, `build/sugar-toolkit-gtk3-*`, `build/sugar-activity-read-*` and `build/sugar-activity-memorize-*` (A-467 §5's command), 365 lines. sha256 `36795a8d…`. |

## Notes

- The regenerated source list is **byte-identical between the two build
  folders** (536 lines each over all of A-467 §5's globs: sugar3-0.122 =
  210, sugar-toolkit-gtk3-0.122 = 109, the nine activities = 217), so the
  four families above cover both boards. The 00:30 run's "1078-line list"
  was not preserved on smarty and could not be reconstructed exactly; the
  four families A-471 §2 names are complete here.
- Paths in `py-sources-sha256.txt` are relative to each build folder; no
  machine folder names anywhere in this directory.
- The 15 differences the re-run still lists, in
  `same-software-rerun-a471.log`:
  - `usr/lib/gstreamer-1.0/libgstgtk.so`, only in the XO-1 root. A-471 §1
    ruled: neither XO needs it, `external.mk` now switches it off; this
    image predates that change and is good as it is.
  - 5× `.applied_patches_list` (Calculate, Memorize, Read, Terminal,
    TurtleBlocks). A-471 §3: activities no longer bring that file into the
    image; this image predates the change.
  - 9 content differences in build-tool files (`usr/bin/croco-0.6-config`,
    `usr/bin/g-ir-annotation-tool`, `usr/bin/g-ir-scanner`,
    `usr/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache`,
    `usr/lib/libstdc++.so.6.0.33-gdb.py`, `usr/share/xsltConf.sh`,
    `usr/share/terminfo/x/xterm{,-256color,-color}`) — not investigated
    here; left for the architect.

All three files were copied by command from smarty; every checksum was
verified on both ends.

## The architect's check (01-02)

The sources tested here against `py-sources-sha256.txt`: 363 of 365 files have the same sha256. The two others are the `config.py` of Sugar and of its
toolkit, which the build writes. So the four sharing tests hold for this image. Of the nine build-tool files, five are left out of the next image
(`external.mk`); `loaders.cache` and the three `xterm` files are looked at again with N118, which is built in empty folders.
