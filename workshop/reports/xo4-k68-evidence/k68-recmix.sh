#!/bin/sh
# K68 step 4 (A-421 sec.4): mic-off loopback test on the real XO-4.
# Save the four RECMIX values, MIC captures off, OUTMIX captures on,
# run hear.py once (unchanged), put the saved values back and show them.
cd /root || exit 1

getval() {
  amixer -c 0 cget "numid=$1" 2>&1 | sed -n 's/^[[:space:]]*:[[:space:]]*values=\(.*\)$/\1/p'
}

{ amixer -c 0 cget numid=22; amixer -c 0 cget numid=27; amixer -c 0 cget numid=21; amixer -c 0 cget numid=28; } > k68-recmix-before.txt 2>&1

V22=$(getval 22); V27=$(getval 27); V21=$(getval 21); V28=$(getval 28)
echo "saved: 22=$V22 27=$V27 21=$V21 28=$V28"
for v in "$V22" "$V27" "$V21" "$V28"; do
  [ -n "$v" ] || { echo "ERROR: empty value read; aborting WITHOUT any change"; exit 1; }
done

amixer -c 0 cset numid=22 off >/dev/null 2>&1
amixer -c 0 cset numid=27 off >/dev/null 2>&1
amixer -c 0 cset numid=21 on  >/dev/null 2>&1
amixer -c 0 cset numid=28 on  >/dev/null 2>&1

{ amixer -c 0 cget numid=22; amixer -c 0 cget numid=27; amixer -c 0 cget numid=21; amixer -c 0 cget numid=28; } > k68-recmix-during.txt 2>&1
echo "--- during (22/27 must read off, 21/28 on):"
grep values k68-recmix-during.txt

hear.py > k68-hear3.txt 2>&1
echo "hear3-exit=$?"

amixer -c 0 cset numid=22 "$V22" >/dev/null 2>&1
amixer -c 0 cset numid=27 "$V27" >/dev/null 2>&1
amixer -c 0 cset numid=21 "$V21" >/dev/null 2>&1
amixer -c 0 cset numid=28 "$V28" >/dev/null 2>&1

{ amixer -c 0 cget numid=22; amixer -c 0 cget numid=27; amixer -c 0 cget numid=21; amixer -c 0 cget numid=28; } > k68-recmix-restored.txt 2>&1
echo "--- restored (must equal before):"
grep values k68-recmix-restored.txt
echo "--- hear3 output:"
cat k68-hear3.txt
echo "cache_bypass=$(cat /sys/kernel/debug/regmap/0-001a/cache_bypass)"