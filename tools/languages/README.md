# The language test

Sugar speaks 155 languages and regions. This test starts the **image's own Sugar** in each of them, walks through every page and every activity like
a child would, and looks at what is on the screen. It was written before v0.1.1 went out (the owner's idea, 2027-01-02),
and every version has to pass it.

```
python3 tools/languages/language-test.py ROOT RESULTS
```

`ROOT` is the unpacked root file system of an image, `RESULTS` a new folder for the sheet (`languages.md`) and everything else. It needs Linux on a PC,
`bwrap` and `Xvfb`:

```
sudo apt-get install -y bubblewrap xvfb
```

If it says that the machine can't start programs of the image, `bwrap` isn't allowed to close itself in (newer Ubuntu versions restrict that
with AppArmor). Then it ends with status 77: not tested, which is not the same as passed.

Useful extras: `--languages ar_EG,ja_JP` for a few languages, `--pictures ar_EG` (or `all`) for a picture of each step,
`--activities org.laptop.Calculate` for one activity, `--jobs 8` to run more at the same time. A language takes about a minute; four run side by side.

## What happens

1. Sugar's own settings code stores the language, and the image's `sugar` starts from that, with an empty home folder.
2. The first questions: name (in the language's own letters), colour, age. Then Home as ring and list, Group, Neighborhood.
3. My Settings and each of its pages.
4. Each activity: start, every toolbar opened, and closed again. Calculate also has to add, subtract, multiply and divide with its keys.
5. Something is kept in the Journal under a name in that language, and has to be found again.

## What counts as a fault

| Fault | For example |
|---|---|
| a letter has no font | empty boxes instead of letters |
| in English, and there is a translation | the program didn't find its texts |
| reads in the wrong direction | Arabic that isn't mirrored |
| the page does not open, the activity does not start | v0.1's Language page |
| the calculator is wrong | the "times" key did nothing in Danish and Chinese |
| number keys in the wrong order, from two kinds of writing, of another writing | 9 8 7 in Arabic; Hindi digits in Bengali |
| a key with more than its sign, not the name of a language | a translator's quotation marks; "Te" for Māori |
| an entry is not found by its name, or not in the list | the Journal's search |
| shortened, outside its window, too wide or too high for the screen | a long word, and English fits |
| an error in the log | anything Python reports that it doesn't report in English |

English runs too and has to pass. What is a little too big there already is listed as a remark. So is a page that is too high only while a toolbar is
open: in Urdu and Pashto, whose letters are taller, half of Calculate's last row of keys is then below the edge until the toolbar is closed. Chat and
Memorize do the same in English.

## What it can't see

- **Whether a translation is good.** Only people who speak the language can tell. The sheet says how much of Sugar is translated; the rest is in English.
- **Typing.** The keyboards are checked elsewhere (`tools/test-settings.py`, `scripts/test-factory-language.sh`).
- **The XO.** Same programs, another computer: no wireless, no sound, no real display. So a release also gets a look at two or three
  languages on a real XO.

## Does the test itself work?

```
tools/languages/sabotage.sh ROOT
```

breaks five copies of the image on purpose (no Japanese font, no Spanish for Calculate, no Arabic for GTK, a missing part, no list of languages)
and expects the test to fail for the right reason each time. It takes about a minute. v0.1 fails as well, at the first step: it offers no languages.

`inside/sitecustomize.py` is the part that works within Sugar: Python loads a file of that name by itself in every program, so nothing in the image
is changed.
