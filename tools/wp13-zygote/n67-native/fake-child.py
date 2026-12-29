#!/usr/bin/env python3
"""fake-child.py — the payload runner for the N67 fake zygote.

The real zygote's child replaces its environment, chdir's to the bundle,
redirects stdio to the per-launch log and calls sugar3's
activityinstance.main() in-process. sugar3 is not installed on the test
host, so fake-zygote.py execs THIS script instead — with the identical
process state already set up (env/cwd/stdio/session). argv[1] names the
payload, argv[2:] its arguments:

  exit N        exit with code N
  killme S      die of signal S (the signal-relay test)
  sleep N       sleep N seconds, then exit 0
  dump FILE     write {"argv": argv[2:], "cwd": getcwd(), "env": environ}
                as JSON to FILE (ensure_ascii: lone surrogates come back
                as \\udcXX), then exit 0
  stopsig FILE  handle SIGTERM/SIGINT/SIGHUP: write "got-<signum>" to
                FILE, then re-raise with SIG_DFL (die of the signal)

The dump payload echoes argv[2:] — everything after the mode token — so
the tests can assert the request's argv arrived verbatim.
"""

import json
import os
import signal
import sys
import time


def main():
    mode = sys.argv[1]
    payload = sys.argv[2:]

    if mode == "exit":
        sys.exit(int(payload[0]))

    if mode == "killme":
        os.kill(os.getpid(), int(payload[0]))
        time.sleep(5)          # never reached, except under SIGKILL
        sys.exit(0)

    if mode == "sleep":
        time.sleep(float(payload[0]))
        sys.exit(0)

    if mode == "dump":
        path = payload[0]
        doc = {"argv": payload[1:],
               "cwd": os.getcwd(),
               "env": dict(os.environ)}
        with open(path, "w", encoding="utf-8") as f:
            json.dump(doc, f)  # ensure_ascii=True: \udcXX survives
        sys.exit(0)

    if mode == "stopsig":
        path = payload[0]

        def handler(signum, frame):
            try:
                with open(path, "w") as f:
                    f.write("got-%d\n" % signum)
            except OSError:
                pass
            signal.signal(signum, signal.SIG_DFL)
            os.kill(os.getpid(), signum)

        for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
            signal.signal(sig, handler)
        time.sleep(60)
        sys.exit(0)

    sys.stderr.write("fake-child: unknown mode %r\n" % mode)
    sys.exit(2)


if __name__ == "__main__":
    main()