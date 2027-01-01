# N112 — the trained Python through Buildroot: build STOPPED on a host tool, not the training

**2027-01-01, cron-0620 run.** Both N112 builds (XO-1 + XO-4, fresh output folders, A-455 §3)
stopped with `BUILD_EXIT=2` about 38 min in (07:16–07:17 PST), at 89,599 / 95,894 log lines.
Per A-455 §3 — *"If something stops: the last thirty lines into the report, stop there, no repair
of your own"* — this report carries the last lines and **no repair was made**: no package installed
on smarty, no config edit, no re-run.

## Where it stopped

Both flavours died **identically** on **`host-libxml-parser-perl 2.47`** — a *host* tool (Perl's
XML::Parser over libexpat), compiled with the host `/usr/bin/gcc` against the host Perl 5.42:

```
/usr/lib/x86_64-linux-gnu/perl/5.42/CORE/reentr.h:126:16: fatal error: crypt.h: No such file or directory
```

Perl 5.42's `reentr.h` includes `<crypt.h>`, which **smarty's host does not have** — the
`libcrypt-dev` package is absent (on this distro `crypt.h` ships there). So this is a
**host-environment gap, not the trained-Python / training-hook / `dbus-python` issue** A-455 §3
flagged as the likeliest place. The build stopped on a host tool; the trained-Python result was
not read. Both trees hit it because it is the same host tool on the same host — the failure is
deterministic and a re-run would stop in the same place.

## XO-1 — last 35 lines of `n112-xo1.log`

```
cp Parser/Encodings/euc-kr.enc blib/lib/XML/Parser/Encodings/euc-kr.enc
cp Parser/Encodings/windows-1255.enc blib/lib/XML/Parser/Encodings/windows-1255.enc
cp Parser/Encodings/windows-1251.enc blib/lib/XML/Parser/Encodings/windows-1251.enc
cp Parser/LWPExternEnt.pl blib/lib/XML/Parser/LWPExternEnt.pl
cp Parser/Encodings/iso-8859-7.enc blib/lib/XML/Parser/Encodings/iso-8859-7.enc
cp Parser/Encodings/iso-8859-15.enc blib/lib/XML/Parser/Encodings/iso-8859-15.enc
cp Parser/Encodings/iso-8859-5.enc blib/lib/XML/Parser/Encodings/iso-8859-5.enc
cp Parser/Style/Debug.pm blib/lib/XML/Parser/Style/Debug.pm
cp Parser/Encodings/iso-8859-3.enc blib/lib/XML/Parser/Encodings/iso-8859-3.enc
cp Parser/Encodings/README blib/lib/XML/Parser/Encodings/README
cp Parser/Encodings/x-sjis-cp932.enc blib/lib/XML/Parser/Encodings/x-sjis-cp932.enc
cp Parser/Encodings/x-euc-jp-jisx0221.enc blib/lib/XML/Parser/Encodings/x-euc-jp-jisx0221.enc
cp Parser/Encodings/ibm866.enc blib/lib/XML/Parser/Encodings/ibm866.enc
cp Parser/Encodings/x-sjis-jdk117.enc blib/lib/XML/Parser/Encodings/x-sjis-jdk117.enc
cp Parser/Encodings/x-sjis-jisx0221.enc blib/lib/XML/Parser/Encodings/x-sjis-jisx0221.enc
cp Parser/Encodings/x-euc-jp-unicode.enc blib/lib/XML/Parser/Encodings/x-euc-jp-unicode.enc
cp Parser.pm blib/lib/XML/Parser.pm
"/usr/bin/perl" -MExtUtils::Command::MM -e 'cp_nonempty' -- Expat.bs ../blib/arch/auto/XML/Parser/Expat/Expat.bs 644
cp Expat.pm ../blib/lib/XML/Parser/Expat.pm
cp Parser/Style/Subs.pm blib/lib/XML/Parser/Style/Subs.pm
cp Parser/Style/Tree.pm blib/lib/XML/Parser/Style/Tree.pm
mv Expat.xsc Expat.c
/usr/bin/gcc -c  -I~/Build/Personal/buildroot/output/xo1-v02next-n112/host/include -D_REENTRANT -D_GNU_SOURCE -DDEBIAN -fwrapv -fno-strict-aliasing -pipe -I/usr/local/include -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64 -O2 -g   -DVERSION=\"2.47\" -DXS_VERSION=\"2.47\" -fPIC "-I/usr/lib/x86_64-linux-gnu/perl/5.42/CORE"   Expat.c
In file included from /usr/lib/x86_64-linux-gnu/perl/5.42/CORE/op.h:709,
                 from /usr/lib/x86_64-linux-gnu/perl/5.42/CORE/perl.h:4517,
                 from Expat.xs:15:
/usr/lib/x86_64-linux-gnu/perl/5.42/CORE/reentr.h:126:16: fatal error: crypt.h: No such file or directory
  126 | #      include <crypt.h>
      |                ^~~~~~~~~
compilation terminated.
make[3]: *** [Makefile:328: Expat.o] Error 1
make[2]: *** [Makefile:543: subdirs] Error 2
make[1]: *** [package/pkg-generic.mk:273: ~/Build/Personal/buildroot/output/xo1-v02next-n112/build/host-libxml-parser-perl-2.47/.stamp_built] Error 2
make: *** [Makefile:83: _all] Error 2
== BUILD_EXIT=2 2027-01-01 15:17:14Z ==
```

## XO-4 — last 35 lines of `n112-xo4.log`

```
cp Parser/Encodings/windows-1252.enc blib/lib/XML/Parser/Encodings/windows-1252.enc
cp Parser/Encodings/ibm866.enc blib/lib/XML/Parser/Encodings/ibm866.enc
cp Parser.pm blib/lib/XML/Parser.pm
cp Parser/Encodings/iso-8859-4.enc blib/lib/XML/Parser/Encodings/iso-8859-4.enc
cp Parser/Encodings/euc-kr.enc blib/lib/XML/Parser/Encodings/euc-kr.enc
cp Parser/Encodings/iso-8859-8.enc blib/lib/XML/Parser/Encodings/iso-8859-8.enc
cp Parser/Encodings/iso-8859-3.enc blib/lib/XML/Parser/Encodings/iso-8859-3.enc
cp Parser/LWPExternEnt.pl blib/lib/XML/Parser/LWPExternEnt.pl
cp Parser/Encodings/windows-1251.enc blib/lib/XML/Parser/Encodings/windows-1251.enc
cp Parser/Encodings/x-sjis-unicode.enc blib/lib/XML/Parser/Encodings/x-sjis-unicode.enc
cp Parser/Encodings/iso-8859-2.enc blib/lib/XML/Parser/Encodings/iso-8859-2.enc
cp Parser/Style/Objects.pm blib/lib/XML/Parser/Style/Objects.pm
cp Parser/Encodings/x-euc-jp-unicode.enc blib/lib/XML/Parser/Encodings/x-euc-jp-unicode.enc
cp Parser/Encodings/iso-8859-9.enc blib/lib/XML/Parser/Encodings/iso-8859-9.enc
cp Parser/Style/Stream.pm blib/lib/XML/Parser/Style/Stream.pm
cp Parser/Encodings/x-sjis-jisx0221.enc blib/lib/XML/Parser/Encodings/x-sjis-jisx0221.enc
cp Parser/Encodings/README blib/lib/XML/Parser/Encodings/README
"/usr/bin/perl" -MExtUtils::Command::MM -e 'cp_nonempty' -- Expat.bs ../blib/arch/auto/XML/Parser/Expat/Expat.bs 644
cp Expat.pm ../blib/lib/XML/Parser/Expat.pm
cp Parser/Style/Subs.pm blib/lib/XML/Parser/Style/Subs.pm
cp Parser/Style/Tree.pm blib/lib/XML/Parser/Style/Tree.pm
mv Expat.xsc Expat.c
/usr/bin/gcc -c  -I~/Build/Apps/buildroot/output/xo4-v02-n112/host/include -D_REENTRANT -D_GNU_SOURCE -DDEBIAN -fwrapv -fno-strict-aliasing -pipe -I/usr/local/include -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64 -O2 -g   -DVERSION=\"2.47\" -DXS_VERSION=\"2.47\" -fPIC "-I/usr/lib/x86_64-linux-gnu/perl/5.42/CORE"   Expat.c
In file included from /usr/lib/x86_64-linux-gnu/perl/5.42/CORE/op.h:709,
                 from /usr/lib/x86_64-linux-gnu/perl/5.42/CORE/perl.h:4517,
                 from Expat.xs:15:
/usr/lib/x86_64-linux-gnu/perl/5.42/CORE/reentr.h:126:16: fatal error: crypt.h: No such file or directory
  126 | #      include <crypt.h>
      |                ^~~~~~~~~
compilation terminated.
make[3]: *** [Makefile:328: Expat.o] Error 1
make[2]: *** [Makefile:543: subdirs] Error 2
make[1]: *** [package/pkg-generic.mk:273: ~/Build/Apps/buildroot/output/xo4-v02-n112/build/host-libxml-parser-perl-2.47/.stamp_built] Error 2
make: *** [Makefile:83: _all] Error 2
== BUILD_EXIT=2 2027-01-01 15:16:51Z ==
```

## Error markers (straight from the two logs)

XO-1 last >>> markers:
```
[7m>>> host-libxml-parser-perl 2.47 Patching[27m
[7m>>> host-libxml-parser-perl 2.47 Configuring[27m
[7m>>> host-libxml-parser-perl 2.47 Building[27m
```

XO-1 error lines:
```
63169:make[2]: [Makefile:3395: clean-retain-profile] Error 1 (ignored)
89591:/usr/lib/x86_64-linux-gnu/perl/5.42/CORE/reentr.h:126:16: fatal error: crypt.h: No such file or directory
89595:make[3]: *** [Makefile:328: Expat.o] Error 1
89596:make[2]: *** [Makefile:543: subdirs] Error 2
89597:make[1]: *** [package/pkg-generic.mk:273: ~/Build/Personal/buildroot/output/xo1-v02next-n112/build/host-libxml-parser-perl-2.47/.stamp_built] Error 2
89598:make: *** [Makefile:83: _all] Error 2
```

XO-4 error lines:
```
67048:make[2]: [Makefile:3395: clean-retain-profile] Error 1 (ignored)
95886:/usr/lib/x86_64-linux-gnu/perl/5.42/CORE/reentr.h:126:16: fatal error: crypt.h: No such file or directory
95890:make[3]: *** [Makefile:328: Expat.o] Error 1
95891:make[2]: *** [Makefile:543: subdirs] Error 2
95892:make[1]: *** [package/pkg-generic.mk:273: ~/Build/Apps/buildroot/output/xo4-v02-n112/build/host-libxml-parser-perl-2.47/.stamp_built] Error 2
95893:make: *** [Makefile:83: _all] Error 2
```

```
XO-1: == BUILD_EXIT=2 2027-01-01 15:17:14Z ==
XO-4: == BUILD_EXIT=2 2027-01-01 15:16:51Z ==
```

## Stopped, not repaired — what a fix would need

Per A-455 §3 I made no change. The board row **N112 is marked blocked** pending the architect /
owner. The fix looks host-side — provide `crypt.h` on smarty (e.g. the `libcrypt-dev` package, or
whatever the owner prefers) — and then re-run N112 in the **same two fresh folders**
(`output/xo1-v02next-n112`, `output/xo4-v02-n112`); the host toolchain and the packages already
built are cached, so a re-run should reach the host-libxml-parser-perl step quickly and then
continue to the trained-Python step this task is about. Whether that is the right move is the
architect's / owner's call, not mine.

K85 (the min_ttl 100/300 series on .152) is unaffected — it runs on the bench, not smarty, and
was already going when N112 stopped.

---

# Attempt 2 — 2027-01-01, restarted 08:42 PST by cron-0840 (A-459 §2): DONE, both lanes

## What was done

- Both smarty checkouts pulled to `e30a662a` (the cure: `external.mk` line 72 —
  `$(HOST_LIBXML_PARSER_PERL_TARGET_CONFIGURE): | host-libxcrypt` — Buildroot builds its own
  crypt.h before the Perl tool).
- `~/launch-n112.sh` targets gain `xo-power` at the end (A-459 §2). Same two output folders,
  nothing deleted; attempt-1 logs kept as `n112-xo1.log.attempt1` / `n112-xo4.log.attempt1`.
- tmux `n112xo1` / `n112xo4`, shared mode (4 GB scope, nice 19, JLEVEL=4); 16 GB available at launch.

## Result

- `BUILD_EXIT=0` — XO-1 08:50:40 PST, XO-4 08:50:45 PST (~8 min; the cached host toolchain and
  attempt-1's packages made the rest fast).
- **The cure works:** `>>> host-libxcrypt 4.5.2 Extracting` is line 12 of the XO-1 log;
  `host-libxml-parser-perl 2.47` then builds and installs (attempt 1 died here).
- Note: `python3` and the five python/sugar packages were already stamped from attempt 1 (it had
  reached the target python3 before failing on the host tool); attempt 2 built the gtk3 stack,
  `sugar-toolkit-gtk3` and `xo-power`. All 8 targets verified `built=Y installed=Y` by stamp.

## Collection checks (A-455 §3)

| Check | XO-1 | XO-4 |
|---|---|---|
| training gate (`*.gcda` > 100) | 177 | 176 |
| `HAVE_COMPUTED_GOTOS` in target `pyconfig.h` | `#define … 1` | `#define … 1` |
| `libpython*` in target | **`libpython3.14.a` present** — deviation, see below | same |
| NEEDED libpython / TEXTREL over 54 `.so` | none / none | none / none |
| `python3.14` type | EXEC (i386, musl) | EXEC (arm, musleabihf) |
| `check-elf.sh` | **PASS** (259 ELF; first run FAIL — script bug, fixed `72eccb45`) | **PASS** (259 ELF, 0 newer-than-ARMv7) |
| QEMU import probe | `IMPORTS-OK` | `IMPORTS-OK` |
| `xo-buttons` + `xo-power` in target | `/usr/libexec/` both | `/usr/libexec/` both |

Import probe: each lane's host qemu (`qemu-i386` / `qemu-arm`) with `-L <lane target>`,
`import gi, cairo, dbus, xapian, sqlite3, ssl, ctypes, zlib, json, decimal` — all ten load.

**The one deviation:** A-455 §3 says `find target -name 'libpython*'` must find *nothing*; both
lanes carry `usr/lib/libpython3.14.a` — the static archive Buildroot's python3 package installs
alongside the (statically linked, `--disable-shared`) interpreter. No *shared* libpython exists,
and no binary NEEDs one, so the intent of the check (the interpreter is part of the program)
holds; the literal wording does not. Stripping it would be a recipe change — rule 12, the
architect's call. Flagged, not repaired.

**check-elf script bug (fixed, mine):** the libgcc_s half-float whitelist in
`scripts/check-elf.sh` anchored every pattern on a version suffix (`__divhc3@`), but musl's
symbols are unversioned — so all 15 half-float helpers in the XO-1 lane's `libgcc_s.so.1`
counted as SSE failures. Verified by objdump: every xmm-using function is a
`__divhc3/__mulhc3/__extendhf*/__trunc*/__floatbitint*` helper, and 0 binaries import them.
Fix: trailing `@` optional (`@?`) — commit `72eccb45`, both checkouts pulled, re-run PASS.

## Evidence

- Logs: `~/Build/Personal/build-logs/n112-xo1.log`, `~/Build/Apps/build-logs/n112-xo4.log`
  (+ `.attempt1`), `n112-check-elf-xo1.log`, `n112-check-elf-xo4.log` on smarty.
- Stamps: `output/xo1-v02next-n112/build/*/.stamp_{built,target_installed}`, same under
  `~/Build/Apps/buildroot/output/xo4-v02-n112/`.

**N112: DONE** (both lanes, all checks; one wording deviation flagged above). Next per A-460 §5:
K87, then N115.
