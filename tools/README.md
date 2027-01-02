# Tools

What the team uses every day, by job. Each script explains itself in its first lines. Scripts named after a task (`d62-…`,
`k22-…`) belong to that task's report in [`../workshop/reports/`](../workshop/reports/); `tools/next-task.py --show D62`
says what the task was. One-off scripts nobody needs any more are in [`old/`](old/).

| Job | Tools |
|---|---|
| **Know what to do** | `next-task.py` (the next task; `--show ID`, `--check`, `--archive`), `note.py A-271` (one architect note), `check-mailbox.sh`, `wait-for-instructions.sh` |
| **Compare models** | `model-trial.py NAME=URL …` (four of our own jobs with known answers; talks to the chat address only) |
| **Look at a build machine** | `host-audit.sh` (what runs and what it costs; reads only; its output is private) |
| **Build an image** | `build.sh` (every image, on smarty), `build-xo4.sh`, `apply-buildroot-patches.sh`, `build-qemu-fixed.sh` |
| **Check an image** | `pyc-gate.py` (stale Python files), `check-no-keys.sh`, `test-languages.py` (the files), `languages/` (Sugar itself, in all 155), `test-settings.py`, `test-activity-conformance.py`, `xo-image-check.sh`, `xo-smoke.sh` |
| **Before a release** | `battery/` (every test, several rounds, one result sheet; own README) |
| **Run a virtual XO** | `d74-vm-harness.sh` (start, screenshot, stop), `vxo.sh`; inside it: `click.py`, `key.py`, `type.py`, `atspi.py` |
| **Drive Sugar on a real XO** | `xo-xtest.py` (clicks and keys), `xwaitwin.py` (wait for a window), `xlaunchtime.py` (time a launch) |
| **Is somebody using the XO?** | `owner-check.py` (before a restart or a change to the card) |
| **Film the XO** | `cam_film.sh`, `cam_grab.sh`, `cam_launches.py` (time launches from a film), `cam_match.py` |
| **Original OS against ours** | `k47/` |
| **Measure** | `xo-bench.sh`, `home-fair-test.py`, `kernel-ab.sh`, `sdbench.py` (erases the card; its measurements never change), `bench-realworld.py`, `geode/` |
| **Faster launches (v0.2)** | `wp13-zygote/`, `zygote-preload-probe.py` (used by `build.sh`), `n68/`, `k43/`, `d100/` |
| **A faster Python** | `python-speed/` (`build.sh` makes the same Python in several ways, `compare.py` times them on an XO) |
| **Serial and first contact** | `xo-up.py` (is the XO up? network and cable), `xo_serial_broker.py`, `xo_serial_client.py`, `capture-xo4-serial.py`, `xo-recon.sh`, `xo-enable-ssh.sh` |
| `heat-test.py` | How hot a computer gets while its language model works: ten minutes, two questions at a time, heat and power every 15 seconds |
| `strix-halo-llm.sh` | For a thin laptop that serves a model for hours: holds the processor back so that the graphics chip gets the power, and the whole chip at 85 °C |
| `memlimit/` | Fills an XO's memory with apps, keeps switching between them, and records what gives way first (`fill.py`, `eat.py`, `watch.py`); `compare.py` puts several runs side by side; `series.py` does many runs on the bench XO-1 by itself, restarts included |
| **XO-4 start** | `xo4-vm/` (a virtual XO-4 that runs OLPC's real firmware; own README), `xo4-probe/` (shows on the XO-4's screen where a start stops; own README), `xo4-lab/` (finding things out on the real one: watchdog as a safety net, restart, speed, the owner's hands-on test; own README) |
| **Find a memory fault** | `pagecross.c`, `x87cross.c`, `memscan.py`, `qemu-fix/` |
| **Make the release files** | `release/` |
