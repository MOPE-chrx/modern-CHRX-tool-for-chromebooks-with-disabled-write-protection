# Modern CHRX Tool

Experimental Chromebook Linux installation scripts inspired by the original CHRX workflow.

> **Status: experimental.** This repository is not a universal OS installer, is not guaranteed to work on every Chromebook, and should not be described as a bulletproof dual-boot solution.

## Current installer: Arch Linux

[`install.sh`](./install.sh) is an Arch Linux x86_64 bootstrap installer for a Chromebook that already has a dedicated Linux partition.

It currently:
- Uses `/dev/mmcblk1p7` as its default target partition and `/dev/mmcblk1` as its default disk. These are examples from one Chromebook layout, not universal device names.
- Formats the selected partition as ext4. **All data on that partition will be erased.**
- Installs Arch Linux, the Cinnamon desktop, LightDM, NetworkManager, and audio packages.
- Creates a `chrx` user and asks you to choose its password interactively.
- Installs **legacy BIOS/i386-pc GRUB** to the selected whole disk.

The installer checks that the target partition belongs to the selected disk, refuses a mounted target, verifies the downloaded archive can be read, and requires you to type an explicit erase confirmation.

## Important limitations

- This is **Arch-specific**, not an installer for any Linux or BSD operating system.
- It does not create, resize, or select partitions for you. The target partition must already exist and be reserved for this installation.
- It does not guarantee dual-booting with ChromeOS or another operating system. It does not create or validate a ChromeOS boot-menu entry.
- It installs GRUB in legacy BIOS mode only. It is not a UEFI installer.
- It does **not** disable, bypass, or modify Chromebook firmware write protection. Firmware and boot-mode requirements must be handled separately for the exact Chromebook model.
- Installing GRUB to the whole disk can affect the device's existing boot setup. Make sure you have recovery media and a tested way to restore your current system before proceeding.

## Before running

1. Back up anything important.
2. Confirm your Chromebook model and that its firmware can boot the intended legacy BIOS setup.
3. Identify the correct disk and partition. For example:

   ```bash
   lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS,MODEL
   ```

4. Read the installer and verify its default target values. Do not assume `/dev/mmcblk1` and `/dev/mmcblk1p7` match your device.

## Run

Clone the repository, inspect the script, then run it from a terminal:

```bash
git clone https://github.com/MOPE-chrx/modern-CHRX-tool-for-chromebooks-with-disabled-write-protection.git
cd modern-CHRX-tool-for-chromebooks-with-disabled-write-protection
less install.sh
sudo bash install.sh
```

To select different devices, set both variables explicitly after verifying them:

```bash
sudo env TARGET_PARTITION=/dev/your-linux-partition TARGET_DISK=/dev/your-disk bash install.sh
```

The installer will stop for confirmation before formatting. Never run it against a partition containing data you need.


## Original Arch bootstrap script (legacy reference)

The repository also keeps the original script at [`examples/arch-bootstrap-original.sh`](./examples/arch-bootstrap-original.sh) for historical/reference purposes.

**Do not run this legacy version as-is.** It immediately formats `/dev/mmcblk1p7` without checking that the device is correct, assumes `/dev/mmcblk1` is the intended disk, installs legacy BIOS GRUB, and creates the account with the publicly known password `chrx`. These choices can erase the wrong partition, disrupt an existing boot setup, or leave the installed system exposed. Use the guarded `install.sh` as the starting point instead, and inspect all device paths before any installation.
