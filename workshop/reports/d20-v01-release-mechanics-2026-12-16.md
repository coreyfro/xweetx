# D20 — v0.1 release mechanics: SDCARD-BY-HAND audit + known issues + owner checklist

**Run:** cron-1030 (2026-12-16 ~10:30 PST). Instruction 44 / A-87 / TASKS row D20 (P1 DESK, 1 h).
**Deliverables:** this audit + `workshop/RELEASE-v0.1.md` (the owner's checklist) + a cross-reference
line in `docs/SDCARD-BY-HAND.md`. No announcement text anywhere (D20 scope; R1 owns the release
decision). Ran alongside N20 (the clean-room FRESH v02chat rebuild, in flight in smarty tmux `n20`).

## 1. Audit: `docs/SDCARD-BY-HAND.md` against `c1ddc867`

The doc describes the **by-hand blank-card procedure** (wipefs + sfdisk + mkfs + per-partition dd).
The v0.1 release is a **self-contained genimage SD image** written with one raw dd. Findings on the
four audit points:

| Point | Finding |
|---|---|
| **sha** | The doc references no image sha (its only hash, kernel `d364ad5a…54eb`, belongs to the old by-hand bzImage flow and is stale for the release). The release sha lives in the O12 row + now in `workshop/RELEASE-v0.1.md`: `beetx-v02chat-xo1.img` = `c1ddc8679cbf6901b339702013acc73d4c184955d314d45010f2f7584401dde9`, 2,017,460,224 B, preserved at smarty `output/sdimage-v02chat-c1ddc867/` with its own SHA256SUMS (re-read from smarty this run). The doc's kernel-sha line could mislead anyone applying it to the release image — the release carries its own kernel triple (`bzimage.xo1`/`bzalt.xo1`/`k618.xo1`, all the same 6.18.66 devmem build) inside `XOBOOT`. |
| **partition table** | Different by design. Doc: four partitions (XOBOOT 128 MiB + xo1-root 1.5 GiB + **xo4-root 1.5 GiB** + xo-home to end), disk signature `0x4f4c5043`. Release (`board/common/genimage-v02chat.cfg`, read this run): three partitions — XOBOOT 128 MiB FAT32 (`-F 32 -s 1`, bootable, type 0xC), xo1-root (type 0x83), xo-home 256 MiB (type 0x83) — MBR, disk signature `0x4f4c5043`, 4 MiB alignment. The shared conventions hold: root `PARTUUID=4f4c5043-02` is what `boot/olpc.fth` passes; `/home` is found by `LABEL=xo-home` in fstab. The doc's xo4-root partition has no place in an XO-1-only release (O4). |
| **sshkeys.pub step (5b)** | **Correct and load-bearing** — public keys at the TOP LEVEL of XOBOOT (not in `boot/`), installed at boot by `etc/init.d/S49sshkeys`; root has no password. Matches the O12 row exactly ("copy `sshkeys.pub` onto its XOBOOT partition, top level"). The failure mode is proven, not theoretical: the `6241db12` card booted fresh but SSH was denied for every agent key because this step was skipped (K14 record). The release checklist makes it a mandatory numbered step (§2.4) with the agent-key fingerprint `SHA256:8eFlRAXFUkJXc8lbH38I4oqiGaQDJhAmRn4LLxqcJHo`. |
| **what a fresh card shows** | The doc does not cover post-write behaviour. Recorded from evidence: a freshly written card boots to the **first-boot setup wizard** (fresh state; camera evidence `workshop/reports/k14-card-access-firstboot-still-2026-12-16.png` on the `6241db12` card), then Sugar's home view once setup completes; dropbear is up, and SSH works only with `sshkeys.pub` present. Captured in `workshop/RELEASE-v0.1.md` §3. |

**Verdict:** the doc stays valid for its own purpose (blank cards, the XO-4 lane) and needs no
substantive rewrite; a cross-reference line now points release writes at `workshop/RELEASE-v0.1.md`.
The release write path is: verify sha → raw dd (owner) → sshkeys.pub onto XOBOOT → boot.

## 2. Known-issues list (from the K reports)

Written into `workshop/RELEASE-v0.1.md` §5 (11 items); sources: K4 (Wi-Fi join PASS on the `c89aaf11`
card), K5 (hgpk tap, GlideSensor recorded per A-71), K10 (resume acceptance; Terminal `readfp`
crash → 0002; Read fork artifact), K11 (smoke: TB paste/nmcli/in-window join PASS; Key Dialog
auto-close FAIL → 0007), K14 (card-access loss; serial dead since 2026-12-15 20:24 UTC; `6241db12`
never tested), K15 (Memorize = jarabe relaunch crash on stale records, not an activity bug; Read
PDF failure = shared-mime-info missing → fixed in `c1ddc867`), K16 (pending — human-style launch
timing), D1 (import-cost buckets; cProfile half rides O12). The candidate's own card session
(K14 a/b/c + K15 Read re-test + K16 + D1 cProfile) is fully scripted by D17
(`tools/o12-session/run-session.sh`) and waits on O12.

## 3. Build-time verification cited for the candidate (N17 log, re-grepped this run)

`v02chat-n17-sharedmime-20261216.log`: `xo1: scanned 568 ELF files; SSE problems: 0; half-float
imports: 0; 3DNow! instructions: 0` + `PASS` (check-elf); `import probe: OK`; `chat-stack probe:
OK (...gabble-0)`; `ssl probe: OK, OpenSSL 3.6.2`; kernel config check ok (MSR/IOPL-IOPERM/DEVMEM/
STRICT_DEVMEM on, IO_STRICT off); `PASS: check-no-keys: ALL PASS (1 workdir(s), 1 checked)`;
`build.sh exit 0`; postcheck `48 passed, 0 failed`; `IMAGE sha8: c1ddc867`.

## 4. Notes for the architect / owner

- The R1 row still names `adeb4552…` as the release-candidate subject; the current candidate is
  `c1ddc867` (O12's row agrees). Not changed here — R1 is the architect's row — flagged so the
  decision is made on the right sha.
- N20 (clean-room rebuild) may produce a new image if the rebuild differs from `c1ddc867` by
  manifest; the launcher preserves it as `sdimage-v02chat-<sha8>/` only in that case. If N20 lands
  green with NO preserve, `c1ddc867` stays the release image and this checklist needs no edit; if
  it preserves a new image, the RELEASE doc §1 table gets the new sha (one-line edit, next run).