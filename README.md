# Modern CHRX Tool

A Chromebook Linux installation project inspired by the original CHRX workflow.

## Installers

The repository contains two separate Chromebook installation scripts:

- `install.sh` — installs Arch Linux x86_64.
- `install-linuxmint.sh` — installs Linux Mint from a local Linux Mint ISO.

> **IMPORTANT — LINUX MINT ISO REQUIRED:** Before running `install-linuxmint.sh`, download a Linux Mint ISO from the [official Linux Mint website](https://linuxmint.com/download.php) and save the `.iso` file in your Chromebook's **Downloads** folder. The installer looks for the downloaded ISO there.

They are independent installers. Choose the script for the distribution you want; do not run both against the same target partition. The Arch installer creates a `chrx` user and asks you to choose its password. The Linux Mint script currently creates the `chrx` user and root account with the default password `chrx`; change both passwords immediately after first boot.

The script uses these default device paths from one Chromebook setup:
- Target Linux partition: `/dev/mmcblk1p7`
- Target disk for GRUB: `/dev/mmcblk1`

Those names are **not universal**. Check your own device layout before running the installer.

**Developer Mode is required** for this Chromebook workflow. Enabling it can powerwash the Chromebook and erase local data, so back up files first. The exact boot path still depends on the Chromebook model and its firmware.

## Installation

**FOR LINUX MINT: DOWNLOAD THE ISO FIRST.** Get the Linux Mint `.iso` from the [official Linux Mint download page](https://linuxmint.com/download.php) and save it in your Chromebook's **Downloads** folder before running `sudo bash install-linuxmint.sh`. The script needs that local ISO; it does not download Mint automatically.

Run the installation steps from **VT2 while logged in as `chronos`**. On the author's setup, VT2 is the text console used for this installation workflow. The installer needs administrator privileges, so launch it with `sudo` from that `chronos` login.

Clone the repository, inspect the script, then run it from VT2:

```bash
git clone https://github.com/MOPE-chrx/modern-CHRX-tool-for-chromebooks-with-disabled-write-protection.git
cd modern-CHRX-tool-for-chromebooks-with-disabled-write-protection
less install.sh
sudo bash install.sh

# Or, to install Linux Mint from a downloaded ISO:
less install-linuxmint.sh
sudo bash install-linuxmint.sh
```

To use different devices, set both variables after verifying them:

```bash
sudo env TARGET_PARTITION=/dev/your-linux-partition TARGET_DISK=/dev/your-disk bash install.sh
```

The installer checks that the partition belongs to the selected disk and asks you to type an erase confirmation before formatting.

## Post-install setup: create the GRUB `arch` command from ChromeOS

**Do this once after the Arch installer has finished.** If the installer runs `sudo reboot`, boot back into ChromeOS one final time before continuing. If it does not reboot automatically, return to ChromeOS yourself.

1. Switch to **VT2**.
2. Log in as `chronos`.
3. Run this command in the ChromeOS VT2 shell:

```bash
UUID=$(blkid -s UUID -o value /dev/mmcblk1p7) && echo "function arch { set root='hd0,gpt7'; linux /boot/vmlinuz-linux root=UUID=$UUID rw; initrd /boot/initramfs-linux.img; boot }" | sudo tee /boot/grub/custom.cfg
```

This gets the UUID of the installed Arch root partition and writes a GRUB function named `arch` to `/boot/grub/custom.cfg`. It is **not creating symlinks**. The function tells GRUB where to find the kernel and initramfs, then tells Linux which UUID contains the root filesystem.

The command above assumes the author's default layout: Arch root is `/dev/mmcblk1p7` and GRUB sees the relevant boot files on `(hd0,gpt7)`. If you installed to a different partition or your GRUB partition numbering differs, change those values to match your actual layout. The command also assumes the installed Arch system has these exact files: `/boot/vmlinuz-linux` and `/boot/initramfs-linux.img`. Confirm those files exist in the installed system before relying on the entry.

If `blkid` returns no UUID, stop and check the partition name with `lsblk -f`; do not write an empty UUID into the GRUB configuration.

## Booting the installed system on the author's setup

The following is the boot sequence reported for the author's Chromebook and firmware setup. It may differ on other Chromebook models:

1. Shut the Chromebook down completely.
2. Press the Power button. As the Chromebook starts, press `Ctrl + L` repeatedly. On standard ChromeOS Developer Mode setups, `Ctrl + L` is used at the Developer Mode warning screen to chain-load the available legacy/alternative bootloader; it only works when that boot option is supported and enabled.
3. The author's setup then displays a rabbit/coreboot-style logo before continuing to its boot menu/GRUB.
4. When GRUB appears, press `c` to open the GRUB command prompt.
5. Type `arch` and press `Enter` to select the Arch boot path configured on the author's setup.

**Important:** The rabbit-style logo and the `arch` command are setup-specific, not standard behavior on every Chromebook or a stock GRUB command. If your device shows a different screen or does not recognize `arch`, do not assume the installer failed; your firmware and GRUB configuration may use a different boot path. ChromiumOS documents `Ctrl + L` as a way to chain-load an alternative bootloader on supported devices ([official keyboard shortcut documentation](https://chromium.googlesource.com/chromiumos/docs/+/refs/heads/stabilize-12371.11.B/debug_buttons.md)); MrChromebox also notes that this depends on compatible/enabled legacy or alternative firmware ([boot-mode documentation](https://docs.mrchromebox.tech/docs/boot-modes/legacy.html)).

### If `arch` does not work: boot manually from GRUB

If the custom `arch` command is not available or does not boot the system, you can inspect the boot partition and enter the boot commands manually:

```grub
set root=(hd0,gpt7)
ls /boot/
linux /boot/vmlinuz root=/dev/mmcblk1p7 rw
initrd /boot/initrd.img
boot
```

**The `set root` line is especially important because it tells GRUB which partition to look in for the kernel and initrd files.** On the author's layout, start with `set root=(hd0,gpt7)` and run `ls /boot/`. If that listing does not show the kernel (`vmlinuz`) and initrd files, try `set root=(hd0,gpt6)` and run `ls /boot/` again. Use the partition that actually shows the required files; do not assume `gpt6` is correct on every device. After finding them, adjust the `linux` and `initrd` paths to the exact filenames shown. The names `/boot/vmlinuz` and `/boot/initrd.img` above are examples, not guaranteed filenames. Likewise, `(hd0,gpt7)`, `(hd0,gpt6)`, and `/dev/mmcblk1p7` refer to the author's example layout only; your GRUB partition and Linux root device may be different. The `set root` line selects where GRUB reads the kernel files; the `root=` parameter tells the Linux kernel which partition contains the installed root filesystem.

### Optional automatic boot

It may be possible to configure GRUB later to boot Arch automatically without entering `arch` or typing the manual commands each time. This is an optional advanced configuration, not part of the installer. It carries risks: a wrong default entry, partition reference, or kernel/initrd path can leave the machine unable to boot the intended system or make the recovery menu harder to reach. Keep a working recovery path and test manual boot first before changing automatic boot settings.

## Linux Mint booting: use the manual GRUB command

The Linux Mint installer follows the same general Chromebook installation approach as the Arch installer: install onto the existing Linux partition and use the Chromebook's legacy/alternative boot path to reach GRUB. The Mint installer is a separately tested workflow; it does **not** use the Arch-specific `arch` command or the Arch kernel/initramfs paths.

For the most direct and predictable first boot, do not type `arch`. At the GRUB screen, press `c` to open the GRUB command prompt and enter the Mint boot commands:

```grub
set root=(hd0,gpt7)
linux /boot/vmlinuz root=/dev/mmcblk1p7 rw
initrd /boot/initrd.img
boot
```

These commands match the installer's default layout and its `/boot/vmlinuz` and `/boot/initrd.img` links. If your Linux Mint partition is not GRUB's `(hd0,gpt7)` or is not `/dev/mmcblk1p7`, adjust the partition references. If GRUB reports that a file is missing, use `ls` to inspect the available disks and partitions, select the partition that contains the Mint `/boot` directory, and use the exact kernel and initrd filenames shown there.

The installer also generates a GRUB menu entry named **Linux Mint (chrx)**. You can try that entry, but keep the manual commands available for the first boot and recovery. There is no Arch `arch` shortcut or Arch-specific symlink setup for Mint. This is a tested procedure, not a guarantee that every Chromebook firmware or partition layout will boot identically.

### If ChromeOS appears to hold the Mint partition during startup

On the author's Chromebook, the first Mint boot can sometimes appear to pause after the scrolling startup text stops, for example at **“A start job is running…”** or while a filesystem scan is reported. The author has experienced this behavior repeatedly since installing both Linux Mint and Arch Linux. It occurs less frequently with Arch. In those repeated cases, the recovery restart described below has not affected the author's data.

1. Give it several minutes first; some startup checks take time.
2. If it remains completely stuck, and you are sure no installer, formatting, copying, or other disk-writing operation is still running, hold **Refresh** and press **Power** to force the Chromebook to restart.
3. Retry the Mint boot commands above.

**Author's experience:** This has been harmless to the author's data when it occurs as the described startup stall, and the same recovery has been used repeatedly. This is a report from the author's tested Chromebook setup; it should not be treated as a guarantee for every device or for a restart during active disk writes.

## Risks and compatibility

There are a few important things to know before running it:

1. **Developer Mode is required.** Enabling it can powerwash the Chromebook and erase local data, so back up files first.
2. **The selected partition is erased.** Anything stored on the target partition will be lost. Do not select your ChromeOS partition or a partition containing files you need.
3. **GRUB is installed to the whole selected disk.** This can change the existing boot setup. Keep recovery media available.
4. **Legacy boot is required.** This installer installs GRUB for legacy BIOS (`i386-pc`); it is not a UEFI installer. Whether it boots depends on the Chromebook model and its firmware configuration.
5. **Dual-boot is not guaranteed.** The script does not resize partitions, create a ChromeOS boot-menu entry, or configure every Chromebook firmware.
6. **Write protection is not changed.** The installer does not disable or bypass hardware/firmware write protection.

The Arch installer asks you to choose the new account password. The Linux Mint script uses the temporary default credentials documented above; change them immediately after first boot.

## Scope

This repository currently provides separate **Arch Linux** and **Linux Mint** installers. They are not universal installers for every Linux distribution or BSD. The target partition must already exist and be reserved for the selected installation. Compatibility varies by Chromebook model, firmware, ISO edition, and partition layout.

The Linux Mint installer expects a local `linuxmint*.iso` larger than 2 GB and currently targets `/dev/mmcblk1p7`, with GRUB installed to `/dev/mmcblk1`. It formats the target partition. Verify those device paths carefully before running it: selecting the wrong partition can erase an existing operating system or personal data. It installs GRUB for legacy BIOS (`i386-pc`), so boot compatibility depends on the device firmware.

Back up important data and verify the device names with:

```bash
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS,MODEL
```
