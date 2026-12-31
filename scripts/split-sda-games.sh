#!/usr/bin/env bash
# Deterministically split /dev/sda (MBR, 2 TB ST2000LX001) 50/50:
#   sda1: NTFS "Storage" shrunk from 1.86 TiB to 953864 MiB (~931.5 GiB)
#   sda2: new ext4 "games" using the other half, for the Linux games directory
#
# Run as root from a nix-shell with the tools available, for example:
#   nix-shell -p ntfs3g parted e2fsprogs util-linux --run \
#     'sudo env PATH="$PATH" ./scripts/split-sda-games.sh'
#
# The script verifies the exact disk/partition geometry and filesystem state
# before touching anything, aborts on any mismatch, and verifies afterwards.
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "error: must run as root (sudo)" >&2
  exit 1
fi

for cmd in ntfsresize parted partprobe mkfs.ext4 lsblk blockdev udevadm mount umount findmnt od modprobe; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "error: missing required tool: ${cmd}" >&2
    exit 1
  fi
done

DEV=/dev/sda
PART1=/dev/sda1
PART2=/dev/sda2

# Expected geometry, in 512-byte sectors.
DISK_SECTORS=3907029168
DISK_PTTYPE=dos
P1_START=2048
P1_OLD_SECTORS=3907026944
P1_OLD_PARTUUID=d7bbea66-01
P1_OLD_FSTYPE=ntfs
P1_OLD_LABEL=Storage

# Target geometry: half the disk for each partition, 1 MiB aligned.
TARGET_MIB=953864
TARGET_SECTORS=$((TARGET_MIB * 2048))
TARGET_BYTES=$((TARGET_SECTORS * 512))
ORIG_FS_BYTES=2000397791744
P1_END=$((P1_START + TARGET_SECTORS - 1))
P2_START=$((P1_END + 1))
P2_END=$((DISK_SECTORS - 1))

die() {
  echo "error: $*" >&2
  exit 1
}

parted_yes() {
  printf 'Yes\n' | parted ---pretend-input-tty "$@"
}

[[ -b "${DEV}" ]] || die "${DEV} is not a block device"
[[ -b "${PART1}" ]] || die "${PART1} is not a block device"
[[ ! -e "${PART2}" ]] || die "${PART2} already exists; refusing to touch an already-split disk"

[[ "$(lsblk -dno PTTYPE "${DEV}" | xargs)" == "${DISK_PTTYPE}" ]] \
  || die "${DEV} is not ${DISK_PTTYPE} partition table"
[[ "$(blockdev --getsz "${DEV}")" == "${DISK_SECTORS}" ]] \
  || die "${DEV} sector count != ${DISK_SECTORS}"
[[ "$(cat "/sys/block/$(basename "${DEV}")/$(basename "${PART1}")/start")" == "${P1_START}" ]] \
  || die "${PART1} start sector != ${P1_START}"
P1_CURRENT_SECTORS="$(cat "/sys/block/$(basename "${DEV}")/$(basename "${PART1}")/size")"
if [[ "${P1_CURRENT_SECTORS}" != "${P1_OLD_SECTORS}" && "${P1_CURRENT_SECTORS}" != "${TARGET_SECTORS}" ]]; then
  die "${PART1} size is ${P1_CURRENT_SECTORS} sectors; expected ${P1_OLD_SECTORS} (before resize) or ${TARGET_SECTORS} (after resize)"
fi
[[ "$(lsblk -dno PARTUUID "${PART1}" | xargs)" == "${P1_OLD_PARTUUID}" ]] \
  || die "${PART1} PARTUUID != ${P1_OLD_PARTUUID}"
[[ "$(lsblk -dno FSTYPE "${PART1}" | xargs)" == "${P1_OLD_FSTYPE}" ]] \
  || die "${PART1} filesystem is not ${P1_OLD_FSTYPE}"
[[ "$(lsblk -dno LABEL "${PART1}" | xargs)" == "${P1_OLD_LABEL}" ]] \
  || die "${PART1} label is not ${P1_OLD_LABEL}"

if findmnt -rn -S "${DEV}" >/dev/null 2>&1 || findmnt -rn -S "${PART1}" >/dev/null 2>&1; then
  die "a partition on ${DEV} is currently mounted; unmount it first"
fi
if findmnt -rn /games >/dev/null 2>&1; then
  die "/games is already mounted; unmount it first"
fi

echo "== geometry"
echo "disk: ${DISK_SECTORS} sectors"
echo "p1:   start ${P1_START}, current size ${P1_CURRENT_SECTORS}, target ${TARGET_SECTORS} sectors (~${TARGET_MIB} MiB)"
echo "p2:   start ${P2_START}, end ${P2_END} (${P2_START}..${P2_END})"

# Inspect the NTFS filesystem; this makes the script resumable if the shrink
# already completed before the partition table step was interrupted.
echo "== ntfsresize info"
# ntfsresize marks the volume dirty after a resize, so --info may return a
# non-zero status even though it still prints the volume geometry; don't let
# set -e abort before showing that output.
NTFS_INFO="$(ntfsresize --info --no-progress-bar "${PART1}" 2>&1 || true)"
if ! printf '%s\n' "${NTFS_INFO}" | grep -q 'Current volume size:'; then
  NTFS_INFO="$(ntfsresize --info --force --no-progress-bar "${PART1}" 2>&1 || true)"
fi
printf '%s\n' "${NTFS_INFO}"
FS_BYTES="$(printf '%s\n' "${NTFS_INFO}" | awk '/Current volume size:/ {print $4; exit}')"
if [[ -z "${FS_BYTES}" ]]; then
  # Fallback: read the NTFS BPB total-sectors field directly (offset 0x28).
  FS_SECTORS="$(od -An -tu8 -j40 -N8 "${PART1}" | tr -d ' ')"
  [[ -n "${FS_SECTORS}" ]] || die "could not determine NTFS volume size"
  FS_BYTES=$((FS_SECTORS * 512))
  echo "== NTFS volume size from boot sector: ${FS_BYTES} bytes"
fi

if [[ "${FS_BYTES}" == "${ORIG_FS_BYTES}" ]]; then
  echo "== ntfsresize preflight check"
  ntfsresize --no-action --no-progress-bar --size "${TARGET_BYTES}" "${PART1}"

  echo "== shrinking NTFS filesystem"
  ntfsresize --force --no-progress-bar --size "${TARGET_BYTES}" "${PART1}"
elif (( FS_BYTES <= TARGET_BYTES && FS_BYTES >= 1000198890000 )); then
  echo "== NTFS filesystem already shrunk to ${FS_BYTES} bytes; skipping ntfsresize"
else
  die "unexpected NTFS filesystem size: ${FS_BYTES} bytes"
fi

if [[ "${P1_CURRENT_SECTORS}" == "${P1_OLD_SECTORS}" ]]; then
  echo "== resizing partition 1"
  # parted -s aborts with exit 1 on the shrink warning; feed it "Yes" via a
  # pseudo-tty and verify the result afterwards.
  parted_yes "${DEV}" unit s resizepart 1 "${P1_END}s"
  partprobe "${DEV}"
  udevadm settle
else
  echo "== partition 1 already resized; skipping resizepart"
fi

# Create partition 2 in the freed second half.
echo "== creating partition 2"
parted -s "${DEV}" unit s mkpart primary ext4 "${P2_START}s" "${P2_END}s"
partprobe "${DEV}"
udevadm settle

# Verify the new geometry before formatting.
[[ "$(cat "/sys/block/$(basename "${DEV}")/$(basename "${PART1}")/size")" == "${TARGET_SECTORS}" ]] \
  || die "partition 1 resize verification failed"
[[ "$(cat "/sys/block/$(basename "${DEV}")/$(basename "${PART2}")/start")" == "${P2_START}" ]] \
  || die "partition 2 start verification failed"
[[ "$(blockdev --getsz "${PART2}")" == "$((P2_END - P2_START + 1))" ]] \
  || die "partition 2 size verification failed"
[[ "$(lsblk -dno FSTYPE "${PART2}" | xargs)" == "" ]] \
  || die "partition 2 unexpectedly has a filesystem"

echo "== formatting partition 2 as ext4 (label: games)"
mkfs.ext4 -L games -m 0 "${PART2}"

# Set ownership for mgr8 (uid 1000, gid 100) by mounting briefly.
# The host root is btrfs, so the ext4 module may not be loaded yet.
echo "== setting /games ownership"
modprobe ext4 || true
grep -qw ext4 /proc/filesystems || {
  echo "error: ext4 module is not loaded; run 'modprobe ext4' and retry" >&2
  exit 1
}
mkdir -p /mnt/games-init
mount -t ext4 "${PART2}" /mnt/games-init
chown 1000:100 /mnt/games-init
umount /mnt/games-init
rmdir /mnt/games-init

echo "== final layout"
lsblk -o NAME,SIZE,FSTYPE,LABEL,PARTUUID,MOUNTPOINTS "${DEV}"
blkid "${PART1}" "${PART2}" || true
echo "done: ${PART2} is ready; PARTUUID should be d7bbea66-02"
