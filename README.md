# Modern CHRX Tool

A modern, lightweight, and bulletproof CHRX alternative. CHRX was abandoned years ago, breaking support for many new Chromebooks. This script builds on it to add more Linux distros. While traditional CHRX only supports Debian and Ubuntu-based distros, this adds Arch support and works with newer Chromebooks and those with legacy firmware.

## Features:
- **Arch Linux Support:** Full `pacstrap` integration for Arch-based installs.
- **Dynamic Partition Sizing:** Interactive prompt to choose the exact size for your `mmcblk1p7` partition.
- **only legacy firmware needed: Specifically designed to work with custom firmware and legacy boot limitations.
- **Newer Chromebook Support:** Fixed the bugs that broke the original CHRX on modern devices.

## Prerequisites:
- Chromebook in **Developer Mode**.
- **Write Protection** disabled (or using custom firmware that bypasses it).
- A stable internet connection.

## Installation:

### One-Liner Install
Run this in your ChromeOS terminal (Ctrl+Alt+T -> `shell`):
```bash
curl -sL https://raw.githubusercontent.com/MOPE-chrx/modern-CHRX-tool-for-chromebooks-with-disabled-write-protection/main/install.sh | sudo bash
