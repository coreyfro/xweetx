# A blank SD card by hand (XO-1 only)

For a blank card built by hand, piece by piece. Most people want the v0.1 release image instead (see the note below).
This makes the same layout as `board/common/genimage-sd.cfg` (SPEC section 4), with the XO-1 system and kernel on it.
The XO-4 root partition is made but left empty. Run everything on the Pi. **The owner runs these; agents never do.**

Needs `sfdisk` (util-linux), `mkfs.fat` (dosfstools) and `mkfs.ext4`. The partition table was checked on a disk
image: 128 MiB FAT32 at 4 MiB, two 1.5 GiB roots, `/home` to the end, disk signature `0x4f4c5043`, so the kernel
finds its root as `PARTUUID=4f4c5043-02` (what `boot/olpc.fth` passes).

> **Not the release write path.** For v0.1 write the release file `xweetx-v0.1-xo1-sd.img.xz` (image `c3031f8f`,
> XO-1 only, three partitions; how: the release page, `docs/release/v0.1-RELEASE-PAGE.md`): one self-contained image, one raw dd,
> then `sshkeys.pub` onto XOBOOT top level — the step §5b below also describes, and the one that is
> easy to forget (see the `6241db12` card record, K14). This doc stays the procedure for blank
> cards and the XO-4 lane; its four-partition table and the `d364ad5a…` kernel hashes predate the
> release image. Audited against `c1ddc867` in `workshop/reports/d20-v01-release-mechanics-2026-12-16.md`
> (D20, 2026-12-16).

**0. Files.** `rootfs.ext2` and `bzImage` from smarty, checked by sha256 (steps 1 in the flash block of
`workshop/reports/HERMES-STATUS.md`), in `~/Build/Personal/sdimage/`. `olpc.fth` comes from the repo checkout.

**1. Find the card.** `lsblk -o NAME,SIZE,MODEL,TRAN` before and after plugging it in: the new device of the
card's size (at least 4 GB). Unmount anything the desktop mounted from it. Then set two names, e.g. for `sdb`:

    D=/dev/sdb      # the whole card
    P=/dev/sdb      # partition prefix: /dev/sdb1 ...  (for /dev/mmcblk1 use P=/dev/mmcblk1p)

**2. Partition** (this erases the card):

    sudo wipefs -a $D
    printf 'label: dos\nlabel-id: 0x4f4c5043\nunit: sectors\n\nstart=8192, size=262144, type=c, bootable\nstart=270336, size=3145728, type=83\nstart=3416064, size=3145728, type=83\nstart=6561792, type=83\n' | sudo sfdisk $D
    sudo partprobe $D 2>/dev/null; lsblk $D

Four partitions: 128M, 1.5G, 1.5G, the rest.

**3. Boot partition.** FAT32 with one sector per cluster (Open Firmware misreads FAT16 near the boundary):

    sudo mkfs.fat -F 32 -s 1 -n XOBOOT ${P}1
    sudo mount ${P}1 /mnt && sudo mkdir /mnt/boot
    for f in bzimage.xo1 bzalt.xo1 k618.xo1; do sudo cp ~/Build/Personal/sdimage/bzImage /mnt/boot/$f; done
    sudo cp ~/Build/Personal/xweetx/boot/olpc.fth /mnt/boot/olpc.fth
    sha256sum /mnt/boot/*; sudo umount /mnt

The three kernels must be `d364ad5a…54eb`. (Optional: copy `zimage.xo4`, `zalt.xo4` and `k618.xo4` from the old
card's `boot` folder if this card should also start an XO-4 later.)

**4. XO-1 root:**

    sudo dd if=$HOME/Build/Personal/sdimage/rootfs.ext2 of=${P}2 bs=4M conv=fsync status=progress
    sudo e2fsck -f ${P}2

**5. XO-4 root** (empty for now) **and `/home`:**

    sudo mkfs.ext4 -q -L xo4-root ${P}3
    sudo mkfs.ext4 -q -L xo-home ${P}4
    sudo mount ${P}4 /mnt && sudo mkdir /mnt/olpc && sudo chown 1000:1000 /mnt/olpc && sudo umount /mnt

**5b. SSH keys.** Without them nobody can log in over the network (`etc/init.d/S49sshkeys`: root has no password).
Put the public keys allowed to log in as root (**agent's**, the Pi 5 Hermes runs on: without it the agent can't reach the XO; add smarty's or yours to log in from there) in `sshkeys.pub` at the **top**
of XOBOOT, not in its `boot` folder: `sudo mount ${P}1 /mnt && cat <keys>.pub | sudo tee /mnt/sshkeys.pub && sudo umount /mnt`
(or copy `sshkeys.pub` from the old card's XOBOOT).

**6. Check:** `sudo blkid ${P}1 ${P}2 ${P}3 ${P}4` shows labels XOBOOT, xo1-root, xo4-root, xo-home and PARTUUIDs
`4f4c5043-01` to `-04`. Then `sync`, take the card out, put it in the XO-1 and boot (`ok boot sd:\boot\olpc.fth`
if it doesn't start by itself).
