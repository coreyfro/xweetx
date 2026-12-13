# Rejected upstream drafts

## 0001-Network-Ad-hoc-autoconnect-default-false.patch — REJECTED by architect note A-30 (2026-12-13)

Reason (A-30, verbatim sense): `adhoc-autoconnect=true` is how XOs find each other in a
classroom with no access point, so they can share and chat — that is Sugar compatibility
(SPEC priority 2). The trouble it caused was ours (the bench's wired and robot-ap work),
not the image's. Fix it on the bench card only: as the session user on .152,
`gsettings set org.sugarlabs.network adhoc-autoconnect false`, recorded in status.
Reversible, no image change. The root-cause report stands:
`reports/adhoc-autoactivation-2026-12-12.md`.