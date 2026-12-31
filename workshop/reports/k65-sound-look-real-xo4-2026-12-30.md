# K65 — one look at the pins, the power and the memory (A-418), real XO-4

**Date:** 2026-12-30, 18:52–18:58 PST. **Task:** K65 (A-418 §3). **Result: the look was
refused by the bus in both rounds — `Bus error` on the first `/dev/mem` read, before any
register value printed. Per A-418 §5: the message, and stop. The machine was healthy
after both rounds. hear.py unchanged: no/zeros, as K63 and K64.**

## 1. Gate and owner check (before every step, A-416 §2 / A-418 §3)

- SSH to `root@192.168.3.53`: `uname -m` = `armv7l`, `uname -r` = `6.18.70-olpcmodern`,
  `/proc/cmdline` has `PARTUUID=4f4c5043-03` — the gate of HERMES-START (bench XO-4 §1) passes.
- `who`: empty. `ps | grep -c "[x]o4-hands"`: 0. Nobody at the machine.
- Serial log (capture-xo4-serial.py, pid 1251656, running since 07:43): last lines before
  the run were K64's own hear runs at 18:02–18:03; no owner typing.
- `xo-lock take systems "cron 1855 K65" --ttl 45` (free before, bootid
  `1cd26484-…` — the same boot as K64, no restart since). Released at the end.

## 2. The script, copied by command (A-412, dropbear: no scp)

`tools/xo4-lab/sound-look.py` → `/root/sound-look.py` through an SSH pipe.

| end | sha256 | bytes |
|---|---|---|
| agent (repo) | `68ddb64e5d0ee0635dcba553c37f494c95712d3c44a04bd304510d7862e7724b` | 4885 |
| XO-4 `/root/` | `68ddb64e5d0ee0635dcba553c37f494c95712d3c44a04bd304510d7862e7724b` | 4885 |

`/usr/bin/hear.py` sha256 `e60cf1e9…` — unchanged from K63/K64. The script was not
changed; no address outside the script was read; it ran with `hear.py` both times (A-418 §3).

## 3. Round 1 (~18:55 PST) — the exact command of A-418 §3

`hear.py > /root/k65-hear.txt 2>&1 & python3 /root/sound-look.py > /root/k65-look.txt 2>&1; wait`

hear.py (whole, sha256 `47989a7a…` — byte-identical to K63's and K64's output):

```
tone_took=3.02 s (3 is right) breaks: speaker 0, microphone 0
channel 0: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
channel 1: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
tone_heard=no
```

sound-look.py (whole, sha256 `a3389c92…`):

```
# always on
Bus error
```

The script prints `# always on`, then reads all nine ALWAYS_ON addresses in a list
comprehension before `show()` prints any line — so the fault happened on one of those
nine reads and **no register value was printed**. dmesg after the round:

```
[ 3246.079470] 8<--- cut here ---
[ 3246.089655] Unhandled fault: external abort on non-linefetch (0x018) at 0x769911e4
[ 3246.152100] [769911e4] *pgd=70556831
```

The machine stayed up (SSH fine, load 0.24, uptime 54 min).

## 4. Round 2 (~18:57 PST, a minute later) — same result

hear.py: identical (`47989a7a…`). sound-look.py: identical (`a3389c92…`, `# always on`
then `Bus error`). A second external abort in dmesg:

```
[ 3309.012913] Unhandled fault: external abort on non-linefetch (0x018) at 0x76a741e4
```

Deterministic in both rounds; the fault address is the userspace mmap window, so which
of the nine physical addresses faulted is not visible without changing the script (not
done, per A-418 §3). The streams were `closed` at the time of the ALWAYS_ON reads in
both rounds — the script reads them before it waits for the streams.

## 5. Per A-418 §5 and §6

- §5: `/dev/mem` refused (the bus aborted the read): the message above, and stop. No
  new kernel for it. No workaround tried.
- §6: both outputs whole, by command, above and in
  `workshop/reports/xo4-k65-evidence/` (`k65-hear.txt`, `k65-look.txt`,
  `k65-hear2.txt`, `k65-look2.txt`, `xo-side-sums.txt`, `dmesg-faults.txt`; sums match
  at both ends). **There are no `<-- different` lines: the look printed no register
  values at all.** No conclusions drawn; the architect reads.
- §4: the machine did not stop — healthy after both rounds, `xo-lock` released, nothing
  changed on the machine except `/root/sound-look.py` (the copy A-418 §3 asks for) and
  the four `/root/k65-*.txt` outputs.

## 6. State after

- The real XO-4 runs N98 (`zimage.xo4`, `a728b09c…`), bootid `1cd26484-…`, up since
  ~18:00 (K64's reboot). K63/K64's kernel backups (`zimage.n95`, `zimage.n88`) intact.
- Next per A-418 §7: N49, K62, N96, N97; K57 from 22:00. No restart until "hands done".