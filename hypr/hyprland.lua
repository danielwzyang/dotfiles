-- hyprland: one window fills the screen, super+arrows put two side by side
-- bar, search, menus, alt+tab and settings are ours, see ../shell
-- clipboard, screenshots, lock and the volume popup are noctalia, see ../noctalia
local split = require("split")

local function shell(cmd)
    return hl.dsp.exec_cmd("qs -c rice ipc call " .. cmd)
end
local function noctalia(cmd)
    return hl.dsp.exec_cmd("noctalia msg " .. cmd)
end

-- 3200x2000 shown as 1920x1200
hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1.666667 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.on("hyprland.start", function()
    hl.exec_cmd("qs -c rice")
    hl.exec_cmd("noctalia")
end)

hl.config({
    general = {
        layout = "scrolling",
        gaps_in = 3,
        gaps_out = 6,
        border_size = 1,
        col = {
            active_border = "rgba(82b1f080)",
            inactive_border = "rgba(2c2a25ff)",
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
-- ignore_mods: whatever else the keyboard says is held, super alone is search
hl.bind("Super_L", shell("panel toggle search"), { release = true, ignore_mods = true })
hl.bind("SUPER + space", shell("panel toggle search"))
hl.bind("ALT + Tab", shell("switch next"))
hl.bind("ALT + SHIFT + Tab", shell("switch previous"))
hl.bind("Alt_L", shell("switch done"), { release = true, ignore_mods = true, non_consuming = true, transparent = true })
hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + V", noctalia("panel-toggle clipboard"))
hl.bind("SUPER + L", noctalia("session lock"))
hl.bind("SUPER + comma", shell("panel settings"))

-- side by side
hl.bind("SUPER + left", split.left)
hl.bind("SUPER + right", split.right)
hl.bind("SUPER + up", split.fill)
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- screenshots
hl.bind("Print", noctalia("screenshot-region"))
hl.bind("SHIFT + Print", noctalia("screenshot-fullscreen"))

-- workspaces, out of the way until wanted
for i = 1, 4 do
    hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- laptop keys
local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", noctalia("volume-up"), held)
hl.bind("XF86AudioLowerVolume", noctalia("volume-down"), held)
hl.bind("XF86AudioMute", noctalia("volume-mute"), { locked = true })
hl.bind("XF86AudioMicMute", noctalia("mic-mute"), { locked = true })
hl.bind("XF86MonBrightnessUp", noctalia("brightness-up"), held)
hl.bind("XF86MonBrightnessDown", noctalia("brightness-down"), held)
hl.bind("switch:on:Lid Switch", noctalia("session lock"), { locked = true })

-- menus show at once, and settings is a normal small window
hl.layer_rule({
    name = "panels-no-anim",
    match = { namespace = "^(noctalia|rice)-.+$" },
    no_anim = true,
})
hl.window_rule({
    name = "settings",
    match = { class = "org.quickshell" },
    float = true,
    size = "860 620",
    center = true,
})
