#!/usr/bin/env bash
# Automatic btrfs snapshots of / before and after every pacman transaction, bootable from GRUB.
#
#   - snapper config "root" for /         (pre/post pairs from snap-pac, no hourly timeline)
#   - snap-pac                            (pacman hook → snapshot around every -S/-R/-Syu)
#   - grub-btrfs + grub-btrfsd            (snapshots appear in GRUB → boot one if an update breaks)
#     or limine-snapper-sync on Limine, nothing extra on systemd-boot
#   - snapper-cleanup.timer               (keeps the last 10 pre/post pairs, 5 "important")
#   - btrfs-assistant                     (GUI to browse/diff/restore)
#   - optional --home: hourly/daily timeline snapshots of /home (cheap on btrfs, saves "oops rm")
#
# Usage: system/setup-snapshots.sh [--home]     (run as your user; uses sudo)
# Safe to re-run. Only acts on btrfs roots; prints what it does.
set -euo pipefail

USER_NAME="${SUDO_USER:-$USER}"
WITH_HOME=0
case "${1:-}" in
  --home) WITH_HOME=1 ;;
  "") ;;
  *) echo "usage: $0 [--home]"; exit 2 ;;
esac

say()  { printf '\e[1;34m::\e[0m %s\n' "$*"; }
warn() { printf '\e[1;33m!!\e[0m %s\n' "$*"; }

[[ $EUID -ne 0 ]] || { echo "Run as your normal user (it uses sudo where needed)."; exit 1; }
[[ "$(findmnt -no FSTYPE /)" == btrfs ]] || { warn "/ is not btrfs — snapper snapshots need btrfs. Nothing to do."; exit 0; }

# 1. Packages -----------------------------------------------------------------
pkgs=(snapper snap-pac btrfs-assistant)
if pacman -Q grub >/dev/null 2>&1 && [[ -f /boot/grub/grub.cfg ]]; then
  boot=grub;   pkgs+=(grub-btrfs inotify-tools)
elif pacman -Q limine >/dev/null 2>&1; then
  boot=limine  # limine-snapper-sync is in the CachyOS repos / AUR
  if pacman -Si limine-snapper-sync >/dev/null 2>&1; then pkgs+=(limine-snapper-sync); else boot=limine-noaur; fi
else
  boot=other
fi
missing=()
for p in "${pkgs[@]}"; do pacman -T "$p" >/dev/null || missing+=("$p"); done
if ((${#missing[@]})); then
  say "Installing: ${missing[*]}"
  sudo pacman -S --needed "${missing[@]}"
fi

# 2. snapper config for / -------------------------------------------------------
set_cfg() { # set_cfg <config> KEY value
  sudo sed -i "s|^$2=.*|$2=\"$3\"|" "/etc/snapper/configs/$1"
}
if ! sudo snapper list-configs 2>/dev/null | awk '{print $1}' | grep -qx root; then
  say "Creating snapper config 'root' for /"
  if mountpoint -q /.snapshots; then
    # An existing @snapshots subvolume is mounted (archinstall/Calamares layout): snapper refuses to
    # create-config over it, so do the documented dance and keep the separate subvolume.
    sudo umount /.snapshots
    sudo rmdir /.snapshots
    sudo snapper -c root create-config /
    sudo btrfs subvolume delete /.snapshots
    sudo mkdir /.snapshots
    sudo mount -a
  else
    [[ -d /.snapshots ]] && sudo rmdir /.snapshots 2>/dev/null || true
    sudo snapper -c root create-config /
  fi
else
  say "snapper config 'root' already exists"
fi
set_cfg root TIMELINE_CREATE no            # snap-pac already snapshots every update
set_cfg root NUMBER_CLEANUP yes
set_cfg root NUMBER_LIMIT 10
set_cfg root NUMBER_LIMIT_IMPORTANT 5
set_cfg root ALLOW_USERS "$USER_NAME"      # `snapper list` / btrfs-assistant without sudo
set_cfg root SYNC_ACL yes
sudo chmod a+rx /.snapshots

# 3. Optional /home timeline ----------------------------------------------------
if ((WITH_HOME)); then
  if [[ "$(findmnt -no FSTYPE /home)" != btrfs ]]; then
    warn "/home is not btrfs; skipping"
  else
    if ! sudo snapper list-configs 2>/dev/null | awk '{print $1}' | grep -qx home; then
      say "Creating snapper config 'home' for /home"
      sudo snapper -c home create-config /home
    fi
    set_cfg home TIMELINE_CREATE yes
    set_cfg home TIMELINE_CLEANUP yes
    set_cfg home TIMELINE_LIMIT_HOURLY 6
    set_cfg home TIMELINE_LIMIT_DAILY 7
    set_cfg home TIMELINE_LIMIT_WEEKLY 2
    set_cfg home TIMELINE_LIMIT_MONTHLY 0
    set_cfg home TIMELINE_LIMIT_YEARLY 0
    set_cfg home ALLOW_USERS "$USER_NAME"
    set_cfg home SYNC_ACL yes
    sudo systemctl enable --now snapper-timeline.timer
  fi
fi

# 4. Cleanup + boot menu integration ------------------------------------------
sudo systemctl enable --now snapper-cleanup.timer
case $boot in
  grub)
    say "Enabling grub-btrfsd (adds snapshots to the GRUB menu automatically)"
    sudo systemctl enable --now grub-btrfsd.service
    sudo grub-mkconfig -o /boot/grub/grub.cfg
    ;;
  limine)
    say "Enabling limine-snapper-sync"
    sudo systemctl enable --now limine-snapper-sync.service || warn "see: man limine-snapper-sync"
    ;;
  limine-noaur) warn "Limine detected: install limine-snapper-sync (AUR) for bootable snapshots" ;;
  other) warn "Bootloader isn't GRUB/Limine: snapshots work, but aren't in the boot menu (restore with btrfs-assistant from a live USB)" ;;
esac

# 5. Baseline -------------------------------------------------------------------
sudo snapper -c root create -c number -d "baseline (setup-snapshots.sh)" --userdata important=yes
say "Done. Snapshots:"
snapper -c root list | tail -n 5
cat <<'EOF'

Every pacman transaction now creates a pre/post snapshot pair.
  browse/restore:  btrfs-assistant   (or: snapper -c root list / snapper -c root undochange A..B)
  broken update:   reboot → GRUB "Arch Linux snapshots" → boot the "pre" snapshot →
                   btrfs-assistant → Snapper → Restore, then reboot.
EOF
