# N49 Read, re-measured after the A-440 cures — 2026-12-31 ~14:30 PST

Pair: n46 VMs on smarty — A = :2246 (qemu 2032406), B = :2247 (qemu 2032350).
Instruction: A-440 §3–4 (apply the two Read cures to the pair, re-measure).
Outcome: **cures PROVEN — Read launches and renders on A; the book is shared and
B's avahi sees it; the join leg is BLOCKED because B's Neighborhood view renders
only Bravo.** Two attempts at the join view, rule 7 reached, stopped and reported.

## 1. A-440 §3 — cures applied, one extra step discovered

- `readactivity.py` patched with `package/sugar-activity-read/0002` on both
  guests; sha256 `ce513760…` identical on A and B; `utf8_strings` gone;
  `python3 ast.parse` OK; `.orig` backups kept.
- `sugar3/network.py` from the `xo1-v02chat` build tree (already carries 0006),
  `package/sugar-toolkit-gtk3/0008` applied, compiled **in the guest** with its
  own python3 (`py_compile`, doraise) — COMPILE OK + SMOKE OK
  (`GlibURLDownloader` + `ChunkedGlibHTTPRequestHandler` import).
- **Extra step A-440 did not list:** after the BusyBox `cp` install, the new
  `network.pyc` came out root-owned/unreadable and Read crashed at import with
  `PermissionError: [Errno 13] Permission denied:
  '/usr/lib/python3.14/site-packages/sugar3/network.pyc'` (guest A log
  `~/.sugar/default/logs/org.laptop.sugar.ReadActivity-1.log`, 21:57 pre-fix).
  Fixed by mirroring the `.orig` ownership/mode (`chown/chmod --reference` →
  `olpc:olpc 644`) on both; `su - olpc -c "import network"` OK on both.
  **Recipe gap for the next image/deploy: after any .pyc install into the
  guest, restore ownership to match the `.orig` (olpc:olpc 644).**
- Sugar restarted in both guests via `/etc/init.d/S90xweetx-session restart`.
  Read+Memorize killed by explicit pid first (guest BusyBox has no `pkill`).

## 2. A-440 §4 — A side complete: book, page 2, bookmark, shared

- Read launched from the Journal (chevron → detail view → dclick the book
  icon): **pid 14602**, no crash log. `1430-n49-a-read-AFTER-CURE-launches-page1of3.png`
  — the original `utf8_strings`/`PermissionError` failures are gone.
- Paged to **2 / 3** via the "Avanzar" dropdown → "Página siguiente"
  (`1430-n49-a-read-page2of3.png`).
- **Bookmark added on page 2** (star → "Añadir notas" → Ok; ribbon + active
  star): `1430-n49-a-read-bookmark-added-on-page2.png`.
- Shared: ActivityToolbar (80,27) → ShareButton "Privado" (559,82) → 2nd click
  opens the palette (533,110,162,129) → "Mi Vecindario" radio (653,200) →
  ShareButton label flips to **"Mi Vecindario"**.
  Room / activity id **`b9761bd9c0613369cb14b442b91617468a70edc3`**
  (book object id `94a74ea0-1d4c-401f-b97d-f3b36eaa0af1`).
  `1430-n49-a-read-share-active-mi-vecindario.png`.

## 3. B side — the share is live at mDNS level, invisible in the Neighborhood UI

Fresh B-side capture at 14:31 (`1430-n49-b-avahi-browse-1431.txt`, 5935 B,
sha256 `ee91f818…`; the 0658 rule — B-side avahi is the authoritative
cross-check — holds):

- `_olpc-activity1._udp` on eth0, host `xo-2.local` (169.254.46.1):
  `activity-id=b9761bd9c0613369cb14b442b91617468a70edc3`,
  `type=org.laptop.sugar.ReadActivity`, `name=N49 read book`,
  `room=b9761bd9c0613369cb14b442b91617468a70edc3`.
- `_presence._tcp` **Alpha**: `nick=Alpha`, `olpc-color=#CC0000,#FCE94F`,
  `olpc-current-activity-room=b9761bd9…`, `olpc-current-activity=b9761bd9…`.
- `_presence._tcp` **Bravo** (B itself): `olpc-color=#3465A4,#73D216`, empty room.
- `_clique._udp` published for room `b9761bd9…`.

So mDNS, the multicast route (`224.0.0.0/4 dev eth0` pinned on both, NM hook
`99-mcast-route` present) and the link are all healthy — B's own avahi sees
everything. **But B's Neighborhood view (F1) renders only Bravo:**

- `1430-n49-b-f1-neighborhood-ONLY-BRAVO.png` (8461 B) and the retry
  `1430-n49-b-f1-retry-30s-F3-F1-identical.png` are **md5-identical**
  (`1e74460d…`) — the re-open changed nothing.
- Pixel clustering on the mDNS presence colours
  (`1430-n49-b-f1-pixel-clustering.txt`, tolerance 40, step 2 px):
  - `Alpha_red #CC0000`: **0 px**
  - `Alpha_yellow #FCE94F`: **0 px**
  - `Bravo_blue #3465A4`: 71 px, bbox (628,382)–(652,416)
  - `Bravo_green #73D216`: 50 px, bbox (630,384)–(648,414)
- B's home ring before F1 (`1430-n49-b-home-ring-before-f1.png`): no shared
  activity icon, no badge — consistent.

**Two attempts, rule 7:** (1) F1 after the share; (2) 30 s wait, F3 → F1.
Byte-identical result both times. Stopped; no third approach. The break is in
jarabe's discovery→Neighborhood surfacing layer, **not** in mDNS or the mesh
link. Contrast with 12-31 08:15, where Alpha DID appear in B's F1 and the
Calculate hover-join worked — the difference this run is that **Sugar was
restarted on both VMs before the share was made** (unverified hypothesis).

## 4. Consequences for the table and A-226

- Read row: (1) share button ✓, (2) **B's Neighborhood ✗** (avahi ✓, UI ✗),
  (3)/(4) join + state unmeasured — blocked upstream of the tube.
- **A-226 `LOCALHOST` stays unanswered** — it needs the join leg to complete.
- The 10:30 crash (`utf8_strings`) is **fixed and proven irrelevant at launch**;
  whatever the join would have hit next is now masked by this UI blocker.

## 5. Options for the architect (rule 12 — nothing patched here)

1. Root-cause the jarabe/salut discovery→mesh surfacing after a session restart
   (B's jarabe log was not inspected; the clique record is on the wire but the
   view does not render the peer).
2. Symmetric test: share from B, join from A — distinguishes "restart broke
   discovery on both" from "A-specific".
3. Re-measure without the Sugar restart (the 08:15 success had no restart
   before its share) — would confirm the restart hypothesis but loses the
   cure-in-place state.
4. Test the join leg on the two real bench XOs, where the mesh is known-good.

## Artifacts (this report's directory)

| file | what | sha256 (first 8) |
|---|---|---|
| `1430-n49-a-read-AFTER-CURE-launches-page1of3.png` | Read launches post-cure, page 1/3 | `bec299d7` |
| `1430-n49-a-read-page2of3.png` | page 2/3 | `9f42236c` |
| `1430-n49-a-read-bookmark-added-on-page2.png` | bookmark ribbon + active star, page 2 | `ec3b5d6e` |
| `1430-n49-a-read-share-active-mi-vecindario.png` | ShareButton "Mi Vecindario" | `9a7db6e7` |
| `1430-n49-b-home-ring-before-f1.png` | B home, no badge | `ddd6db65` |
| `1430-n49-b-f1-neighborhood-ONLY-BRAVO.png` | B F1: Bravo only | `1e74460d` |
| `1430-n49-b-f1-retry-30s-F3-F1-identical.png` | retry, md5-identical | `1e74460d` |
| `1430-n49-b-f1-pixel-clustering.txt` | colour counts (Alpha 0 px) | `f3a402ab` |
| `1430-n49-b-avahi-browse-1431.txt` | B avahi: share + Alpha presence live | `ee91f818` |

State left live deliberately: A's Read open + shared; B sitting in the
Neighborhood view. Nothing torn down.