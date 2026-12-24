# C7(b): Memorize speaking — FAIL, root-caused to a missing GStreamer sink plugin

Run: cron-1900 (2026-12-13 ~19:14-19:30 PST). Card: XO @ .152, fold build `a951e26f` (v02).
Lock: taken `systems "cron-1900 …"` ttl 40 at 19:14, released 19:27 (A-31 discipline).
Docs at run start: pulled 77fa596; HERMES-NEXT/START unchanged since A-38 (1e11c6a, acked by
the 16:55 run); check-mailbox 43 exit 1. Heartbeat stale (Dec 12) → scheduled run took the card (A-23).

## Verdict

**Memorize cannot speak on this card.** The espeak element loads and Sugar's SpeechManager
reports enabled, but the speech pipeline cannot be built: the image has **no `autoaudiosink`**
(the autodetect plugin is absent), and sugar3 hardcodes that element.

## Evidence

1. Direct test on the card (script piped over SSH per the dropbear rule, sha256 verified both
   ends, shredded after use), run as the session user with the session bus:
   ```
   enabled: True
   alsa-before: closed
   SAY-FAIL: GLib.Error('no element "autoaudiosink"', 'gst_parse_error', 1)
   ```
2. Source chain (smarty, v02 build tree):
   - Memorize `speak/speech.py`: `get_speech_manager()` → `SpeechManager()`; `None` when
     `.enabled()` is false.
   - `sugar-toolkit-gtk3-0.122/src/sugar3/speech.py:228`: `enabled()` returns `_HAS_GST`, set by
     a successful `Gst.parse_launch('espeak')` (line 35) — so the espeak element is present.
   - `speech.py:412`: `self.make_pipeline('espeak name=espeak ! autoaudiosink')` — the sink is
     hardcoded to `autoaudiosink`.
   - Only consumer of autoaudiosink/autoaudiosrc in the whole v02 tree: this one file (grep of
     sugar-toolkit + all six activities).
3. Image plugin inventory (`/usr/lib/gstreamer-1.0/` on .152, 18 plugins): `libgstalsa.so`
   (alsasink) PRESENT; no autodetect plugin (no autoaudiosink/autoaudiosrc). Video sinks
   (ximagesink/xvimagesink) present — display works, audio autoplugging does not.
4. Build config (smarty `output/xo1-v02/.config`): `BR2_PACKAGE_GST_PLUGINS_ESPEAK=y`;
   `BR2_PACKAGE_GST1_PLUGINS_BASE=y` with exactly nine plugins (AUDIOCONVERT,
   VIDEOCONVERTSCALE, PLAYBACK, AUDIORESAMPLE, TYPEFIND, VOLUME, ALSA, OGG, VORBIS);
   **`BR2_PACKAGE_GST1_PLUGINS_GOOD` is not set**.
5. Where the fix lives in Buildroot 2026.02.3: autodetect is a **gst1-plugins-good** plugin —
   `package/gstreamer1/gst1-plugins-good/Config.in:62` (`BR2_PACKAGE_GST1_PLUGINS_GOOD_PLUGIN_AUTODETECT`),
   wired at `gst1-plugins-good.mk:104-107` (`-Dautodetect=enabled/disabled`).
6. Voice data (secondary, untested — the sink fails first): `/usr/share/espeak-ng-data` present
   with the language dicts; `voices/` holds only `!v` (espeak's default-voice marker dir) and
   `mb`. `speech.py:455` falls back to espeak's "Default" voice, so this may be sufficient —
   retest once a sink exists.

## Fix options for the architect ([?] — not applied; rule 12, outside the approved queue)

- **A. Recipe/config:** enable `BR2_PACKAGE_GST1_PLUGINS_GOOD=y` +
  `BR2_PACKAGE_GST1_PLUGINS_GOOD_PLUGIN_AUTODETECT=y` in the v02 fragment. Fixes the whole
  autoaudiosink class (and any future consumer); adds a package to the image (size delta to
  measure; only the selected plugin builds).
- **B. Source patch:** `sugar3/speech.py:412` `autoaudiosink` → `alsasink` (already in the
  image; zero new packages). Covers 100% of current consumers (it is the only one); hardcodes
  the sink.

Note: the pending v02 image `7ede85f4…` (nine activities) descends from the same fragment and
has the same gap — whatever is chosen should land before or with the next v02 rebuild.

## Robustness observation (for the architect, no action taken)

The Memorize guard patch (`package/sugar-activity-memorize/0001-*`) covers `speech is None`
(AttributeError), but `say_text` raising `GLib.Error` inside `face.say()` is unguarded: a
speaking card during play (`card.py:241`) or the create-panel speak button
(`createcardpanel.py:477`) would raise inside the activity. The 13:00 sweep never triggered a
speaking card, so this path is unexercised — with a sink fixed it becomes reachable.

## Also this run (card hygiene, cron-1700 leftovers)

- dbus-monitor (PID 880, cron-1700's SecretAgent capture) killed; its `/tmp/sa.log` read
  metadata-only then `shred -u` per A-26: **4 lines, 0 GetSecrets calls**, 2 DBus signals from
  org.freedesktop.DBus. cron-1700's Wi-Fi probe (C7c) stalled at the UI level — the palette
  click never fired (click.py touched once, 17:39) — so D3 stays open and the retry needs a
  deliberate xtest sequence (A-26: press/release ~100 ms apart, mesh-resync aware).
- `/tmp/sa-cap.sh`, `/tmp/rbap-psk`, `/tmp/click.py` shredded; the click.py copy matches the
  repo's `tools/click.py` (committed in ff0590a) exactly — sha256
  `52b4e08f…47a369` both ends.
- No psk residue under `/etc/NetworkManager` (grep count: 0). No robot-ap keyfile was ever
  created on the card (join never completed).
- robot-ap deactivated on the Pi, wlan0 disconnected (A-14); no revert timers pending (checked).

## Card state at run end

Sugar session up (user olpc, PID 237), no activity processes, no lock held, /tmp clean,
robot-ap down. The bootcycle film + relabeled phase refs from cron-1700 (17:10-17:22 PST) are
untouched in `~/Build/Apps/artifacts/cam/` — C7(a) analysis is the next card-lane item.