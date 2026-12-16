#!/usr/bin/env bash
set -Eeuo pipefail

# Experimental Arch Linux installer for an EXISTING, dedicated Linux partition.
# Defaults match the author's Chromebook layout; override with environment
# variables only after checking the device names with lsblk.
TARGET_PARTITION="${TARGET_PARTITION:-/dev/mmcblk1p7}"
TARGET_DISK="${TARGET_DISK:-/dev/mmcblk1}"
MOUNTPOINT="${MOUNTPOINT:-/mnt}"
ARCHIVE=""
CHRX_PASSWORD=""

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

ROOT_MOUNTED=0

cleanup() {
    set +e
    if [[ "$ROOT_MOUNTED" -eq 1 ]]; then
        for dir in run sys proc dev; do
            if mountpoint -q "$MOUNTPOINT/$dir"; then
                umount -R "$MOUNTPOINT/$dir"
            fi
        done
        if mountpoint -q "$MOUNTPOINT"; then
            umount "$MOUNTPOINT"
        fi
        ROOT_MOUNTED=0
    fi
    if [[ -n "$ARCHIVE" ]]; then
        rm -f -- "$ARCHIVE"
    fi
}
trap cleanup EXIT

[[ "$EUID" -eq 0 ]] || die "Run this script as root (for example: sudo bash install.sh)."
[[ -r /dev/tty ]] || die "An interactive terminal is required; run the script from a terminal."

for command in mkfs.ext4 mount umount mountpoint findmnt lsblk blkid wget tar chroot; do
    command -v "$command" >/dev/null 2>&1 || die "Required command not found: $command"
done

[[ -b "$TARGET_PARTITION" ]] || die "Target partition does not exist: $TARGET_PARTITION"
[[ -b "$TARGET_DISK" ]] || die "Target disk does not exist: $TARGET_DISK"

PARENT_DISK="$(lsblk -no PKNAME "$TARGET_PARTITION" | head -n1)"
[[ -n "$PARENT_DISK" ]] || die "Could not determine the parent disk for $TARGET_PARTITION."
[[ "/dev/$PARENT_DISK" == "$TARGET_DISK" ]] ||
    die "$TARGET_PARTITION belongs to /dev/$PARENT_DISK, not $TARGET_DISK."

if findmnt -rn -S "$TARGET_PARTITION" >/dev/null 2>&1; then
    die "$TARGET_PARTITION is mounted. Unmount it before continuing."
fi
if mountpoint -q "$MOUNTPOINT"; then
    die "$MOUNTPOINT is already a mount point. Choose an unused mount point."
fi

mkdir -p "$MOUNTPOINT"
if [[ -n "$(find "$MOUNTPOINT" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
    die "$MOUNTPOINT is not empty. Choose an empty mount point."
fi

printf '\n'
printf '!!! DESTRUCTIVE INSTALLATION WARNING !!!\n'
printf 'The installer will ERASE all data on: %s\n' "$TARGET_PARTITION"
printf 'It will also install legacy BIOS GRUB to: %s\n' "$TARGET_DISK"
printf 'This is an Arch Linux installer, not a universal OS installer or a write-protection bypass.\n'
printf 'It is not a guaranteed dual-boot setup. Use only a partition reserved for this installation.\n'
printf 'Back up important data and verify the devices with lsblk before proceeding.\n\n'

read -r -p "To confirm, type exactly: ERASE $TARGET_PARTITION : " CONFIRM </dev/tty
[[ "$CONFIRM" == "ERASE $TARGET_PARTITION" ]] || die "Confirmation did not match; nothing was formatted."

read -r -s -p "Choose a password for the new chrx account: " CHRX_PASSWORD </dev/tty
printf '\n'
read -r -s -p "Confirm password: " CHRX_PASSWORD_CONFIRM </dev/tty
printf '\n'
[[ -n "$CHRX_PASSWORD" ]] || die "Password cannot be empty."
[[ "$CHRX_PASSWORD" == "$CHRX_PASSWORD_CONFIRM" ]] || die "Passwords did not match."
unset CHRX_PASSWORD_CONFIRM

ARCHIVE="$(mktemp /tmp/archlinux-bootstrap.XXXXXX.tar.gz)"
printf '\n=== STEP 1: DOWNLOAD AND VERIFY ARCH ROOTFS ===\n'
wget -c --tries=5 --timeout=60 -O "$ARCHIVE" \
    "https://mirrors.kernel.org/archlinux/iso/latest/archlinux-bootstrap-x86_64.tar.gz"
tar -tzf "$ARCHIVE" >/dev/null || die "The downloaded Arch bootstrap archive failed verification."

printf '\n=== STEP 2: FORMAT THE CONFIRMED PARTITION ===\n'
mkfs.ext4 -F "$TARGET_PARTITION"
mount "$TARGET_PARTITION" "$MOUNTPOINT"
ROOT_MOUNTED=1

printf '\n=== STEP 3: EXTRACT ROOTFS ===\n'
tar -xpf "$ARCHIVE" -C "$MOUNTPOINT" --strip-components=1
rm -f -- "$ARCHIVE"
ARCHIVE=""

printf '\n=== STEP 4: SET UP FSTAB AND CHROOT ===\n'
UUID="$(blkid -s UUID -o value "$TARGET_PARTITION")"
[[ -n "$UUID" ]] || die "Could not read the filesystem UUID."
printf 'UUID=%s / ext4 defaults 0 1\n' "$UUID" > "$MOUNTPOINT/etc/fstab"

mkdir -p "$MOUNTPOINT/dev" "$MOUNTPOINT/proc" "$MOUNTPOINT/sys" "$MOUNTPOINT/run"
mount --rbind /dev "$MOUNTPOINT/dev"
mount --make-rslave "$MOUNTPOINT/dev"
mount --rbind /proc "$MOUNTPOINT/proc"
mount --make-rslave "$MOUNTPOINT/proc"
mount --rbind /sys "$MOUNTPOINT/sys"
mount --make-rslave "$MOUNTPOINT/sys"
mount --rbind /run "$MOUNTPOINT/run"
mount --make-rslave "$MOUNTPOINT/run"
cp -L /etc/resolv.conf "$MOUNTPOINT/etc/resolv.conf"

printf '\n=== STEP 5: INSTALL AND CONFIGURE ARCH ===\n'
chroot "$MOUNTPOINT" /bin/bash -euo pipefail <<'CHROOT_SCRIPT'
pacman-key --init
pacman-key --populate archlinux
pacman -Syu --noconfirm
pacman -S --needed --noconfirm \
    base base-devel linux linux-firmware \
    grub networkmanager sudo \
    cinnamon lightdm lightdm-gtk-greeter xorg-server \
    wpa_supplicant pipewire pipewire-pulse wireplumber

useradd -m -G wheel -s /bin/bash chrx
install -d -m 0750 /etc/sudoers.d
printf '%s\n' '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/wheel
chmod 0440 /etc/sudoers.d/wheel
visudo -cf /etc/sudoers

printf '%s\n' 'arch-chromebook' > /etc/hostname
printf '%s\n' '127.0.0.1 localhost' '::1 localhost' '127.0.1.1 arch-chromebook.localdomain arch-chromebook' > /etc/hosts

if ! grep -q '^en_US.UTF-8 UTF-8$' /etc/locale.gen; then
    printf '%s\n' 'en_US.UTF-8 UTF-8' >> /etc/locale.gen
fi
locale-gen
printf '%s\n' 'LANG=en_US.UTF-8' > /etc/locale.conf

install -d /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/20-cinnamon.conf <<'LIGHTDM_CONFIG'
[Seat:*]
greeter-session=lightdm-gtk-greeter
user-session=cinnamon
LIGHTDM_CONFIG

systemctl enable NetworkManager.service
systemctl enable lightdm.service
mkinitcpio -P
CHROOT_SCRIPT

printf 'chrx:%s\n' "$CHRX_PASSWORD" | chroot "$MOUNTPOINT" chpasswd
unset CHRX_PASSWORD

printf '\n=== STEP 6: INSTALL LEGACY BIOS GRUB ===\n'
chroot "$MOUNTPOINT" grub-install --target=i386-pc --recheck "$TARGET_DISK"
chroot "$MOUNTPOINT" grub-mkconfig -o /boot/grub/grub.cfg

printf '\n=== STEP 7: CLEAN UP ===\n'
cleanup
trap - EXIT

printf '\n=== DONE ===\n'
printf 'Arch Linux has been installed to %s.\n' "$TARGET_PARTITION"
printf 'GRUB was installed in legacy BIOS mode to %s.\n' "$TARGET_DISK"
printf 'This script does not configure UEFI boot, ChromeOS firmware, or a guaranteed dual-boot menu.\n'
printf 'Check your Chromebook firmware and boot configuration before rebooting.\n'
