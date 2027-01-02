# The release battery

Before a release, one command runs all our tests on the finished image, several times over, and writes one result
sheet. (The owner's idea, 2026-12-30.)

```
python3 tools/battery/battery.py tools/battery/xweetx.list ~/battery/IMAGE-NAME IMG=… WORK=… ROOT1=… ROOT4=… BUILD=… VMKERNEL=…
```

| Stage | Where | What | Rounds |
|---|---|---|---|
| `files` | the build machine | Same software on both XOs, no keys inside, all 155 languages (the files, and then every page and activity on a screen: [`../languages/`](../languages/README.md)), the settings pages' data | 1: a file doesn't change between two looks |
| `fixes` | the build machine | Old bugs stay fixed: the test of each fix, on the sources that went into the image | 1 |
| `vm` | a virtual XO-1 and a virtual XO-4 | First start to Home; nine activities open, save to the Journal, open again; Chat and Write shared; another language; every settings page; restart and switch off | 3, each from a fresh copy of the image |
| `xo` | the real XO-1 and XO-4 | Restarts, nine activities, speed against the last release (more than 10 % slower fails), sound, Wi-Fi, keys, the update from the last release, one night of work | 3; the update and the night 1 |
| hands | a person | Ten minutes: does it feel right, look right, sound right? | 1 |

**A big release** (v0.2, v0.3, …) needs all of it. **A small one** that only mends something (v0.1.1) needs `files`, `fixes`, one round of `vm`
(`--rounds 1`), the real XOs for whatever the change touches, and the ten minutes by hand.

## Rules

1. **The exact file we publish.** One image, named by its checksum. A new build, however small the change, starts at zero.
2. **All green or no release.** A test that passes two times out of three has failed: one child in three meets that fault. Find
   the cause, mend it, start again.
3. **"Could not run" isn't "passed".** Leaving a test out is a decision, and it goes into the release notes.
4. **The program writes the sheet.** Nobody fills in results by hand, neither a person nor an agent. The sheet and
   `runs.json` go into the repo with the release; logs from real XOs stay on the bench (names and addresses in them).
5. **A bug that got through gets a test.** Whatever a user reports after a release is in the list before the next one.
6. **Every fix has a test.** [`fixes.map`](fixes.map) says which; a fix without a line there fails the battery, one marked "later" keeps it
   from being all green.

## Adding a test

A line in [`xweetx.list`](xweetx.list) and a program that ends with 0 (passed), 77 (couldn't run) or anything else (failed). It
starts from a known state, cleans up behind itself, and prints what it saw. **Show once that it fails when the thing is broken:** of the first nine,
two couldn't fail at all.
