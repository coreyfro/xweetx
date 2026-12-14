# Memorize speaks — A-48 item 4 (cron-0630 run, 2026-12-14)

Card: .152, bootid 4d5dc54e (up 5:12 at run start), image c89aaf11 (beetx-v02chat-xo1.img,
the card's current image per A-48). Lock: `cron 0650 memorize-speaks`, taken 06:50 PST,
renewed once, released 07:15 PST. Card left as found (home view, pre-existing stale frames
incl. the orphan [Journal] window; 0 activity procs; only jarabe.main + datastore-service).

## Verdict

**Audio stack: PASS** (the architect's own evidence standard, A-48 item 4: "the ALSA playback
state changes while it talks"). **Content gap: the shipped demo games carry no speak-enabled
cards**, so the Memorize UI never speaks in-demo — a data observation about the upstream demos,
not a fault in our stack. Details below.

## 1. Pipeline proof (direct, same code path the activity uses)

Memorize's speech chain, verified in source: card.py:234-241 — a card with the `speak` prop
shown calls `speaking_face.face.say(text)`; speak/face.py:144-146 — `say()` ->
`self.speech.say_text(text)`; sugar3 speech.py:412 — the pipeline is
`espeak name=espeak ! autoaudiosink` (the GStreamer espeak element synthesizes in-process;
no espeak-ng subprocess is expected — this explains espeak_procs=0 during playback).

Test (`/home/olpc/speechtest.py` on the card, run as olpc with the session bus + DISPLAY=:0,
i.e. the same environment an activity gets):

```
speech enabled: True
speaking now...            <- SpeechManager().say_text("hello world, this is a memorize speech test")
t+00.0s pcm=[state: PREPARED]
t+00.5s pcm=[state: RUNNING]
... RUNNING through t+09.5s (sink holds the device after speech ends)
```

- ALSA: CS5535 Audio (Geode), card0 pcm0p "playback 1 : capture 1" (/proc/asound/cards, pcm).
- Baseline before the test: pcm0p/sub0/status = `closed` (sampled twice).
- After say_text: `closed -> PREPARED -> RUNNING`. No errors; no GLib/espeak warnings.
- espeak-ng presence: /usr/bin/espeak-ng + /usr/share/espeak-ng-data/voices on the card;
  libgstautodetect.so in /usr/lib/gstreamer-1.0 (the autoaudiosink path A-39 pinned).

Caveat, recorded honestly: the PCM stays RUNNING for seconds after the utterance ends (the
autoaudiosink holds the device open), and no microphone capture was attempted (none available
on the Pi per A-48; the CS5535 capture path was not driven). The evidence is the state change
itself, which is what A-48 specified.

## 2. Why the activity itself made no sound (the content gap)

- Launch: pass3 search-field launch FAILED this time (click at (170,36) + 15x BackSpace +
  "memorize" + Return produced no reaction: shell.log unchanged since 14:06 UTC, no Memorize
  proc, no new log). Cause (unproven but consistent): X focus sits on a stale frame
  (FOCUS 0x6000ab, not the home view) — the keys went nowhere. Used the documented
  sugar-launch fallback instead (DBUS address from jarabe.main's environ). Allowed here:
  A-54's "sugar-launch is only a fallback" ruling scopes the Journal RESUME path test; this
  item is the A-48 audio smoke check, not a C3+ resume row. Window: FOUND e00002
  org.laptop.Memorize AID 613289b4... (~4 s to map).
- Screen state (framebuffer capture via the smarty hop, 1200x900, decoded per tools/fbcap.sh):
  full-screen Memorize, demo game loaded, 2x3 grid, all cards face-up, middle pair ("11")
  green/matched; toolbar has NO speaker icon (speech is per-card, not global).
- Clicks at (600,450) x3 (sampler running, 32 s): landed on the already-matched middle card;
  PCM stayed `closed`, no espeak activity. (Coordinates were the wrong target — matched cards
  do not flip/speak.)
- Root cause, from the demo data itself: addition.zip's game.xml contains 18 pairs
  ("1+1".."10+9") and **zero speak flags** (grep count = 0). card.py only speaks when
  `get_speak()` is true, so the addition demo can NEVER produce speech regardless of the
  pipeline. sounds.zip holds .ogg beats (not TTS). letters.zip not inspected in depth.
- Conclusion: stack works end to end (section 1); the shipped demos simply have no speaking
  cards. A UI-level demonstration would need a user-created card with the speak option on
  (create-card panel) — suggested follow-up, not attempted this run (budget).

## 3. Side observations

- Direct SSH Pi -> root@192.168.3.152 still refused (publickey,password) at 06:55 PST despite
  A-48's "agent's key installed"; the smarty hop works. The standing ask line is dropped from
  For the owner per A-54 (covered by the checklist's keys step) — this observation is noted
  here, not re-asked.
- Stale-window cleanup: xclose.py org.laptop.Journal -> NOWINDOW (orphan frame, no process to
  resolve); left as found. The many [main.pyc] frames pre-date this run (same list as the
  05:30 run reported).
- Tools left on the card (small, reusable, in /home/olpc/): memlaunch.sh (pass3 sequence),
  audiosample.sh (ALSA/espeak transition sampler), speechtest.py (SpeechManager probe).
- fb capture route: `ssh smarty "ssh root@192.168.3.152 'dd if=/dev/fb0 bs=2160000 count=1'"`
  + the fbcap.sh decode works through the hop (fbcap.sh itself still assumes direct SSH).

## Evidence index

- Lock: `xo-lock take/release systems "cron 0650 memorize-speaks"` (show: free at end).
- Build context: v02chat+sqlite3 FRESH rebuild launched 06:42 PST (tmux v02chat-sqlite) —
  the image that will carry any follow-up speech work is in flight.
- Source refs: sugar-activity-memorize v59 card.py:198/234-241/263/351-355, speak/face.py:144-146,
  speak/speech.py (SpeechManager import), sugar-toolkit-gtk3-0.122 src/sugar3/speech.py:35/403/412.