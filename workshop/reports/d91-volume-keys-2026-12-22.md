# D91 — Volume keys on the XO-1 (A-214)

**Run:** cron-1800, 2026-12-22 ~18:15–18:35 PST. Desk-only per A-214 (fit into the N37 build wait).
**Sources:** build tree `output/xo1-v02zy/build/` on smarty (sugar3-0.122 + sugar-toolkit-gtk3-0.122, the
d44c266 lineage = same Sugar sources the N37 build carries) + **read-only probes on .152** (kernel
6.18.68-olpcmodern). No card writes, no reboots, no state changes anywhere.

## Verdict

**WORKS — at code level AND at library level on the real card. No fix needed for v0.1; no patch staged.**
The one link not proven here is the physical keypress → F11/F12 keysym on the XO-1 (EC/atkbd side);
the owner's HANDTEST 7b on the N37 card is the hardware proof, exactly as A-214 planned.

## 1. Which keys, and what binds them

- The XO-1's volume keys send **F11 (down) / F12 (up)** — stated in our own patch
  `patches/global/sugar3/0009-Bind-the-XO-1-brightness-keys-F9-and-F10.patch` ("as its volume keys send
  F11 and F12, which the shell already binds"). Precedent: the adjacent sun keys send raw F9/F10 (the
  XO-1 firmware provides no DMI, so OLPC OS's hwdb mapping never applies in our image) and the owner has
  verified raw F9/F10 working on hardware (brightness keys, K28 bench session / HANDTEST 7). Same EC /
  atkbd path, same decoding for the neighbouring volume keys.
- jarabe 0.122 binding table — `src/jarabe/view/keyhandler.py`, `_actions_table` (lines 48–54):

  | key | action |
  |---|---|
  | `F11` | volume_down |
  | `F12` | volume_up |
  | `XF86AudioLowerVolume` | volume_down |
  | `XF86AudioRaiseVolume` | volume_up |
  | `XF86AudioMute` | volume_mute (toggle) |
  | `<alt>F11` | volume_min (→0) |
  | `<alt>F12` | volume_max (→100) |

  `KeyHandler.__init__` grabs every table key via `SugarExt.KeyGrabber.grab_keys(...)`.
  `handle_volume_down/up` → `_change_volume(step=∓sound.VOLUME_STEP=10)`, clamped 0–100, then
  `sound.set_volume(v)` **and** `sound.set_muted(v == 0)` — so any keypress at non-zero volume also
  unmutes. This is why volume needs no analogue of patch 0009: unlike brightness (shell bound only
  `XF86MonBrightness*`), the raw F11/F12 keysyms are already in the table.

## 2. Mixer-control chain (the "SugarExt/alsa" leg)

- `src/jarabe/model/sound.py` — `PlaybackSound._volume = SugarExt.VolumeAlsa.new(PLAYBACK)`;
  get/set volume+mute delegate to it; volume persisted to gsettings `org.sugarlabs.sound volume`
  (500 ms debounce) and `restore()`d at startup.
- `libsugarext.so` ← sugar-toolkit-gtk3-0.122 `src/sugar3/acme-volume-alsa.c` (`AcmeVolumeAlsa`):
  playback `mixer_name = "Master"`, capture `"Capture"` (lines ~328/337); ALSA **simple-mixer** API
  (`snd_mixer_selem_{get,set}_playback_{volume,switch}[_all]`). `set_volume` scales 0–100 % onto the
  element's hardware range `[pmin,pmax]` and `CLAMP`s to it.
- **.152 card (read-only):** `/proc/asound/cards` → `0 [Audio]: cs5535audio - CS5535 Audio` (irq 5).
  `amixer controls` exposes **'Master Playback Switch' (numid 3)** and **'Master Playback Volume'
  (numid 4)** — exactly the element AcmeVolumeAlsa looks for.
- **Live probe on .152 (reads only, no set):**
  `python3 -c "...SugarExt.VolumeAlsa.new(0); get_volume(); get_mute()"` → **volume=81, muted=True**.
  The library finds the real card's Master element and reads it. (`muted=True` predates the probe —
  nothing we did; see Notes.)

## 3. Frame speaker icon + slider (HANDTEST 7b's second half)

- `extensions/deviceicon/audio.py`: TrayIcon `'speaker'`, `FRAME_POSITION_RELATIVE = 103` in the
  end-aligned `DevicesTray` → **bottom right of the Frame** ✓ (loaded by `src/jarabe/frame/devicestray.py`).
- Palette "My Audio" → `AudioManagerWidget`: `Gtk.HScale` (adjustment 0…100+STEP=110, step 10) + mute
  button. `__level_adjusted_cb` → `device.props.level` → `DeviceModelSpeaker` (GObject adapter whose
  `_device` **is the same `jarabe.model.sound.sound` singleton** the keys use; it listens to that
  model's `volume_changed`/`muted_changed` and the icon re-renders on both).
- So the Frame slider and F11/F12 drive the **identical control** — 7b's "the slider follows the keys"
  expectation is consistent with the code (both directions notify). Slider values above 100 are
  harmless: `acme_volume_alsa_set_volume` CLAMPs to the hardware max; the key path is hard-clamped
  0–100 in the keyhandler.

## 4. Speak / GStreamer path

- sugar-activity-speak v59 `speech.py`: `class Speech(GstSpeechPlayer)` (sugar3.speech), pipeline
  `espeak … me.! queue ! autoaudiosink name=ears`.
- **No PulseAudio in the image** (verified on .152: no `libpulse*`, no pulse process) → `autoaudiosink`
  resolves to **alsasink** → ALSA default PCM → card 0 cs5535audio DAC → output attenuated by the same
  **Master Playback Volume/Switch** the keys move. Speak's voice is therefore under the volume keys'
  control, and 7b's expected "quieter and louder in steps … down to silent" matches the code.
- `espeak` and `espeak-ng` both present in `/usr/bin` on .152 ✓.

## 5. Residual risk + what to do if 7b fails on the card

- Unproven link: physical keypress → F11/F12 keysym (kernel/EC side). If 7b fails on hardware, the
  suspect list is, in order: (1) the key codes — capture with `evtest` while the owner presses them (the
  K26 method that found 0xf9/0xee on 7.3); (2) X keymap translation; NOT the mixer chain (proven above).
- Notes: (a) .152 was observed **muted at volume 81** — pre-existing, read-only observation, not caused
  by this check; any non-zero-volume keypress unmutes. (b) The slider adjustment's upper bound is 110
  (upstream shape) — harmless via the C-layer CLAMP. (c) No image/source change is proposed; this row
  closes as verified-by-inspection + hardware-proof-pending (7b).

## Evidence index

- `keyhandler.py` lines 36–54, 97–113, 138–160 (v02zy tree); `sound.py` (full, 96 lines);
  `acme-volume-alsa.c` lines ~300–365 (v02zy tree); `deviceicon/audio.py` (full);
  `devicestray.py` (full); speak v59 `speech.py` lines 20–79.
- .152 outputs: `/proc/asound/cards`; `amixer controls` (Master/PCM/… full AC'97 set);
  `strings /usr/lib/libsugarext.so.0` (Master, Capture, snd_mixer_selem_*);
  live VolumeAlsa probe `volume=81 muted=True`; no-libpulse/no-pulse checks; `/usr/bin/espeak{,-ng}`.