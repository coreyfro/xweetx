# Buildroot: every cross-compiled Python gets the slow interpreter loop

*Status: parked, 2027-01-01. The number from a real XO-1 is there (K81): this alone brings nothing in a loop and 2 to 3 % when
loading Sugar. Right, but not worth anybody's time now. What did help, 29 to 42 % less time, is a bigger change (`external.mk`:
one program at a fixed address, trained in QEMU) and would be a new option in Buildroot: perhaps later, once v0.2 has shown it.*

**In plain words.** Python's interpreter has a fast and a slow main loop. When Python is built, a small test program is run to
see whether the compiler can make the fast one. Buildroot builds on a PC for another machine, so the test can't run, and
Python quietly answers "no".

**Where.** CPython's `configure.ac`, "whether $CC supports computed gotos": when cross-compiling, the answer is `no`, unless
`--with-computed-gotos` is given. Buildroot's `package/python3/python3.mk` doesn't give it (read on its master branch,
2027-01-01; also in 2026.02.3).

**How to see it.** `grep COMPUTED_GOTOS output/build/python3-*/pyconfig.h` says `/* #undef HAVE_COMPUTED_GOTOS */`.

**The fix.** GCC and Clang have supported this for all targets for many years, and Buildroot builds with GCC or Clang only:

```
 PYTHON3_CONF_OPTS += \
+	--with-computed-gotos \
 	--without-ensurepip \
```

**What it brings.** On a PC, Python 3.14.5 for 32-bit x86, four small jobs: 1 to 6 % less time. Small, but free.
