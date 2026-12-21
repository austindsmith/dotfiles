# AGENTS.md — working on these dotfiles (local only, gitignored)

chezmoi source dir for two machines: `austin-desktop` (CachyOS, `device.name=desktop`) and
`austin-laptop` (EndeavourOS, `device.name=laptop`). Anything you change must work on both —
guard optional tools (`command -v x`), never assume CachyOS-only packages, and remember you can
only test on the desktop. User docs: `NOTES.md`. The user currently prefers VS Code (Code - OSS)
over neovim; leave the nvim config alone unless asked.

## Layout
- `dot_*` / `private_*` / `executable_*` / `symlink_*` / `*.tmpl` — chezmoi source-state names.
- `.chezmoiignore` — patterns are **target** paths (`.config/x`), not source names. It has three
  roles: repo-only files, runtime/volatile files, and **generated theme outputs**.
- `.chezmoiexternal.toml` — adw-gtk3 is downloaded into `~/.local/share/themes` (no root).
- `system/` — root-level setup (`setup-login.sh`, `install-packages.sh`, `packages.txt`); never applied.
- `vscode/settings.json` — real VS Code settings; `~/.config/Code - OSS/User/settings.json` is a
  symlink to it (`symlink_settings.json.tmpl`). Edit the repo file; it's live immediately.
- `reports/<host>/` — package lists (`just report`).
- Secrets are age-encrypted (`encrypted_*.age`, recipients in `.chezmoi.toml.tmpl`). Edit with
  `chezmoi edit <target>` or `chezmoi decrypt` → edit → `chezmoi encrypt`. Never commit plaintext.

## Theming pipeline (single source of truth = the wallpaper)
`dot_local/bin/executable_theme` → awww (wallpaper) → `matugen` (`dot_config/matugen/config.toml`)
→ templates in `dot_config/matugen/templates/` → generated files (all chezmoi-ignored) → reloads.
- Never hard-code colors in app configs; add/edit a matugen template instead, add its
  output_path to `.chezmoiignore`, and add a reload step to `reload_apps()` if needed.
- Template syntax: `{{colors.<role>.default.hex}}`, `.hex_stripped`, `.red/.green/.blue`,
  `{{mode}}`, `{{image}}`, filters `| lighten: 8`, `| set_alpha: 0.5` (needs `hex_alpha`).
  Custom harmonized colors: `colors.red|green|yellow|blue|magenta|cyan` (+ `_container`, `on_…`).
- Test templates without touching live files: render with a copy of config.toml whose
  input/output paths point into a scratch dir (`matugen image <img> -c <copy> --prefer saturation`).
- VS Code: theme extensions are cached by VS Code (file edits ignored), so `apply_vscode()` writes
  `workbench.colorCustomizations`/token customizations into settings.json (through the symlink —
  never `mv` over it). `.gitattributes` + `filter.vscode-theme` (set by `just git-filters`) strip
  those keys and `workbench.colorTheme` on commit.
- Presets: `dot_config/theme/presets/*.conf` (NAME, WALLPAPER, MODE, SCHEME, COLOR, TRANSITION).
- `theme` holds an flock on fd 9; anything it spawns that outlives it must close fd 9 (`9>&-`).

## Hyprland (0.57, **Lua config**)
- Entry `dot_config/hypr/hyprland.lua.tmpl`; modules in `shared/`, per-device in `desktop/`, `laptop/`.
- Dispatchers are Lua: `hyprctl dispatch 'hl.dsp.focus({ workspace = 3 })'`, `hl.dsp.exit()`,
  `hl.dsp.dpms({...})`. Plain `hyprctl dispatch dpms off` does NOT work.
- Window-rule effect names: see `/usr/include/hyprland/src/desktop/rule/` (WINDOW_RULE_EFFECT_*).
- Introspect: `hyprctl repl 'return …'`; validate: `hyprctl reload config-only && hyprctl configerrors`.
- Theme colors: `shared/appearance.lua` loads `generated/colors.lua` with a fallback palette.

## Quickshell (noctalia-qs fork, `qs`)
- Entry `dot_config/quickshell/shell.qml`; colors from `config/Theme.qml` (watches generated JSON).
- **QML gotchas hit here:** property names `on` + Capital (e.g. `onPrimary`, `onSurface`) are
  parsed as signal handlers → use `primaryText`, `surfaceText`, …; inline `component X:` didn't
  resolve inside this build → put reusable bits in their own `.qml` file + `qmldir`; items in
  Row/ColumnLayout must not use `anchors` (use TapHandler/Layout.*).
- The running instance can keep a stale qmldir cache after adding files. Validate with a fresh
  instance from a copy: `cp -r ~/.config/quickshell /tmp/qs && timeout 6 qs -p /tmp/qs --allow-duplicate`
  and look for `Configuration Loaded`. Logs of the live one: `qs log`.
- IPC targets: `launcher`, `picker`, `session` (toggle), `notifications` (toggle|dnd|clear),
  `osd` (brightness|volume) → `qs ipc call <target> <fn>`.
- qs **is the notification daemon** (`services/Notifs.qml`); swaync is not autostarted. A user D-Bus
  service file shadows swaync/dunst activation. Only one owner of org.freedesktop.Notifications.
- Bar popups: `modules/bar/BarPopup.qml` (PopupWindow + HyprlandFocusGrab, children go into a
  ColumnLayout) + `PopupRow`/`PopupHeader`. Buttons expose `toggleMenu()` for scripted tests.
  The focus grab clears instantly if the user is clicking elsewhere — to screenshot a popup,
  render it from a scratch copy with `grab.active` disabled.
- ListView transitions: an `add` animation interrupted by a newer insert leaves the delegate at
  opacity 0 — `displaced` must also animate x/opacity back to final values.
- Notification times: the protocol has none; `Notifs.times[id]` is set on receipt.
- **Never set `QT_QPA_PLATFORM` in the Hyprland env**: `qs ipc` matches instances by display
  connection derived from it; a mismatch ("No running instances") silently breaks every qs keybind.
  Test binds the way Hyprland runs them: `hyprctl dispatch 'hl.dsp.exec_cmd("qs ipc call …")'`.

## Session / system
- Not uwsm today (Hyprland in `session-N.scope`), but `graphical-session.target` is active, so
  `uwsm check is-active` returns 0 anyway. Detect uwsm with
  `systemctl --user is-active 'wayland-wm@*.service'`.
- git signing: `gpg.ssh.program = ~/.local/bin/git-ssh-sign` (op-ssh-sign only if the 1Password
  agent holds the key, else ssh-keygen with the key file). `~/.config/git/allowed_signers` is a
  template that decrypts the .pub. Test in a scratch repo: `git commit` → `git verify`.
- Root-only work lives in `system/*.sh` + `just` recipes (login, snapshots, packages); the user runs
  them. `system/packages.txt` / `extras.txt` support `a|b` alternatives and `(aur)`.
- `theme restore` regenerates when anything in ~/.config/matugen is newer than the quickshell
  colors.json — so new templates apply at next login / `theme restore`.

## Workflow
1. Edit source → `chezmoi diff` → `chezmoi apply` (or `just apply`).
2. Verify: `just doctor`; screenshots with `grim -o <output>` when visuals matter.
3. Don't run `chezmoi apply` against files the user edits through apps without checking
   `chezmoi status` first. Don't commit unless asked. Don't stop processes you didn't start.
4. Bulk deletions need the user's OK — list them in NOTES.md "Pending" instead.
5. Layer blur rules live in `hypr/shared/layer_rules.lua`; give new qs overlay windows their own
   `WlrLayershell.namespace` so they can get rules.
