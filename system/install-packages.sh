#!/usr/bin/env bash
# Install whatever from a package list is missing on this machine (repo packages via pacman,
# "(aur)" ones via paru/yay). Safe to re-run; never replaces a package that already provides a name.
#
#   system/install-packages.sh [list]     list = packages.txt (default) or extras.txt
#
# List syntax: one per line; "a|b" = either name satisfies it (first one found in the repos is
# installed, else the last via the AUR); "(aur)" after a name = AUR-only.
set -euo pipefail
cd "$(dirname "$0")"
list=${1:-packages.txt}
[[ -f "$list" ]] || list="$list.txt"
[[ -f "$list" ]] || { echo "no such list: $1"; exit 1; }

repo=() aur=()
while read -r spec tag _; do
  [[ -z "$spec" || "$spec" == \#* ]] && continue
  IFS='|' read -ra alts <<<"$spec"
  ok=0
  for a in "${alts[@]}"; do pacman -T "$a" >/dev/null && { ok=1; break; }; done  # incl. "provides"
  ((ok)) && continue
  pick=""
  for a in "${alts[@]}"; do pacman -Si "$a" >/dev/null 2>&1 && { pick=$a; break; }; done
  if [[ -n "$pick" && "$tag" != "(aur)" ]]; then repo+=("$pick"); else aur+=("${alts[-1]}"); fi
done < "$list"

if ((${#repo[@]} == 0 && ${#aur[@]} == 0)); then echo "All packages from $list present."; exit 0; fi
echo "Missing (repo): ${repo[*]:-none}"
echo "Missing (AUR):  ${aur[*]:-none}"
read -rp "Install them? [y/N] " ok; [[ "$ok" == [yY]* ]] || exit 0

((${#repo[@]})) && sudo pacman -S --needed "${repo[@]}"
if ((${#aur[@]})); then
  helper=$(command -v paru || command -v yay || true)
  [[ -n "$helper" ]] || { echo "No AUR helper (paru/yay) found; install manually: ${aur[*]}"; exit 1; }
  "$helper" -S --needed "${aur[@]}"
fi

# Housekeeping that comes with pacman-contrib: weekly cache trim (keeps 3 versions).
if [[ "$list" == packages.txt ]] && pacman -T pacman-contrib >/dev/null && ! systemctl is-enabled -q paccache.timer 2>/dev/null; then
  sudo systemctl enable --now paccache.timer
fi
