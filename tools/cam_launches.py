#!/usr/bin/env python3
"""Time activity launches (or a boot) from a film of the XO's screen.

  cam_launches.py FILM [--crop X,Y,W,H] [--names Write,Calculate,...]
                       [--sheet DIR] [--json]
  cam_launches.py --boot FILM ...

Nothing runs on the XO, so the original OLPC system and ours are timed alike.
Film with CAM_FPS=15 tools/cam_film.sh. How to act in front of the camera:
start at Home and touch nothing for 2 s; click an activity; when it is drawn,
touch nothing for at least 5 s; close it; wait 3 s at Home; next one.

start = the first frame that is no longer Home (the launch screen appears; the
        click itself can't be seen, so its delay is NOT in the number)
ready = the first frame that already looks like the finished activity and
        stays so. Finished = the longest still view between the launch
        screen and Home.
--boot: start = the dark panel lights up, ready = Home as it is at the end.

It proposes; eyes decide. --sheet writes one picture per launch (just before
start, start, middle, just before ready, ready, finished): look at every one
before using its number. Only ffmpeg and Python's own library are needed.
Films and sheets stay out of the repo (workshop/reports/bench-camera-*.md).
"""
import argparse
import json
import os
import subprocess
import sys

W, H = 80, 45
CELL = 14          # grey levels a cell must move by to count as changed
HOME_TOL = 0.035   # share of cells: a pointer or a hint is still Home
HOME_AGAIN = 0.09  # share of cells: Home with its icons in other places
ICONS_BACK = 0.5    # share of Home's icon cells that must be filled again
SPLASH_TOL = 0.04  # share of cells: more than a pulsing launch icon
STILL_TOL = 0.006  # share of cells: a pointer or a blinking cursor is still


def run(args):
    return subprocess.run(args, check=True, stdout=subprocess.PIPE).stdout


def film(path, crop, start=0.0, stop=None):
    rate = run(['ffprobe', '-v', 'error', '-select_streams', 'v:0',
                '-show_entries', 'stream=r_frame_rate', '-of',
                'default=nw=1:nk=1', path]).decode().split('/')
    vf = 'scale=%d:%d:flags=area,format=gray' % (W, H)
    if crop:
        vf = 'crop=%s:%s:%s:%s,' % (crop[2], crop[3], crop[0], crop[1]) + vf
    fps = float(rate[0]) / float(rate[1])
    first = int(round(start * fps))
    vf = 'trim=start_frame=%d%s,' % (first, '' if stop is None else
                                     ':end_frame=%d' % round(stop * fps)) + vf
    data = run(['ffmpeg', '-v', 'error', '-i', path, '-vf', vf,
                '-f', 'rawvideo', '-'])
    size = W * H
    return (fps, first,
            [data[i:i + size] for i in range(0, len(data) - size + 1, size)])


def mean(frames):
    return bytes(sum(c) // len(frames) for c in zip(*frames))


def apart(a, b):
    """The share of cells that differ between two frames."""
    return sum(1 for x, y in zip(a, b) if x - y > CELL or y - x > CELL) \
        / (W * H)


def wiped(home, splash):
    """The cells of Home's icons: what the launch screen wiped out.

    Rows that changed nearly everywhere are a toolbar, which activities have
    too, so they are left out.
    """
    cells = []
    for row in range(H):
        gone = [n for n in range(row * W, row * W + W)
                if abs(home[n] - splash[n]) > CELL]
        if len(gone) < W * 0.7:
            cells += [(n, 1 if home[n] > splash[n] else -1) for n in gone]
    return cells


def icons_back(frame, splash, cells):
    """The share of Home's icon cells with something in them, any colour."""
    if len(cells) < 20:
        return 1.0
    return sum(1 for n, sign in cells
               if (frame[n] - splash[n]) * sign > CELL / 2) / len(cells)


def still_stretches(frames, first, last, least):
    """Every run of at least `least` frames that look like its first one."""
    runs, at = [], first
    while at < last:
        end = at + 1
        while end < last and apart(frames[end], frames[at]) <= STILL_TOL:
            end += 1
        if end - at >= least:
            runs.append((at, end))
            at = end
        else:
            at += 1
    return runs


def launches(frames, fps):
    home = mean(frames[:max(1, int(fps))])
    if any(apart(f, home) > HOME_TOL for f in frames[:int(fps)]):
        sys.exit('cam_launches: the film must start with a still Home view')
    found, at = [], 0
    while at < len(frames):
        if apart(frames[at], home) <= HOME_TOL:
            at += 1
            continue
        # Home again = a still view much like the old Home, with its icons in
        # their places. They may have changed colour (they follow the
        # Journal), so that view becomes the new Home. A blank page can be
        # as near to Home as that, but it has no icons.
        end, back = at, 0
        splash = mean(frames[at + int(fps / 2):at + int(fps * 1.5)]
                      or frames[-1:])
        cells = wiped(home, splash)
        while end < len(frames) and back < fps * 0.7:
            like = apart(frames[end], home) <= HOME_AGAIN and \
                apart(frames[end], frames[end - 1]) <= STILL_TOL and \
                icons_back(frames[end], splash, cells) >= ICONS_BACK
            back = back + 1 if like else 0
            end += 1
        if back >= fps * 0.7:
            home = mean(frames[end - back:end])
        end -= back
        if end - at > fps * 2:
            found.append((at, end))
        at = end + max(1, back)
    result = []
    for start, end in found:
        # The launch screen can hold still for longer than the activity does,
        # so a view that still looks like it is never the finished one.
        splash = mean(frames[start + int(fps / 2):start + int(fps * 1.5)])
        runs = [(a, b, apart(mean(frames[a:min(b, a + int(fps))]), splash))
                for a, b in still_stretches(frames, start, end, int(fps))]
        shown = [run for run in runs if run[2] > SPLASH_TOL]
        if not shown:
            result.append({'start': start, 'ready': end, 'still': [end, end],
                           'views': [], 'notes': [
                               'NO FINISHED VIEW: hold it longer']})
            continue
        a, b, _ = max(shown, key=lambda run: run[1] - run[0])
        done = mean(frames[a:min(b, a + int(fps * 3))])
        ready = a
        while ready > start and apart(frames[ready - 1], done) <= STILL_TOL:
            ready -= 1
        notes = []
        if (b - a) / fps < 3:
            notes.append('finished view held under 3 s')
        if end >= len(frames):
            notes.append('film ends before Home returns')
        result.append({'start': start, 'ready': ready, 'still': [a, b],
                       'views': [[round(x / fps, 1), round(y / fps, 1),
                                  round(100 * d, 1)] for x, y, d in runs],
                       'notes': notes})
    return result


def boot(frames, fps):
    dark = [sum(f) / len(f) < 25 for f in frames]
    if True not in dark:
        sys.exit('cam_launches: --boot needs a film that starts dark')
    start = dark.index(True)
    while start < len(frames) and dark[start]:
        start += 1
    home = mean(frames[-int(fps):])
    ready = len(frames) - 1
    while ready > start and apart(frames[ready - 1], home) <= HOME_TOL:
        ready -= 1
    notes = [] if len(frames) - ready > 5 * fps else ['Home held under 5 s']
    return [{'start': start, 'ready': ready, 'still': [ready, len(frames)],
             'notes': notes}]


def sheet(path, item, out):
    s, r = item['start'], item['ready']
    a, b = item['still']
    picks = sorted({max(0, s - 1), s, (s + r) // 2, max(s, r - 1), r,
                    max(r, (a + b) // 2)})
    # Pick by frame number: seeking by time lands a frame early in an AVI.
    want = '+'.join('eq(n\\,%d)' % n for n in picks)
    subprocess.run(
        ['ffmpeg', '-v', 'error', '-y', '-i', path, '-vf',
         'select=%s,scale=640:-1,tile=3x2' % want, '-vsync', '0',
         '-frames:v', '1', out], check=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('film')
    ap.add_argument('--boot', action='store_true')
    ap.add_argument('--crop', help='X,Y,W,H of the panel, in film pixels')
    ap.add_argument('--names', default='')
    ap.add_argument('--from', dest='start', type=float, default=0.0,
                    help='look only at the film from this second')
    ap.add_argument('--to', dest='stop', type=float,
                    help='look only at the film up to this second')
    ap.add_argument('--sheet', help='folder for the check pictures')
    ap.add_argument('--json', action='store_true')
    ap.add_argument('--home-again', type=float, default=HOME_AGAIN,
                    help='how different Home may look when it comes back '
                    '(share of the picture, default %(default)s)')
    ap.add_argument('--why', action='store_true',
                    help='print how far every half second is from Home')
    a = ap.parse_args()
    globals()['HOME_AGAIN'] = a.home_again
    fps, first, frames = film(a.film, a.crop.split(',') if a.crop else None,
                              a.start, a.stop)
    if a.why:
        home = mean(frames[:max(1, int(fps))])
        for n in range(0, len(frames), max(1, int(fps / 2))):
            print('%7.1f s  %5.1f %%' % ((n + first) / fps,
                                         100 * apart(frames[n], home)))
    items = (boot if a.boot else launches)(frames, fps)
    for item in items:      # frame numbers and seconds of the whole film
        item['start'] += first
        item['ready'] += first
        item['still'] = [n + first for n in item['still']]
        for view in item.get('views', []):
            view[0] = round(view[0] + first / fps, 1)
            view[1] = round(view[1] + first / fps, 1)
    names = [n for n in a.names.split(',') if n]
    if names and len(names) != len(items):
        print('cam_launches: WARNING: %d names, %d launches found'
              % (len(names), len(items)), file=sys.stderr)
    for i, item in enumerate(items):
        item['name'] = names[i] if i < len(names) else \
            'boot' if a.boot else 'launch%d' % (i + 1)
        item['start_s'] = round(item['start'] / fps, 2)
        item['ready_s'] = round(item['ready'] / fps, 2)
        item['seconds'] = round((item['ready'] - item['start']) / fps, 2)
        if a.sheet:
            os.makedirs(a.sheet, exist_ok=True)
            item['sheet'] = os.path.join(a.sheet, '%s-%d-%s.png' % (
                os.path.splitext(os.path.basename(a.film))[0], i + 1,
                item['name']))
            sheet(a.film, item, item['sheet'])
    if a.json:
        print(json.dumps({'film': a.film, 'fps': fps, 'items': items},
                         indent=1))
    else:
        for item in items:
            print('%-12s %6.2f s  (%.2f to %.2f)  %s' % (
                item['name'], item['seconds'], item['start_s'],
                item['ready_s'], '; '.join(item['notes'])))
            if a.why:
                for first, last, off in item.get('views', []):
                    print('    still %.1f to %.1f s, %.0f %% unlike the '
                          'launch screen' % (first, last, off))
    sys.exit(0 if items else 1)


if __name__ == '__main__':
    main()
