-- Border colors follow the current theme. ~/.config/hypr/generated/colors.lua is written by
-- matugen (via `theme`); `theme` then runs `hyprctl reload config-only`, which re-runs this file.
-- If it's missing (fresh machine before the first `theme restore`) we fall back to Ayu blue/purple.
local d = require("device")

package.loaded["generated.colors"] = nil -- always re-read on reload
local ok, c = pcall(require, "generated.colors")
if not ok or type(c) ~= "table" then
    c = { primary = "5ac1fe", tertiary = "d2a6fe", outline_variant = "5a728b", shadow = "000000" }
end

local function rgba(hex, alpha)
    return "rgba(" .. hex .. (alpha or "ff") .. ")"
end

hl.config({
    general = {
        gaps_in = d.gaps_in,
        gaps_out = d.gaps_out,
        border_size = 2,
        col = {
            active_border = { colors = { rgba(c.primary, "ee"), rgba(c.tertiary, "ee") }, angle = 45 },
            inactive_border = rgba(c.outline_variant, "aa"),
        },
        resize_on_border = false,
        allow_tearing = false,
        layout = "dwindle",
    },
})
