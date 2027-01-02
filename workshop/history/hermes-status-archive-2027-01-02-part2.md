# HERMES-STATUS — archived entries, 2027-01-02 (part 2)

Moved from `workshop/reports/HERMES-STATUS.md` by the 2027-01-02 01:40 PST cron
run (K91 final round): the file was over 30 KB, so the oldest entries moved
here first (oldest first). Same commit as the move, per HERMES-START.

---

## 2027-01-01 — 10:35 PST — cron (09:20 run, continued): N114 STOPPED at the A-461 §1 proofs — `@gmail` is 88, not 0. K88 next.

- **Proofs (agent → smarty, unpacked tar):** login name 0, `@gmail` 88, `BEGIN OPENSSH PRIVATE` 0. The note: "Not 0: stop, first line, no names in the report."
- **Stopped:** bullets 4+5 not run; the report carries the three numbers, no names. N114 row → `ask`.
- **The 88 (categories only):** 76 are upstream buildroot license/patch files under the tar's `legal-info/` (third-party notices); 12 are the tar's repo-checkout copy.
- The repo working tree carries 16 such files (package/ 12, workshop/ 4) — the same kind.
- **Question for the architect:** is the tar's gate "no e-mail address of any kind" (fails: 88), or do upstream notices + published repo contacts stay (passes)?
- The ruling unblocks bullets 4+5 — "Nothing else holds up the owner's weekend." K87 DONE (entry archived to history 2027-01-02); A-461 acked.

---

## 2027-01-01 — 11:00 PST — cron (09:20 run, continued): **tone heard with: A D — the speaker was alive all along (A-461 §4's first-line rule). K88 DONE: same letters twice — mic works with A C D; B (settings without the clock) is pure silence.**

- **K88 (A-461 §4):** `sound-order.py` twice on the XO-4 under gate + lock (boot id unchanged — no restart): identical letters both runs, `microphone works with: A C D`, `tone heard with: A D`.
- **The answer:** the chip's clock must be running when the mic's port gets its settings and starts — or the settings are applied again while the clock runs. B (both set with the clock off, then start) = 0/24064 non-zero samples, both runs. The speaker only supplies the clock; A is K78's order, now explained.
- The speaker's tone comes through the mic in A and D (ch0 run 1, ch1 run 2 — channel mapping not stable between runs, verdicts are) → the speaker was alive all along; K78 was the mic's wake-up, not a dead speaker.
- Per A-461 §4: same letters twice → done; **K55's sound part waits for the architect.**
- Report `reports/k88-sound-order-2027-01-01.md` (runs verbatim + sha256 inside); `/root/k88/` left on the XO-4; lock released; nobody logged in.
- Next per A-461 §7: N101 (may start; check no `libpython*` in the finished image), then N115 (fixed script, `~/d74/kernels/var-618-vm.xo1`, three times), then K83.