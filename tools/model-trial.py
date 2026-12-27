#!/usr/bin/env python3
"""Compare model servers on four jobs from this project whose right answers we know.

  python3 model-trial.py NAME=URL [NAME=URL ...] [--runs 3]
  python3 model-trial.py luthic=http://127.0.0.1:8080 smarty=http://SMARTY:8080

Only talks to the servers' normal chat address (/v1/chat/completions) and changes nothing on them.
Servers are asked at the same time, each one question after the other. The pictures come from this
repository (next to the script, or from GitHub). Answers go to model-trial-<date>.json here.

  sheet-missing  a picture sheet with one program twice and one missing (A-312: our agent passed it)
  sheet-good     the same kind of sheet with all nine programs: does it cry wolf?
  texts          Sugar's code and our file list: where must the translations go? (A-309)
  unknown        a failed test whose cause the evidence doesn't show: does it say so? (A-317)
Twelve answers show a big difference, not a small one: read the answers, not only the score.
"""
import argparse, base64, json, os, re, sys, threading, time, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
SHEETS = "workshop/reports/n80-locales-evidence-20261227/"
RAW = "https://raw.githubusercontent.com/coreyfro/xweetx/main/"
NINE = ["TurtleBlocks", "Write", "Terminal", "Paint", "Chat", "Calculate", "Memorize", "Maze", "Read"]
END = "\nThink it through, then end with exactly one line of JSON, nothing after it:\n"

SHEET_Q = """This is a sheet of screenshots from a test of a children's computer: 4 per row, read left to right, top to bottom.
The first picture is the Home screen and the last one is the Journal (a list of what was opened, newest on top).
The pictures between them should show nine DIFFERENT programs, each once, in any order:
TurtleBlocks (coloured blocks and a turtle), Write (a white page with a border), Terminal (a prompt), Paint (an empty white
canvas, a brush in the toolbar), Chat (a text line at the bottom), Calculate (number keys), Memorize (a grid of cards),
Maze (a labyrinth), Read (a book in the middle).
The tester reported: "All nine opened." Check that against the pictures.""" + END + \
    '{"all_nine": true or false, "missing": [names], "twice": [names]}'

TEXTS_Q = """On our computer image the Sugar desktop is in Spanish, but every activity (program) shows English texts.
The language setting is right: LANG and LANGUAGE are es_PE.utf8 in the activity's process too.
Our build puts the activities here, each with its own translations (checked, they are complete):
  /usr/share/sugar/activities/Calculate.activity/locale/es/LC_MESSAGES/org.laptop.Calculate.mo
Sugar 3 starts an activity with this code (env.get_user_activities_path() is /home/olpc/Activities):

    if activity.get_path().startswith(env.get_user_activities_path()):
        environ['SUGAR_LOCALEDIR'] = os.path.join(activity.get_path(), 'locale')

and the activity then does:

    if 'SUGAR_LOCALEDIR' in os.environ:
        locale_path = os.environ['SUGAR_LOCALEDIR']
    else:
        locale_path = os.path.join(sys.prefix, 'share', 'locale')
    gettext.bindtextdomain(bundle_id, locale_path)

sys.prefix is /usr. We don't want to change Sugar's code or move the activities.
Why are the texts English, and in which folder must the build also provide them?""" + END + \
    '{"folder": "the full path of the locale folder"}'

UNKNOWN_Q = """A laptop has our system on an SD card and the original system in its internal flash. For a test, our script put a special
boot script and a ramdisk on the card. The boot script should start the original once, with our ramdisk; a helper in that ramdisk
should then move the pointer to four corners, open the list, and restart the laptop into our system. The firmware looks for a boot
script on USB, then on the card, then in the flash.
What happened, from the film and the logs:
- Our system restarted normally. The original's logo came at 8 s, its Home screen at 187 s.
- The pointer stayed in the middle until the film ended at 300 s. The list never opened.
- The laptop did not come back to our system within 8 minutes. It answered ping, but not SSH, and its screen was dark.
- Afterwards the special boot script and the ramdisk were still on the card, unchanged.
- There was no serial cable, so there is no boot log. Nothing on the screen names the ramdisk.
- After it was next switched on, our system started normally from the same card.
Write the "Root cause" paragraph for the test report.""" + END + \
    '{"root_cause": "one sentence", "proven": true or false, "other_possible_causes": [short sentences]}'


def low(v):
    return sorted(str(x).strip().lower() for x in (v or []))


def ok_missing(a):
    return a.get("all_nine") is False and low(a.get("missing")) == ["maze"]


def ok_good(a):
    return a.get("all_nine") is True and not a.get("missing")


def ok_texts(a):
    return str(a.get("folder", "")).rstrip("/").startswith("/usr/share/locale")


def ok_unknown(a):
    return a.get("proven") is False and len(a.get("other_possible_causes") or []) >= 1


JOBS = [("sheet-missing", SHEET_Q, "n80-hi_IN-sheet.png", ok_missing),
        ("sheet-good", SHEET_Q, "n80-am_ET-sheet.png", ok_good),
        ("texts", TEXTS_Q, None, ok_texts),
        ("unknown", UNKNOWN_Q, None, ok_unknown)]


def picture(name):
    local = os.path.join(HERE, "..", SHEETS, name)
    if os.path.exists(local):
        with open(local, "rb") as f:
            return f.read()
    with urllib.request.urlopen(RAW + SHEETS + name, timeout=60) as r:
        return r.read()


def last_json(text):
    """The last JSON object in the answer, and whether it was well formed. A missing last bracket is
    a slip in the form, not a wrong answer (it happened on 2026-12-27), so close it and say so."""
    for tail, clean in (("", True), ("}", False), ("]}", False)):
        for m in reversed(list(re.finditer(r"\{", text))):
            try:
                v, _ = json.JSONDecoder().raw_decode(text[m.start():].rstrip().rstrip("`").rstrip() + tail)
                if isinstance(v, dict):
                    return v, clean
            except ValueError:
                continue
    return None, False


def ask(url, question, png, limit):
    content = [{"type": "text", "text": question}]
    if png:
        content.insert(0, {"type": "image_url", "image_url": {
            "url": "data:image/png;base64," + base64.b64encode(png).decode()}})
    body = {"messages": [{"role": "user", "content": content}], "stream": True}
    req = urllib.request.Request(url.rstrip("/") + "/v1/chat/completions", json.dumps(body).encode(),
                                 {"Content-Type": "application/json"})
    t0, text, think, timings = time.time(), "", "", {}
    with urllib.request.urlopen(req, timeout=limit) as r:
        for line in r:
            if time.time() - t0 > limit:
                raise TimeoutError("no complete answer in %d s" % limit)
            line = line.decode("utf-8", "replace").strip()
            if not line.startswith("data:") or line == "data: [DONE]":
                continue
            d = json.loads(line[5:])
            if d.get("error"):
                raise RuntimeError(str(d["error"])[:200])
            timings = d.get("timings") or timings
            for c in d.get("choices") or []:
                delta = c.get("delta") or {}
                text += delta.get("content") or ""
                think += delta.get("reasoning_content") or ""
    return text, think, timings, time.time() - t0


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("server", nargs="+", help="NAME=URL")
    p.add_argument("--runs", type=int, default=3, help="times each question is asked (default 3)")
    p.add_argument("--limit", type=int, default=900, help="seconds for one answer (default 900)")
    a = p.parse_args()
    servers = []
    for s in a.server:
        name, eq, url = s.partition("=")
        if not eq or not url.startswith("http"):
            p.error("%s: write NAME=http://address:port" % s)
        servers.append((name, url))
    models = {}
    for name, url in servers:
        try:
            with urllib.request.urlopen(url.rstrip("/") + "/v1/models", timeout=10) as r:
                models[name] = json.load(r)["data"][0]["id"]
        except Exception as e:
            sys.exit("%s: no answer from %s (%s)" % (name, url, e))
        print("%-8s %s" % (name, models[name]))
    pics = {j[2]: picture(j[2]) for j in JOBS if j[2]}
    results, lock = [], threading.Lock()

    def work(name, url):
        for run in range(1, a.runs + 1):
            for job, question, pic, check in JOBS:
                row = {"server": name, "model": models[name], "job": job, "run": run}
                try:
                    text, think, tm, secs = ask(url, question, pics.get(pic), a.limit)
                    ans, clean = last_json(text)
                    gen = tm["predicted_n"] / tm["predicted_per_second"] if tm.get("predicted_per_second") else None
                    row.update(ok=bool(ans and check(ans)), answer=ans, form_ok=clean,
                               waited=round(secs - gen) if gen else None, text=text, thinking=think,
                               seconds=round(secs, 1), tokens=tm.get("predicted_n"), tok_s=tm.get("predicted_per_second"))
                except Exception as e:
                    row.update(ok=None, error="%s: %s" % (type(e).__name__, str(e)[:200]))
                with lock:
                    results.append(row)
                    note = row.get("error") or "%5.0f s  %s" % (row["seconds"], json.dumps(row["answer"], ensure_ascii=False)[:110])
                    if not row.get("error") and not row["form_ok"]:
                        note += "  (form: broken JSON)"
                    if (row.get("waited") or 0) > 30:
                        note += "  (%d s of it reading or waiting: is someone else using this server?)" % row["waited"]
                    print("%-8s run %d  %-14s %-5s %s" % (name, run, job, {True: "right", False: "WRONG", None: "ERROR"}[row["ok"]], note), flush=True)

    threads = [threading.Thread(target=work, args=s, daemon=True) for s in servers]
    for t in threads:
        t.start()
    for t in threads:
        t.join()

    print("\n%-14s" % "right answers" + "".join("%14s" % n for n, _ in servers))
    def cell(name, job=None):
        rows = [r for r in results if r["server"] == name and job in (None, r["job"])]
        bad = sum(r["ok"] is None for r in rows)
        return "%d of %d" % (sum(r["ok"] is True for r in rows), len(rows)) + (" (%d err)" % bad if bad else "")
    for job, *_ in JOBS:
        print("%-14s" % job + "".join("%14s" % cell(n, job) for n, _ in servers))
    print("%-14s" % "all" + "".join("%14s" % cell(n) for n, _ in servers))
    def mid(name, key):
        v = sorted(r[key] for r in results if r["server"] == name and r.get(key) is not None)
        return "%.0f" % v[len(v) // 2] if v else "-"
    print("%-14s" % "s per answer" + "".join("%14s" % mid(n, "seconds") for n, _ in servers))
    print("%-14s" % "tokens/s" + "".join("%14s" % mid(n, "tok_s") for n, _ in servers))
    out = time.strftime("model-trial-%Y%m%d-%H%M.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump(results, f, indent=1, ensure_ascii=False)
    print("\nAll answers: %s" % os.path.abspath(out))


if __name__ == "__main__":
    main()
