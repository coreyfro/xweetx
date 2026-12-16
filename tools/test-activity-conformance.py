#!/usr/bin/env python3
"""D6 / WP-12: Sugar activity-bundle conformance tests.

Spec: docs/ACTIVITY-INTERFACE.md §3 (bundle format) — grounded in the real
toolkit implementation, sugar-toolkit-gtk3 0.122
src/sugar3/bundle/activitybundle.py (ActivityBundle._parse_info), whose rules
this suite reproduces check-for-check:

  hard fail (MalformedBundleException upstream):
    C1  activity/activity.info missing
    C2a bundle_id (or deprecated service_name) missing
    C2b space inside bundle_id
    C3  name missing
    C4  neither exec nor class present
    C5  activity_version not a NormalizedVersion (dot-separated integers)
    C6  max_participants not an integer
  warn upstream / flag here:
    C7  mime_types empty element or comma-separated list (upstream splits on
        ';' only — commas end up inside one bogus mime)
    C8a icon key missing (upstream logs a warning)
    C8b icon declared but no resolvable file in the bundle (shell needs one)
    C9a license missing (upstream logs a warning)
    C9b deprecated service_name / class used
    C10 unexpanded template placeholder %(name)s in a value — upstream
        ConfigParser would raise InterpolationError on get(); such files are
        build templates, not shippable bundles (e.g. tamtam's activity.info)
  image-line compatibility (BEETX v02chat: py3-only, no WebKit2, dead
        `sugar-activity` launcher — D11 findings F1/F4):
    C11 exec runtime class: sugar-activity3 -> ok; sugar-activity -> the
        image's launcher is dead (python2 shebang, no python2 runtime);
        sugar-activity-web -> web platform, out of the GTK3 image's scope
    C12 exec/class resolution inside the bundle: module + class must exist
        (AST-level, no import); class should derive from Activity (warn only)
    C13 .xo containers: activity/activity.info must sit at the zip root

Usage:
  test-activity-conformance.py [--selftest] [--json OUT] [--strict] PATH...

PATH may be a *.activity directory, a .xo file, a directory containing
either, or the bundle root itself. Exit 0 = no FAIL (warnings allowed unless
--strict), 1 = at least one FAIL, 2 = usage/selftest error.
"""

import argparse
import ast
import configparser
import io
import json
import os
import re
import shutil
import sys
import tempfile
import zipfile

LAUNCHER_OK = {"sugar-activity3"}          # the v02chat image line (py3/gtk3)
LAUNCHER_DEAD = {"sugar-activity"}         # py2 launcher; image has no python2 (F4)
LAUNCHER_WEB = {"sugar-activity-web"}      # sugar-web platform, not this image
VERSION_RE = re.compile(r"^\d+(\.\d+)*$")  # NormalizedVersion approximation
TEMPLATE_RE = re.compile(r"%\([A-Za-z_][A-Za-z0-9_]*\)[sd]")
ICON_EXTS = ("", ".svg", ".png", ".xpm", ".jpg", ".jpeg")


class Result:
    def __init__(self, name, path):
        self.name = name
        self.path = path
        self.fails = []      # hard violations
        self.warns = []      # upstream warnings / judgement flags
        self.flags = []      # image-line compatibility notices
        self.info = {}       # parsed facts (runtime class, exec, icon, ...)

    @property
    def ok(self):
        return not self.fails

    def to_dict(self):
        return {"name": self.name, "path": self.path, "ok": self.ok,
                "fails": self.fails, "warns": self.warns,
                "flags": self.flags, "info": self.info}


def _find_bundle_root(path):
    """Return the bundle root for a path, or None if not a bundle."""
    if os.path.isfile(path) and path.endswith(".xo"):
        return ("xo", path)
    if not os.path.isdir(path):
        return None
    if os.path.exists(os.path.join(path, "activity", "activity.info")):
        return ("dir", path)
    # Source-tree convention: activity.info at the repo root (upstream repos
    # ship it there; the Makefile dist step installs it under activity/).
    if os.path.exists(os.path.join(path, "activity.info")):
        return ("src", path)
    return None


def _discover(paths):
    """Expand PATH arguments into bundle roots (.xo files or *.activity dirs)."""
    out = []
    for p in paths:
        hit = _find_bundle_root(p)
        if hit:
            out.append(hit)
            continue
        if os.path.isdir(p):
            for entry in sorted(os.listdir(p)):
                full = os.path.join(p, entry)
                if entry.endswith(".xo") and os.path.isfile(full):
                    out.append(("xo", full))
                    continue
                if not os.path.isdir(full):
                    continue
                hit = _find_bundle_root(full)
                if hit:
                    out.append(hit)
                elif entry.endswith(".activity"):
                    r = Result(entry, full)
                    r.fails.append("C1: no activity/activity.info in the "
                                   ".activity directory")
                    out.append(("empty", r))
            continue
        r = Result(os.path.basename(p), p)
        r.fails.append("C1: path is not a bundle (.activity dir or .xo) "
                       "and has no activity/activity.info")
        out.append(("empty", r))
    return out


def _read_info_xo(xopath, tmpdir):
    """Extract a .xo to tmpdir for structural checks; return (root|None, err)."""
    try:
        with zipfile.ZipFile(xopath) as z:
            names = z.namelist()
            if "activity/activity.info" not in names:
                return None, ("C13: .xo has no activity/activity.info at the "
                              "zip root (entries start: %s)" % names[:3])
            z.extractall(tmpdir)
        root = tmpdir
        if os.path.exists(os.path.join(root, "activity", "activity.info")):
            return root, None
        return None, "C13: .xo extracted without activity/activity.info"
    except zipfile.BadZipFile:
        return None, "C13: .xo is not a valid zip"


def _resolve_module(bundle_root, modpath):
    """Resolve a dotted module path under the bundle root.

    Returns (kind, abs_path_or_None): kind in {module, package, missing}."""
    rel = modpath.replace(".", os.sep)
    cand_py = os.path.join(bundle_root, rel + ".py")
    if os.path.isfile(cand_py):
        return "module", cand_py
    cand_init = os.path.join(bundle_root, rel, "__init__.py")
    if os.path.isfile(cand_init):
        return "package", cand_init
    return "missing", cand_py


def _class_defined(tree_path, cls_name):
    """AST-scan a module/package-init for a class definition. Returns bases or None."""
    try:
        tree = ast.parse(open(tree_path, errors="replace").read())
    except (SyntaxError, ValueError, OSError):
        return "PARSE_ERROR"
    for node in ast.walk(tree):
        if isinstance(node, ast.ClassDef) and node.name == cls_name:
            return [ast.unparse(b) if hasattr(ast, "unparse") else getattr(b, "id", "?")
                    for b in node.bases]
    # re-exported names: scan __all__ / ImportFrom aliases is over-reach; report missing
    return None


def _icon_resolves(bundle_root, icon):
    for sub in ("", "icons", "activity"):
        base = os.path.join(bundle_root, sub, icon) if sub else os.path.join(bundle_root, icon)
        for ext in ICON_EXTS:
            if os.path.isfile(base + ext):
                return True
    return False


def check_bundle(kind, path, result):
    """Run all checks on one bundle. `result` accumulates findings."""
    tmp = None
    root = path
    if kind == "xo":
        tmp = tempfile.mkdtemp(prefix="d6-xo-")
        root, err = _read_info_xo(path, tmp)
        if err:
            result.fails.append(err)
            return
        root = root or tmp
    if kind == "empty":
        return

    info_path = (os.path.join(root, "activity.info") if kind == "src"
                 else os.path.join(root, "activity", "activity.info"))
    try:
        raw = open(info_path, errors="replace").read()
    except OSError as e:
        result.fails.append(f"C1: cannot read activity.info ({e})")
        return

    # Template placeholders: flag before parsing (upstream ConfigParser would
    # raise InterpolationError on get() for these).
    tpl = TEMPLATE_RE.findall(raw)
    if tpl:
        result.warns.append(f"C10: unexpanded template placeholder(s) "
                            f"{sorted(set(tpl))} — build template, not a "
                            f"shippable bundle (upstream get() would raise "
                            f"InterpolationError)")

    # Parse exactly like the toolkit: ConfigParser default (strict, BasicInterpolation).
    # We read raw values via RawConfigParser for structure, and separately
    # note anything the interpolating parser would choke on (covered by C10).
    cp = configparser.RawConfigParser(strict=False)
    try:
        cp.read_string(raw)
    except configparser.Error as e:
        result.fails.append(f"C1: activity.info is not parseable INI ({e})")
        return
    sec = "Activity"
    if not cp.has_section(sec):
        result.fails.append("C1: no [Activity] section")
        return

    def get(key):
        return cp.get(sec, key).strip() if cp.has_option(sec, key) else None

    # --- C2 bundle_id -------------------------------------------------------
    bundle_id = get("bundle_id")
    if bundle_id is None:
        svc = get("service_name")
        if svc is None:
            result.fails.append("C2a: no bundle_id (nor deprecated "
                                "service_name) — MalformedBundleException "
                                "upstream")
            bundle_id = "?"
        else:
            bundle_id = svc
            result.warns.append("C9b: deprecated service_name used "
                                "(upstream logs ATTENTION; migrate to "
                                "bundle_id)")
    if " " in bundle_id:
        result.fails.append("C2b: space in bundle_id — "
                            "MalformedBundleException upstream")

    # --- C3 name ------------------------------------------------------------
    name = get("name")
    if name is None:
        result.fails.append("C3: no name — MalformedBundleException upstream")
        name = result.name
    result.info["name"] = name
    result.info["bundle_id"] = bundle_id

    # --- C4 exec / class -----------------------------------------------------
    execline = get("exec")
    if execline is None:
        cls = get("class")
        if cls is None:
            result.fails.append("C4: neither exec nor class — "
                                "MalformedBundleException upstream")
            return
        execline = "sugar-activity " + cls
        result.warns.append("C9b: deprecated class= used (upstream rewrites "
                            "to 'sugar-activity <class>' and logs ATTENTION)")
    result.info["exec"] = execline

    # --- C5 activity_version --------------------------------------------------
    ver = get("activity_version")
    if ver is None:
        result.warns.append("C5: no activity_version (upstream assumes '0')")
    elif not VERSION_RE.match(ver):
        result.fails.append(f"C5: activity_version '{ver}' is not a "
                            f"NormalizedVersion (dot-separated integers) — "
                            f"MalformedBundleException upstream")
    result.info["activity_version"] = ver or "0"

    # --- C6 max_participants ---------------------------------------------------
    mp = get("max_participants")
    if mp is not None:
        try:
            int(mp)
        except ValueError:
            result.fails.append(f"C6: max_participants '{mp}' not an integer "
                                f"— MalformedBundleException upstream")

    # --- C7 mime_types ---------------------------------------------------------
    mime = get("mime_types")
    if mime is not None:
        cleaned = mime.strip(";")
        parts = [m.strip() for m in cleaned.split(";")]
        result.info["mime_types"] = parts
        bad = [p for p in parts if not p or "," in p]
        if bad:
            result.warns.append(f"C7: mime_types {bad} — upstream splits on "
                                f"';' only; comma-lists become one bogus mime")

    # --- C8 icon ----------------------------------------------------------------
    icon = get("icon")
    if icon is None:
        result.warns.append("C8a: no icon key (upstream logs a warning)")
    elif not _icon_resolves(root, icon):
        result.fails.append(f"C8b: icon '{icon}' does not resolve to a file "
                            f"in the bundle (checked root, icons/, activity/ "
                            f"with common extensions)")
    result.info["icon"] = icon

    # --- C9a license -------------------------------------------------------------
    if get("license") is None:
        result.warns.append("C9a: no license key (upstream logs a warning)")

    # --- C11/C12 runtime class + exec resolution --------------------------------
    tokens = execline.split()
    launcher = tokens[0]
    rest = tokens[1:]
    result.info["launcher"] = launcher
    if launcher in LAUNCHER_OK:
        runtime = "0.12x/GTK3-py3"
    elif launcher in LAUNCHER_DEAD:
        runtime = "0.94/GTK2-py2"
        result.flags.append("C11: exec uses 'sugar-activity' — dead launcher "
                            "on the v02chat image line (python2 shebang, no "
                            "python2 runtime; D11 F4)")
    elif launcher in LAUNCHER_WEB:
        runtime = "sugar-web"
        result.flags.append("C11: exec uses 'sugar-activity-web' — web "
                            "platform, outside the GTK3 image's scope (D11 F1)")
    else:
        runtime = f"unknown({launcher})"
        result.warns.append(f"C11: unknown launcher '{launcher}'")
    result.info["runtime"] = runtime

    # import-scan cross-check (ACTIVITY-INTERFACE.md §3: exec first, imports
    # as the tell)
    imports3 = imports2 = 0
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in (".git", "po", ".po")]
        for fn in filenames:
            if fn.endswith(".py"):
                try:
                    t = open(os.path.join(dirpath, fn), errors="replace").read()
                except OSError:
                    continue
                if re.search(r"^\s*(from|import) sugar3\b", t, re.M):
                    imports3 += 1
                elif re.search(r"^\s*(from|import) sugar\b", t, re.M):
                    imports2 += 1
    result.info["import_files_sugar3"] = imports3
    result.info["import_files_sugar"] = imports2
    if runtime == "0.94/GTK2-py2" and imports3 > imports2:
        result.warns.append("C11: exec says py2 but sugar3 imports outnumber "
                            "sugar imports — check the runtime claim")

    # exec resolution (C12): '<module path>.<Class>' after the launcher, flags ok
    if rest:
        target = rest[0]
        if "." not in target:
            result.warns.append(f"C12: exec argument '{target}' has no "
                                f"module.Class form — manual review")
        else:
            modpath, _, clsname = target.rpartition(".")
            k, mpath = _resolve_module(root, modpath)
            if k == "missing":
                result.fails.append(f"C12: exec module '{modpath}' not found "
                                    f"in the bundle (tried {modpath}.py and "
                                    f"{modpath}/__init__.py)")
            else:
                bases = _class_defined(mpath, clsname)
                if bases == "PARSE_ERROR":
                    result.warns.append(f"C12: cannot parse {mpath} (py2 "
                                        f"syntax?) — class check skipped")
                elif bases is None:
                    result.fails.append(f"C12: class '{clsname}' not defined "
                                        f"in {os.path.relpath(mpath, root)}")
                elif not any("Activity" in b for b in bases):
                    result.warns.append(f"C12: class '{clsname}' bases "
                                        f"{bases} — no Activity base found "
                                        f"(factory/SingleProcess?)")
                result.info["exec_class"] = f"{modpath}.{clsname}"
    if tmp:
        shutil.rmtree(tmp, ignore_errors=True)


def check_path(kind, path):
    name = os.path.basename(path)
    if kind == "dir":
        name = os.path.basename(path)
    r = Result(name, path)
    check_bundle(kind, path, r)
    return r


# --------------------------------------------------------------------------- selftest

def _mk_bundle(root, info_text, files=None, subdir="activity"):
    os.makedirs(os.path.join(root, subdir), exist_ok=True)
    with open(os.path.join(root, subdir, "activity.info"), "w") as f:
        f.write(info_text)
    for rel, content in (files or {}).items():
        p = os.path.join(root, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w") as f:
            f.write(content)


GOOD_INFO = """[Activity]
name = Good
bundle_id = org.laptop.Good
exec = sugar-activity3 good.GoodActivity
activity_version = 3
icon = good
summary = A good bundle
license = GPLv2+
"""

GOOD_FILES = {
    "good.py": "from sugar3.activity.activity import Activity\n"
               "class GoodActivity(Activity):\n    pass\n",
    "good.svg": "<svg/>",
}


def selftest():
    """Build deliberately-broken bundles; assert the suite flags each one."""
    tmp = tempfile.mkdtemp(prefix="d6-selftest-")
    cases = []  # (label, setup_fn, expect_fail_substring, expect_warn_substring)

    def case_no_info(label):
        d = os.path.join(tmp, label + ".activity")
        os.makedirs(os.path.join(d, "activity"), exist_ok=True)
        return d
    cases.append(("no-info", lambda: case_no_info("no-info"), "C1", None))

    def mk(label, info, files=None):
        d = os.path.join(tmp, label + ".activity")
        _mk_bundle(d, info, files if files is not None else GOOD_FILES)
        return d
    cases.append(("no-bundle-id",
                  lambda: mk("no-bundle-id", GOOD_INFO.replace("bundle_id = org.laptop.Good\n", "")),
                  "C2a", None))
    cases.append(("space-bundle-id",
                  lambda: mk("space-bundle-id", GOOD_INFO.replace("org.laptop.Good", "org.laptop.Good Bad")),
                  "C2b", None))
    cases.append(("no-name",
                  lambda: mk("no-name", GOOD_INFO.replace("name = Good\n", "")),
                  "C3", None))
    noexec = GOOD_INFO.replace("exec = sugar-activity3 good.GoodActivity\n", "")
    cases.append(("no-exec-class", lambda: mk("no-exec-class", noexec), "C4", None))
    cases.append(("bad-version",
                  lambda: mk("bad-version", GOOD_INFO.replace("activity_version = 3", "activity_version = abc")),
                  "C5", None))
    cases.append(("bad-max-participants",
                  lambda: mk("bad-max-people", GOOD_INFO + "max_participants = x\n"),
                  "C6", None))
    cases.append(("icon-unresolved",
                  lambda: mk("icon-unresolved", GOOD_INFO,
                             {"good.py": GOOD_FILES["good.py"]}),  # no good.svg
                  "C8b", None))
    cases.append(("exec-module-missing",
                  lambda: mk("exec-module-missing", GOOD_INFO,
                             {"good.svg": GOOD_FILES["good.svg"]}),
                  "C12", None))
    cases.append(("exec-class-missing",
                  lambda: mk("exec-class-missing", GOOD_INFO,
                             {"good.py": "x = 1\n", "good.svg": "<svg/>"}),
                  "C12", None))
    cases.append(("template-placeholder",
                  lambda: mk("template-placeholder",
                             GOOD_INFO.replace("org.laptop.Good", "%(bundle_name)s")),
                  None, "C10"))
    cases.append(("deprecated-service-name",
                  lambda: mk("deprecated-service-name",
                             GOOD_INFO.replace("bundle_id = org.laptop.Good",
                                               "service_name = org.laptop.Good")),
                  None, "C9b"))
    cases.append(("deprecated-class",
                  lambda: mk("deprecated-class",
                             GOOD_INFO.replace("exec = sugar-activity3 good.GoodActivity",
                                               "class = good.GoodActivity")),
                  None, "C9b"))
    cases.append(("dead-launcher-flag",
                  lambda: mk("dead-launcher-flag",
                             GOOD_INFO.replace("sugar-activity3", "sugar-activity")),
                  None, None))  # expectation checked below via flags

    failures = 0
    for label, setup, want_fail, want_warn in cases:
        d = setup()
        r = check_path("dir", d)
        errs = []
        if want_fail and not any(want_fail in f for f in r.fails):
            errs.append(f"expected fail {want_fail}, got {r.fails}")
        if want_warn and not any(want_warn in w for w in r.warns):
            errs.append(f"expected warn {want_warn}, got {r.warns}")
        if label == "dead-launcher-flag" and not any("C11" in f for f in r.flags):
            errs.append(f"expected C11 flag, got {r.flags}")
        if label == "no-info" and not r.fails:
            errs.append("expected fail for missing info")
        status = "ok" if not errs else "SELFTEST-FAIL: " + "; ".join(errs)
        if errs:
            failures += 1
        print(f"  selftest {label:24} {status}")

    # a good bundle must pass clean (no fails)
    gd = mk("good-control", GOOD_INFO)
    r = check_path("dir", gd)
    if not r.ok:
        print(f"  selftest good-control         SELFTEST-FAIL: {r.fails}")
        failures += 1
    else:
        print("  selftest good-control         ok (passes clean)")

    # .xo container: good bundle zipped must pass; zip without activity/ must fail
    xo_good = os.path.join(tmp, "Good.xo")
    with zipfile.ZipFile(xo_good, "w") as z:
        for dirpath, _, filenames in os.walk(gd):
            for fn in filenames:
                full = os.path.join(dirpath, fn)
                z.write(full, os.path.relpath(full, gd))
    r = check_path("xo", xo_good)
    if not r.ok:
        print(f"  selftest xo-good              SELFTEST-FAIL: {r.fails}")
        failures += 1
    else:
        print("  selftest xo-good              ok (passes clean)")
    xo_bad = os.path.join(tmp, "Bad.xo")
    with zipfile.ZipFile(xo_bad, "w") as z:
        z.writestr("readme.txt", "nothing here")
    r = check_path("xo", xo_bad)
    if not any("C13" in f for f in r.fails):
        print(f"  selftest xo-bad               SELFTEST-FAIL: expected C13, got {r.fails}")
        failures += 1
    else:
        print("  selftest xo-bad               ok (C13 flagged)")

    shutil.rmtree(tmp, ignore_errors=True)
    print(f"selftest: {'ALL PASS' if failures == 0 else str(failures) + ' CASE(S) FAILED'}")
    return 1 if failures else 0


def main():
    ap = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    ap.add_argument("paths", nargs="*", help="bundle dirs, .xo files, or roots containing them")
    ap.add_argument("--selftest", action="store_true", help="run the built-in negative controls and exit")
    ap.add_argument("--json", metavar="OUT", help="write results as JSON")
    ap.add_argument("--strict", action="store_true", help="warnings count as failures")
    args = ap.parse_args()

    if args.selftest:
        sys.exit(selftest())
    if not args.paths:
        ap.error("no PATH given (or use --selftest)")

    bundles = _discover(args.paths)
    results = []
    for k, p in bundles:
        if k == "empty":
            results.append(p)
        else:
            results.append(check_path(k, p))

    npass = sum(1 for r in results if r.ok and not (args.strict and r.warns))
    nwarn = sum(1 for r in results if r.warns)
    nfail = sum(1 for r in results if not r.ok or (args.strict and r.warns))
    for r in results:
        strict_fail = args.strict and bool(r.warns)
        tag = "PASS" if (r.ok and not strict_fail) else ("FAIL" if (not r.ok or strict_fail) else "WARN")
        line = f"{tag:4} {r.name}"
        if r.fails:
            line += "\n     FAIL: " + "\n     FAIL: ".join(r.fails)
        if r.warns:
            line += "\n     warn: " + "; ".join(r.warns)
        if r.flags:
            line += "\n     flag: " + "; ".join(r.flags)
        print(line)
    print(f"\n{len(results)} bundles: {npass} pass, {nwarn} with warnings, "
          f"{sum(1 for r in results if not r.ok)} failed")

    if args.json:
        with open(args.json, "w") as f:
            json.dump([r.to_dict() for r in results], f, indent=1)
        print(f"json: {args.json}")

    sys.exit(1 if nfail else 0)


if __name__ == "__main__":
    main()
