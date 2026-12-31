# N49 — Paint (2026-12-31, clean re-measure)

## Verdict: SHARE NOT POSSIBLE — ShareButton disabled by design in this image.

## Evidence chain
1. `/usr/share/sugar/activities/Paint.activity/activity/activity.info` declares
   `max_participants = 1` (bundle_id `org.laptop.Oficina` — this image's own
   naming for the Paint activity; exec `OficinaActivity.OficinaActivity`).
2. sugar-toolkit-gtk3 0.122 `src/sugar3/activity/widgets.py:152-153`
   (ShareButton.__init__):
       if activity.max_participants == 1:
           self.props.sensitive = False
3. AT-SPI states (fresh process, live session, 01:58):
   `Privado [button] ENABLED=False SENSITIVE=False` at (533,53,53,55),
   while the adjacent `Descripción [button]` is ENABLED=True — the toolbar
   is not frozen; the ShareButton alone is insensitive.
4. One XTEST click (120 ms hold) at the button center (559,80) with no AT-SPI
   client connected: no palette opened, no state change (screendump hashes
   before/after differ only by cursor position; AT-SPI tree unchanged).
   Consistent with an insensitive widget.

## How the toolbar was opened (for the record)
The ActivityToolbarButton is the leftmost activity-toolbar button (the Paint
icon at (54,0,53,53), center (80,26)) — standard sugar3 pattern
(activity.py inserts it at position 0). ONE click on it docks the
ActivityToolbar (TitleEntry + Descripción + Privado) at y=53..108.
A second click toggles it closed. The mouse pointer rendered in screenshots
can be mistaken for a toolbar element (it sat on the disabled button).

## max_participants across the five N49 activities (same image, A guest)
| Activity      | bundle_id                      | max_participants |
|---------------|--------------------------------|------------------|
| Paint         | org.laptop.Oficina             | 1  -> disabled   |
| TurtleBlocks  | org.laptop.TurtleArtActivity   | (not declared)   |
| Memorize      | org.laptop.Memorize            | 2                |
| Read          | org.laptop.sugar.ReadActivity  | 10               |
| Calculate     | org.laptop.Calculate           | 10               |

No Paint max_participants patch exists in the xweetx repo
(package/sugar-toolkit-gtk3 patches are unrelated) — the declaration ships
with the image.

## Relation to A-226
A-226 listed a TurtleBlocks end-to-end fail with a proposal to SET
max_participants=1 as a package patch. Paint already carries it, so for
Paint the honest row is: share button present, disabled, sharing not
possible without an image change (architect's call — rule 12).
