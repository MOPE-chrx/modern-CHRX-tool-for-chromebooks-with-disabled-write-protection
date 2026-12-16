#!/bin/bash
set -e

echo "=== STEP 1: FORMAT PARTITION ==="
mkfs.ext4 -F /dev/mmcblk1p7
mount /dev/mmcblk1p7 /mnt

echo "=== STEP 2: DOWNLOAD ARCH ROOTFS ==="
wget -c --tries=5 --timeout=60 -O /mnt/arch-rootfs.tar.gz https://mirrors.kernel.org/archlinux/iso/latest/archlinux-bootstrap-x86_64.tar.gz

echo "=== STEP 3: EXTRACT ROOTFS ==="
tar -xpf /mnt/arch-rootfs.tar.gz -C /mnt --strip-components=1
rm /mnt/arch-rootfs.tar.gz

echo "=== STEP 4: SETUP FSTAB ==="
UUID=$(blkid -s UUID -o value /dev/mmcblk1p7)
echo "UUID=$UUID / ext4 defaults 0 1" > /mnt/etc/fstab

echo "=== STEP 5: PREPARE CHROOT ==="
mount --bind /dev /mnt/dev
mount --bind /proc /mnt/proc
mount --bind /sys /mnt/sys
mount --bind /run /mnt/run
cp /etc/resolv.conf /mnt/etc/resolv.conf

echo "=== STEP 6: INSTALL BASE SYSTEM ==="
chroot /mnt /bin/bash -c "
    pacman-key --init
    pacman-key --populate archlinux
    pacman -Syu --noconfirm
    pacman -S --noconfirm base base-devel linux linux-firmware grub networkmanager sudo
    pacman -S --noconfirm cinnamon lightdm lightdm-gtk-greeter xorg-server
    pacman -S --noconfirm networkmanager-wifi wpa_supplicant pipewire pipewire-pulse wireplumber
    
    useradd -m -G wheel -s /bin/bash chrx
    echo 'chrx:chrx' | chpasswd
    echo '%wheel ALL=(ALL) ALL' >> /etc/sudoers.d/wheel
    
    systemctl enable NetworkManager
    systemctl enable lightdm
    
    sed -i 's/^#*greeter-session=.*/greeter-session=lightdm-gtk-greeter/' /etc/lightdm/lightdm.conf
    sed -i 's/^#*user-session=.*/user-session=cinnamon/' /etc/lightdm/lightdm.conf
    
    grub-install --target=i386-pc /dev/mmcblk1
    grub-mkconfig -o /boot/grub/grub.cfg
"

echo "=== STEP 7: CLEANUP ==="
umount -R /mnt
echo "=== DONE! REBOOT AND PRESS CTRL+L. LOGIN: chrx / chrx ==="
