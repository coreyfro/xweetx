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
