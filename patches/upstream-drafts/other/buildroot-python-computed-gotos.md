# Buildroot: every cross-compiled Python gets the slow interpreter loop

*Status: draft, 2027-01-01. Waits for the number from a real XO-1 (K81). Before sending: read Buildroot's current rules on
AI-assisted patches; the owner sends, nobody else.*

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
