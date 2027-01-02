# The faults we found in Linux, in plain words

For anyone who wants to know what these patches do without reading C. For each: what one sees, why it happens, what the fix does, how we know.

A **driver** is the part of Linux that talks to one piece of hardware. A **register** is a small box of switches in a chip: 32 switches, set all at once.

## 1. USB Ethernet that receives nothing (XO-1)

**What one sees.** A small USB network adapter (chip ADM8513) lights up, but the XO never gets an address.

**Why.** The adapter hands over a parcel and writes its length on the outside. The length includes the two bytes of the label itself. In 2026 somebody added a
sensible safety check: "is the parcel longer than what arrived?" But the check adds the label a second time. 68 bytes arrive, 68 + 2 = 70 is more than 68, away with it. Every
parcel is thrown away.

**The fix.** One line: take the two label bytes off the length first.

**How we know.** Real XO-1: before, 34 parcels arrived and 34 were refused; after, about 175 arrived and none was refused.

## 2. The frozen screen on Linux 7 (XO-1)

**What one sees.** With Linux 7.1 or newer, the picture stops. The laptop goes on working behind it.

**Why.** A driver keeps a note with the address of its chip. In 2026 the note was moved to a new place, a good idea. Four small helper functions still look in the old
place, where the address is 0. So they press switches at address 0, which belong to quite different parts of the computer. The switch that should let the picture move is
never pressed.

**The fix.** The helpers look in the new place.

**How we know.** Real XO-1 with Linux 7.3: frozen before, moving after, with an earlier version of the same fix.

## 3. The silent power chip (XO-4)

**What one sees.** "Flush failed" again and again; no battery level, no power button.

**Why.** The XO-4 has a small helper chip for battery and power. The two talk over a wire on which the helper sets the beat, and Linux listens. After each message Linux wants to
switch off one thing in a register. A change in 2021 made it write only that thing and zeros everywhere else. Among the zeros is the switch "the other side sets the beat". Now both sides
beat the drum, and nobody understands anything after the first message.

On most computers Linux sets the beat itself. There these switches are 0 anyway, so nobody noticed for five years.

**The fix.** Read the register, change only what is meant, write it back.

**How we know.** The virtual XO-4 shows exactly the message of the real one. With an earlier version of the fix, the real XO-4 has not shown it once.

## 4. The missing power switches (XO-4, probably XO-1.75 too)

**What one sees.** No sound card.

**Why.** Parts of the main chip (sound, graphics, camera) can be switched off to save power. One driver tells Linux very early "here are the switches". Since 2025 Linux
answers "too early, I can't take them yet". The driver never listens to the answer. Later the sound part asks for its switch, nobody has it, and it gives up.

**The fix.** Remember the switches, and hand them over a moment later, when Linux is ready. And say so if it goes wrong.

**How we know.** Virtual XO-4: without it no sound card, with it there is one.

## 5. The crash when a sound program closes (XO-4)

**What one sees.** A program opens the sound device and closes it without having played. Linux crashes.

**Why.** On closing, Linux asks "how far did you get?". The driver looks that up in a list which is only made when something is played. There is no list, and it looks anyway.

**The fix.** No list: the answer is 0. A second small patch throws the old list away before making a new one; until now they piled up until the sound memory was full.

**How we know.** Virtual XO-4: crash before, none after. The second one was found by reading.

## 6. The black screen on every new Linux (XO-4 and its relatives)

**What one sees.** Linux 6.19 or newer: a black screen, no message, nothing.

**Why.** When something happens (a key, a tick of the clock), the chip rings a bell, and Linux has to answer the door. This chip has two doorkeepers: a main one, and an old one that
stands behind it. The board file said who is the main one, but for all devices together and not on the old one's own line. In November 2025 Linux began to look only at a
doorkeeper's own line. So the old one believed it was the main one. It looked, saw nobody at its own door, and went back. The bell rings for ever.

**The fix.** One line, in the right place: "my boss is the main one".

**How we know.** Virtual XO-4 with Linux 7.3.11 and 7.4: black before; after, it starts and the clock ticks. 6.18 works either way.

## 7. Restart and switch-off (XO-4), not ready to send

**What one sees.** The laptop says goodbye and stays on.

**Why.** Only the helper chip can cut the power. Linux asks it at the very last moment, when it can no longer send messages.

**The fix.** Ask a little earlier. Command 4b means "off and on again", 4c means "off".

**How we know.** Virtual XO-4: neither command arrived before, the right one after. **Our own first version mixed up the two**, so `reboot` switched the real XO-4 off (12-29). That is why
this one waits for the real machine. The command itself is right: sent by hand, it brought the real XO-4 back in 73 seconds (12-29).

---

**Who did what.** The owner's machines and evenings showed the faults. Claude and Hermes, the AI team, found the causes, wrote the fixes and ran the tests. The owner decides, signs and sends.
