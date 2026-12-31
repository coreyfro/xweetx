# N49 Read — SHARED ✓ · visible ✓ · joined ✓ · **document download CRASHES** (10:30 PST 2026-12-31)

## The one-paragraph verdict

Read is the first activity where the **whole sharing path works up to the join and then breaks on
the joiner side**: A shares (ShareButton found and used), the room is visible in B's Neighborhood,
B hover-joins and Read launches on B with the room id — but B **never receives the book**. The
joiner's document fetch (`_get_connection_params`, `readactivity.py:898`) calls
`AcceptStreamTube(..., utf8_strings=True)` and the installed **dbus-python 1.4.0 rejects the
`utf8_strings` kwarg** (`TypeError`), *before* any D-Bus message is sent. The tube is therefore
never accepted, the HTTP download never starts, and B sits forever on **"Please wait — Receiving
book…"** at 0% with **no error dialog** (the exception is printed to the activity log only; the
process stays alive). This is a **build regression**, not a Read design flaw: `utf8_strings` is a
dbus-python 0.x-era call argument; this image runs python 3.14 + dbus-python 1.4.0, whose
`Connection.call_blocking` signature has no such parameter (verified, §5).

| Column | Result |
|---|---|
| (1) Share button on A | **✓** found + used (§2) — lives inside the ActivityToolbarButton page, not the main toolbar |
| (2) Visible in B's Neighborhood | **✓** (§3) — avahi room `d1413a61…`, open-book badge under Alpha, join palette reads "Read / N49 read book" |
| (3) Join | **✓ at group level** (§4) — B's Read launches with the room id, `joined` fires, reaches "Receiving book…". members+tubes walk still NOT captured (§8) |
| (4) State moves A→B | **✗ — the book never arrives** (§5). Download crashes at `AcceptStreamTube`; nothing to sync |

Room / instance id (consistent across launch, presence and B's join): **`d1413a613eae031569d4c8d4f9ab730499af9359`**.

---

## §1 Seeding a book (why, and how)

Read's empty state is an **ObjectChooser (Journal only)** — "Mostrar algo para leer" — so Read needs
a *real* Journal document before it will do anything, and the ShareButton only becomes meaningful
once a document is loaded (`read_file()` re-enables it). The 12-30 `n49_read1` placeholder
(`e1c25ebe-f6c7-4f5d-bffa-babd70567eb9`) is **empty** (no `data` file, empty `mime_type`) and
unusable; `tools/d74-seed-journal.py` works on **stopped images**, not the live VM.

So the book was seeded through the **live datastore DBus API as `olpc`** (script
`n49-seed-book.py`, agent scratch → guest `/tmp`, run via `su - olpc -s /bin/sh -c`):

* needs `DBusGMainLoop(set_as_default=True)` **before** importing `sugar3.datastore.datastore`
  (first run died with *"DSObject was deleted without cleaning up first"*);
* `write()` **returns None** and sets `object_id` on the object in place (second run's
  `obj.object_id` after `write` raised `AttributeError`) — success was verified **on disk**, not by
  the return value.

**Seeded entry:** `94a74ea0-1d4c-401f-b97d-f3b36eaa0af1`, `data` **4501 B**, `mime_type=text/plain`,
`activity=org.laptop.sugar.ReadActivity`, title **"N49 read book"**. Format: 80 numbered lines;
`textadapter.py` paginates at **38 lines/page → 3 pages** (confirmed live: "page 1 / 3"). Page-break
markers at lines 1 and 39. text/plain was chosen because **Evince/Poppler GI typelibs are absent**
on this guest (a PDF would not render) and the epub adapter needs an epub.

The entry appeared in Read's ObjectChooser as the **only** item immediately (no journal rebuild
needed) and loaded on double-click.

## §2 A-side share — exact path and coordinates

1. **F3** → activity list (icon grid); **"Leer"** (Read) icon at **(277,313)**. *(Note: A-434 §5
   calls F1/F2/F3 "hide all activity windows"; on this image F3 lands on the Home/activity list —
   the activity windows are simply behind the view. No contradiction, just loose wording.)*
2. `dclick (277,313)` → **Read launches, pid 9760**, `sugar-activity3 readactivity.ReadActivity
   -b org.laptop.sugar.ReadActivity -a d1413a61…`.
3. Empty state → **"Mostrar algo para leer"** button at **(640,480)** → click → ObjectChooser opens
   with the one seeded book → `dclick (220,197)` → **book loads, "page 1 / 3"** (`n49-a-read-loaded-page1of3.png`).
4. **The ShareButton is NOT in the main toolbar.** The main toolbar (AT-SPI, 592-line dump) is:
   book, scissors, eye, Volver, Avanzar, /3, star, lips, Parar — **no share widget**. The share
   control lives inside the **ActivityToolbarButton's page**: click the leftmost **book icon
   (54,0,53,53) → (80,27)** to open the page → **"Privado" ShareButton appears at (533,55,53,55)**
   (`n49-a-read-share-palette-atspi-dump.txt` is the *palette* dump; the button's first appearance is
   in dump2, confirmed by grep).
5. Click **Privado (559,82)** — first click only **focuses** it; a **second click opens the
   RadioMenuButton palette** with radios **Privado (548,174)** / **Mi Vecindario (627,174)**
   (`n49-a-read-share-palette-open.png`, AT-SPI dump4). Same two-step palette behaviour as Memorize.
6. Click the **Mi Vecindario** radio **(653,200)** → **share starts**: A's `avahi-browse -r -p
   _presence._tcp` then advertises `olpc-current-activity-room=d1413a61…` (`n49-a-read-share-active.png`).

Mechanism (source, `readactivity.py`): `_share_document()` (≈1082-1099) starts a `ReadHTTPServer`
and offers it as a Salut **stream tube** — `iface.OfferStreamTube(..., ('127.0.0.1', port),
SocketAccessControl.LOCALHOST, 0)`. See §6 for the A-226 implication.

## §3 B-side visibility

* **B's avahi** sees Alpha advertising `olpc-current-activity-room=d1413a61…` (cross-check that the
  share is on the wire, not just local to A).
* **F1** on B → Neighborhood view. Pixel-clustering Alpha's mDNS colours (`#CC0000,#FCE94F`) puts
  **Alpha's person at (718,85)** and the **Read badge — an open book — at (718,125)** directly
  beneath (`n49-b-neighborhood-read-badge.png`). The other badges (Calculate (880,140), old glyph
  (718,315), Memorize (55,415)) sit where the 09:26 Memorize run left them.
* **Hover-join** (A-434 §3: rest the pointer on the badge, **no click**, ~3 s): the palette opens
  and reads **"Read" / subtitle "N49 read book" / play-icon "Join"** (`n49-b-hover-join-palette.png`).
  White "Join" pixels at (737,206)-(788,224), centroid **(762,220)**.

## §4 The join

One click on **Join (762,218)** → B launches **ReadActivity pid 6770** with
`-a d1413a61…` (the room id) → B's Read shows **"Please wait — Starting connection…"**
(`n49-b-join-starting-connection.png`). The `joined` signal then **fires** (the progress alert is
removed and the state advances to **"Receiving book…"** — `readactivity.py:960`), i.e. the group
join **succeeded**; the failure is strictly in the document fetch that follows (§5).

## §5 The crash (the finding)

B's Read activity log (`n49-b-read-activity.log`, verbatim, build `0.2-d26`):

```
sugar-activity3: zygote hit, child pid 6772 (client 0.2-d26)
Traceback (most recent call last):
  File "/usr/share/sugar/activities/Read.activity/readactivity.py", line 915, in _download_document
    ip, port = self._get_connection_params(tube_id)
  File "/usr/share/sugar/activities/Read.activity/readactivity.py", line 898, in _get_connection_params
    addr = iface.AcceptStreamTube(
        tube_id,
        TelepathyGLib.SocketAddressType.IPV4,
        TelepathyGLib.SocketAccessControl.LOCALHOST, 0,
        utf8_strings=True)
  File "/usr/lib/python3.14/site-packages/dbus/proxies.py", line 141, in __call__
  File "/usr/lib/python3.14/site-packages/dbus/connection.py", line 679, in call_blocking
TypeError: unexpected keyword argument 'utf8_strings'
```

The offending code (`readactivity.py:894-903`):

```python
def _get_connection_params(self, tube_id):
    # return ip and port to download a file
    chan = self.shared_activity.telepathy_tubes_chan
    iface = chan[TelepathyGLib.IFACE_CHANNEL_TYPE_TUBES]
    addr = iface.AcceptStreamTube(
        tube_id,
        TelepathyGLib.SocketAddressType.IPV4,
        TelepathyGLib.SocketAccessControl.LOCALHOST, 0,
        utf8_strings=True)
```

Why it is fatal to the transfer, and only to the transfer:

* The `TypeError` is raised **inside dbus-python while building the call** — the D-Bus message is
  **never sent**, so the tube is **never accepted** and `_download_document` never reaches
  `ReadURLDownloader("http://%s:%d/document" % (ip, port))` (line 916-917).
* The exception surfaces inside a GLib/D-Bus callback, so it is **printed to the log but not fatal**:
  pid 6770 stays alive, B's window stays on **"Please wait — Receiving book…"** at 0% over a blank
  canvas, **no error dialog** (`n49-b-join-receiving-book-stuck.png`). There is no retry and no
  timeout visible, so B waits indefinitely.

**Build regression, verified:** the installed dbus is **1.4.0**, and
`inspect.signature(Connection.call_blocking).parameters` =
`['self','bus_name','object_path','dbus_interface','method','signature','args','timeout','byte_arrays','kwargs']`
— **no `utf8_strings`**. `utf8_strings` is a dbus-python **0.x-era** call argument; Read's sharing
code was written against that API and presumably worked on the original OLPC. On this v0.2 image
(python 3.14 + dbus-python 1.4.0) the call is rejected unconditionally — **deterministic**, not a
flake. Per rule 12 this is reported, **not patched** (it is a source change to Read.activity).

## §6 A-226 `SocketAccessControl.LOCALHOST` — still open, now behind this crash

A-226 asked for a dig into Read's Salut `SocketAccessControl.LOCALHOST`. Source confirms A offers
the document tube at **`('127.0.0.1', port)` with `LOCALHOST`** (`readactivity.py:1094-1099`, with
the author's own `# FIXME: should ideally have the fileserver listen on a Unix socket` at 1082).
**This could not be tested empirically** because the joiner crashes at `AcceptStreamTube` (§5)
*before* any connection is attempted. Two possibilities remain, unresolved:

* if `AcceptStreamTube` would return `127.0.0.1` to B, B would dial **its own** loopback and fail
  even with the kwarg fixed → a **second, stacked** bug; or
* if Salut rewrites the address to A's real interface, the download could succeed once §5 is fixed.

A manual `AcceptStreamTube` probe (without the kwarg) to settle this needs the **tube_id**, which
needs the tubes-channel enumeration that is itself broken (§8) — so the question stays open. Flagged
for the architect: **fix §5 first, then re-test the LOCALHOST path.**

## §7 TurtleBlocks — `max_participants` is 4, not 1 (discrepancy to flag)

While closing out Read I checked TurtleBlocks to complete its row: `TurtleArtActivity.py:785` sets
**`self.max_participants = 4`** (and `activity.info` sets none). So TurtleBlocks' ShareButton is
**sensitive** and it **can** share — it is *not* blocked-by-design like Paint (`max_participants =
1`). This **contradicts** the A-226 addendum's "TurtleBlocks max_participants=1 patch proposal"
premise. TurtleBlocks remains **untested live** (next row to measure); the code says it should
offer a share button. Flagging the discrepancy rather than assuming either way.

## §8 members+tubes walk — still not captured (any activity)

Unchanged from Calculate/Memorize: the old Telepathy `Group` DBus methods (`GetMembers`,
`GetLocalPendingMembers`, …) return **`UnknownMethod`** on this build, so the member/tube list could
not be walked for Read either. The join is nonetheless confirmed **at the activity level** (B's Read
launched with the room id and reached "Receiving book…"), which is strong evidence the group join
itself worked.

## Evidence (this directory)

| File | What it shows |
|---|---|
| `n49-a-read-loaded-page1of3.png` | A: seeded book loaded, "page 1 / 3", main toolbar (no share widget) |
| `n49-a-read-share-palette-open.png` | A: share palette open (Privado / Mi Vecindario radios) |
| `n49-a-read-share-active.png` | A: after clicking Mi Vecindario — share active |
| `n49-a-read-palette-atspi-dump.txt` | A: AT-SPI dump of the open share palette (619 lines) |
| `n49-b-neighborhood-read-badge.png` | B: Neighborhood, open-book Read badge under Alpha |
| `n49-b-hover-join-palette.png` | B: hover-join palette "Read / N49 read book / Join" |
| `n49-b-join-starting-connection.png` | B: "Please wait — Starting connection…" |
| `n49-b-join-receiving-book-stuck.png` | B: "Please wait — Receiving book…" stuck at 0%, no error dialog |
| `n49-b-read-activity.log` | B: the `TypeError: unexpected keyword argument 'utf8_strings'` traceback (verbatim) |

Tooling used (all guest-side, survives on the guests' `/tmp`): `xtest-run.sh` (synthetic
`key|move|click|dclick`), `atspi-run.sh dump <pid>`, and smarty `/tmp/n49-shot.sh <a|b> <NAME>`.