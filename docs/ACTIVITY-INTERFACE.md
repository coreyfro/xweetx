# Sugar activity interface (WP-12): draft v0.1

The interface between activities and Sugar's core (shell + datastore). If a core keeps
this interface, activities work unchanged: Sugar 0.94 itself, a later Sugar, or XWEETX.

**Extracted from upstream source** (sugarlabs GitHub):
`sugar-toolkit v0.94.1`, `sugar v0.94.1`, `sugar-datastore v0.94.0`,
`sugar-toolkit-gtk3 v0.122`, `sugar v0.122`, `sugar-datastore v0.122`.
D-Bus members were pulled out automatically (Python AST for 0.122, regex for the Python 2
sources of 0.94) and then checked by hand.

## Headline findings

1. **0.122 is a strict superset of 0.94.** No 0.94 member was removed or changed its
   signature. 0.122 only *adds* members (marked **[0.12x]** below). So a core that
   implements the 0.122 interface serves both old GTK2 and new GTK3 activities.
2. **The Journal's on-disk format is the same:** datastore layout version 6 in both, with only cosmetic
   code differences. A shared `/home` Journal works across 0.94, 0.12x and XWEETX.
3. **Upstream 0.94 can't drive modern NetworkManager.** It uses NM 0.8's
   `org.freedesktop.NetworkManagerUserSettings` service and 0.8 state numbers, both
   removed in NM 0.9 (2011). The network model must be backported from Sugar 0.96 or later
   (WP-07 sub-task). This isn't part of the activity interface, but it blocks Sugar 0.94 Wi-Fi.

## 1. D-Bus services (session bus)

### `org.laptop.Shell`: implemented by the shell
| Member | Signature | Purpose |
|---|---|---|
| `ActivateActivity(s activity_id) -> b` | method | Bring a running activity to the front |
| `GetBundlePath(s bundle_id) -> s` | method | Where an installed bundle lives |
| `NotifyLaunch(s bundle_id, s activity_id)` | method | The launcher reports a starting activity (drives the "pulsing icon" launch screen) |
| `NotifyLaunchFailure(s activity_id)` | method | The launch failed |

### `org.laptop.Activity`: implemented by **each activity** (object path per activity id)
| Member | Purpose |
|---|---|
| `SetActive(b)` | Shell tells the activity whether it has focus |
| `InviteContact(s account_path, s contact_id)` | Collaboration invite (Telepathy) |
| `HandleViewSource()` | The "view source" key / frame action |
| `GetDocumentPath(...)` | Used by view-source to get the current document |

The service name is `org.laptop.Activity<activity_id>`. See `sugar/activity/activityservice.py`
(0.94) and `sugar3/activity/activityservice.py` (0.122).

### `org.laptop.SingleProcess`: implemented by single-process activity factories
| `create(a{sv} handle)` | Start a new instance inside an already running process |

### `org.laptop.Journal`: implemented by the Journal (part of the shell)
| Member | Signature | Purpose |
|---|---|---|
| `ChooseObject(i parent_xid, s what_filter) -> s chooser_id` | method | Open the "choose from Journal" dialog |
| `ChooseObjectWithFilter(i, s, s, b) -> s` | method **[0.12x]** | The same, with a MIME/activity filter |
| `ShowObject(s object_id)` | method | Open the Journal on an entry |
| `GetBundlePath(s, s) -> s` | method **[0.12x]** | |
| `LaunchBundle(s, s) -> b` | method **[0.12x]** | Launch an activity for an object |
| `ObjectChooserResponse(s chooser_id, s object_id)` | signal | Chooser result |
| `ObjectChooserCancelled(s chooser_id)` | signal | Chooser closed |

### `org.laptop.sugar.DataStore`: the datastore daemon
| Member | Signature |
|---|---|
| `create(a{sv} props, s file_path, b transfer_ownership) -> s uid` | method |
| `update(s uid, a{sv} props, s file_path, b transfer_ownership)` | method |
| `delete(s uid)` | method |
| `find(a{sv} query, as properties) -> (aa{sv} entries, u count)` | method |
| `find_ids(a{sv} query) -> as` | method **[0.12x]** |
| `get_filename(s uid) -> s` | method (a temporary copy, owned by the caller) |
| `get_properties(s uid) -> a{sv}` | method |
| `get_uniquevaluesfor(s prop, a{sv} query) -> as` | method |
| `mount(s uri, a{sv} options) -> s` / `unmount(s)` / `mounts() -> aa{sv}` | methods (legacy) |
| `Created(s)` `Updated(s)` `Deleted(s)` `Mounted(a{sv})` `Unmounted(a{sv})` `Stopped()` | signals |

### Also provided by the shell (standard, not Sugar-specific)
* `org.freedesktop.Notifications` (Notify, CloseNotification, GetCapabilities, GetServerInformation)
* Telepathy client interfaces (`Client.Handler`, `Client.Approver`, `Client.Interface.Requests`)
  for collaboration.

## 2. X11 window properties
| Property | Set by | Meaning |
|---|---|---|
| `_SUGAR_ACTIVITY_ID` | the activity's toplevel window | Ties the window to an activity instance |
| `_SUGAR_BUNDLE_ID` | the activity's toplevel window | Which bundle (icon, name) |
| `_SUGAR_WINDOW_TYPE` | toolkit | e.g. `launcher` for the launch screen |

The shell tracks windows with libwnck and reads these properties (both Sugar layers do).

## 3. Bundle format (`*.activity/activity/activity.info`, `[Activity]` section)
Keys read by the toolkit's `ActivityBundle` (both versions):
`name`, `bundle_id` (legacy alias `service_name`), `activity_version`, `exec` **or** `class`
(`class` means "run `sugar-activity <class>`"), `icon`, `mime_types`, `show_launcher`,
`single_instance`, `max_participants`, `summary`, `description`, `tags`, `license`.

**Runtime selection for side-by-side toolkits (WP-13):** an activity is a 0.94/GTK2 activity if it
imports `sugar.*` and a 0.12x/GTK3 one if it imports `sugar3.*`. `exec = sugar-activity` and
`exec = sugar-activity3` are the usual tell; check `exec` first, then fall back to scanning the
imports.

## 4. Profile and Journal on disk
* Profile root: `~/.sugar/<SUGAR_PROFILE or "default">/`.
* Journal root: `<profile>/datastore/`. Layout **version 6** (file `version`):
  * entry: `datastore/<uid[:2]>/<uid>/data` (the file) and `.../metadata/` (one file per property)
  * index: `datastore/index/` (**Xapian** database)
  * checksums: `datastore/checksums/` (+ `queue/`) for de-duplication
  * `uid` is a 36-character UUID string
* Settings: 0.94 uses **GConf** (`/desktop/sugar/...`); 0.12x uses GSettings.
  A core serving both must keep the two in step (the nick, colours, language and power settings
  that activities read).

## 5. Sugar 0.94 runtime dependencies (input to WP-07)
Measured from 0.94 imports (count ≥ 3): `gtk`/`gobject`/`glib`/`gio`/`pango` (PyGTK +
PyGObject 2), `dbus` (dbus-python), `gconf` (gnome-python GConf bindings), `telepathy`
(telepathy-python), **`hippo` (hippo-canvas, unmaintained since ~2009)**, **`wnck`
(python-wnck from gnome-python-desktop)**, `xapian` (Python 2 bindings; Buildroot has
xapian-core), `simplejson`, plus the standard library. Sizes for planning: toolkit 15k lines,
shell 32k lines, datastore 1.7k lines of Python.

## 6. Conformance tests (WP-12 part 2)

**Bundle-format half: DONE (D6, 2026-12-16).** `tools/test-activity-conformance.py`
reproduces `ActivityBundle._parse_info` (sugar-toolkit-gtk3 0.122) rule-for-rule,
proves itself with 17 built-in negative/positive controls (`--selftest`), and
passes 9/9 installed activities, 9/9 our source trees, 19/20 D11 candidates
(tamtam's repo-level template FAIL is expected). Results + porting findings:
`workshop/reports/d6-wp12-conformance-2026-12-16.md`.

**Session-bus half: still to do** (needs a live Sugar session → card lane):
1. Wait for `org.laptop.sugar.DataStore`; `create` → `get_properties` → `find` → `update` →
   `delete` round trip; check the signals fire.
2. Check `org.laptop.Shell.GetBundlePath` for each installed bundle.
3. For each reference activity: launch it, wait for a window with `_SUGAR_ACTIVITY_ID`, `SetActive`,
   close it, and check a Journal entry exists with `activity` = its bundle_id; resume it from that entry.
4. Journal chooser: `ChooseObject` → simulate a pick → check `ObjectChooserResponse`.

Must pass on the stock OLPC OS first, which proves the tests themselves are correct.
