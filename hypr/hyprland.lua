-- hyprland: one window fills the screen, super+arrows put two side by side
-- everything that shows on screen (bar, search, alt+tab, lock) is noctalia, see ../noctalia
local noctalia = "noctalia msg "
local split = require("split")

local function shell(cmd)
    return hl.dsp.exec_cmd(noctalia .. cmd)
end

-- 3200x2000 shown as 1920x1200
hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1.666667 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.on("hyprland.start", function()
    hl.exec_cmd("noctalia")
end)

hl.config({
    general = {
        layout = "scrolling",
        gaps_in = 3,
        gaps_out = 6,
        border_size = 1,
        col = {
            active_border = "rgba(8ab3a280)",
            inactive_border = "rgba(262a28ff)",
        },
        resize_on_border = true,
    },

    scrolling = {
        column_width = 1.0, -- a new window fills the screen
        fullscreen_on_one_column = true,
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
    },

    input = {
        kb_layout = "us",
        follow_mouse = 2, -- click a window to focus it
        touchpad = {
            natural_scroll = true,
            clickfinger_behavior = true,
        },
    },

    xwayland = { force_zero_scaling = true },
})

-- short and quiet, nothing bounces
hl.curve("out", { type = "bezier", points = { { 0.2, 0 }, { 0, 1 } } })
hl.animation({ leaf = "global", enabled = true, speed = 2, bezier = "out" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2, bezier = "out", style = "popin 97%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "out", style = "popin 97%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2, bezier = "out", style = "slide" })

-- search, switching, closing
hl.bind("Super_L", shell("panel-toggle launcher"), { release = true })
hl.bind("SUPER + space", shell("panel-toggle launcher"))
hl.bind("ALT + Tab", shell("window-switcher hold"))
hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + V", shell("panel-toggle clipboard"))
hl.bind("SUPER + L", shell("session lock"))
hl.bind("SUPER + comma", shell("settings-toggle"))

-- side by side
hl.bind("SUPER + left", split.left)
hl.bind("SUPER + right", split.right)
hl.bind("SUPER + up", split.fill)
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- screenshots
hl.bind("Print", shell("screenshot-region"))
hl.bind("SHIFT + Print", shell("screenshot-fullscreen"))

-- workspaces, out of the way until wanted
for i = 1, 4 do
    hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- laptop keys
local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", shell("volume-up"), held)
hl.bind("XF86AudioLowerVolume", shell("volume-down"), held)
hl.bind("XF86AudioMute", shell("volume-mute"), { locked = true })
hl.bind("XF86AudioMicMute", shell("mic-mute"), { locked = true })
hl.bind("XF86MonBrightnessUp", shell("brightness-up"), held)
hl.bind("XF86MonBrightnessDown", shell("brightness-down"), held)
hl.bind("switch:on:Lid Switch", shell("session lock"), { locked = true })

-- noctalia animates its own panels, and its settings open as a normal small window
hl.layer_rule({
    name = "noctalia-no-anim",
    match = { namespace = "^noctalia-.+$" },
    no_anim = true,
})
hl.window_rule({
    name = "noctalia-settings",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size = "monitor_w*0.5625 monitor_h*0.85",
})
