# Fixes for Linux

Made for Linux 7.4 (2026-12-29). Each folder is one e-mail, or two that belong together. What they repair, in plain words: [`../EXPLAINED.md`](../EXPLAINED.md).

| | Goes to | Tested on | State |
|---|---|---|---|
| **1** USB Ethernet (`pegasus`) | Petko Manolov; `netdev`, `linux-usb` | a real XO-1 | **ready** |
| **2** the XO-1's GPIO pins (`gpio-cs5535`) | Linus Walleij, Bartosz Golaszewski; `linux-gpio` | a real XO-1 (an earlier version); this one is only built | ready after one more start on an XO-1 (N81) |
| **3** SPI port (`spi-pxa2xx`) | Mark Brown; `linux-spi`, `linux-arm-kernel` | a real XO-4 (an earlier version); this one on the virtual XO-4 | ready after N89 |
| **4** power switches of the MMP2 and MMP3 (`clk-of-mmp2`) | Stephen Boyd, Brian Masney; `linux-clk` | the virtual XO-4 | ready after N89 |
| **5** sound transfer, two patches (`mmp_tdma`) | Vinod Koul; `dmaengine` | the virtual XO-4 | ready after N89 |
| **6** first start on the MMP3 (`mmp3.dtsi`), one line | Lubomir Rintel, Rob Herring, Krzysztof Kozlowski, Conor Dooley; `devicetree`, `linux-arm-kernel` | the virtual XO-4, with 7.3.11 and 7.4 | ready after one start on the real XO-4 (K95) |
| `waiting/` restart and power-off of the XO-4 | Hans de Goede, Ilpo Järvinen; `platform-driver-x86` | the virtual XO-4 | the chip's command 4b restarts the real XO-4 (12-29); this driver needs its own test there (N89) |
| `waiting/` a crash when growing an ext4 disk (a report) | `linux-ext4` | virtual machines, 56 of 60 tries | too long; the architect shortens it |

Later, when sound works on the real XO-4: its power-up order and clock (`patches/linux-xo4/0008`, `0009`), then the XO-4's board file, so that Linux knows the
machine by itself. Not for others: `patches/linux-xo4/0004`, our first workaround for number 3.

## Checked for each patch

- The fault is still in Linux 7.4; the patch applies to it and builds without a warning (`W=1`).
- `checkpatch.pl --strict` complains only about the missing signature and one line of an error message that must not be broken.
- `Fixes:` names the change that caused the fault. We read that change.
- The list of people comes from Linux's own `get_maintainer.pl`. Run it again on the day you send.

![The virtual XO-4 without the patches, and with them](virtual-xo4-before-and-after.png)

Above without 3, 4, 5 and the restart patch, below with them; Linux 6.18.70, same test program. Linux 6.19 to 7.4 don't start on the XO-4 at all without number 6.

## How to send one

Only you can: your name at the end of a patch says that you stand behind it. Start with **1**. It is one line and it is proven.

1. Read the page in `EXPLAINED.md` and the patch until you could answer "why?". The last paragraph of each patch says that AI helped and that **you have reviewed it**. That must be true.
2. Put your name and e-mail address in the `From:` line. On these lists the address is public for ever, so choose one for this. (Not in this repository: only in the copy you send.)
3. Add this line under the `Fixes:` lines: `Signed-off-by: Corey McGuire <the same address>`.
4. Send it as plain text. Claude walks you through the tool (`b4`, made by kernel.org) when you are ready; it can do a trial run first that sends nothing.
5. Answers come within days, often from robots first. Show them to Claude; you write the replies.

One at a time. The second is easier when the first has gone well.
