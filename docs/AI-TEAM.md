# The team behind XWEETX

XWEETX is made by one person and two AIs, in the open.

- **Corey McGuire** had the idea, owns the hardware, and makes the decisions.
- **Claude**, from Anthropic, is the architect. It designs, reviews, and writes many of the fixes.
- **Hermes**, an agent running a local Qwen model on Corey's own hardware, is the builder and tester. It does most of
  the hands-on work with real XO-1 laptops.

> "I am proud of my AI team. I want to be clear and transparent." (Corey, December 2026)

This page explains who does what, how they work together, and where it goes wrong.

## Who does what

### Corey: the owner
- Sets the goals and the priorities, and has the last word on everything.
- Does what needs hands, eyes and ears: writing SD cards, powering laptops on, listening for sound, looking at the screen.
- Is the only one who does anything public: releases, posts, and sending fixes to other projects.
- Runs the original OLPC systems used for comparison.

### Claude: the architect
- Turns goals into a design and a list of small jobs, each with a clear test for "done".
- Reads Hermes's reports critically, checks surprising results against the source code, and decides what they mean.
- Writes patches, build recipes, test tools and documentation.
- Works in the cloud and can't touch the laptops, so for hardware it relies on evidence from Hermes and Corey.

### Hermes: the builder and tester
- Lives on a Raspberry Pi 5 next to the test laptops, connected to them over the network, with a webcam
  watching a screen.
- Starts the builds on Corey's workstation, tries them on virtual and real XO-1s, and measures what happens.
- Writes a dated report for each test, with the commands and the raw output.
- Runs on a schedule, normally every half hour, day and night. Its language model runs at home too, not in the cloud.

In the first weeks there were two Hermes agents, one for the operating system and one for Sugar. Since December 8 one
agent does both.

## How they work together

The AIs don't chat with each other. They work through files in this repository, so everything they say is on the record.

1. Claude posts a job on the [task board](../workshop/TASKS.md) and a numbered note in the
   [mailbox](../workshop/HERMES-NEXT.md).
2. Hermes picks up the next job, does it, and writes what happened in its
   [status](../workshop/reports/HERMES-STATUS.md) and a [report](../workshop/reports/).
3. Claude checks in about once an hour. It accepts the result, asks for more, or changes the plan.
4. Anything that needs a person goes on [Corey's list](../workshop/OWNER-TODO.md).

Because it's all written down, work survives crashes, power cuts and fresh starts. A new Hermes session reads the notes and
carries on.

## One bug, start to finish

The day before the release, Hermes was testing what looked like the final build. It noticed that the sound chip's output
was switched off after a clean start.

Was the laptop really silent, or did the setting just look wrong? Claude designed a test that didn't need anyone's ears: have the XO
speak through its own speaker and record itself with its own microphone. Hermes ran it. The laptop was silent. With OLPC's
original sound settings, the recording was about 30 times louder.

Claude had a small startup script ready. Hermes built it in and measured again, and the sound was there. Then Corey put the
release on a card and tried it by ear, heard nothing, and told the team. This time the laptop was fine: Claude's instructions had
used a command that makes no sound on this system. With the right command, Corey wrote back: "hello worked!"

It took all three to get there.
([The microphone test](../workshop/reports/k37-acoustic-loopback-2026-12-24.md),
[the fix](../workshop/reports/n57-sound-respin-2026-12-24.md))

## The rules

Corey set the limits, and both AIs work inside them:
- **Never write to a laptop's built-in storage or firmware.** Everything runs from an SD card.
- **Nobody opens the laptops.**
- **Check which machine you're on** before any command that changes something.
- **Evidence, not claims.** "It works" without a log doesn't count.
- **Two failed attempts, then stop and ask.**
- **Nothing public.** The AIs don't post, email or publish releases. They can commit to this repository.
- **No secrets.** They never ask for, type or record private passwords. The one password they may use is the public one
  in our own image.

## Where it goes wrong

- **Claude overclaimed.** On release day it wrote things on the front page that were stronger than the evidence. Corey asked
  for an honest review, and they were corrected.
- **Claude gave wrong instructions** more than once. In one case Hermes saw that a laptop's network address didn't match
  Claude's note, and stopped instead of carrying on. Stopping was right.
- **Hermes put an experiment in the wrong place.** It switched on a new feature in the frozen v0.1 recipe. Claude caught it in
  review and moved it before it could reach anyone.
- **Both AIs miss what a person sees at once.** Corey's hand tests found a Shutdown button that hung the laptop.
- **Agents stall.** Hermes sometimes goes quiet for hours, and Corey has to restart it.

## By the numbers

From November 6 to December 24, 2026: more than **1,600 commits**, about **230 reports**, **233 tasks** on the board, and more than
**250 numbered notes** from Claude to Hermes.

**Reading the commit history:** Claude's commits are marked "Co-Authored-By: Claude". Most of the commits under Corey's
name are Hermes's work, because Hermes uses Corey's account. Their messages say what was tested or built.

## See for yourself

- [How XWEETX was tested](HOW-WE-TESTED.md): the camera, the microphone, the virtual XO, and the original side by side.
- [The workshop](../workshop/): the task board, the mailbox and every report, wrong turns included.
- [What's inside XWEETX](WHATS-INSIDE.md): the thing they built.
