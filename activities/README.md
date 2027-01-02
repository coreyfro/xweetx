# Our own activities

Sugar has hundreds of activities, and we fix those where we can. Here are the ones we wrote ourselves and look after.

| Activity | What it does | State |
|---|---|---|
| [Listen](Listen.activity) | Plays the music in the Journal and shows it: bars from low to high notes, or a wave of loud and quiet | works on a PC in Sugar; not yet tried on an XO |

## Listen

It finds every song in the Journal by itself. Click one, or click a song in the Journal, and it plays; after it comes the next. Ogg Vorbis, Opus,
FLAC, Speex, MP3, WAV, AIFF, AU and WavPack. Which of them a system can play depends on its GStreamer plugins; ours are in
`board/common/sugar-listen.fragment`.

`sound.py` plays and measures, `picture.py` draws, `activity.py` is the window. Sugar Labs' own player, Jukebox, can do more: playlists and video.
Listen is for a small computer and for a child who wants to hear a song.

Words such as "Play" and "Next" come from the translators of Jukebox, Read, Memorize and GTK, in 94 languages. Three sentences are still only in English:
copy or open `Listen.activity/po/<language>.po` and fill in the empty lines.

## What we ask of an activity here

- It does one thing, and a child finds out how without reading.
- The code is short enough to read in one sitting ("View Source" is for children), and says why where that isn't obvious.
- It is quick and small: an XO-1 has a 433 MHz processor and 256 MB. What nobody can see is not drawn.
- No network, no accounts, nothing collected.
- Its own test in `tests/`, and it passes the [language test](../tools/languages/README.md) in all languages, from right to left too.
- GPL version 2 or later, like most of Sugar.

## Try it without building an image

```
python3 activities/tests/test-listen.py
```

plays a tone in every format and checks the bars. A folder `<Name>.activity` copied to `~/Activities/` on an XO appears in the Home list after a restart of Sugar.
In an image it is a Buildroot package like the others: `package/sugar-activity-listen`.
