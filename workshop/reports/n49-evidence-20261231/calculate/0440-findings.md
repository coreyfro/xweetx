# N49 — Calculate share leg, fresh VM pair (2026-12-31 ~04:40–05:09 PST)

> **Architect, 2026-12-31 (A-432): the verdict below is wrong.** The pictures show the Group
> (F2, friends only), not the Neighborhood (F1). No fault in the sharing is shown here. The
> measurements of the share side stand; the join is still to be tried.

**Verdict: JOIN BLOCKED.** A's share fires and is published correctly (MUC + tube + mDNS
service), but peer B never surfaces it in the Neighborhood view — B's screen is byte-identical
before/after the share, its salut connection has no peer channel, and a view toggle does not
help. The failure is in the avahi(mDNS) → salut/jarabe surfacing layer, which is *below* the
activity type, so it is not Calculate-specific. Per rule 7 (two attempts, then stop) and
A-429 §6 (no patch before the cause is known) + rule 12 (design changes are the architect's),
this is reported, not fixed.

## What was measured (A-429 §3)

Intended: type `2+3`, `=` on A; B must show the finished equation in its pane. **Blocked at the
join step** — B never sees the shared activity, so the equation test could not run.

## Evidence — the share side (A) WORKS

1. **Share button** = "Privado" in the ActivityToolbar (docked). Calculate declares
   `max_participants = 10` → sensitive. AT-SPI extents (533,53,53,55). Shot `0440-n49-base-a.png`.
2. **Click Privado** (XTEST 559,80) → share palette opens: a new frame (533,108,162×129) with two
   radio buttons. Shot `0440-n49-share-a.png` (59961 B). Source: `sugar-toolkit-gtk3-0.122/src/sugar3/
   activity/widgets.py` ShareButton — left radio = Private (zoom-home), right radio = "My
   Neighborhood" → `activity.share()`.
3. **Click "My Neighborhood"** (XTEST 653,198, guest t=1798721241.636) → palette closes,
   ShareButton switches to the rosette/neighborhood icon (shared state). Shot `0440-n49-shared-a.png`
   (56630 B — changed from the palette shot, confirming the click registered on A).
4. **A's Telepathy walk** (`0440-walk-a.txt`): connection `…salut.local_xmpp.bf80553e` with
   - `DBusTubeChannel_1_1443323817` type=6(DBusTube) TargetID=`5e006b38…9625` InitiatorID=`bf80553e@xo-2`
     Interfaces=[Group,Tube] **Requested=True**
   - `MucTubesChannel1` type=4(Tubes) same TargetID
   - (conn4 introspection also lists a `MucChannel` node.)
5. **A publishes the mDNS service** (`0440-avahi-a.txt`):
   `_olpc-activity1._udp` name `5e006b38…9625:bf80553e@xo-2`, TXT
   `activity-id=5e006b38…`, `room=5e006b38…`, `name=Actividad Calcular`, `type=org.laptop.Calculate`;
   A's `_presence._tcp` TXT carries `olpc-current-activity-room=5e006b38…`.

## Evidence — the join side (B) does NOT act on it

1. **B's avahi SEES A's service** (`0440-avahi-b.txt`): on eth0,
   `5e006b38…9625:bf80553e@xo-2  _olpc-activity1._udp` (room + name + type intact) and
   `bf80553e@xo-2  _presence._tcp`. **mDNS discovery works.** A's avahi likewise sees B's
   presence (`decca7bf@xo  _presence._tcp` on eth0) — discovery is symmetric and healthy.
2. **B's Neighborhood shows only B's own icon** (blue #3465A4 / green #73D216 — B's colors). No
   second icon, no shared-activity glyph. Shot `0440-n49-shared-b.png`.
3. **B's screen never changed:** screendump md5 `4e3d0d1d8424cf29e376daaaab16a4c6` is identical
   for baseline (04:42), post-share (04:47) and after an F2 out-and-back view toggle (05:01)
   (`0440-n49-b-toggle.png`, same md5). A shared activity appearing would have changed pixels.
4. **B's Telepathy walk** (`0440-walk-b.txt`): connection `…salut.local_xmpp.decca7bf` with
   **no MUC / no tube channel** (only the connection; ContactList node only). B never joined.
5. **A's Neighborhood also shows only A** (`0440-n49-a-neigh.png`) — symmetric: neither machine
   surfaces the other, even though each one's avahi sees the other.

## Why this is not Calculate-specific

The break is between avahi (which correctly discovers `_olpc-activity1._udp` and `_presence._tcp`)
and salut/jarabe (which never turn that discovery into a Neighborhood entry or a MUC join). That
layer is generic — it does not care about `type=org.laptop.Calculate`. So the join legs of the
other activities (Memorize, Read, TurtleBlocks) would be expected to hit the same wall on this
pair; they were **not** re-run (would burn effort against a known-blocked pipeline).

## Contrast with the 12-30 old pair (regression?)

`n49-progress-2026-12-30.md` records for the OLD pair (system QEMU, pre-restart):
- Calculate: "UI join shown"; b-calc-post showed the pane (digits mismatched — 23456789 vs
  234567842 — flagged as possibly a misread/partial sync).
- Memorize: "✓ join shown (Alpha+Bravo participant bar)" — both machines present, though the board
  was empty on B.

So on the old pair the machines **were** visible to each other and a join UI appeared. On the new
pair (relaunched 04:01 per A-429 §4 on the **repaired** QEMU `~/qemu-fixed`, kernel
`var-618-vm-6.18.70.xo1`, `-m 384`) the Neighborhood is empty on both sides. **This looks like a
regression introduced by the fresh restart** — but the 12-30 join was itself only partial
(mismatches), so this is not airtight. The restart diff (`~/relaunch-n46-vm.sh` vs
`.orig-20261231`) changed only QEMU path / kernel / RAM; the LAN socket-pair config is identical,
and the link itself is healthy (A↔B ping 0% loss over eth0 169.254.46.1/.2; mDNS passes).

## Open questions / options for the architect (rule 12 — no unilateral change)

1. **Root cause:** why doesn't B's salut/jarabe surface the `_olpc-activity1._udp` service its own
   avahi sees? Candidates: salut's DNS-SD browse watcher not firing for a service that appeared
   after boot; mission-control not wiring the discovery into the frame's shared-activity model; or
   a jarabe Neighborhood-view refresh gap. Needs a salut/telepathy debug log or a source read.
2. **Symmetric test (not run):** share from B → does A's Neighborhood show it? Predicted no, from
   A's empty Neighborhood + A's avahi already seeing B's presence.
3. **Isolate the restart variable:** the old pair showed join UI. Options — re-run on a pair built
   with the OLD config (system QEMU / old kernel) to confirm regression; or test sharing between
   the two real bench XOs (bypasses the VM pair entirely); or diff what the repaired QEMU /
   6.18.70 kernel change about multicast/D-Bus delivery above avahi.
4. **Do not patch** the share/join path before the cause is known (A-429 §6).

## Artifacts (this dir, `0440-` prefix)

- `0440-n49-base-a.png`, `0440-n49-share-a.png` (palette), `0440-n49-shared-a.png` (rosette)
- `0440-n49-a-neigh.png` (A's Neighborhood, only A), `0440-n49-shared-b.png`, `0440-n49-b-toggle.png`
- `0440-avahi-a.txt`, `0440-avahi-b.txt` (mDNS, both directions)
- `0440-walk-a.txt`, `0440-walk-b.txt` (Telepathy channel walk, both guests)
- Guest tooling: `/tmp/{atspi.py,xo-xtest.py,n49-walk.py,conn3.py,conn4.py,b-probe.py}` + wrappers
  `atspi-run.sh`/`xtest-run.sh`/`n49-run-walk.sh` on both guests (run as `olpc` via jarabe's bus).
