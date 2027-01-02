-- every shortcut. ours reach ../shell as global shortcuts, which is instant
local windows = require("windows")

local function shell(name) return hl.dsp.global("quickshell:" .. name) end

-- letting go is watched with a timer: binds on letting go of super or alt don't always fire.
-- a new press of the same kind ends the old watch, so nothing can get stuck
local round = {}
-- what super and alt did lately, `rice test` sends it along
local seen = {}
local function note(what)
    seen[#seen + 1] = what
    if #seen > 30 then table.remove(seen, 1) end
end
function key_notes() return table.concat(seen, ", ") end

local function watch(kind, keys, fn)
    local mine = (round[kind] or 0) + 1
    round[kind] = mine
    local function look()
        if round[kind] ~= mine then return end
        for _, key in ipairs(keys) do
            if hl.is_key_down(key) then return hl.timer(look, { timeout = 10, type = "oneshot" }) end
        end
        note(kind .. " up")
        fn()
    end
    note(kind .. " down")
    hl.timer(look, { timeout = 10, type = "oneshot" })
end

-- super on its own is search, but only when nothing else was pressed with it
local alone = false
local rested = true -- some keyboards say super twice for one press
local function super(keys, action, options)
    hl.bind("SUPER + " .. keys, function()
        alone = false
        if type(action) == "function" then action() else hl.dispatch(action) end
    end, options)
end

hl.bind("Super_L", function()
    alone = true
    watch("super", { "Super_L" }, function()
        if not alone or not rested then return end
        rested = false
        hl.timer(function() rested = true end, { timeout = 150, type = "oneshot" })
        hl.dispatch(shell("search"))
    end)
end, { ignore_mods = true, non_consuming = true })

-- alt+tab shows the windows until alt is let go
local function switch(name)
    return function()
        hl.dispatch(shell(name))
        watch("alt", { "Alt_L", "Alt_R", "Meta_L" }, function() hl.dispatch(shell("switch-done")) end)
    end
end
hl.bind("ALT + Tab", switch("switch-next"), { repeating = true })
hl.bind("ALT + SHIFT + Tab", switch("switch-previous"), { repeating = true })
hl.bind("ALT + Escape", shell("switch-stop"))

hl.bind("ALT + F4", hl.dsp.window.close())
super("Tab", shell("overview"))
super("Q", hl.dsp.window.close())
super("V", shell("clipboard"))
super("period", shell("emoji"))
super("Z", shell("snap"))
super("L", shell("lock"))
super("comma", shell("settings"))
super("I", shell("settings"))
super("P", shell("display"))
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("gnome-system-monitor || resources || missioncenter"))
super("E", hl.dsp.exec_cmd("xdg-open ~"))
super("D", windows.desktop)
super("grave", windows.terminal)
super("T", windows.top)
super("space", shell("search"))

-- where the window goes
super("left", windows.left)
super("right", windows.right)
super("up", windows.up)
super("down", windows.down)
for _, button in ipairs({ "mouse:272", "mouse:273" }) do
    hl.bind(button, function()
        alone = false
        windows.press()
    end, { ignore_mods = true, non_consuming = true })
    hl.bind(button, windows.release, { ignore_mods = true, non_consuming = true, release = true })
end
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- screenshots
hl.bind("Print", shell("screenshot"))
hl.bind("SHIFT + Print", shell("screen"))
super("SHIFT + S", shell("screenshot"))
super("SHIFT + R", shell("record"))

-- workspaces, out of the way until wanted
for i = 1, 4 do
    super(i, hl.dsp.focus({ workspace = i }))
    super("SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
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
for key, what in pairs({ Play = "toggle", Pause = "toggle", Next = "next", Prev = "previous" }) do
    hl.bind("XF86Audio" .. key, shell("media-" .. what), { locked = true })
end
hl.bind("XF86PowerOff", shell("power-button"), { locked = true })
hl.bind("switch:on:Lid Switch", shell("lock"), { locked = true })

-- the ones you made in settings, KEYS TAB APP on every line. settings calls `own_keys()` after writing them
local own = {}
function own_keys()
    for _, bind in ipairs(own) do bind:remove() end
    own = {}
    local f = io.open(os.getenv("HOME") .. "/.local/state/rice-keys")
    if not f then return end
    for line in f:lines() do
        local keys, app = line:match("^([%u +]+ %+ [%u%d])\t([%w%._%-]+)$")
        if keys then
            own[#own + 1] = hl.bind(keys, function()
                alone = false
                hl.dispatch(hl.dsp.exec_cmd("gtk-launch '" .. app .. "'"))
            end)
        end
    end
    f:close()
end
own_keys()
