# Dotfiles

chezmoi-managed config for Hyprland (Lua) + Quickshell on Arch (CachyOS desktop, EndeavourOS laptop).

- **Theming:** one wallpaper → [matugen](https://github.com/InioX/matugen) → every app
  (GTK/libadwaita via adw-gtk3, Qt, KDE, Hyprland, Quickshell, kitty, VS Code, swaync, rofi…).
  `theme` CLI / SUPER+W picker, presets in `dot_config/theme/presets/`, animated wallpapers via awww.
- **Tasks:** `just` (apply, update, doctor, packages, login, report…).
- **Root setup:** `system/` (packages, SDDM + autologin). Never applied by chezmoi.
- **New machine:** `chezmoi init --apply <repo>` → `just bootstrap` → `just login`.

## Todo

- [x] Cleanup and organize
- [x] Uniformize color schemes/themes
- [ ] Get back to neovim and tmux

- [Color scheme](https://github.com/Sha1rholder/polycarbonate-dark-theme)

## Windows ideas

- GlazeWM
- YASB
- YASB Quick Launch
- Wezterm/Windows Terminal
- Yazi
- Ditto
- AutoHotkey

## Icons

Candy icons

```zsh
rm -rf ~/.local/share/icons/candy-icons
cd /tmp
git clone https://github.com/EliverLara/candy-icons.git
cp -r candy-icons ~/.local/share/icons/
```

## zsh

Plugin manager: [antidote](https://antidote.sh/)

## Tuis

- Lazygit
- Lazydocker
- k9s
- terraform-tui (tf-tui)
- harlequin
- regex-tui
- yazi
- btop
- ansible-navigator

## tmux

- dmux (session manager)

## Ideas

- Make a full cli for `cbox` from .zshrc and add to Github/AUR
  - Allow configuration via a config file
  - Options for boxes made with `/` or `#` and any other multiline comment types
  - Configurable `padding`, `design`, `text` and levels `-L2` for heading level
  - Add clipboard integration feature with `kitty` and other terminal emulators (unless there's a universal way to do it)
  - Help commands

## Considerations

- Using direnv for environment variables

## Notes

- `if fi` statements prevent zsh from erroring if the corresponding package is not installed on the machine

## Misc Terminal Applications

ripgrep - Search fast

```zsh
rg
```

procs - See processes

```zsh
procs
```

bat - View files

```zsh
bat
```

dust - Disk size

```zsh
dust
```
