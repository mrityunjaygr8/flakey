#!/usr/bin/env bash
# Partition the 1 TB SATA SSD at /dev/sdb into two equal GPT partitions:
#   sdb1: ext4 "gaming"  -> /gaming
#   sdb2: ext4 "storage" -> /storage
#
# The existing /games mount on /dev/sda2 is left untouched.
#
# Run as root from a nix-shell with the tools available, for example:
#   nix-shell -p parted e2fsprogs util-linux --run \
#     'sudo env PATH="$PATH" ./scripts/partition-sdb-games-storage.sh'
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "error: must run as root (sudo)" >&2
  exit 1
fi

for cmd in parted partprobe mkfs.ext4 lsblk blockdev blkid udevadm mount umount findmnt modprobe chown; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "error: missing required tool: ${cmd}" >&2
    exit 1
  fi
done

DEV=/dev/sdb
P1=/dev/sdb1
P2=/dev/sdb2

# Expected geometry for this 1 TB SATA SSD (1,000,204,886,016 bytes / 953.9 GiB).
DISK_SECTORS=2000409264
P1_START=2048
P1_END=1000204287
P2_START=1000204288
P2_END=2000409230

die() {
  echo "error: $*" >&2
  exit 1
}

[[ -b "${DEV}" ]] || die "${DEV} is not a block device"
[[ ! -e "${P1}" && ! -e "${P2}" ]] || die "${DEV} already has partitions; refusing to wipe it"
[[ "$(lsblk -ln -o NAME "${DEV}" | wc -l)" == "1" ]] \
  || die "${DEV} already has child partitions"
[[ "$(blockdev --getsz "${DEV}")" == "${DISK_SECTORS}" ]] \
  || die "${DEV} sector count != ${DISK_SECTORS}"
if findmnt -rn -S "${DEV}" >/dev/null 2>&1; then
  die "${DEV} is mounted"
fi
if findmnt -rn /gaming >/dev/null 2>&1; then
  die "/gaming is already mounted; unmount it first"
fi
if findmnt -rn /storage >/dev/null 2>&1; then
  die "/storage is already mounted; unmount it first"
fi

echo "== creating GPT partition table on ${DEV}"
parted -s "${DEV}" mklabel gpt
parted -s "${DEV}" unit s mkpart gaming ext4 "${P1_START}s" "${P1_END}s"
parted -s "${DEV}" unit s mkpart storage ext4 "${P2_START}s" "${P2_END}s"
partprobe "${DEV}"
udevadm settle

[[ "$(cat /sys/block/sdb/sdb1/start)" == "${P1_START}" ]] || die "sdb1 start mismatch"
[[ "$(cat /sys/block/sdb/sdb2/start)" == "${P2_START}" ]] || die "sdb2 start mismatch"
[[ "$(lsblk -dno PARTLABEL "${P1}" | xargs)" == "gaming" ]] || die "sdb1 PARTLABEL mismatch"
[[ "$(lsblk -dno PARTLABEL "${P2}" | xargs)" == "storage" ]] || die "sdb2 PARTLABEL mismatch"

echo "== formatting sdb1 as ext4 (label: gaming)"
mkfs.ext4 -L gaming -m 0 "${P1}"
echo "== formatting sdb2 as ext4 (label: storage)"
mkfs.ext4 -L storage -m 0 "${P2}"

modprobe ext4 || true
grep -qw ext4 /proc/filesystems || die "ext4 module is not loaded"

echo "== mounting /gaming and /storage"
mkdir -p /gaming /storage
mount -t ext4 "${P1}" /gaming
mount -t ext4 "${P2}" /storage
chown 1000:100 /gaming /storage

echo "== final layout"
lsblk -o NAME,SIZE,FSTYPE,LABEL,PARTLABEL,MOUNTPOINTS "${DEV}"
blkid "${P1}" "${P2}" || true
