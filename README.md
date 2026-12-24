# XWEETX

**Dust off your XO. It still has some fun in it.**

![An OLPC XO-1 running modern Sugar](docs/photos/xo1-sugar-home.jpg)

XWEETX (say "Zweetz") puts today's Sugar and a current Linux on the **OLPC XO-1**, the little green laptop from 2007.
It runs from an SD card and leaves the laptop's own software alone. Pull the card, and your XO is just as it was.

**v0.1 is for people who love these machines.** It's an early release: useful, a bit slow, and a lot of fun. Classrooms
are where we hope it goes next.

## Get it running

You need an **unlocked XO-1** and an **SD card of 4 GB or more** (it will be erased).

1. **Download** `xweetx-v0.1-xo1-sd.img.xz` (85 MB) from the
   [Releases page](https://github.com/coreyfro/xweetx/releases).
2. **Write it to the card** with [balenaEtcher](https://etcher.balena.io/), which takes the file as it is.
3. **Put the card in the XO and power on.** If your old system starts instead, power on again, press **Esc** during
   the countdown, and type this at the `ok` prompt:

   ```
   boot sd:\boot\olpc.fth
   ```

   Some XOs need that every time. The card slot is under the right-hand edge of the screen.

The first start takes a minute or two and shows a lot of text. Let it finish, because it's also making room on the
card. Then Sugar asks your name and favourite colours, and
you're home.

**Is my XO unlocked?** Press **Esc** right after power-on. If you get an `ok` prompt, it is. If not, OLPC offers
[firmware that unlocks an XO for good](https://wiki.laptop.org/go/Persistent_developer_key_firmware) (the wiki asks
for a login and shows it to you). It rewrites the laptop's firmware, so follow OLPC's steps exactly.

## Five things to try first

1. **Make art with code.** Open TurtleBlocks, load an example, press Run.
2. **Go outside.** Turn the brightness all the way down and read the screen in full sun. Few laptops since can do it.
3. **Make it talk.** In Terminal: `espeak-ng -w /tmp/hi.wav "Hello, it is good to be back" && aplay /tmp/hi.wav`
4. **Boot a second Linux.** Hold the **O** game key while you power on, and your 2007 laptop runs Linux 7.4.
5. **Write something, close it, and find it again** in the Journal, the way Sugar always did.

Paint, Maze, Memorize, Calculate, Read and Chat are there too. Activities take around 15 seconds to open. Sleep,
tablet mode and sharing between two XOs aren't here yet;
[the release notes](docs/release/v0.1-RELEASE-PAGE.md#not-in-v01-yet-and-the-plan) say what's next.

## Show us your XO

Got it running? [Post a photo](https://github.com/coreyfro/xweetx/issues/new?template=show-your-xo.yml). Got stuck?
[Tell us where](https://github.com/coreyfro/xweetx/issues/new?template=show-your-xo.yml). Both help, and we'd love to
see them.

## Want to look inside, or build it yourself?

- [**What's inside**](docs/WHATS-INSIDE.md): how it works, and a map of this repository.
- [**Build it from source**](docs/BUILDING.md): the whole system, on your own Linux machine.
- [**How it was tested**](docs/HOW-WE-TESTED.md): a camera on the bench, and an XO that listens to itself.
- [**Help out**](CONTRIBUTING.md): testers, Sugar veterans and hardware tinkerers are all welcome.

XWEETX was made by one person and an AI team, in the open: Claude as the architect, and Hermes, an agent running on
the owner's own hardware, building and testing on real XOs. Their notes, wrong turns included, are in the
[workshop](workshop/).

It stands on the work of [Sugar Labs](https://www.sugarlabs.org/) and OLPC, but it's an independent community project,
not an official release of either. It's free software under the GPL ([`COPYING`](COPYING)).
