# Rejected upstream drafts

## 0001-Network-Ad-hoc-autoconnect-default-false.patch — REJECTED by architect note A-30 (2026-12-13)

Reason (A-30, verbatim sense): `adhoc-autoconnect=true` is how XOs find each other in a
classroom with no access point, so they can share and chat — that is Sugar compatibility
(SPEC priority 2). The trouble it caused was ours (the bench's wired and robot-ap work),
not the image's. Fix it on the bench card only: as the session user on .152,
`gsettings set org.sugarlabs.network adhoc-autoconnect false`, recorded in status.
Reversible, no image change. The root-cause report stands:
`reports/adhoc-autoactivation-2026-12-12.md`.

## 0002-KeyDialog-never-orphan-a-secrets-request.patch — REJECTED (premise disproved; superseded by patches/global/sugar3/0006, D13 per A-64, 2026-12-15)

Reason: the draft's load-bearing premise — "NM waits for an agent's GetSecrets
reply with no timeout" (its header: verified against NM 1.52.1 on 2026-12-13) —
is false. K4's wire capture (reports/k4-sugar-wifi-join-c7c-2026-12-15.md,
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
mark. Evidence and the unit-level proof for 0006: reports/d13-cancel-getsecrets-2026-12-15.md.