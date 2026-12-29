# Rejected upstream drafts

## 0001-Network-Ad-hoc-autoconnect-default-false.patch — REJECTED by architect note A-30 (2026-12-13)

Reason (A-30, verbatim sense): `adhoc-autoconnect=true` is how XOs find each other in a
classroom with no access point, so they can share and chat — that is Sugar compatibility
(SPEC priority 2). The trouble it caused was ours (the bench's wired and robot-ap work),
not the image's. Fix it on the bench card only: as the session user on .152,
`gsettings set org.sugarlabs.network adhoc-autoconnect false`, recorded in status.
Reversible, no image change. The root-cause report stands:
`workshop/reports/adhoc-autoactivation-2026-12-12.md`.

## 0002-KeyDialog-never-orphan-a-secrets-request.patch — REJECTED (premise disproved; superseded by patches/global/sugar3/0006, D13 per A-64, 2026-12-15)

Reason: the draft's load-bearing premise — "NM waits for an agent's GetSecrets
reply with no timeout" (its header: verified against NM 1.52.1 on 2026-12-13) —
is false. K4's wire capture (workshop/reports/k4-sugar-wifi-join-c7c-2026-12-15.md,
attempt 1) shows NM aborting at exactly +120 s, and the NM 1.52.1 source in
dl/ carries the cap explicitly (`g_dbus_connection_call(..., 120000, ...)` in
src/core/settings/nm-secret-agent.c); on giving up NM sends `CancelGetSecrets`
to the agent (same file, METHOD_CANCEL_GET_SECRETS; client signature
(connection_path 'o', setting_name 's')). The stall class the draft targeted
(permanent NEED_AUTH / zombie Key Dialog / key into a dead request) is fixed
properly at the agent level by sugar3 patch 0006 (SecretAgent.CancelGetSecrets
+ one-shot SecretsResponse + self-closing Key Dialog), which implements the
cancel NM actually sends. Nothing in the draft still stands as a fix: its
bounded-rescan scan and instant error reply would only make an unmatched
request fail fast (UX polish, ~120 s sooner) instead of ending cleanly at the
cancel — not upstream-worthy as written. The meshbox drop paths it defended
against remain, but with 0006 their consequence (a request pinned forever)
no longer exists: the pending response is cancelled and cleared at the 120 s
mark. Evidence and the unit-level proof for 0006: workshop/reports/d13-cancel-getsecrets-2026-12-15.md.

## 0014-traceback-import-_colorize-lazily.patch — DROPPED by the K2 card measurement (A-60 rule, 2026-12-15)

Not an upstream draft — an in-tree Buildroot patch (was `patches/global/python3/0014-…`,
committed 87e4402 2026-12-14 as A-59's [?] proposal). Moved here per Instruction 44 K2's
pre-committed decision rule: keep only at ≥ 0.5 s saved per process. Card measurement
(cron-0530, bootid 4e6f3cfb, 3+3 runs per target): Calculate **+0.138 s** (generous
outlier-excluded reading +0.32 s), jarabe.main **−0.008 s** — both under the bar. Root
cause of the small number: `inspect`/`dataclasses` are imported by the app tree anyway,
so only `_colorize`'s own ~0.31 s of self-time is unique to the stock path; C4's 1.26 s
figure counted the shared subtree. The patch is output-identical and harmless (A-59 T3),
just not worth shipping unproven. Note: N8 attempt 1 (launched 05:05 from a tree carrying
0014) did include it via BR2_GLOBAL_PATCH_DIR; attempt 2 (relaunched by cron-0530 for the
kernel-patch-wiring fix) builds from the tree WITHOUT it — the new candidate carries
0006 + the hgpk kernel fix only. See workshop/reports/k2-traceback-card-measurement-2026-12-15.md
§N8. Full evidence: report + captures in workshop/reports/k2-importtime-captures-2026-12-15/.

## Set aside on 2026-12-29 (the owner asked for a check of everything before it is sent)

- **sugar-0004 (`res_init`): it would have broken Sugar on normal Linux systems.** It says that `res_init` exists in every C library. It
  does not: glibc 2.39 has only `__res_init` (tried with ctypes). And on musl, the C library of our XO-1, there is nothing to flush.
  Harmless in our own image; for others it would be a fault.
- **terminal-0002 (`readfp`):** Terminal's newest code has no `readfp` any more. Already solved there.
- **0004 (TurtleBlocks, clipboard):** solved there in 2020 (commit 97536ef). We only use an older version.
- **0005 (the XO-1's touchpad, `hgpk_init`):** Linux removed this driver in 7.3, because the fault had been in it since 2015 "and nobody
  complained". We keep the driver ourselves (`patches/linux-xo1-7/`). Asking for it back needs somebody who looks after it: a decision for
  the owner, later.
- **python-gobject-0002:** good enough for a test, not clean enough for others. A question instead: `../other/`.
