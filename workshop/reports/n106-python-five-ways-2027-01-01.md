# N106 — Python, built five ways (smarty)

Run of 2027-01-01 02:00 PST (cron). Steps: A-453 §4. Context: A-454 §2 — speed stays first.
Nothing is installed anywhere; the five builds sit in smarty `~/scratch/n106/pyv/` and
`ready/` is staged on agent for K81. Which way wins is K81's job, on .152.

## The build (A-453 §4, verbatim)

- Source: a clean copy of v02chat's Python tree — v02next's output folder no longer exists on
  smarty, so `output/xo1-v02chat/build/python3-3.14.5` (162 MB) was copied to
  `~/scratch/n106/src`, then `make distclean` in the copy (rc=0; Makefile and config.h gone,
  127 MB left).
- Host dir: `output/xo1-v02chat/host` — i586-buildroot-linux-musl-gcc, its python3, qemu-i386.
- One command, all five ways, in tmux `n106` on smarty, inside the standard memory scope
  (shared mode: the model server runs on smarty; scope MemoryMax=4G, MemorySwapMax=0, nice 19):
  `J=12 tools/python-speed/build.sh ~/scratch/n106/src <host> ~/scratch/n106/pyv`
- Started 02:02:55, all five ways done by ~02:06. No way stopped; no OOM kill inside the scope.

## The five lines (build.sh, by command)```
Running as unit: run-p2383215-i48486455.scope; invocation ID: fc2e53b0c21b4ed297457b23c480c5e9
ship: built, slow loop, 5520032 bytes
switch: built, fast loop, 5552800 bytes
static: built, fast loop, 5502568 bytes
nopie: built, fast loop, 5093916 bytes
trained: built, fast loop, 9841788 bytes
trained: built, fast loop, 4823580 bytes
```

ship = the image's way up to v0.1.1: slow loop, as A-453 §3 expected. The other four: fast loop.

## The loops, from each way's own pyconfig.h (by command)

```
nopie/pyconfig.h:#define HAVE_COMPUTED_GOTOS 1
nopie/pyconfig.h:#define USE_COMPUTED_GOTOS 1
ship/pyconfig.h:/* #undef HAVE_COMPUTED_GOTOS */
ship/pyconfig.h:/* #undef USE_COMPUTED_GOTOS */
static/pyconfig.h:#define HAVE_COMPUTED_GOTOS 1
static/pyconfig.h:#define USE_COMPUTED_GOTOS 1
switch/pyconfig.h:#define HAVE_COMPUTED_GOTOS 1
switch/pyconfig.h:#define USE_COMPUTED_GOTOS 1
trained/pyconfig.h:#define HAVE_COMPUTED_GOTOS 1
trained/pyconfig.h:#define USE_COMPUTED_GOTOS 1
```

ship is the only `#undef` — the slow main loop A-453 §2 describes. The four others define both.

## The no-SSE gate (A-453 §4, by command)

Gate recipe as written: `mkdir chk; cp -r pyv/ready chk/target; ln -s <output>/host chk/host; XO1_OUT=chk scripts/check-elf.sh . xo1`, run in `~/scratch/n106` (kept out of the buildroot folder). rc=0:

```
xo1: scanned 7 ELF files; SSE problems: 0; half-float imports: 0; 3DNow! instructions: 0
PASS
```

7 ELF files = the five `ready/*/python` plus the two shared ways' `libpython3.14.so.1.0`.

## Sums, both ends (by command)

streamed `tar cz -C ~/scratch/n106/pyv ready` to agent `~/n106/`, then sha256 on both ends; the two lists are identical (`diff` silent, exit 0):

```
0ffe3d90de566754c5308905d5be1bd1a85217ae18a5e80ee32e6dae2983ca33  ready/nopie/python
706f93b30f4776512043e99a4d11f2493f9309669ac1dcab6a3349f190f8e5a3  ready/ship/libpython3.14.so.1.0
5b8fa73b184bb181200b1c294346b4d777b049ac732bdf1419d4c47645abc146  ready/ship/python
76d525b026dd94a25ecdb2768f603139c58616f749ef750e224fd1747693bb99  ready/static/python
0e39764c9f4e7836082034546ebc4682bc758fce381b4f5560c3ff57086ec937  ready/switch/libpython3.14.so.1.0
5b8fa73b184bb181200b1c294346b4d777b049ac732bdf1419d4c47645abc146  ready/switch/python
98e808bdc56e07a80c9496bc2961b45d1c10ab8ad8c43e93c23131594553e7a3  ready/trained/python
```

(ship and switch share the launcher's sum — both are the same dynamic build, only the library differs.)

## Sizes (by command)

Stripped, as they sit in `ready/` (the build.sh lines above give the same totals):

```
5093916 ./nopie/python
5506552 ./ship/libpython3.14.so.1.0
13480 ./ship/python
5502568 ./static/python
5539320 ./switch/libpython3.14.so.1.0
13480 ./switch/python
4823580 ./trained/python
```

## The trained way actually trained (by command)

train.py ran under `qemu-i386 -cpu pentium2` between the two passes; the script's own gate (>100 profiles) passed:

```
177
```

## For the record

- smarty was in shared mode (the model server runs there); the build stayed inside the 4 GB scope, nice 19, J=12 per A-453. No OOM kill, nothing stopped.
- The scratch `~/scratch/n106/` on smarty stays until K81 is through (it holds the five build folders); `ready/` is staged on agent `~/n106/ready/` for K81's copy to .152.
- No judgement is made here: A-453 §5 — the architect chooses the winner from K81's table and puts it into the image before N101.
