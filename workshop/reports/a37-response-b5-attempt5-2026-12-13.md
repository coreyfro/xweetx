# A-37 response + B5 attempt 5 — 2026-12-13 (cron-1530 run)

## What this run did

Pulled `1f2e9dd..5325c15` (architect: A-37 note + STATUS v0.2-preview results). Acked A-37,
landed its three approved fixes as patches, root-caused B5's attempt-4 failure, fixed it, and
restarted the build (attempt 5). Mailbox quiet throughout (check-mailbox 43, exit 1).

## A-37 — three approved fixes (each its own patch + commit, per the note)

### Fix 1 — Read: `sugar3/network.py` (commit a809442)

`package/sugar-toolkit-gtk3/0006-network-import-SimpleHTTPRequestHandler-from-http-server.patch`

- Line 30 was `from http.server import SimpleHTTPServer` — a Python 2 name; on py3 it is an
  ImportError at `import sugar3.network`, which is Read's launch failure on the v0.2 card.
  Fixed to import `SimpleHTTPRequestHandler` directly; the two use sites (handler base class,
  `__init__` call) updated to the class name.
- **Runtime proof on the v0.2 target's own python3.14.5** (qemu-i386 pentium2, target sysroot):
  - unpatched tree: `ImportError: cannot import name 'SimpleHTTPServer' from 'http.server'`
    (exact reproduction of the card bug);
  - patched copy: `IMPORT OK: SimpleHTTPRequestHandler`
    (`ChunkedGlibHTTPRequestHandler.__mro__[1]` = SimpleHTTPRequestHandler).
- **Audit the rest of the file, as A-37 asked** (SocketServer, urllib2, ...):
  - No `SocketServer`/`urllib2`/`BaseHTTPServer` imports; `socketserver`, `urllib.request`,
    `urllib.parse` are used with py3 names.
  - `urllib.parse.splittype/splithost/splitquery/splitattr` (DownloadFile.start, filename-suffix
    guess): deprecated since 3.3 but **still present in 3.14** (checked empirically on target) —
    not a failure. Left alone to keep the patch minimal; noted as upstream-cleanup candidates
    (`urllib.parse.urlsplit().path` is the equivalent).
  - `threading.currentThread()` (x3): deprecated alias, **still present in 3.14**; left alone,
    same reason.
  - Only `sugar-activity-read` imports `sugar3.network` today (grep over the v0.2 build tree).

### Fix 2 — Terminal close: `/proc/<pid>/environ` guard (commit f9a1113)

`package/sugar-activity-terminal/0001-terminal-guard-the-proc-environ-read-when-saving-tabs.patch`

- `_save_tab_state` (runs on close) reads the shell child's `/proc/<pid>/environ` and
  `/proc/<pid>/cwd`. A non-dumpable VTE child makes both raise (PermissionError); a child that
  exited between the `isfile` check and the read raises FileNotFoundError. The exception killed
  the close handler — the v0.2 sweep's "Terminal opens but won't close".
- Fix per A-37: `try/except OSError`, fall back to no saved environment (`environment = []`,
  `cwd = '~'`) — the same fallback the killed-terminal branch already uses. py_compiles on the
  target python3.14.

### Fix 3 — D9 Journal title-edit (commit a726cc2)

`patches/global/sugar3/0005-Journal-title-edit-reversible-and-dblclick-activates.patch`

- The D9 draft (was `patches/upstream-drafts/0003-...`) applied as a sugar3 global patch
  (BR2_GLOBAL_PATCH_DIR), dry-run clean against the sugar3-0.122 tree **with 0001-0004 already
  applied** (no file overlap: journalactivity.py/listview.py vs main.py/brightness.py/sugar.in/
  model/network.py).
- The upstream-drafts copy stays as the upstream-send candidate (owner sends, never the agent);
  its header now records the A-37 approval and points at the build copy.
- D3's `0002` KeyDialog draft: **not applied**, still waiting for the C7 capture (per A-37).

### Build order (per A-37)

B5 finishes first; then ONE v02 rebuild with these three fixes plus Write (if B5 green). No card
is written until that build is green; the owner writes it. The three patches are committed and
verified; they ride the next v02 rebuild. (They also land in the running v02write experiment for
free, since the toolkit/sugar3/terminal packages build later in that same tree — harmless: all
three are verified, and the write-stack probe will exercise the fixed toolkit.)

## A-37 question — where does the v0.2 release string live?

**It does not exist.** Repo-wide grep (`board/`, `scripts/`, `package/`, `configs/`, whole tree)
finds nothing that creates `/etc/beetx-release` — no overlay, no recipe, no script. Confirmed on
the card: `ls /etc/beetx-release` → No such file or directory (the owner's "came back empty" was
a missing file). Version identity today = SD image filename (`beetx-v02pre-xo1.img`) + the
`SHA256SUMS` beside it. Adding a release file to the image is an image change (architect's call,
rule 12): `[?]` — if wanted, say the word and it rides the next v02 rebuild (one overlay file +
a version string source; the image sha itself is already the strongest identifier).

## B5 — attempt 4 failure, root cause, fix (commits c3b6414 + recipe notes)

**Attempt 4 died 14:57** (log `~/Build/Apps/build-logs/v02write-attempt4-20261213.log` on
smarty), fourth distinct wall of the B5 chain (1: recipe fetch/config, 2: libtoolize/
ACLOCAL_AMFLAGS — 80d3ca2, 3: boost header-only — 507f11b, 4: this):

```
goffice/gtk/go-combo-box.c:176:13: error: assignment to 'GObject *' from incompatible
pointer type 'GtkWidget *' [-Wincompatible-pointer-types]
  176 |  pdc = g_object_ref (combo_box->priv->popdown_container);
```

Root cause (verified, not remembered):

- glib >= 2.76 defines `#define g_object_ref(Obj) ((glib_typeof (Obj)) (g_object_ref) (Obj))`
  — present in our sysroot (`gobject.h:533`, checked on smarty). So `g_object_ref` now returns
  the ARGUMENT's type, not `gpointer`.
- `popdown_container` is `GtkWidget*` (go-combo-box.c:43), `pdc` is `GObject*` (line 161). In C
  there is no implicit upcast; GCC 14 (buildroot 2026.02 default) makes
  `-Wincompatible-pointer-types` a hard error. Old bundled goffice predates the macro.

Fix: `g_object_ref (G_OBJECT (combo_box->priv->popdown_container))` — the cast the code always
meant; same pointer value, zero runtime change. Scope check:

- Only such site in goffice-bits: the other `= g_object_ref(...)` (goffice-gtk.c:188) refs
  `GdkPixbuf*` into `GdkPixbuf*` (types match; that file compiled clean before the failure).
- `goffice-bits2`'s copy of go-combo-box.c does not contain the line at all (the two copies
  differ; verified on smarty).
- Patch applies against the pristine tarball (build-tree file `cmp`-identical to the tarball
  member; dry-run clean).

Recorded per A-31's standing rule (build-compat fix inside an approved item; nothing
user-visible). Recipe notes added to `package/abiword/abiword.mk` alongside the attempt-2/3
notes.

**Attempt 5** (15:59, tmux v02write-r5) **cleared goffice** — `CCLD libgoffice.la` succeeded, so
the G_OBJECT fix is confirmed — then died one layer deeper, in AbiWord's own C++ (fifth wall):

```
ut_jpeg.cpp:105:16: error: invalid conversion from 'int' to 'boolean' [-fpermissive]
  105 |         return 1; // boolean is a libjpeg type that is an int.
```

Root cause (reproduced both ways on the target toolchain, not remembered):

- `_jpegFillInputBuffer` returns libjpeg's `boolean`. `jmorecfg.h` types it `typedef int` only in
  the C branch; under C++ (FALSE/TRUE not already predefined — the case here, since ut_jpeg.cpp
  includes jpeglib.h before glib.h) it is `typedef enum { FALSE = 0, TRUE = 1 } boolean`. An
  int -> enum conversion is invalid in C++, so the bare literal `1` fails. The source comment
  ("boolean is ... an int") was written for the C branch.
- The obvious `return TRUE;` is **also** wrong: by line 105 glib.h has been included (via
  ut_bytebuf.h -> libgsf) and defines `TRUE` as the macro `(!FALSE)`, i.e. a C++ `bool` —
  "cannot convert 'bool' to 'boolean'" (verified by compiling).

Fix: `return static_cast<boolean>(1);` (package patch 0002) — an explicit conversion valid
whichever branch typed `boolean` (enum or int) and regardless of what `TRUE` expands to in the TU.
Same cast idiom the file already uses for its `jpeg_read_header` calls (lines 164/192). Single
return path in the function; no other boolean-function int-literal returns in the file. **Object
compiles clean under the v02write cross toolchain** (`make ut_jpeg.lo` -> RC 0, `.libs/ut_jpeg.o`
built; only a pre-existing unused-variable warning remains). Recorded per A-31.

**Attempt 6**: started 16:10 PST, tmux `v02write-r6` on smarty, `DEDICATED=1` (57 GB available,
model off), RESUME (no FRESH — attempt 4/5's artifacts up to abiword are intact; `abiword-dirclean`
first so Buildroot re-extracts and applies patches 0001+0002 itself — a clean end-to-end
verification rather than trusting the manual edit). Log:
`~/Build/Apps/build-logs/v02write-attempt6-20261213.log`. Expected path: re-extract → apply
0001+0002 → POST_EXTRACT hooks → autoreconf → configure → goffice-bits → AbiWord C++ (past
ut_jpeg) → Write activity → probes. Next run: boundary glance; if green, report B5 green and prep
the v02 rebuild per A-37's order.

## Card state (read-only this run; no card changes — the owner is using it)

- No lock held: cron-1430's expired (~15:55). Not ours to release; auto-expired clean.
- Owner active: Sugar session up, TurtleArt running (pid 7223), uptime 1h. Leave the session alone.
- **Leftovers from the interrupted 14:30 C7 run** (that run ended mid-join; its status was never
  updated): `dbus-monitor --system interface='org.freedesktop.NetworkManager.SecretAgent'` still
  running (pid 446, root) and `/tmp/sa.log` (368 B, mode 600) never shredded. Next card run,
  under lock: kill the monitor, analyze-or-shred the capture per A-26, then redo the Wi-Fi join
  cleanly. (The capture predates any Connect — robot-ap was still up but the join never ran.)
- robot-ap is DOWN: the 14:30 run's A-14 revert fuse fired as designed (~14:52); wlan0 clean
  (disconnected, managed). Re-upping it for the join redo needs the A-14 fuse discipline again.
- Camera references stale per A-36 (owner reframed/refocused; retake the reference set before any
  boot-to-home timing).

## Next actions (instruction 43 lanes, computed)

1. BUILD: poll attempt 6 (boundary glances only); on green → report + prep the single v02 rebuild
   (three fixes + Write) per A-37; on red → root-cause per A-31, attempt 7 only if a clean fix exists.
2. CARD (after B5 or if the build lane waits): owner-aware card run under a 40-min lock —
   leftovers cleanup (dbus-monitor + sa.log), C7 Wi-Fi join redo with A-26 capture (settles D3),
   Memorize-speaks evidence (ALSA/pactl/aplay or espeak PLAYING), boot-to-home on camera with a
   fresh reference set.
3. DESK while builds run: remaining instruction-43 desk items (D4 XO-4 groundwork, D5 WP-19
   hardening numbers, D6 conformance tests, D7 XIOX) — top-first if nothing above blocks.