# Activity-interface conformance tests (WP-12 part 2)

Tests for the interface in `docs/ACTIVITY-INTERFACE.md`. A core that passes them can host old and
new Sugar activities: Sugar 0.96 (XWEETX v1), a later Sugar, or a future native XWEETX core.

## `datastore_conformance.py`: the Journal service (`org.laptop.sugar.DataStore`)

19 checks: service on the bus; `create` with and without a file (uid shape, `Created` signal,
properties round trip, `transfer_ownership=False` keeps the source, `get_filename` returns a copy);
`update` + `Updated`; `find` by property and full-text (Xapian); `find_ids` (0.12x superset,
reported, not required); `get_uniquevaluesfor`; `mounts` (legacy); on-disk **layout version 6**
(`datastore/<uid[:2]>/<uid>/{data,metadata/}`); `delete` + `Deleted`, and an error afterwards.

Runs on **Python 2** (Sugar 0.96: dbus-python + static `gobject`) and **Python 3** (Sugar 0.12x:
dbus-python + `gi`), against whatever datastore is on the session bus:

```sh
python datastore_conformance.py --profile-dir ~/.sugar/default
```

### Results
| Date | Target | Result |
|---|---|---|
| 2026-11-08 | Sugar **0.122** reference datastore (Python 3.12, Xapian 1.4.22), container | **19/19 PASS**; negative run without a datastore: FAIL, exit 1 |
| 2026-11-08 | Python 2.7.18 compile check of the suite | OK (runs unchanged on 0.96) |
| pending | Sugar **0.96** on the XOs (our build, Python 2.7) | after WP-07 step 4 |

### Reference run (developer machine)
`run-reference.sh DS_RUN_DIR` starts a private session bus and a throwaway profile, runs a
reference 0.12x datastore and the suite, then cleans up. `DS_RUN_DIR` contains:
* `lib/carquinyol/` from `sugar-datastore` 0.122 `src/`, with `metadatareader.c` compiled as a
  Python extension (`gcc -shared -fPIC -I/usr/include/python3.X metadatareader.c -o metadatareader$EXT_SUFFIX`);
* `lib/sugar3/{__init__,env,mime,logger}.py` from `sugar-toolkit-gtk3` 0.122;
* `bin/datastore-service` from `sugar-datastore` 0.122.

Needs `dbus-daemon`, `python3-dbus`, `python3-gi`, `gir1.2-gdkpixbuf-2.0`, `python3-xapian`, `python3-decorator`.
`run-reference.sh DS_RUN_DIR --no-service` is the negative check: it must fail.

## Still to add
* Shell interface (`org.laptop.Shell`): `GetBundlePath`, `ActivateActivity`, `NotifyLaunch*`.
* Activities: launch the reference set, check `_SUGAR_ACTIVITY_ID`/`_SUGAR_BUNDLE_ID` windows,
  save and resume through the Journal.
* Journal object chooser (`ChooseObject` → `ObjectChooserResponse`).
These need a running shell, so they follow the first Sugar 0.96 boot (QEMU or hardware).
