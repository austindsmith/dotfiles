local HOME = os.getenv("HOME")

hl.on("hyprland.start", function()
    -- Session env first, so everything launched via D-Bus/systemd (portals, polkit) sees Wayland.
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")

    -- Desktop shell
    hl.exec_cmd(HOME .. "/.local/bin/theme restore") -- starts awww-daemon, restores wallpaper + colors
    hl.exec_cmd("qs") -- bar, launcher, notifications, OSD, picker
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --watch cliphist store")

    -- Apps (only those that exist on this machine)
    for _, app in ipairs({ "vesktop", "obsidian", "1password --silent", "virt-manager", "godot" }) do
        local bin = app:match("^(%S+)")
        hl.exec_cmd("command -v " .. bin .. " >/dev/null && " .. app)
    end

    hl.exec_cmd("command -v tldr >/dev/null && tldr --update")
end)
