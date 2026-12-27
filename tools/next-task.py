#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""next-task.py [--all] [--check] [--depth] [--show ID] [--archive] [TASKS.md] -- what to do next, from workshop/TASKS.md.

Reads the task table, works out which tasks are ready (every task in Needs is `done`), and prints, per the board's
rules:
  BUILD  the top ready BUILD task (start it if no build is running)
  HANDS  the top ready task on a physical XO (CARD, XO4, STOCK)
  DESK   the top ready DESK task
  then what waits on the owner or the architect, and what is blocked.
"Top" = lowest P, then earliest row. A task already `doing` beats a `todo` of the same priority.
DO NEXT = the higher-priority one of the top HANDS and top DESK task (HANDS on a tie).
--depth exits 3 when the agent-reachable queue is below its floors (BUILD 2, DESK 4).
--all also lists every ready task per lane. --check validates the table (unknown needs, cycles, bad values)
and exits 1 on any problem; it also warns when a file every run reads has grown too big (SIZE_LIMITS).
--show ID prints one task, open or finished. --archive moves finished rows (done, dropped) from the board to
workshop/history/TASKS-done.md, which is read too, so they still count for the tasks that need them.
Stdlib only; exit 0 otherwise.
"""
import os
import sys

STATUSES = {"todo", "doing", "done", "blocked", "ask", "dropped"}
LANES = {"OWNER", "ARCH", "BUILD", "CARD", "XO4", "STOCK", "DESK"}
HANDS = ("CARD", "XO4", "STOCK")
OPEN = {"todo", "doing"}
SHORT = []  # rows with a missing column
BUILD_FLOOR, DESK_FLOOR = 2, 4  # queue-depth floors (owner, 2026-12-16)
CLOSED = {"done", "dropped"}
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DONE_FILE = os.path.join(ROOT, "workshop", "history", "TASKS-done.md")
# Files a run reads every time, in KB (A-318): together they must stay a small part of the agent's 131K-token memory.
SIZE_LIMITS = {"workshop/HERMES-NEXT.md": 40, "workshop/TASKS.md": 90, "workshop/HERMES-START.md": 20,
               "workshop/reports/HERMES-STATUS.md": 30}


def load(path):
    tasks = []
    with open(path, encoding="utf-8") as f:
        in_tasks = False
        for line in f:
            if line.startswith("## "):
                in_tasks = line.strip() == "## Tasks"
                continue
            if not in_tasks or not line.startswith("|"):
                continue
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if cells[0] in ("ID", "") or set(cells[0]) <= {"-"}:
                continue
            if len(cells) < 8:  # a row nobody would ever see
                SHORT.append(cells[0])
                continue
            tid, pri, lane, needs, status, budget, task = cells[:7]
            notes = "|".join(cells[7:])
            tasks.append({
                "id": tid, "p": pri, "lane": lane, "status": status, "budget": budget, "task": task, "notes": notes,
                "needs": [] if needs in ("-", "") else [n.strip() for n in needs.split(",") if n.strip()],
                "row": len(tasks),
            })
    return tasks


def cells_of(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def archive(path):
    """Move finished rows from the board to DONE_FILE. The board is written last, so a crash never loses a row."""
    with open(path, encoding="utf-8") as f:
        lines = f.readlines()
    keep, moved, in_tasks = [], [], False
    for line in lines:
        if line.startswith("## "):
            in_tasks = line.strip() == "## Tasks"
        c = cells_of(line)
        (moved if in_tasks and line.startswith("|") and len(c) >= 8 and c[4] in CLOSED else keep).append(line)
    if moved:
        with open(DONE_FILE, "a", encoding="utf-8") as f:
            f.writelines(moved)
        with open(path, "w", encoding="utf-8") as f:
            f.writelines(keep)
    print(f"next-task: {len(moved)} finished rows moved to workshop/history/TASKS-done.md"
          + (": " + ", ".join(cells_of(m)[0] for m in moved) if moved else ""))


def check_sizes():
    for name, limit in SIZE_LIMITS.items():
        p = os.path.join(ROOT, name)
        kb = os.path.getsize(p) / 1024 if os.path.exists(p) else 0
        if kb > limit:
            print(f"next-task: WARNING {name} is {kb:.0f} KB, limit {limit} KB: move old parts to workshop/history/")


def check(tasks):
    errs = [f"{i}: a column is missing, 8 needed (row skipped)" for i in SHORT]
    ids = {}
    for t in tasks:
        if t["id"] in ids:
            errs.append(f"{t['id']}: duplicate ID")
        ids[t["id"]] = t
        if t["p"] not in ("P0", "P1", "P2", "P3"):
            errs.append(f"{t['id']}: priority '{t['p']}' is not P0-P3")
        if t["lane"] not in LANES:
            errs.append(f"{t['id']}: lane '{t['lane']}' is not one of {sorted(LANES)}")
        if t["status"] not in STATUSES:
            errs.append(f"{t['id']}: status '{t['status']}' is not one of {sorted(STATUSES)}")
    for t in tasks:
        for n in t["needs"]:
            if n not in ids:
                errs.append(f"{t['id']}: needs unknown task '{n}'")
    # cycles
    state = {}

    def visit(tid, path):
        if state.get(tid) == 1:
            errs.append("cycle: " + " -> ".join(path + [tid]))
            return
        if state.get(tid) == 2 or tid not in ids:
            return
        state[tid] = 1
        for n in ids[tid]["needs"]:
            visit(n, path + [tid])
        state[tid] = 2

    for t in tasks:
        visit(t["id"], [])
    return errs


def key(t):
    return (t["p"], 0 if t["status"] == "doing" else 1, t["row"])


def main(argv):
    show_all = "--all" in argv
    only_check = "--check" in argv
    show = None
    if "--show" in argv:
        i = argv.index("--show")
        if i + 1 >= len(argv):
            print("usage: next-task.py --show ID", file=sys.stderr)
            return 1
        show = argv[i + 1]
        argv = argv[:i] + argv[i + 2:]
    args = [a for a in argv if not a.startswith("--")]
    path = args[0] if args else os.path.join(ROOT, "workshop", "TASKS.md")
    if "--archive" in argv:
        archive(path)
        return 0
    tasks = load(path)
    # A board given by name (a test) stands alone; the real one is read together with its finished rows.
    if tasks and not args and os.path.exists(DONE_FILE):
        for t in load(DONE_FILE):
            t["row"] += 100000
            tasks.append(t)
    if not tasks:
        print(f"next-task: no tasks found in {path}", file=sys.stderr)
        return 1
    errs = check(tasks)
    if errs:
        for e in errs:
            print("next-task: " + e, file=sys.stderr)
        if only_check:
            return 1
    elif only_check:
        n = sum(1 for t in tasks if t["status"] not in CLOSED)
        print(f"next-task: {len(tasks)} tasks ({n} open), table OK")
        if not args:
            check_sizes()
        return 0
    by = {t["id"]: t for t in tasks}
    if show:
        t = by.get(show)
        if not t:
            print(f"next-task: no task {show}", file=sys.stderr)
            return 1
        print(f"{t['id']} [{t['p']}, {t['lane']}, {t['status']}, {t['budget']}] needs {', '.join(t['needs']) or '-'}\n"
              f"{t['task']}\nNotes: {t['notes']}")
        return 0

    def waits(t):
        return [n for n in t["needs"] if n in by and by[n]["status"] != "done"]

    ready = [t for t in tasks if t["status"] in OPEN and not waits(t)]

    def top(lanes):
        c = sorted((t for t in ready if t["lane"] in lanes), key=key)
        return c

    def line(t):
        return f"{t['id']} [{t['p']}, {t['lane']}, {t['budget']}{', DOING' if t['status'] == 'doing' else ''}] {t['task']}  ({t['notes']})"

    for label, lanes in (("BUILD", ("BUILD",)), ("HANDS", HANDS), ("DESK", ("DESK",))):
        c = top(lanes)
        print(f"{label}: " + (line(c[0]) if c else "nothing ready"))
        if show_all:
            for t in c[1:]:
                print("       then " + line(t))
    h, d = top(HANDS), top(("DESK",))
    pick = None
    if h and d:
        pick = d[0] if d[0]["p"] < h[0]["p"] else h[0]
    elif h or d:
        pick = (h or d)[0]
    print("\nDO NEXT (after starting the BUILD task if no build runs): " + (line(pick) if pick else "nothing ready"))
    owner = [t for t in tasks if t["lane"] in ("OWNER", "ARCH") and t["status"] in OPEN]
    if owner:
        print("\nWaiting on the owner/architect (never Hermes's to do):")
        for t in sorted(owner, key=key):
            w = waits(t)
            print(f"  {t['id']} [{t['p']}, {t['lane']}] {t['task']}" + (f"  (after {', '.join(w)})" if w else ""))
    stuck = [t for t in tasks if t["status"] in ("blocked", "ask")]
    if stuck:
        print("\nBlocked or awaiting an answer:")
        for t in sorted(stuck, key=key):
            print(f"  {t['id']} [{t['p']}, {t['status']}] {t['task']}  ({t['notes']})")
    pending = [t for t in tasks if t["status"] in OPEN and t["lane"] not in ("OWNER", "ARCH") and waits(t)]
    if pending:
        print("\nNot ready yet (waiting on other tasks):")
        for t in sorted(pending, key=key):
            print(f"  {t['id']} [{t['p']}, {t['lane']}] needs {', '.join(waits(t))}")
    # Queue depth (owner, 2026-12-16: "make sure that we always have something for Hermes to do").
    # Work Hermes can reach without the owner or hardware: ready now, or waiting only on other
    # BUILD/DESK tasks. Below the floor, Hermes says "QUEUE LOW" in its status and the architect refills.
    def agent_reachable(t, seen=()):
        if t["status"] not in OPEN or t["lane"] not in ("BUILD", "DESK") or t["id"] in seen:
            return False
        return all(agent_reachable(by[n], seen + (t["id"],)) for n in waits(t))
    depth = {lane: sum(1 for t in tasks if t["lane"] == lane and agent_reachable(t)) for lane in ("BUILD", "DESK")}
    low = depth["BUILD"] < BUILD_FLOOR or depth["DESK"] < DESK_FLOOR
    print(f"\nQueue depth (no owner or hardware needed): BUILD {depth['BUILD']} (floor {BUILD_FLOOR}), "
          f"DESK {depth['DESK']} (floor {DESK_FLOOR})" + ("  -- QUEUE LOW: say so in the status" if low else ""))
    if "--depth" in argv:
        return 3 if low else 0
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
