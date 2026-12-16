#!/bin/bash
export DEBIAN_FRONTEND=noninteractive
D=/home/chronos/user/MyFiles/Downloads; [ -d "$D" ] || D=/tmp
LOG=$D/mint-install.log; exec > >(tee -a "$LOG") 2>&1
echo "=== $(date) ==="; uname -r
M=/tmp/m; I=/tmp/iso; S=/tmp/sq
umount -R "$M" 2>/dev/null; umount "$S" "$I" 2>/dev/null
ISO=$(find "$D" -maxdepth 1 -iname "linuxmint*.iso" -size +2G 2>/dev/null | head -1)
[ -n "$ISO" ] || ISO=$(find /home -iname "linuxmint*.iso" -size +2G 2>/dev/null | head -1)
[ -n "$ISO" ] || { echo NO_ISO_FOUND; ls -la "$D"; exit 1; }
echo "Using $ISO"; ls -l "$ISO"
mkdir -p "$M" "$I" "$S"
mount -o loop,ro "$ISO" "$I" || { echo ISO_MOUNT_FAILED; dmesg | tail -15; exit 1; }
SQ=$I/casper/filesystem.squashfs
[ -f "$SQ" ] || { echo NO_FILESYSTEM_SQUASHFS; ls -l "$I/casper"; umount "$I"; exit 1; }
USE=mount
mount -o loop,ro "$SQ" "$S" || { echo SQUASH_MOUNT_FAILED; if command -v unsquashfs >/dev/null; then USE=unsq; echo "Falling back to unsquashfs"; else echo NO_UNSQUASHFS_STOPPING; umount "$I"; exit 1; fi; }
echo "Extract method: $USE"
mkfs.ext4 -F /dev/mmcblk1p7 || exit 1
mount /dev/mmcblk1p7 "$M" || exit 1
if [ "$USE" = mount ]; then cp -a "$S"/. "$M"/ || exit 1; else unsquashfs -f -d "$M" "$SQ" || exit 1; fi
echo "UUID=$(blkid -s UUID -o value /dev/mmcblk1p7) / ext4 defaults 0 1" > "$M/etc/fstab"
for d in dev proc sys run; do mount --rbind "/$d" "$M/$d"; mount --make-rslave "$M/$d"; done
rm -f "$M/etc/resolv.conf"; cp /etc/resolv.conf "$M/etc/resolv.conf"
echo mintbox > "$M/etc/hostname"
echo "127.0.1.1 mintbox" >> "$M/etc/hosts"
mkdir -p "$M/etc/kernel/postinst.d"
printf "#!/bin/sh\ncd /boot || exit 0\nln -sf \$(ls vmlinuz-* | sort -V | tail -1) vmlinuz\nln -sf \$(ls initrd.img-* | sort -V | tail -1) initrd.img\nexit 0\n" > "$M/etc/kernel/postinst.d/zz-chrx-links"
chmod +x "$M/etc/kernel/postinst.d/zz-chrx-links"
PUUID=$(blkid -s UUID -o value /dev/mmcblk1p7)
cat > "$M/etc/grub.d/40_chrx_mint" <<GRUBEOF
#!/bin/sh
exec tail -n +3 \$0
menuentry 'Linux Mint (chrx)' --class linuxmint --class gnu-linux {
    insmod part_gpt
    insmod ext2
    search --no-floppy --fs-uuid --set=root $PUUID
    linux /boot/vmlinuz root=/dev/mmcblk1p7 rw
    initrd /boot/initrd.img
}
GRUBEOF
chmod +x "$M/etc/grub.d/40_chrx_mint"
chroot "$M" /bin/bash -c "export DEBIAN_FRONTEND=noninteractive; apt-get update; apt-get purge -y ubiquity* casper || true; apt-get install -y linux-image-generic linux-firmware grub-pc-bin grub2-common initramfs-tools network-manager lightdm lightdm-gtk-greeter || echo APT_BASE_FAILED; apt-get install -y sway foot wofi xwayland weston || echo SWAY_FAILED; apt-get autoremove -y --purge; useradd -m -G sudo,adm,audio,video,plugdev,netdev,cdrom -s /bin/bash chrx; echo chrx:chrx | chpasswd; echo root:chrx | chpasswd; update-initramfs -c -k all; /etc/kernel/postinst.d/zz-chrx-links; systemctl enable NetworkManager lightdm; grub-install --target=i386-pc --force --recheck /dev/mmcblk1; update-grub; rm -f /etc/resolv.conf; ln -s ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf"
ls -l "$M"/boot/vmlinuz* "$M"/boot/initrd.img* "$M"/boot/grub/grub.cfg "$M"/boot/grub/i386-pc/core.img
grep "Linux Mint (chrx)" "$M/boot/grub/grub.cfg" && echo MENU_ENTRY_OK || echo MENU_ENTRY_MISSING
df -h "$M"
umount -R "$M"
umount "$S" "$I" 2>/dev/null
echo "DONE - log at $LOG"; sleep 1
