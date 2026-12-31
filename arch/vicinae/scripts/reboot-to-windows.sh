#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Reboot to Windows
# @vicinae.icon 🔁
# @vicinae.mode silent
# @vicinae.keywords ["restart", "boot", "gaming"]
#
# Windows is on another disk, so systemd-boot doesn't list it. This asks the
# firmware to boot it once; the boot after that is Arch again.
set -euo pipefail

entry=$(efibootmgr | sed -nE 's/^Boot([0-9A-Fa-f]{4})\*? Windows Boot Manager.*/\1/p' | head -n1)
if [[ -z "$entry" ]]; then
  echo "No Windows boot entry found"
  exit 1
fi

# Asks for your password. Cancelling stops here, without rebooting.
pkexec efibootmgr --quiet --bootnext "$entry"
systemctl reboot
