Instruction: 1
State: working
Updated: 2026-12-06 22:16 UTC
Step: A (host setup). Reading done (APPS-START, NEXT-apps, SPEC §1, WP rules + WP-18). Build host identified: this
session runs on the Pi 5 (aarch64) which the manual excludes (needs x86_64, and it is the systems agent's box); the
reachable Strix Halo is smarty (192.168.3.142, x86_64, 32c, 320 GB free, serves my model). Setting up smarty as the
build host per APPS-START §1. luthic (.133) denies my key.

## Done (newest first)
- 22:16 UTC: pulled repo (b1c0478), read all four required docs, identified build host = smarty.

## Blocked / problems
- (none yet)

## Next
- Finish APPS-START §1 setup on smarty (packages, buildroot 2026.02.3 + patches, linux-6.18).
- Instruction 1 B: classic build in output/xo1 + three checks.
- Instruction 1 C: modern probe in output/xo1-modern.

## Questions for the owner
- Confirm build host: I am building on smarty (192.168.3.142), the only reachable Strix Halo (x86_64) and the box
  serving my model. luthic (.133) denies my SSH key. If you intended a different machine, tell me and I'll stop.