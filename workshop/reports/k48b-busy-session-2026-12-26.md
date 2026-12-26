# K48(b) §1 — the busy session on .152 — 2026-12-26

**Verdict: CLEAN. 0 differences, no segfaults, boot_id unchanged, 40/40
launches worked. Per A-290 §1: the hold on v0.1.1 is LIFTED.**

(Correction per A-291 §2, 2026-12-26: the first write-up's dmesg search
missed one page allocation failure during the hash sweep — "0 other errors"
was wrong. See the Correction section below. The verdict is unchanged.)

Run: cron-0600, a scheduled run — A-290 explicitly authorizes this ("The owner
doesn't have to be there; a scheduled run may do each part"). Lock `cron-0600`
(150-min TTL) held throughout; identity gate passed (i586 + /usr/sbin/xo-kernel +
192.168.3.152); boot_id `ab3978a1-011d-4ffd-b215-e75a3b02e99e` noted before and
re-checked after — **no restart happened** (that was the point of A-290).

## What ran (A-290 §1, step by step)

1. **Tools re-staged** in the card's /tmp/k46-tools (the K48(a) restart had
   emptied tmpfs): click_xy.py, session_env.py, win_count.py, find_node.py from
   /root/k42-tools; xo-xtest.py from the repo; **ctrlq.py recreated** — the
   original was an ad-hoc /tmp tool and was lost to the restart. It is now
   committed as `tools/ctrlq.py` (sha256 `40698cf4…` verified on both ends) so
   it cannot be lost again. Session env regenerated as root
   (`/tmp/.k46-session.env`; jarabe pid 289).
2. **`tools/k46-round.sh` as it is (List view), ten times in a row** —
   14:04:34–14:36:25 UTC, ~3 min/round. Each round: Write, Calculate, Paint,
   TurtleBlocks; 30 s hold from the click; close via toolbar Stop (Paint via
   focus-click + Ctrl+Q, its Stop being off-screen at 1230 px).
   **40/40 launches worked** (bundle ids seen for every launch:
   AbiWordActivity, Calculate, Oficina, TurtleArtActivity); every close
   confirmed gone; **zero WARNING lines** in any round log.
3. **Then, with NO restart:**
   - a. **Hash sweep** of /bin /sbin /lib /usr, exactly K48(a)'s method
     (BusyBox find/sha256sum; the committed published-image lists
     `k48-evidence-20261226/img-files.txt` + `img-links.txt` as reference,
     both sides re-sorted LC_ALL=C -k2): **7,581 files + 723 symlinks, 0 diffs**
     (`k48b-files.diff`, `k48b-links.diff` — both empty). Extra fact: the new
     lists are **byte-identical (cmp) to K48(a)'s pre-session sweep-1 lists**
     — after 40 busy launches not one swept byte moved.
   - b. **dmesg for segfaults**: 0 segfaults, 0 general-protection faults.
     **Corrected per A-291 §2:** the first write-up's search for OOM/ext4/I-O
     errors was too narrow and missed one line — `k48b-dmesg.txt` line 339,
     at 11137 s during the post-session hash sweep: `sha256sum: page
     allocation failure: order:0, mode:0x820(GFP_ATOMIC)`, call trace through
     `rx_submit` (the USB network driver). The sweep had filled memory and the
     driver could not get an rx buffer that instant; it retries by design and
     nothing is damaged, so the verdict does not change — but "0 other
     errors" was wrong. See the Correction section below.
   - c. **boot_id unchanged**: `ab3978a1…` before and after.
   - d. **Launches that worked: 40 of 40.**

## Result

| Check | Result |
|---|---|
| Rounds / launches | 10 rounds, **40/40 launches worked**, 0 warnings |
| Files vs published image | **0 diffs** (7,581) |
| Symlinks vs published image | **0 diffs** (723) |
| dmesg segfaults | **0** |
| boot_id | unchanged (`ab3978a1…`) |

**The hold on v0.1.1 is lifted** (A-290 §1: "0 differences and no segfault =
the hold on v0.1.1 is lifted: say so in your status, tick K48 (a), go on with
N70, then K44 and K41"). Next per the note: **N70, then K44 and K41**.

## Correction — A-291 §2 (2026-12-26, cron-0700)

The first report said "0 OOM / ext4 / I-O errors". That was wrong; the
architect found what the search missed. `k48b-dmesg.txt` line 339, at 11137 s
(during the post-session hash sweep):

    [11137.336729] sha256sum: page allocation failure: order:0, mode:0x820(GFP_ATOMIC), nodemask=(null)
    ... __netdev_alloc_skb+0x127/0x158
    ... rx_submit+0x33/0x230   (<SOFTIRQ>)

The hash sweep had filled memory with file data and the USB network driver
could not get an rx buffer that instant. It tries again by design; nothing is
damaged; the verdict (CLEAN, hold lifted) stands. The evidence file always
contained the line — the report's dmesg search was too narrow, and the
evidence README repeated the mistake (corrected there too).

Architect's note: it may have to do with .152's network dropouts (a guess) —
that is now **K49** (TASKS.md, P2, after K44). Context noted for it:
`min_free_kbytes` on .152 is **1914** (~2 MB reserve), read 2026-12-26 07:02
PST, same boot `ab3978a1…`.

**Standing rule from A-291 §2** for every future dmesg check: search for
`allocation failure|Oops|BUG|WARNING|segfault|protection|I/O error|EXT4-fs
error` and read everything after the boot lines. Re-run on this session's
dmesg with that pattern: **3 hits** — the allocation failure above, plus two
boot-time (0.0 s) known quirks (`WARNING: stack recursion on stack type 2`;
`Notice: NX (Execute Disable) protection missing in CPU!`). No segfaults, no
Oops/BUG, no I/O or ext4 errors. The same pattern was run on .152's live
dmesg at 07:05 PST 2026-12-26 (same boot, ~3.5 h up): the same 3 hits,
nothing new since the session.

## A-290 §5 correction — acknowledged

A PASS in one of N68's pair does not prove "not a store artifact": it covers
three kinds of store in a machine that never went bad. The same kernel file in
all three means the kernel alone doesn't explain the corruption — not that the
kernel is innocent. Recorded here and in the status; no claim of innocence
stands anywhere.

## State left

- .152 at Home, Sugar/jarabe still up (pid 289 — the same boot the whole time),
  no activity processes running, lock released after the report.
- Nothing written to the card: the sweep is read-only; the launches' normal
  Sugar journal entries are inherent to any round (K42/K43/K46 precedent);
  all tooling lived in tmpfs /tmp.
- The staged tools were LEFT in /tmp/k46-tools on purpose: A-290 §2 wants the
  films on **the same boot, right after §1** — the next run should check the
  boot_id is still `ab3978a1…` before filming, and re-stage if the card rebooted.
- §2 (the six films) and §3 (serial broker) not done this run: §2 "can wait for
  another run" per A-290; §3 is a safety line, not a condition, and no restart
  is planned. §4 (smarty n70-after busy-scan + pagecross) is next after this.
- Camera rig: untouched this run (no filming); it was verified OK at CRON-0530.

## Evidence

`workshop/reports/k48b-evidence-20261226/` — both round logs (40 launches),
the card file + symlink lists, the two empty diffs, boot_id before/after, the
full dmesg, and a README with the method. Reference lists:
`workshop/reports/k48-evidence-20261226/` (K48(a), sha256 in its README.sha256).
