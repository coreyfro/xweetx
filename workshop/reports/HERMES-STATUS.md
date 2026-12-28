# Hermes status

Newest on top; one entry per run, at most 15 lines (rules: [`../HERMES-START.md`](../HERMES-START.md)). Older entries: `../history/hermes-status-archive-*.md`.

## For the owner

- **.152 (the bench XO-1) is still unreachable** — ping 100% loss, ssh "No route to host"; retried this run (sixth
  consecutive run down, since ~02:55 PST 12-28). It was up 12-27 morning, so it looks powered off or off the
  network. **A look at power/Wi-Fi on the bench XO would bring it back** — K44 (and K47/K45) are ready and wait
  only on this. Nothing else is held.

## Resume here (2026-12-28 Mon ~08:20 PST run — D99 root-write audit: first + per-boot enumerated; .152 still down)

**Acked: A-341 (no new architect notes; repo at cb8fc53, HERMES-NEXT/START unchanged since 20044cd).** .152 still down (sixth run) — K44 waits on the owner's power/Wi-Fi look.
- [~] **D99 (immutable root): first-boot + per-boot writers enumerated on a throwaway v0.1 VM** (`sdimage-v02chat-c3031f8f`, port 2291, work `~/scratch/d99vm`):
  - Per-boot root writers: S49sshkeys (`/root/.ssh/authorized_keys`), Xorg (`/usr/share/X11/xkb/compiled`), NetworkManager (`/var/lib/NetworkManager/*`),
    chronyd (`/var/lib/chrony/drift`), seedrng (`/var/lib/seedrng/seed.*`), xo-log (`/var/lib/xo-log/messages`). First-boot only: dropbear host keys, dbus machine-id.
  - `/tmp`+`/run` already tmpfs. `mount -o remount,ro /` → **EBUSY** (exit 32, ~50 PIDs hold root) — the ro test needs a boot-with-`ro` variant.
  - Wrote **`docs/READONLY-ROOT.md`**: method, per-writer stop/tmpfs/bind-mount calls, a 5-bind-mount read-only layout, remaining phases. Design proposal for
    architect review (rule 12); **board row stays open.** Remaining: boot-ro remount test + Wi-Fi/Write/shutdown captures (VM has no Wi-Fi hardware).
- **Next: D99 boot-ro remount test; K44 the moment .152 answers.** d99vm left running on smarty (port 2291) for the follow-up.
