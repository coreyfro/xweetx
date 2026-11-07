# Raspberry Pi 5 side of the robot client

**Untested:** written without a Pi to test on. Expect small fixes on the first real run.

The CoderBot UI is a web app and too heavy for an XO's browser. So **Chromium runs
on the Pi**, and the XO displays it over **X2Go/NX**, which compresses and caches X11
traffic and is light on the XO's CPU.

```
[Pi 5]  CoderBot server ── Chromium --kiosk ── x2goserver/nxagent ──┐ Wi-Fi hotspot
[XO]    pyhoca-cli / nxproxy ── X server ── reflective screen ◄─────┘ (10.42.0.1)
```

## On each Pi (once)
```sh
sudo ./setup-hotspot.sh CoderBot-01 'a-long-passphrase' 6      # channels 1/6/11 per robot
sudo ./setup-x2go-kiosk.sh http://localhost/                    # CoderBot UI URL
sudo ./add-xo-key.sh xo01.pub                                   # each XO's public key
```

## On the XO (once the OLPC Modern image has nx-libs + pyhoca-cli: WP-09)
```sh
pyhoca-cli --server 10.42.0.1 -u robot --ssh-privkey ~/.ssh/robot_ecdsa \
    -c /usr/local/bin/coderbot-kiosk --link adsl --pack 16m-jpeg-7 \
    --geometry 1200x900 --sound none
```
The flag names are from memory; check `pyhoca-cli --help`. Whatever spelling it uses, keep the same
settings: link `adsl`, JPEG quality around 7, 1200×900, no sound.

## Why these settings
* **2.4 GHz, WPA2-CCMP, PMF off, no WPA3:** the XO-1's Marvell 88W8388 firmware can't do
  more. A connection failure from the XO-1 is most likely PMF or WPA3 being switched on.
* **Power save off on both ends:** Wi-Fi power saving adds latency spikes that make
  dragging Blockly blocks feel sticky.
* **High contrast:** in sunlight the XO's screen is a reflective monochrome panel.
  Thin pale-grey lines wash out. CoderBot's own CSS may need a high-contrast tweak too.
