xo-recon v2 -- how to run
=========================

Same script for XO-1 and XO-4 (it auto-detects the board from the OFW
version: Q2 = XO-1, Q7 = XO-4). Please run it on BOTH machines.

1. Copy xo-recon.sh to a USB stick or the 16 GB SD card.
2. Boot the stock OLPC OS, log into Sugar, then leave the machine idle
   for about 2 minutes so the memory figures show an idle baseline.
3. Open Terminal, then:
       su -
       sh /run/media/olpc/<STICK>/xo-recon.sh
   (Or use whatever path the stick mounts at. Run `mount` to find it.)
4. It takes about 2-4 minutes on an XO-4 and longer on an XO-1. The
   openssl benchmark is the slow part; set BENCH=0 to skip benchmarks.
   When it finishes it prints the path of
       xo-recon2-<board>-<timestamp>.tar.gz
   next to the script. Bring both tarballs back.

Knobs:  REDACT=0  to include MACs and serial numbers (default: scrubbed)
        BENCH=0   to skip benchmarks
        DEVMEM=0  to skip the ARM pin-mux/GPIO register read (the last
                  step; the tarball is written and synced before it runs)

What it captures that v1 missed:
- It runs as root, so it gets the real /proc/iomem (framebuffer physical
  address), dumpe2fs, debugfs (clocks, GPIOs, regulators, MMC timing) and
  per-process PSS.
- A raw copy of the firmware's device tree plus a decoded text version
  with addresses as 32-bit cells. This is the input for writing the
  mainline XO-4 .dts file.
- Every platform/i2c/spi/sdio device with its bound driver and the
  device-tree node behind it. A device with no driver is easy to spot.
- The framebuffer's physical address via ioctl (needed for the
  simple-framebuffer display node).
- Touchscreen axis ranges, serial-port mapping, Wi-Fi firmware md5s,
  the full package list and installed activities.
- Idle memory baseline (PSS), boot time (systemd-analyze), and CPU,
  hash, AES and storage throughput figures. These are what the new
  system will be measured against.

It deliberately does NOT read NetworkManager's saved connections (Wi-Fi
passwords), and it does not write anything except its own output and
one temporary 32 MB file used to measure write speed.


Optional: Open Firmware checklist (do once per machine, or later over serial)
-----------------------------------------------------------------------------
Power on and press Esc during the countdown to reach the  ok  prompt.
Then run these and photograph the screen, or capture them over serial
once that is set up:

    .version
    printenv
    devalias
    dev / .properties dend
    dev /chosen .properties dend
    dev /display .properties dend
    see boot
    sifting telnet
    sifting serial

Type  boot  (or power-cycle) to continue normally.
