# Lid, power button and folding flat

*Tasks Q2 and Q3, 2027-01-01. Built and tested in a virtual computer; not yet tried on an XO. For v0.2.*

Until now our system ignored all three. The kernel always reported them, but nobody listened. `xo-buttons` listens now: one
small C program ([`package/xo-power/src/xo-buttons.c`](../package/xo-power/src/xo-buttons.c)), started by `S13xo-buttons`.

| You do | It does |
|---|---|
| close the lid | switches the screen light off; keys, touchpad and touch screen do nothing |
| open the lid | brings all of it back |
| press the power button briefly | switches the screen light off; any key, a touch or the button brings it back |
| hold the power button | nothing: the laptop's own firmware switches it off, as always |
| fold the screen flat (e-book) | keyboard and touchpad do nothing, the eight game buttons go on working |

The game buttons are the keys of the number pad, as X's XO keyboards and the original activities expect: the left four are the
directions, circle is Page Up, cross Page Down, square Home, tick End.

## It isn't sleep

The laptop goes on running, so the battery still empties, only more slowly. We don't know yet by how much. The original really
slept, even between two keystrokes. That needs the kernel's suspend on both XOs, with Wi-Fi, sound and the screen chip coming back
every time: weeks of work, after v0.2.0.

## When something goes wrong

- A lid switch that reports nonsense can't lock anybody out: only a change counts, and the power button always brings the light back.
- If the program ends, Linux gives the keyboard back. If it crashes in the dark, a restart of the laptop brings the light.
- A USB keyboard is never switched off. It doesn't bring the light back either.

## Low battery

Sugar switches the laptop off at 5 %. New in v0.2: a notice at 15 %, and a one-minute countdown before the end that the charger
stops (`patches/v0.2/sugar3/0014`). Tested without an XO; K34 tries it on a real battery.

## Tests

`sh scripts/test-xo-buttons.sh KERNEL [CC]` makes up a lid, a power button, a keyboard and a touch screen in a tiny virtual
computer, and checks what X would hear. Seven seconds.

## Open

- Turning the picture with the button on the screen: the key has its name now (`rotate_display`), nothing acts on it yet.
- On the real XOs: does the light really go off, and how many watts does that save? (K86)
