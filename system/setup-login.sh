#!/usr/bin/env bash
# Make the login screen the same on every machine and log straight into Hyprland.
#
#   - switches the display manager to SDDM if another one (LightDM, GDM, ly…) is enabled
#     (EndeavourOS ships LightDM for non-KDE installs; that's the "different login screen")
#   - installs a themed greeter (sddm-astronaut-theme from the AUR) when an AUR helper exists
#   - picks a greeter display server that is actually installed (kwin_wayland → weston → X11)
#   - enables autologin for the current user into hyprland.desktop
#     (or hyprland-uwsm.desktop with --uwsm: Hyprland as a systemd user session — apps,
#     portals and services get proper units/scopes and a clean shutdown on logout)
#
#   Usage: system/setup-login.sh [--uwsm]
#
# Nothing in /etc is deleted: the drop-in /etc/sddm.conf.d/10-dotfiles.conf overrides other files
# (except /etc/sddm.conf, which is checked for conflicts below). Re-run any time.
set -euo pipefail

USER_NAME="${SUDO_USER:-$USER}"
SESSION="hyprland.desktop"
case "${1:-}" in
  --uwsm) SESSION="hyprland-uwsm.desktop" ;;
  "") ;;
  *) echo "usage: $0 [--uwsm]"; exit 2 ;;
esac
DROPIN=/etc/sddm.conf.d/10-dotfiles.conf

say()  { printf '\e[1;34m::\e[0m %s\n' "$*"; }
warn() { printf '\e[1;33m!!\e[0m %s\n' "$*"; }
ask()  { local a; read -rp "$1 [y/N] " a; [[ "$a" == [yY]* ]]; }

[[ $EUID -ne 0 ]] || { echo "Run as your normal user (it uses sudo where needed)."; exit 1; }
if [[ "$SESSION" == hyprland-uwsm.desktop ]] && ! pacman -T uwsm >/dev/null; then
  say "Installing uwsm (needed for $SESSION)"
  sudo pacman -S --needed uwsm
fi
[[ -f /usr/share/wayland-sessions/$SESSION ]] || warn "/usr/share/wayland-sessions/$SESSION not found — is Hyprland installed?"

# 1. Display manager ----------------------------------------------------------
current_dm=$(basename "$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null)" .service 2>/dev/null || true)
say "Current display manager: ${current_dm:-none}"
pacman -T sddm >/dev/null || sudo pacman -S --needed sddm

# 2. Greeter theme ------------------------------------------------------------
theme=""
if [[ -d /usr/share/sddm/themes/sddm-astronaut-theme ]]; then
  theme=sddm-astronaut-theme
elif helper=$(command -v paru || command -v yay) && ask "Install sddm-astronaut-theme (AUR) for a nicer login screen?"; then
  "$helper" -S --needed sddm-astronaut-theme qt6-svg qt6-virtualkeyboard qt6-multimedia-ffmpeg && theme=sddm-astronaut-theme
fi
if [[ -z "$theme" ]]; then
  theme=breeze
  [[ -d /usr/share/sddm/themes/breeze ]] || { warn "breeze SDDM theme missing; using SDDM's built-in one"; theme=""; }
fi
# Broken leftovers (e.g. a "mytheme" symlink into an old ~/.dotfiles) make SDDM fall back silently.
for t in /usr/share/sddm/themes/*; do
  [[ -L "$t" && ! -e "$t" ]] && warn "broken SDDM theme symlink (harmless, remove if you like): sudo rm '$t'"
done

# 3. Greeter display server ---------------------------------------------------
if command -v kwin_wayland >/dev/null; then
  display="DisplayServer=wayland"
  compositor="CompositorCommand=kwin_wayland --drm --no-lockscreen --no-global-shortcuts --locale1"
elif command -v weston >/dev/null; then
  display="DisplayServer=wayland"; compositor="CompositorCommand=weston --shell=kiosk"
else
  display="DisplayServer=x11"; compositor=""
fi

# 4. Write drop-in -----------------------------------------------------------
tmp=$(mktemp)
cat >"$tmp" <<CONF
# Managed by ~/.local/share/chezmoi/system/setup-login.sh — re-run it instead of editing.
[General]
$display
Numlock=on

[Wayland]
$compositor

[Theme]
Current=$theme
CursorTheme=catppuccin-macchiato-sapphire-cursors

[Users]
RememberLastUser=true
RememberLastSession=true

[Autologin]
User=$USER_NAME
Session=$SESSION
Relogin=false
CONF
say "Writing $DROPIN:"; sed 's/^/    /' "$tmp"
sudo install -Dm644 "$tmp" "$DROPIN"; rm -f "$tmp"

if [[ -f /etc/sddm.conf ]] && grep -qE '^\s*(Current|User|Session)=' /etc/sddm.conf; then
  warn "/etc/sddm.conf also sets Theme/Autologin keys and is read AFTER the drop-in:"
  grep -nE '^\s*\[|^\s*(Current|User|Session)=' /etc/sddm.conf | sed 's/^/    /'
  warn "Comment those lines out there if the result isn't what you expect."
fi
# Older custom configs on these machines carried the autologin user in /etc/sddm.conf.d/sddm.conf.
grep -lsE '^\s*User=' /etc/sddm.conf.d/*.conf | grep -v "$DROPIN" | sed 's/^/    also sets User=: /' || true

# 5. Enable SDDM ---------------------------------------------------------------
if [[ "$current_dm" != sddm ]]; then
  if ask "Switch display manager from '${current_dm:-none}' to sddm (takes effect next boot)?"; then
    [[ -n "$current_dm" ]] && sudo systemctl disable "$current_dm"
    sudo systemctl enable sddm
  fi
fi

say "Done. Reboot to test. Note: with autologin, the keyring isn't unlocked by a password —"
say "apps using gnome-keyring may ask once per boot (or set its password to empty in Seahorse)."
