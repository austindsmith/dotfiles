-- Frosted-glass blur behind shell surfaces (bar, popups, picker, notifications).
-- ignore_alpha: pixels more transparent than this aren't blurred (keeps rounded corners clean).

hl.layer_rule({ match = { namespace = "quickshell" }, blur = true, blur_popups = true, ignore_alpha = 0.2 })

-- Picker + session menu: blur the whole screen behind them, with a soft fade.
for _, ns in ipairs({ "theme-picker", "session-menu", "qs-launcher" }) do
    hl.layer_rule({ match = { namespace = ns }, blur = true, ignore_alpha = 0, animation = "fade" })
end

-- Quickshell notifications, control center, OSD (+ swaync, if ever used again)
for _, ns in ipairs({ "qs-notifications", "qs-center", "qs-osd", "swaync-control-center", "swaync-notification-window" }) do
    hl.layer_rule({ match = { namespace = ns }, blur = true, ignore_alpha = 0.3 })
end
hl.layer_rule({ match = { namespace = "qs-notifications" }, animation = "slide right" })
hl.layer_rule({ match = { namespace = "qs-osd" }, animation = "fade" })

-- Launcher popups (rofi)
hl.layer_rule({ match = { namespace = "rofi" }, blur = true, ignore_alpha = 0.3, animation = "popin 90%" })
