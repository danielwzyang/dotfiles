-- hyprland: windows behave like on windows, see windows.lua
-- bar, search, menus, alt+tab and settings are ours, see ../shell
-- noctalia handles night light, polkit, do not disturb and screen off
hl.on("hyprland.start", function()
    hl.exec_cmd("~/.config/quickshell/rice/start.sh")
    hl.exec_cmd("noctalia")
end)

hl.config({
    general = {
        layout = "dwindle", -- nothing stays tiled, windows.lua places every window itself
        gaps_in = 0,
        gaps_out = 0,
        border_size = 1,
        col = {
            active_border = "rgba(3d3a35ff)",
            inactive_border = "rgba(2c2a25ff)",
        },
        resize_on_border = true,
    },

    decoration = {
        rounding = 10,
        shadow = { enabled = false },
        blur = { enabled = false },
    },

    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = "rgba(000000ff)", -- the wallpaper
        focus_on_activate = true,
        allow_session_lock_restore = true, -- a restarted shell can show the lock screen again
    },

    input = {
        kb_layout = "us",
        follow_mouse = 2, -- click a window to focus it
        float_switch_override_focus = 0,
        special_fallthrough = true, -- a click next to the terminal from super+` reaches what is under it
        focus_on_close = 2, -- closing goes back to the window before it
    },

    cursor = { no_warps = true }, -- the mouse stays where it is

    xwayland = { force_zero_scaling = true },
})

-- short and quiet, nothing bounces
hl.curve("out", { type = "bezier", points = { { 0.2, 0 }, { 0, 1 } } })
function animations(pace) -- `rice test` films them slowly
    slowness = pace
    hl.animation({ leaf = "global", enabled = true, speed = 1.5 * pace, bezier = "out" })
    hl.animation({ leaf = "windowsIn", enabled = true, speed = 1.8 * pace, bezier = "out", style = "popin 95%" })
    hl.animation({ leaf = "windowsOut", enabled = true, speed = 1 * pace, bezier = "out", style = "popin 97%" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 2.2 * pace, bezier = "out", style = "slide" })
    hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 2 * pace, bezier = "out", style = "slidefade top 50%" })
    hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 1.5 * pace, bezier = "out", style = "slidefade bottom 50%" })
    hl.animation({ leaf = "layers", enabled = true, speed = 1.5 * pace, bezier = "out", style = "fade" })
end
animations(1)

-- menus fade, but not the bar and what has to be there at once. settings is a normal small window
hl.layer_rule({
    name = "no-anim",
    match = { namespace = "^(noctalia-.+|rice-(bar|overview|screenshot|switch|fly|wallpaper))$" },
    no_anim = true,
})
hl.window_rule({
    name = "settings",
    match = { class = "org.quickshell" },
    float = true,
    size = "860 660",
    center = true,
})
hl.window_rule({
    name = "picture-in-picture",
    match = { title = "^Picture-in-Picture$" },
    float = true,
    pin = true,
})
-- until windows.lua has it
hl.window_rule({ name = "no-line", match = { float = false }, border_size = 0, rounding = 0 })

hl.env("XCURSOR_THEME", "Windows")
hl.env("XCURSOR_SIZE", "24")
hl.exec_cmd("gsettings set org.gnome.desktop.wm.preferences button-layout ':minimize,maximize,close'")

-- the window buttons, built by ../buttons.sh for exactly this hyprland
local buttons = os.getenv("HOME") .. "/.local/state/rice-buttons/" .. hl.version() .. ".so"
local built = io.open(buttons)
if built then
    built:close()
    hl.plugin.load(buttons)
end

require("look")
require("keys")
