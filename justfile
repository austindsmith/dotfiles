# Dotfiles tasks. Run `just` (from anywhere: `just -f ~/.local/share/chezmoi/justfile`).
set shell := ["bash", "-uc"]

src := justfile_directory()
host := `hostname -s`

# List recipes
default:
    @just --list --unsorted

# Preview what `chezmoi apply` would change
diff:
    chezmoi diff

# Apply dotfiles, then make sure theme outputs exist
apply:
    chezmoi apply -v
    ~/.local/bin/theme restore

# Show drift between repo and $HOME
status:
    chezmoi status

# Pull latest dotfiles and apply (use on the laptop after pushing from the desktop)
update:
    chezmoi update -v
    ~/.local/bin/theme restore

# Git filter that keeps `theme`-generated VS Code colors out of commits (see .gitattributes)
git-filters:
    git -C {{ src }} config filter.vscode-theme.clean "jq --indent 4 'del(.\"workbench.colorTheme\", .\"workbench.colorCustomizations\", .\"editor.tokenColorCustomizations\", .\"editor.semanticTokenColorCustomizations\")'"
    git -C {{ src }} config filter.vscode-theme.smudge cat
    git -C {{ src }} config filter.vscode-theme.required true

# First-time setup on a new machine (after `chezmoi init --apply`)
bootstrap: packages git-filters
    systemctl --user daemon-reload
    systemctl --user enable --now ssh-agent.socket
    ~/.local/bin/theme fetch
    ~/.local/bin/theme setup
    @echo "Optional: just login [--uwsm]   (SDDM theme + autologin)"
    @echo "          just snapshots [--home]  (btrfs snapshots before every update)"
    @echo "          just packages extras     (localsend, mission-center, pywalfox, …)"

# Install missing packages: `just packages` (core) or `just packages extras` (optional apps)
packages list="packages":
    {{ src }}/system/install-packages.sh {{ list }}

# Login screen + autologin (SDDM). `just login --uwsm` = Hyprland as a systemd session. Needs sudo.
login *args:
    {{ src }}/system/setup-login.sh {{ args }}

# snapper + snap-pac + grub-btrfs: snapshot before/after every pacman run. Needs sudo.
snapshots *args:
    {{ src }}/system/setup-snapshots.sh {{ args }}

# Rebuild Quickshell (noctalia-qs) against the installed Qt, then restart the shell. Needs sudo.
quickshell-rebuild:
    cd {{ src }}/system/pkgbuilds/noctalia-qs && makepkg -si --cleanbuild --syncdeps
    rm -rf {{ src }}/system/pkgbuilds/noctalia-qs/{src,pkg,noctalia-qs,build,*.pkg.tar.*}
    qs kill; qs -d >/dev/null 2>&1; sleep 2; qs log | grep -m1 -E 'built against|Configuration Loaded' || true

# Packages that need a rebuild after a library update (e.g. quickshell after a Qt bump)
rebuilds:
    @command -v checkrebuild >/dev/null || { echo "install rebuild-detector first (just packages)"; exit 1; }
    checkrebuild

# Download the curated wallpaper pack (~/Pictures/Wallpapers)
walls:
    ~/.local/bin/theme fetch

# Apply a theme preset, e.g. `just theme eva`
theme preset="":
    @if [ -z "{{ preset }}" ]; then ~/.local/bin/theme presets; else ~/.local/bin/theme preset {{ preset }}; fi

# Save installed package lists to reports/<host>/ (to compare machines)
report:
    mkdir -p {{ src }}/reports/{{ host }}
    pacman -Qqen > {{ src }}/reports/{{ host }}/official-packages.txt
    pacman -Qqem > {{ src }}/reports/{{ host }}/aur-packages.txt
    @echo "Wrote reports/{{ host }}/"

# Packages installed here but not on the other machine (e.g. `just compare austin-laptop`)
compare other:
    @comm -23 <(cat {{ src }}/reports/{{ host }}/*.txt | sort -u) <(cat {{ src }}/reports/{{ other }}/*.txt | sort -u)

# Live-edit a config dir: re-apply on every save (e.g. `just watch quickshell`)
watch config_dir:
    #!/usr/bin/env bash
    path="{{ src }}/dot_config/{{ config_dir }}"
    echo "Watching $path…"
    watchman watch "$path"
    watchman -j <<EOT
    ["trigger", "$path", {"name": "chezmoi-apply", "command": ["chezmoi", "apply", "--force"]}]
    EOT

# Check configs for errors (Hyprland, Quickshell log, theme outputs)
doctor:
    #!/usr/bin/env bash
    echo "── hyprctl configerrors"; hyprctl configerrors
    echo "── theme"; ~/.local/bin/theme
    echo "── portals"; grep -h FileChooser ~/.config/xdg-desktop-portal/*.conf
    echo "── gtk"; gsettings get org.gnome.desktop.interface gtk-theme; gsettings get org.gnome.desktop.interface color-scheme
    for f in ~/.config/gtk-4.0/gtk.css ~/.config/gtk-3.0/gtk.css ~/.config/kitty/colors.conf ~/.config/quickshell/generated/colors.json; do
      [ -f "$f" ] && [ ! -L "$f" ] && echo "ok   $f" || echo "BAD  $f"
    done
    echo "── ssh agent"; SSH_AUTH_SOCK="${SSH_AUTH_SOCK:-$XDG_RUNTIME_DIR/ssh-agent.socket}" ssh-add -l 2>&1 | head -3
    if [ -S ~/.1password/agent.sock ]; then echo "1Password agent:"; SSH_AUTH_SOCK=~/.1password/agent.sock ssh-add -l 2>&1 | head -3; else echo "1Password agent: off"; fi
    echo "── notifications"; busctl --user status org.freedesktop.Notifications 2>/dev/null | grep '^Comm=' || echo "no notification daemon!"
    echo "── git signing"; git config --get gpg.ssh.program
