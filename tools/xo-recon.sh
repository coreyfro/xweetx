#!/bin/sh
# xo-recon.sh v2 -- read-only hardware/software recon for OLPC XO laptops
# (XO-1, XO-1.5, XO-1.75, XO-4). Feeds the mainline-kernel / device-tree /
# userspace modernization project.
#
# RUN AS ROOT, from a booted stock OLPC OS, ideally with Sugar up and idle
# for ~2 minutes (so the memory/process baseline is meaningful):
#
#     su -
#     sh /path/to/xo-recon.sh            # output next to the script
#     sh /path/to/xo-recon.sh /some/dir  # or into /some/dir
#
# Environment knobs (defaults in brackets):
#   REDACT=1  scrub MACs, serial numbers, UUIDs, mfg-data secrets       [1]
#   BENCH=1   run short non-destructive benchmarks (~1-2 min)           [1]
#   DEVMEM=1  ARM only: read-only dump of pin-mux (MFPR) + GPIO regs    [1]
#
# What it does NOT do: no writes to internal storage, no firmware/EC/OFW
# changes, no reading of Wi-Fi credentials (NetworkManager
# system-connections is deliberately skipped). The only writes are the
# output directory, plus one 32 MB temporary file used to measure write speed
# of the output filesystem (BENCH=1, skipped on tmpfs), deleted at once.

set -u
VERSION=2.1
REDACT=${REDACT:-1}
BENCH=${BENCH:-1}
DEVMEM=${DEVMEM:-1}
PATH=$PATH:/sbin:/usr/sbin:/usr/local/sbin:/usr/local/bin

if [ "$(id -u)" != 0 ] && [ "${ALLOW_NONROOT:-0}" != 1 ]; then
    echo "xo-recon: must run as root (use: su -). Aborting." >&2
    exit 1
fi

have() { command -v "$1" >/dev/null 2>&1; }
TO=""; have timeout && TO="timeout 60"
TO_SHORT=""; have timeout && TO_SHORT="timeout 5"
PY=""; for p in python3 python python2; do have $p && { PY=$p; break; }; done

# ---------------------------------------------------------------- board id
DT=${DT:-}
if [ -z "$DT" ]; then
    for d in /proc/device-tree /sys/firmware/devicetree/base /ofw; do
        [ -d "$d" ] && [ -n "$(ls "$d" 2>/dev/null)" ] && { DT=$d; break; }
    done
fi
dtstr() { [ -n "$DT" ] && [ -f "$DT/$1" ] && tr '\000' ' ' < "$DT/$1" | sed 's/ *$//'; }
FW=$(dtstr openprom/model)
ARCH=$(uname -m)
FWVER=$(echo "$FW" | grep -o 'Q[0-9][A-Z][0-9][0-9]' | head -1)
case "$FWVER" in
    Q2*) BOARD=xo-1 ;;   Q3*) BOARD=xo-1.5 ;;
    Q4*) BOARD=xo-1.75 ;; Q7*) BOARD=xo-4 ;;
    *)   case "$ARCH" in i?86) BOARD=x86-unknown ;; arm*) BOARD=arm-unknown ;; *) BOARD=unknown ;; esac ;;
esac

STAMP=$(date -u +%Y%m%dT%H%M%SZ)
BASE=${1:-$(cd "$(dirname "$0")" && pwd)}
if ! ( mkdir -p "$BASE" && touch "$BASE/.xo-recon-w" && rm -f "$BASE/.xo-recon-w" ) 2>/dev/null; then
    BASE=/tmp
fi
NAME="xo-recon2-$BOARD-$STAMP"
OUT="$BASE/$NAME"
mkdir -p "$OUT" || { echo "cannot create $OUT" >&2; exit 1; }
ERR="$OUT/errors.log"; : > "$ERR"
echo "xo-recon $VERSION: board=$BOARD fw=${FWVER:-?} -> $OUT" >&2

# ---------------------------------------------------------------- helpers
scrub() {
    if [ "$REDACT" = 1 ]; then
        sed -e 's/\([0-9A-Fa-f]\{2\}[:-]\)\{5\}[0-9A-Fa-f]\{2\}/XX:XX:XX:XX:XX:XX/g' \
            -e 's/xo-[0-9a-fA-F]\{2\}-[0-9a-fA-F]\{2\}-[0-9a-fA-F]\{2\}/xo-XX-XX-XX/g' \
            -e 's/^\(Serial[[:space:]]*:\).*/\1 REDACTED/' \
            -e 's/\(SERIAL_NUMBER=\).*/\1REDACTED/' \
            -e 's/\(serial_number:\).*/\1REDACTED/' \
            -e 's/[0-9a-fA-F]\{8\}-[0-9a-fA-F]\{4\}-[0-9a-fA-F]\{4\}-[0-9a-fA-F]\{4\}-[0-9a-fA-F]\{12\}/UUID-REDACTED/g'
    else
        cat
    fi
}
SEC=/dev/null
section() {
    SEC="$OUT/$1.txt"
    printf '### %s   (xo-recon %s, board=%s, fw=%s)\n' "$1" "$VERSION" "$BOARD" "${FWVER:-?}" > "$SEC"
    echo ">> $1" >&2
}
hdr() { printf '\n--- %s\n' "$*" >> "$SEC"; }
# run LABEL CMD ARGS...   (binary commands only)
run() {
    lbl=$1; shift
    hdr "$lbl"
    if ! have "$1"; then echo "(not installed: $1)" >> "$SEC"; return; fi
    $TO "$@" 2>&1 | scrub >> "$SEC"
}
# runsh LABEL 'shell snippet'   (no script functions inside)
runsh() { hdr "$1"; $TO sh -c "$2" 2>&1 | scrub >> "$SEC"; }
# catf FILE...  (each readable file, with header)
catf() {
    for f in "$@"; do
        [ -f "$f" ] && [ -r "$f" ] || continue
        hdr "$f"
        $TO cat "$f" 2>&1 | scrub >> "$SEC"
    done
}
# attrs DIR NAME...  print NAME=value for each existing attribute file
attrs() {
    d=$1; shift
    for a in "$@"; do
        [ -r "$d/$a" ] && [ -f "$d/$a" ] && printf '  %s=%s\n' "$a" "$(tr '\n' ' ' < "$d/$a" 2>/dev/null | sed 's/ *$//')"
    done
}
lnk() { [ -e "$1" ] && basename "$(readlink -f "$1")" 2>/dev/null; }
ofpath() { [ -e "$1/of_node" ] && readlink -f "$1/of_node" | sed -e 's#.*/device-tree##' -e 's#.*/devicetree/base##'; }
now() { t=$(date +%s.%N 2>/dev/null); case "$t" in *N*) date +%s ;; *) echo "$t" ;; esac; }
since() { awk -v a="$1" -v b="$(now)" 'BEGIN{printf "%.3f s\n", b-a}'; }

# ================================================================ 00 meta
section 00_meta
{
    echo "xo-recon version : $VERSION"
    echo "board (derived)  : $BOARD"
    echo "openprom/model   : $FW"
    echo "root model       : $(dtstr model)"
    echo "root compatible  : $(dtstr compatible)"
    echo "uname -m         : $ARCH"
    echo "date -u (RTC may be wrong): $(date -u)"
    echo "uptime           : $(cat /proc/uptime)"
    echo "devicetree src   : ${DT:-none}"
    echo "python           : ${PY:-none}"
    echo "REDACT=$REDACT BENCH=$BENCH DEVMEM=$DEVMEM"
    echo
    echo "tool availability:"
    for t in iw ip ethtool nmcli NetworkManager wpa_supplicant iwctl dbus-daemon rfkill \
             lspci lsusb lsblk blkid fdisk sfdisk dumpe2fs mtdinfo ubinfo \
             amixer aplay xrandr xdpyinfo xinput evtest fbset dtc openssl \
             systemd-analyze rpm hwclock olpc-hwinfo timeout busybox gcc; do
        printf '  %-16s %s\n' "$t" "$(command -v $t 2>/dev/null || echo -)"
    done
} >> "$SEC"

# ================================================================ 01 identity
section 01_identity
run "uname -a" uname -a
catf /proc/version /proc/cmdline /etc/os-release /etc/olpc-release /etc/issue \
     /etc/fedora-release /boot/olpc_build /etc/olpc-build
run "olpc-hwinfo model" olpc-hwinfo model
hdr "OFW / EC identity from device tree"
for p in openprom/model openprom/built-on openprom/source-url ec-name ec-version \
         openprom/ec-name model compatible banner-name; do
    v=$(dtstr "$p"); [ -n "$v" ] && printf '  /%s = %s\n' "$p" "$v" >> "$SEC"
done
hdr "security state"
{
    for d in /security /bootpart/security /versions; do
        [ -d "$d" ] && { echo "  $d:"; ls -la "$d" 2>&1 | sed 's/^/    /'; }
    done
    if [ -n "$DT" ] && [ -d "$DT/mfg-data" ]; then
        for t in wp ww; do
            [ -e "$DT/mfg-data/$t" ] && echo "  mfg-data tag '$t' PRESENT" || echo "  mfg-data tag '$t' absent"
        done
        echo "  (wp present = security enabled; ww = disabled; persistent-devkey firmware also disables)"
    fi
} 2>&1 | scrub >> "$SEC"
hdr "mfg-data tags (values shown only for non-identifying tags)"
if [ -n "$DT" ] && [ -d "$DT/mfg-data" ]; then
    for f in "$DT"/mfg-data/*; do
        t=$(basename "$f")
        case "$t" in
            MN|LA|KM|KL|KV|KA|TS|SS|BV|MS|CC|LO|wp|ww|name)
                printf '  %-4s = %s\n' "$t" "$(tr '\000' ' ' < "$f" | tr -cd '[:print:]')" ;;
            *)  printf '  %-4s = REDACTED-or-binary (%s bytes)\n' "$t" "$(wc -c < "$f" | tr -d ' ')" ;;
        esac
    done >> "$SEC"
fi

# ================================================================ 02 cpu
section 02_cpu
catf /proc/cpuinfo
run "lscpu" lscpu
hdr "caches (sysfs)"
for c in /sys/devices/system/cpu/cpu0/cache/index*; do
    [ -d "$c" ] && { echo "  ${c##*/}:"; attrs "$c" level type size ways_of_associativity coherency_line_size number_of_sets; }
done >> "$SEC" 2>&1
runsh "cpufreq" 'grep -r . /sys/devices/system/cpu/cpu*/cpufreq/ 2>/dev/null | grep -v stats/trans_table; grep -r . /sys/devices/system/cpu/cpufreq/ 2>/dev/null'
runsh "cpuidle" 'for s in /sys/devices/system/cpu/cpu0/cpuidle/state*; do [ -d $s ] && echo "$s: $(cat $s/name) latency=$(cat $s/latency) usage=$(cat $s/usage) time=$(cat $s/time)"; done; grep . /sys/devices/system/cpu/cpuidle/* 2>/dev/null'
runsh "cpu online/possible" 'grep . /sys/devices/system/cpu/online /sys/devices/system/cpu/possible /sys/devices/system/cpu/present 2>/dev/null'
case "$ARCH" in i?86|x86*)
    runsh "x86 feature flags of interest" 'for f in fpu tsc cx8 cmov mmx mmxext 3dnow 3dnowext sse sse2 nopl pae nx; do if grep -qw $f /proc/cpuinfo; then echo "  $f: yes"; else echo "  $f: no"; fi; done' ;;
esac
catf /proc/interrupts /proc/softirqs
runsh "dmesg: cpu/cache/l2/smp/vfp lines" 'dmesg | grep -iE "cpu|l2|tauros|cache|smp|vfp|neon|iwmmxt|geode|bogomips|twd|timer|clocksource" | head -150'

# ================================================================ 03 memory
section 03_memory
catf /proc/meminfo /proc/iomem /proc/ioports /proc/swaps /proc/buddyinfo /proc/vmstat
run "free -m" free -m
runsh "lowmem/highmem, vmalloc, cma from dmesg" 'dmesg | grep -iE "memory|highmem|lowmem|vmalloc|cma|reserved|coherent|zone" | head -80'
runsh "vmallocinfo (summary by caller)" 'awk "{print \$3}" /proc/vmallocinfo 2>/dev/null | sort | uniq -c | sort -rn | head -40'

# ================================================================ 04 kernel
section 04_kernel
KCFG="$OUT/kernel-config.txt"
if [ -r /proc/config.gz ]; then zcat /proc/config.gz > "$KCFG" 2>>"$ERR"
else
    for c in /boot/config-"$(uname -r)" /boot/config-"$(uname -r)".xz /boot/config-*; do
        [ -r "$c" ] || continue
        case "$c" in
            *.xz) if have xzcat; then xzcat "$c" > "$KCFG" 2>>"$ERR"
                  else cp "$c" "$OUT/kernel-config.txt.xz"; echo "xzcat missing: kept $c compressed" >> "$ERR"; fi ;;
            *) cat "$c" > "$KCFG" ;;
        esac
        break
    done
fi
hdr "kernel config"; { if [ -s "$KCFG" ]; then echo "saved to kernel-config.txt ($(wc -l < "$KCFG") lines)"
    elif [ -s "$OUT/kernel-config.txt.xz" ]; then echo "saved compressed as kernel-config.txt.xz (no xzcat here)"
    else echo "NOT FOUND"; fi; } >> "$SEC"
catf /proc/modules /proc/filesystems /proc/devices /proc/misc /proc/crypto
runsh "module parameters" 'grep -r . /sys/module/*/parameters/ 2>/dev/null | head -600'
runsh "firmware files (with md5, for exact-version matching)" 'find /lib/firmware /usr/lib/firmware \( -path "*mrvl*" -o -path "*libertas*" -o -name "usb8*" -o -name "sd8*" -o -name "*olpc*" -o -name "*.fw" \) -type f 2>/dev/null | while read f; do echo "$(md5sum "$f" | cut -c1-32) $(wc -c < "$f") $f"; done'
runsh "no-screwdriver debug channels: USB-serial / USB-Ethernet / gadget drivers available to this kernel" 'k=/lib/modules/$(uname -r); find $k \( -name "usbserial*" -o -name "ftdi_sio*" -o -name "pl2303*" -o -name "cp210x*" -o -name "ch341*" -o -name "asix*" -o -name "ax88179*" -o -name "cdc_ether*" -o -name "r8152*" -o -name "smsc95xx*" -o -name "g_serial*" -o -name "g_ether*" -o -name "netconsole*" -o -name "ramoops*" \) 2>/dev/null; grep -E "USB_SERIAL|USB_NET_|USB_USBNET|NETCONSOLE|PSTORE|RAMOOPS|USB_GADGET|USB_OTG|USB_MV_UDC|USB_EHCI" '"$KCFG"' 2>/dev/null | grep -v "^#"; echo "udc: $(ls /sys/class/udc 2>/dev/null)"; for s in sshd dropbear telnetd; do echo "$s: $(command -v $s 2>/dev/null || echo -)"; done; systemctl is-enabled sshd 2>/dev/null'
runsh "firmware loading in dmesg" 'dmesg | grep -iE "firmware|fw " | head -60'
runsh "kernel cmdline-relevant boot lines" 'dmesg | head -60'

# ================================================================ 05 device tree
section 05_devicetree
if [ -n "$DT" ]; then
    RAW="$OUT/devicetree-raw"
    mkdir -p "$RAW"
    cp -R "$DT/." "$RAW/" 2>>"$ERR"
    if [ "$REDACT" = 1 ]; then
        find "$RAW" -type f \( -name local-mac-address -o -name mac-address -o -name serial-number \
            -o -name system-id -o -name uuid -o -name 'serial#' \) 2>/dev/null |
            while read f; do printf 'REDACTED' > "$f"; done
        if [ -d "$RAW/mfg-data" ]; then
            for f in "$RAW"/mfg-data/*; do
                case "$(basename "$f")" in
                    MN|LA|KM|KL|KV|KA|TS|SS|BV|MS|CC|LO|wp|ww|name) ;;
                    *) printf 'REDACTED' > "$f" ;;
                esac
            done
        fi
    fi
    if [ -r /sys/firmware/fdt ]; then
        if [ "$REDACT" = 1 ]; then echo "(/sys/firmware/fdt exists; not copied because REDACT=1 - blob holds MAC/serial)" >> "$SEC"
        else cp /sys/firmware/fdt "$OUT/firmware.fdt"; fi
    fi
    hdr "decoded tree (strings as text, everything else as big-endian 32-bit cells)"
    ( cd "$RAW" && find . -type f | sort ) | while read f; do
        p=${f#.}
        sz=$(wc -c < "$RAW/$f" | tr -d ' ')
        first=$(head -c1 "$RAW/$f" | od -An -tx1 | tr -d ' \n')
        nonprint=$(tr -d '[:print:]\000\t' < "$RAW/$f" | head -c1 | wc -c | tr -d ' ')
        if [ "$sz" -gt 0 ] && [ "$nonprint" = 0 ] && [ "$first" != 00 ]; then
            printf '%s [%s] "%s"\n' "$p" "$sz" "$(tr '\000' '|' < "$RAW/$f" | sed 's/|$//')"
        elif [ "$sz" = 0 ]; then
            printf '%s [0] (flag)\n' "$p"
        else
            cells=$(head -c 1024 "$RAW/$f" | od -An -tx1 -v | tr -s ' \n' '\n' | grep . |
                    awk '{printf "%s",$0; n++; if(n%4==0) printf " "} END{print ""}')
            [ "$sz" -gt 1024 ] && cells="$cells ...(truncated, see devicetree-raw)"
            printf '%s [%s] <%s>\n' "$p" "$sz" "$cells"
        fi
    done >> "$SEC" 2>>"$ERR"
else
    echo "no device tree found (/proc/device-tree, /sys/firmware/devicetree/base, /ofw)" >> "$SEC"
fi

# ================================================================ 06 buses
section 06_buses
run "lspci -nnvv" lspci -nnvv
run "lspci -xxx (config space)" lspci -xxx
run "lsusb -v" lsusb -v
hdr "usb devices (sysfs)"
for d in /sys/bus/usb/devices/*; do
    [ -f "$d/idVendor" ] || continue
    printf '%s %s:%s speed=%s driver=%s "%s %s"\n' "${d##*/}" "$(cat "$d/idVendor")" "$(cat "$d/idProduct")" \
        "$(cat "$d/speed" 2>/dev/null)" "$(lnk "$d/driver")" "$(cat "$d/manufacturer" 2>/dev/null)" "$(cat "$d/product" 2>/dev/null)"
    for i in "$d"/*:*; do [ -d "$i" ] && printf '    %s class=%s driver=%s\n' "${i##*/}" "$(cat "$i/bInterfaceClass" 2>/dev/null)" "$(lnk "$i/driver")"; done
done 2>/dev/null | scrub >> "$SEC"
for bus in platform i2c spi sdio mmc serio amba pnp; do
    [ -d /sys/bus/$bus/devices ] || continue
    hdr "$bus devices (name, bound driver, OF node)  -- driver=NONE means unbound"
    for d in /sys/bus/$bus/devices/*; do
        [ -e "$d" ] || continue
        drv=$(lnk "$d/driver"); [ -z "$drv" ] && drv=NONE
        extra=""
        [ -r "$d/name" ] && extra="$extra name=$(cat "$d/name")"
        [ -r "$d/modalias" ] && extra="$extra modalias=$(cat "$d/modalias")"
        [ -r "$d/vendor" ] && extra="$extra vendor=$(cat "$d/vendor") device=$(cat "$d/device" 2>/dev/null)"
        [ -r "$d/type" ] && extra="$extra type=$(cat "$d/type")"
        printf '  %s driver=%s of=%s%s\n' "${d##*/}" "$drv" "$(ofpath "$d")" "$extra"
    done 2>/dev/null | scrub >> "$SEC"
done
hdr "serial ports"
{
    cat /proc/tty/driver/serial 2>/dev/null
    ls /proc/tty/driver/ 2>/dev/null | sed 's/^/  driver: /'
    for t in /sys/class/tty/ttyS* /sys/class/tty/ttyMFD* /sys/class/tty/ttyPXA*; do
        [ -e "$t/device" ] && echo "  ${t##*/} -> $(readlink -f "$t/device") of=$(ofpath "$t/device")"
    done
    grep -i -E "tty|uart|serial" /proc/devices
} >> "$SEC" 2>/dev/null

# ================================================================ 07 debugfs (read-only, whitelisted files)
section 07_debugfs
DBG=/sys/kernel/debug; DBG_MOUNTED=0
if ! grep -q " $DBG debugfs" /proc/mounts 2>/dev/null; then
    mount -t debugfs none "$DBG" 2>>"$ERR" && DBG_MOUNTED=1
fi
catf "$DBG/clk/clk_summary" "$DBG/clock/clock_summary" "$DBG/regulator/regulator_summary" \
     "$DBG/gpio" "$DBG/suspend_stats" "$DBG/wakeup_sources" "$DBG/irq_domain_mapping" \
     "$DBG/usb/devices"
for f in "$DBG"/pinctrl/*/pins "$DBG"/pinctrl/*/pinmux-pins "$DBG"/pinctrl/*/pinconf-pins \
         "$DBG"/pinctrl/*/gpio-ranges "$DBG"/pinctrl/pinctrl-devices "$DBG"/pinctrl/pinctrl-maps; do
    catf "$f"
done
for f in "$DBG"/mmc*/ios "$DBG"/mmc*/clock "$DBG"/mmc*/caps "$DBG"/mmc*/caps2 "$DBG"/mwifiex/*/info; do catf "$f"; done
runsh "debugfs map (depth 2)" "find $DBG -maxdepth 2 2>/dev/null | head -400"

# ================================================================ 08 storage
section 08_storage
catf /proc/partitions /proc/mounts /proc/mtd
run "lsblk" lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,UUID,PARTUUID,MOUNTPOINT,RO,RM
run "blkid" blkid
for b in /sys/block/*; do
    n=${b##*/}
    case "$n" in loop*|ram*|zram*|dm-*) continue ;; esac
    hdr "block device $n"
    {
        echo "  -> $(readlink -f "$b/device" 2>/dev/null)"
        attrs "$b" size removable ro
        attrs "$b/queue" rotational scheduler read_ahead_kb max_sectors_kb discard_granularity discard_max_bytes logical_block_size physical_block_size
        attrs "$b/device" type name manfid oemid date hwrev fwrev csd ocr scr erase_size preferred_erase_size enhanced_area_size rel_sectors raw_rpmb_size_mult
        [ "$REDACT" = 1 ] || attrs "$b/device" cid serial
        case "$n" in mmcblk*boot*|mtdblock*) ;; *)
            have fdisk && fdisk -l "/dev/$n" 2>&1
            have sfdisk && sfdisk -d "/dev/$n" 2>&1 ;;
        esac
    } 2>&1 | scrub >> "$SEC"
done
hdr "ext2/3/4 superblocks"
for dev in $(blkid -t TYPE=ext4 -o device 2>/dev/null; blkid -t TYPE=ext3 -o device 2>/dev/null; blkid -t TYPE=ext2 -o device 2>/dev/null); do
    echo "== $dev"; dumpe2fs -h "$dev" 2>&1 | grep -E "volume name|features|Block size|Inode size|Block count|Reserved block|Mount options|Filesystem flags|Journal size|Inode count"
done 2>&1 | scrub >> "$SEC"
run "mtdinfo -a" mtdinfo -a
run "ubinfo -a" ubinfo -a
runsh "storage dmesg" 'dmesg | grep -iE "mmc|sdhci|cafe|nand|mtd|ubi|jffs|ext4|usb-storage|sd [0-9]" | head -120'

# ================================================================ 09 display
section 09_display
catf /proc/fb
for fb in /sys/class/graphics/fb*; do
    [ -d "$fb" ] || continue
    hdr "${fb##*/} -> $(readlink -f "$fb/device" 2>/dev/null)"
    attrs "$fb" name modes mode virtual_size bits_per_pixel stride rotate pan blank state >> "$SEC" 2>&1
done
if [ -n "$PY" ]; then
    hdr "fb fixed/var screeninfo via ioctl (smem_start = physical framebuffer address)"
    $TO $PY -c '
import fcntl, struct, glob
for dev in sorted(glob.glob("/dev/fb[0-9]*")):
    try:
        f = open(dev, "rb")
        b = fcntl.ioctl(f.fileno(), 0x4602, b"\0" * 128)
        idb, smem_start, smem_len, typ, typ_aux, visual, xp, yp, yw, line_length, mmio_start, mmio_len, accel = \
            struct.unpack_from("@16sLIIIIHHHILII", b)
        v = fcntl.ioctl(f.fileno(), 0x4600, b"\0" * 160)
        xres, yres, xv, yv, xo, yo, bpp, gray = struct.unpack_from("@8I", v)
        rgb = struct.unpack_from("@12I", v, 32)
        print("%s id=%r smem_start=0x%08x smem_len=0x%x line_length=%d visual=%d mmio_start=0x%08x mmio_len=0x%x accel=%d" %
              (dev, idb.rstrip(b"\0").decode("latin-1"), smem_start, smem_len, line_length, visual, mmio_start, mmio_len, accel))
        print("   var: %dx%d virt %dx%d off %d,%d bpp=%d  R(off=%d,len=%d) G(off=%d,len=%d) B(off=%d,len=%d) A(off=%d,len=%d)" %
              (xres, yres, xv, yv, xo, yo, bpp, rgb[0], rgb[1], rgb[3], rgb[4], rgb[6], rgb[7], rgb[9], rgb[10]))
    except Exception as e:
        print("%s: %s" % (dev, e))
' >> "$SEC" 2>&1
fi
run "fbset -i" fbset -i
hdr "DCON (sysfs attributes)"
for d in $(find /sys/devices -maxdepth 7 -iname '*dcon*' -type d 2>/dev/null); do
    echo "  $d"; attrs "$d" freeze mode sleep resumeline monochrome disable
done >> "$SEC" 2>&1
hdr "backlight"
for d in /sys/class/backlight/*; do [ -d "$d" ] && { echo "  ${d##*/}"; attrs "$d" type brightness max_brightness actual_brightness bl_power; }; done >> "$SEC" 2>&1
runsh "DRM" 'ls -l /dev/dri 2>/dev/null; for c in /sys/class/drm/*; do echo "$c: driver=$(basename $(readlink -f $c/device/driver 2>/dev/null) 2>/dev/null) status=$(cat $c/status 2>/dev/null) modes=$(cat $c/modes 2>/dev/null | tr "\n" " ")"; done'
catf /var/log/Xorg.0.log /home/*/.local/share/xorg/Xorg.0.log /etc/X11/xorg.conf
for f in /etc/X11/xorg.conf.d/* /usr/share/X11/xorg.conf.d/*; do catf "$f"; done
XA=$(ls /home/*/.Xauthority 2>/dev/null | head -1)
if [ -n "$XA" ]; then
    export DISPLAY=:0 XAUTHORITY="$XA"
    run "xrandr --verbose" xrandr --verbose
    run "xdpyinfo" xdpyinfo
    run "xinput list --long" xinput list --long
fi
runsh "display/gpu dmesg" 'dmesg | grep -iE "fb|dcon|lcd|display|hdmi|galcore|gpu|drm|panel|backlight|lx|geode" | head -120'

# ================================================================ 10 input
section 10_input
catf /proc/bus/input/devices
if [ -n "$PY" ]; then
    hdr "absolute-axis ranges per event device (EVIOCGABS) -- needed for touchscreen DT props"
    $TO $PY -c '
import fcntl, struct, glob, os
names = {0:"ABS_X",1:"ABS_Y",2:"ABS_Z",0x18:"ABS_PRESSURE",0x2f:"ABS_MT_SLOT",0x30:"ABS_MT_TOUCH_MAJOR",
         0x35:"ABS_MT_POSITION_X",0x36:"ABS_MT_POSITION_Y",0x39:"ABS_MT_TRACKING_ID",0x3a:"ABS_MT_PRESSURE"}
for dev in sorted(glob.glob("/dev/input/event*"), key=lambda s: int(s[16:])):
    n = os.path.basename(dev)
    try: name = open("/sys/class/input/%s/device/name" % n).read().strip()
    except Exception: name = "?"
    try: f = open(dev, "rb")
    except Exception as e:
        print("%s %r: %s" % (dev, name, e)); continue
    out = []
    for code in sorted(names):
        try:
            req = 0x80184540 + code
            try: b = fcntl.ioctl(f.fileno(), req, b"\0" * 24)
            except OverflowError: b = fcntl.ioctl(f.fileno(), req - 2**32, b"\0" * 24)
            val, mn, mx, fuzz, flat, res = struct.unpack("6i", b)
            if mn or mx: out.append("%s[min=%d max=%d fuzz=%d flat=%d res=%d]" % (names[code], mn, mx, fuzz, flat, res))
        except Exception: pass
    if out: print("%s %r: %s" % (dev, name, " ".join(out)))
' >> "$SEC" 2>&1
fi
for e in /sys/class/input/event*; do
    [ -d "$e" ] || continue
    hdr "${e##*/}: $(cat "$e/device/name" 2>/dev/null)  -> $(readlink -f "$e/device" 2>/dev/null)"
    attrs "$e/device" phys uniq >> "$SEC" 2>&1
    attrs "$e/device/capabilities" ev key abs rel msw sw led >> "$SEC" 2>&1
done
runsh "input dmesg" 'dmesg | grep -iE "input|touch|zforce|psmouse|serio|ap-sp|apsp|keyboard|kbd|accel|lis3|ols|sentelic|alps" | head -80'

# ================================================================ 11 audio
section 11_audio
catf /proc/asound/cards /proc/asound/devices /proc/asound/pcm /proc/asound/version
for f in /proc/asound/card*/codec* /proc/asound/card*/id; do catf "$f"; done
run "aplay -l" aplay -l
run "arecord -l" arecord -l
run "amixer contents" amixer -c 0 contents
catf /etc/asound.conf
runsh "audio dmesg" 'dmesg | grep -iE "asoc|alsa|snd|sspa|rt5631|alc|cs5535|ac97|audio|codec" | head -60'

# ================================================================ 12 network
section 12_network
run "ip -d link" ip -d link
for n in /sys/class/net/*; do
    [ -d "$n" ] || continue
    hdr "net ${n##*/}"
    { attrs "$n" type operstate mtu; echo "  driver=$(lnk "$n/device/driver") phy=$(lnk "$n/phy80211") dev=$(readlink -f "$n/device" 2>/dev/null)"
      have ethtool && ethtool -i "${n##*/}" 2>&1 | sed 's/^/  /'; } 2>&1 | scrub >> "$SEC"
done
run "iw dev" iw dev
run "iw list" iw list
run "iw reg get" iw reg get
run "rfkill list" rfkill list
hdr "versions"
{ have NetworkManager && NetworkManager --version; have wpa_supplicant && wpa_supplicant -v | head -1
  have iw && iw --version; have iwd && iwd --version; have dbus-daemon && dbus-daemon --version | head -1; } >> "$SEC" 2>&1
catf /etc/NetworkManager/NetworkManager.conf
for f in /etc/NetworkManager/conf.d/*; do catf "$f"; done
echo "(system-connections intentionally NOT read: contains Wi-Fi credentials)" >> "$SEC"
runsh "wifi/bt dmesg" 'dmesg | grep -iE "mwifiex|libertas|lbs|usb8xxx|8388|8686|8787|wlan|sdio|btmrvl|bluetooth|cfg80211|mesh|msh0" | head -150'

# ================================================================ 13 power
section 13_power
# Plain files one level deep only, each read with a timeout: on the XO-1's 2.6.35 kernel,
# reading power_supply/*/device spins in the kernel forever (found by Hermes, 2026-11-09).
for d in /sys/class/power_supply/*; do
    [ -d "$d" ] || continue
    hdr "power_supply ${d##*/}"
    for f in "$d"/* "$d"/power/*; do
        [ -f "$f" ] && [ ! -L "$f" ] && [ -r "$f" ] || continue
        case "${f##*/}" in device|subsystem|uevent) continue ;; esac
        v=$($TO_SHORT cat "$f" 2>/dev/null | tr '\n' ' ')
        printf '%s=%s\n' "${f#$d/}" "$v"
    done 2>/dev/null | scrub >> "$SEC"
done
runsh "/sys/power" 'for f in /sys/power/*; do [ -f $f ] && [ -r $f ] && echo "$(basename $f)=$(cat $f 2>/dev/null | tr "\n" " ")"; done'
runsh "thermal / hwmon" 'for z in /sys/class/thermal/thermal_zone*; do [ -d $z ] && echo "$z type=$(cat $z/type) temp=$(cat $z/temp)"; done; for h in /sys/class/hwmon/hwmon*; do [ -d $h ] && echo "$h name=$(cat $h/name 2>/dev/null)" && grep . $h/*_input 2>/dev/null; done'
runsh "rtc" 'for r in /sys/class/rtc/rtc*; do echo "$r name=$(cat $r/name) date=$(cat $r/date) time=$(cat $r/time) -> $(readlink -f $r/device)"; done'
run "hwclock -r" hwclock -r
runsh "EC / power / suspend dmesg" 'dmesg | grep -iE "olpc|ec |ec:|ec-|battery|charger|suspend|resume|wake|pm:|sci|mfgpt|cs5536|cs5535" | head -150'

# ================================================================ 14 boot
section 14_boot
runsh "/boot and boot partition listings" 'for d in /boot /bootpart /bootpart/boot; do [ -d $d ] && { echo "== $d"; ls -la $d; }; done'
for f in /boot/olpc.fth /bootpart/boot/olpc.fth; do [ -e "$f" ] && catf "$(readlink -f "$f")"; done
runsh "kernel image formats" 'for f in /boot/vmlinuz* /boot/zImage* /bootpart/boot/vmlinuz* /bootpart/boot/zImage*; do [ -f $f ] && echo "$f: $(file -L $f 2>/dev/null || od -An -tx1 -N64 $f | head -2)"; done'
runsh "zip contents of signed boot bundles" 'for z in /boot/*.zip /bootpart/boot/*.zip; do [ -f $z ] && { echo "== $z"; (unzip -l $z 2>/dev/null || od -An -c -N64 $z | head -2); }; done'
run "systemd-analyze" systemd-analyze
run "systemd-analyze blame" sh -c 'systemd-analyze blame 2>&1 | head -40'
run "running services" sh -c 'systemctl list-units --type=service --state=running --no-pager 2>&1 | head -80'

# ================================================================ 15 userspace + memory baseline
section 15_userspace
hdr "versions"
{
    ldd --version 2>&1 | head -1
    for p in python python2 python3; do have $p && echo "$p: $($p -V 2>&1)"; done
    have Xorg && Xorg -version 2>&1 | grep -i "X.Org X Server"
    have systemctl && systemctl --version | head -1
    have rpm && rpm -q sugar sugar-toolkit sugar-toolkit-gtk3 sugar-artwork sugar-datastore gtk2 gtk3 glib2 \
        pygtk2 pygobject2 pygobject3 python-telepathy telepathy-gabble telepathy-salut gstreamer gstreamer1 \
        xulrunner webkitgtk webkitgtk3 webkit2gtk3 NetworkManager wpa_supplicant xorg-x11-server-Xorg \
        xorg-x11-drv-geode xorg-x11-drv-fbdev xorg-x11-drv-armada olpc-kbdshim olpc-powerd olpc-utils 2>&1
} >> "$SEC" 2>&1
runsh "all packages" 'rpm -qa --qf "%{NAME} %{VERSION}-%{RELEASE} %{ARCH}\n" 2>/dev/null | sort'
hdr "installed activities (bundle_id, version, exec)"
for f in /home/*/Activities/*/activity/activity.info /usr/share/sugar/activities/*/activity/activity.info; do
    [ -f "$f" ] || continue
    awk -F' *= *' '/^(bundle_id|service_name|activity_version|exec)/ {printf "%s=%s  ", $1, $2} END {print ""}' "$f"
done >> "$SEC" 2>&1
run "ps by RSS" ps -eo pid,ppid,user,rss,vsz,pcpu,etime,comm --sort=-rss
hdr "PSS per process (proportional set size, kB) -- true memory cost"
for p in /proc/[0-9]*; do
    [ -r "$p/smaps" ] || continue
    pss=$(awk '/^Pss:/ {s+=$2} END {print s+0}' "$p/smaps" 2>/dev/null)
    [ "${pss:-0}" -gt 0 ] && printf '%8s %6s %s\n' "$pss" "${p#/proc/}" "$(tr '\000' ' ' < "$p/cmdline" | cut -c1-100)"
done 2>/dev/null | sort -rn | head -60 | scrub >> "$SEC"
runsh "PSS total" 'cat /proc/[0-9]*/smaps 2>/dev/null | awk "/^Pss:/ {s+=\$2} END {print s \" kB total PSS\"}"'

# ================================================================ 16 bench (non-destructive)
section 16_bench
if [ "$BENCH" = 1 ]; then
    echo "note: run with Sugar idle; numbers are baselines for old-vs-new comparison" >> "$SEC"
    hdr "awk integer loop (2e6 iters)"; t=$(now); awk 'BEGIN{s=0;for(i=0;i<2000000;i++)s+=i%7;print s}' >/dev/null; since "$t" >> "$SEC"
    if [ -n "$PY" ]; then
        hdr "$PY loop (1e6 iters)"; t=$(now); $PY -c 'sum(i*i for i in range(1000000))'; since "$t" >> "$SEC"
        hdr "$PY startup (x5)"; t=$(now); for i in 1 2 3 4 5; do $PY -c pass; done; since "$t" >> "$SEC"
    fi
    for h in md5sum sha1sum sha256sum; do
        have $h || continue
        hdr "$h 64 MB"; t=$(now); dd if=/dev/zero bs=1M count=64 2>/dev/null | $h >/dev/null; since "$t" >> "$SEC"
    done
    hdr "dd /dev/zero -> /dev/null 512 MB (memory/syscall throughput)"
    dd if=/dev/zero of=/dev/null bs=1M count=512 2>&1 | tail -1 >> "$SEC"
    if have openssl; then
        hdr "openssl speed (aes-128-cbc, sha256)"
        $TO openssl speed -elapsed aes-128-cbc sha256 2>&1 | tail -6 >> "$SEC"
        hdr "openssl speed -evp aes-128-cbc"
        $TO openssl speed -elapsed -evp aes-128-cbc 2>&1 | tail -3 >> "$SEC"
    fi
    hdr "sequential READ of each disk, 64 MB, O_DIRECT (read-only)"
    for b in /sys/block/mmcblk[0-9] /sys/block/mmcblk[0-9][0-9] /sys/block/sd[a-z]; do
        [ -e "$b" ] || continue
        n=${b##*/}
        printf '  %s (%s): ' "$n" "$(readlink -f "$b/device" | sed 's#.*/\([^/]*sdhci[^/]*\|usb[0-9][^/]*\).*#\1#')" >> "$SEC"
        $TO dd if=/dev/$n of=/dev/null bs=1M count=64 iflag=direct 2>&1 | tail -1 >> "$SEC"
    done
    FSTYPE=$(awk -v d="$BASE/" '{m=($2=="/")?"/":$2"/"; if (index(d, m)==1 && length(m)>l) {l=length(m); t=$3}} END{print t}' /proc/mounts)
    hdr "sequential WRITE to output fs ($BASE, fstype=$FSTYPE), 32 MB with fsync, file deleted after"
    if [ "$FSTYPE" != tmpfs ]; then
        $TO dd if=/dev/zero of="$BASE/.xo-recon-wtest" bs=1M count=32 conv=fsync 2>&1 | tail -1 >> "$SEC"
        rm -f "$BASE/.xo-recon-wtest"
    else
        echo "  skipped (tmpfs)" >> "$SEC"
    fi
else
    echo "BENCH=0, skipped" >> "$SEC"
fi

# ================================================================ 17 logs
section 17_logs
run "dmesg (full ring buffer)" dmesg
if have journalctl; then
    run "journalctl -k -b (kernel log from start of boot)" journalctl -k -b --no-pager
    hdr "journalctl -b -p warning (NetworkManager/wpa lines removed: may contain SSIDs)"
    $TO journalctl -b -p warning --no-pager 2>&1 | grep -viE "NetworkManager|wpa_supplicant|ssid" | tail -300 | scrub >> "$SEC"
fi

[ "$DBG_MOUNTED" = 1 ] && umount "$DBG" 2>/dev/null

# ================================================================ 18 ARM register dump (last: highest risk)
pack() {
    ( cd "$BASE" && tar czf "$NAME.tar.gz" "$NAME" ) 2>>"$ERR"
    sync
}
pack
case "$ARCH" in arm*)
    if [ "$DEVMEM" = 1 ] && [ -n "$PY" ] && [ -n "$DT" ]; then
        section 18_regs
        echo "read-only 32-bit reads of pin-mux (MFPR) and GPIO level/direction registers via /dev/mem" >> "$SEC"
        echo "(tarball already written and synced before this step)" >> "$SEC"
        for node in "$DT"/mfpr@* "$DT"/gpio@*; do
            [ -f "$node/reg" ] || continue
            reg=$(od -An -tx1 -v -N8 "$node/reg" | tr -d ' \n')
            base=${reg%????????}; size=${reg#????????}
            hdr "${node##*/} base=0x$base size=0x$size"
            $TO $PY -c '
import mmap, os, sys, ctypes
base = int(sys.argv[1], 16); size = min(int(sys.argv[2], 16), 0x1000)
pg = mmap.PAGESIZE; ab = base & ~(pg - 1); off = base - ab
fd = os.open("/dev/mem", os.O_RDWR | os.O_SYNC)   # RDWR only so ctypes can do aligned 32-bit loads; never written
m = mmap.mmap(fd, off + size, mmap.MAP_SHARED, mmap.PROT_READ | mmap.PROT_WRITE, offset=ab)
row = []
for i in range(0, size, 4):
    v = ctypes.c_uint32.from_buffer(m, off + i).value
    row.append("%08x" % v)
    if len(row) == 8:
        print("%08x: %s" % (base + i - 28, " ".join(row))); row = []
if row: print("%08x: %s" % (base + size - 4 * len(row), " ".join(row)))
' "$base" "$size" >> "$SEC" 2>&1
        done
        pack
    fi ;;
esac

# ================================================================ done
{
    echo
    echo "=================================================================="
    echo "xo-recon $VERSION done: board=$BOARD fw=${FWVER:-?}"
    echo "directory : $OUT"
    echo "tarball   : $BASE/$NAME.tar.gz ($(wc -c < "$BASE/$NAME.tar.gz" | tr -d ' ') bytes)"
    have sha256sum && echo "sha256    : $(sha256sum "$BASE/$NAME.tar.gz" | cut -c1-64)"
    [ -s "$ERR" ] && echo "errors.log has $(wc -l < "$ERR") lines (normal: unreadable proc/debugfs files)"
    echo "REDACT=$REDACT -- review before sharing if you changed it."
    echo "=================================================================="
} >&2
