-- Window rules
-- App placement
--swindowrulev2 = workspace 2, class:^(vesktop)$
--swindowrulev2 = float, class:^(vesktop)$, title:^(Picture-in-Picture)$
--swindowrulev2 = workspace 6, class:^(obsidian)$

-- Ignore maximize requests from apps. You'll probably like this.

hl.window_rule({
    match = {
        class = ".*",
    },
    suppress_event = "maximize",
})

-- Fix some dragging issues with XWayland
hl.window_rule({
    match = {
        class = "^$",
        title = "^$",
        xwayland = 1,
        float = 1,
        fullscreen = 0,
        pin = 0,
    },
    no_focus = true,
})

hl.window_rule({
    match = {
        class = "vesktop",
    },
    workspace = "6",
})

hl.window_rule({
    match = {
        class = "virt-manager",
    },
    workspace = "special:",
})

hl.window_rule({
    match = {
        class = "godot",
    },
    workspace = "8",
})

hl.window_rule({
    match = {
        class = "vesktop",
        initial_title = "Discord Popout",
    },
    float = true,
})

hl.window_rule({
    match = {
        class = "thunar",
    },
    float = true,
    size = "912 612",
})

--windowrule = float on, size 912 612 , match:class obsidian

hl.window_rule({
    name = "move-kitty",
    match = {
        class = "kitty",
    },
    animation = "slide",
    float = true,
})

-- File chooser / portal dialogs: float, center, sensible size (GTK portal, KDE dialogs, Electron).
hl.window_rule({
    match = { class = "xdg-desktop-portal-gtk" },
    float = true,
    center = true,
    size = "1100 700",
})

hl.window_rule({
    match = { title = "^(Open|Save|Save As|Open File|Open Folder|Select Folder|Choose Files?|Browse.*)$" },
    float = true,
    center = true,
})

-- Small utility windows float
for _, cls in ipairs({ "nwg-displays", "com.github.wwmm.easyeffects", "localsend_app", "localsend", "pavucontrol", "pavucontrol-qt", "org.pulseaudio.pavucontrol", "nm-connection-editor", "blueman-manager", "org.gnome.Calculator", "qt6ct", "qt5ct", "nwg-look" }) do
    hl.window_rule({ match = { class = cls }, float = true, center = true })
end

-- Picture-in-picture
hl.window_rule({
    match = { title = "^(Picture-in-Picture|Picture in picture)$" },
    float = true,
    pin = true,
})

-- 1Password: quick access floats on top of everything; other 1Password dialogs
-- (SSH/CLI authorization prompts) float centered instead of tiling.
hl.window_rule({
    match = { class = "1Password", title = "^(Quick Access.*)$" },
    float = true,
    center = true,
    pin = true,
    stay_focused = true,
})
hl.window_rule({
    match = { class = "1Password", title = "^(1Password|Authorize.*|Unlock.*)$", float = 1 },
    center = true,
})

-- satty (screenshot annotation): big centered float
hl.window_rule({
    match = { class = "com.gabm.satty" },
    float = true,
    center = true,
    size = "monitor_w*0.8 monitor_h*0.8",
})
