# Hardware report 2026-11-12: XO-4 first boot (owner at the keyboard; no serial cable)

Card: the d11c5c7 image (8 GB card from the XO-1, `\BOOT` dated 2026-11-11 23:23). Firmware Q7C07.

## Attempt 1
* `dir u:` / `dir usb:` / `dir sd:`: "Can't open directory" (the XO-4's aliases are `ext:` for the SD slot,
  `int:`/`emmc:` for the eMMC and `u:` for a USB disk; there is no `sd:` or `usb:`).
* `dir ext:` lists `BOOT`; `boot ext:\boot\olpc.fth`: **our script ran and took the XO-4 branch**
  (`OLPC Modern: XO-4 (ARM) -- loading \boot\zimage.xo4`; `Boot device: /sd/sdhci@d4280000/disk:\boot\zimage.xo4`).
  **M0 passes on the XO-4.**
* Then nothing: the screen kept the firmware's text for 3+ minutes, and no new DHCP client appeared.

## Reading
The kernel either never got far, or it runs without display and USB. The XO-4 kernel config can drive the
screen (simpledrm + fbdev emulation + fbcon), so a running kernel with a working framebuffer would have shown text.
Candidates, most likely first: an early hang (second-core bring-up on this firmware; machine/DTB handoff), the
framebuffer driver deferring on its clocks, or the kernel cutting the firmware's display/USB clocks at
`late_initcall` (`clk_disable_unused`).

## Attempt 2 (prepared, architect): make the laptop show how far it gets
* **Storage LED heartbeat** (gpio 10, `CONFIG_LEDS_TRIGGER_HEARTBEAT`): blinking = kernel alive, drivers loading.
* `maxcpus=1`: rules out second-core bring-up.
* Framebuffer without a `clocks` property, plus `clk_ignore_unused`: the display no longer waits for the clock
  driver, and the firmware's display and USB clocks stay on.
All three are temporary diagnostics, marked in the DTS, to be removed once the XO-4 boots.

| Attempt 2 shows | Meaning | Next |
|---|---|---|
| Kernel text on screen | the display path works; read where it stops | follow the text |
| Screen unchanged, LED blinking | the kernel runs; display and USB fail | display/USB device-tree work; serial won't help (it rides on USB) |
| Screen unchanged, LED dark | it dies before driver init | handoff/early boot; next: check the appended DTB is used at all |
