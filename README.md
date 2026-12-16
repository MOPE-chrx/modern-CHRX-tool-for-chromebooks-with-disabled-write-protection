# Modern CHRX Tool

A Chromebook Linux installation project inspired by the original CHRX workflow.

## The installer

The repository has **one supported installation method**: `install.sh`.

It installs an Arch Linux x86_64 system on an existing, dedicated Linux partition, with Cinnamon, LightDM, NetworkManager, and audio support. It creates a `chrx` user and asks you to choose its password.

The script uses these default device paths from one Chromebook setup:
- Target Linux partition: `/dev/mmcblk1p7`
- Target disk for GRUB: `/dev/mmcblk1`

Those names are **not universal**. Check your own device layout before running the installer.

**Developer Mode is required** for the Chromebook installation/legacy-boot workflow described here. Enable it before starting, and make sure you understand that enabling Developer Mode on a Chromebook can trigger a local-data reset. The exact boot path still depends on the Chromebook model and its firmware.

## Installation

Clone the repository, inspect the script, and run it from a terminal as root:

```bash
git clone https://github.com/MOPE-chrx/modern-CHRX-tool-for-chromebooks-with-disabled-write-protection.git
cd modern-CHRX-tool-for-chromebooks-with-disabled-write-protection
less install.sh
sudo bash install.sh
```

To use different devices, set both variables after verifying them:

```bash
sudo env TARGET_PARTITION=/dev/your-linux-partition TARGET_DISK=/dev/your-disk bash install.sh
```

The installer checks that the partition belongs to the selected disk and asks you to type an erase confirmation before formatting.

## Risks and compatibility

There are a few important things to know before running it:

- **Developer Mode is required.** Set up Developer Mode before attempting this Chromebook workflow. Enabling it can powerwash the Chromebook and erase local data, so back up files first.

1. **The selected partition is erased.** Anything stored on the target partition will be lost. Do not select your ChromeOS partition or a partition containing files you need.
2. **GRUB is installed to the whole selected disk.** This can change the existing boot setup. Keep recovery media available.
3. **Legacy boot is required.** This installer installs GRUB for legacy BIOS (`i386-pc`); it is not a UEFI installer. Whether it boots depends on the Chromebook model and its firmware configuration.
4. **Dual-boot is not guaranteed.** The script does not resize partitions, create a ChromeOS boot-menu entry, or configure every Chromebook firmware.
5. **Write protection is not changed.** The installer does not disable or bypass hardware/firmware write protection.

The installer asks you to choose the new account password rather than using a shared default password.

## Scope

This is currently an **Arch Linux installer**, not a universal installer for every Linux distribution or BSD. The target partition must already exist and be reserved for Linux. Compatibility varies by Chromebook model, firmware, and partition layout.

Back up important data and verify the device names with:

```bash
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS,MODEL
```
