# d75-evidence-2026-12-20 — PARTIAL, ORPHANED (interrupted cron-2100 run)

These artifacts belong to the D75 attempt (.152 Wi-Fi-key chain capture) that the
2026-12-20 21:00 scheduled run started AFTER its 21:10 status update. That run died
between ~22:01 and ~22:30 PST without committing, updating status, or releasing the
card lock. cron-2230 recovered and committed them ~22:50 PST.

- `screen-0{1..5}*.png` (21:35–21:53 PST): fb0 dumps of .152's display — Sugar
  Neighborhood view (contact icons + focused search field). The Wi-Fi-key dialog was
  NOT reached. The matching `screen-0*.raw` fb dumps (1200x900, 4.3 MB each) stay on
  the Pi, uncommitted — too large for git, regenerable by re-capture.
- `card-side/`: rescued from .152's /var/log (ext4 — they would have survived the
  upcoming reboots, but the record belongs here now):
  - `d75-nmwatch.log` — NetworkManager device/active-connection state every 2 s,
    ~21:40–22:44 PST. NOTE: the orphaned watcher was STILL RUNNING when cron-2230
    killed pid 1634 (~22:45 PST), so the log runs to that point.
  - `d75-nmwatch.sh` — the watcher script (nmcli poll loop).
  - `d75-sa-calls.log` — secrets-agent call trace captured so far.
  - `d75-tree.txt` — AT-SPI tree snapshot.

D75 stays `todo` on the TASKS board: the row's actual test (xtest-click a secured
network never joined, type nothing, wait 4 minutes, capture shell.log +
NetworkManager lines around the `_secrets_timeout_cb`/expire()/cancel chain) was
not reached. The next full D75 run supersedes this material; it is preserved for
the record only. Per A-169, D75 now waits behind the .152 7.3 leg.
