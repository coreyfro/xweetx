# XWEETX

**Dust off your XO. It still has some fun left in it!**

![An OLPC XO-1 running modern Sugar](docs/photos/xo1-sugar-home.jpg)

For over a decade, the XO has been mostly left behind. For as long, I have been trying to modernize it! After several aborted attempts, and after a personal deep dive into agentic development, one of my first missions was to apply my new skills and my growing fleet of robotic partners to the **OLPC XO-1**, the lovable green laptop from 2007.

Sure, from a performance standpoint, it is an anemic little thing; but in terms of promise and potential, it is a well which has been left untapped.

**There's still nothing quite like an XO.** It has a screen you can read in full sunlight, a sealed rubber keyboard, and no fan or hard drive to wear out. It folds flat into an e-reader, has a handle for small hands, and was designed from the start to be opened up and repaired. It was built to go places most laptops can't.

What it needed was modern software!

XWEETX (say "Zweetz") brings today's Sugar and a maintained Linux to a 2007 laptop with 256 MB of memory. It's an independent project that builds on the heroic work of OLPC and Sugar Labs. Our own work is GPL, and we want our fixes to go back upstream.

## Merry XO-Mas!

**12/24/2026:** Our humble beginning, v0.1, brings modern Sugar and two current Linux kernels (6.18 LTS and 7.4) to the XO-1.

It runs from an SD card and leaves the laptop's own software alone. Pull the card, and your XO is just as it was.

**v0.1 is for people who love these machines.** It's an early release, but still a lot of fun.

## Where we're going

**v0.2** is an optimization pass for the XO-1, a big step toward parity with the last OLPC OS, and, if all goes well, the XO-4 **on the same SD card!**

**Then we're going to try the impossible:** modern web browsing on a machine without the RAM to run a single modern page! XIOX (say "Ziox"), our program and protocol, will do the heavy lifting on another computer and draw the controls on the XO, so it feels local. It will open up the modern web, but its main purpose is educational web apps running on hardware you own: robots, Internet-in-a-Box, and more.

**And we want robots:** TurtleBlocks driving [Butiá](https://www.fing.edu.uy/inco/proyectos/butia/), the classroom robot from Uruguay that uses an XO as its brain.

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
card. Then Sugar asks your name and favorite colors, and you're home.

**Is my XO unlocked?** Press **Esc** right after power-on. If you get an `ok` prompt, it is. If not, OLPC offers
[firmware that unlocks an XO for good](https://wiki.laptop.org/go/Persistent_developer_key_firmware) (the wiki asks
for a login and shows it to you). It rewrites the laptop's firmware, so follow OLPC's steps exactly.
**Not for the earliest prototypes:** newer firmware can ruin test builds B1 and B2 (a label under the battery says which one you have).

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
