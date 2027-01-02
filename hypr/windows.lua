-- windows the way windows does it: a new one fills the screen, the one you go to comes to the front,
-- super+arrows and dragging to an edge put two side by side, the square button makes one small,
-- and minimize puts it away until the taskbar or alt+tab brings it back.
--
-- every window floats, and a place is only a size and a spot: fill, left, right or free
local windows = {}

local places = {}  -- address -> fill, left, right, free
local free = {}    -- address -> where it was while free
local partner = {} -- address -> the window on the other half
local opened = 0

local function run(...)
    for _, d in ipairs({ ... }) do
        hl.dispatch(d)
    end
end
local function soon(ms, fn) hl.timer(fn, { timeout = ms, type = "oneshot" }) end
local function ref(address) return "address:" .. address end
local function get(address) return address and hl.get_window(ref(address)) end

-- the screen without the taskbar
local function area(w)
    local m = w and w.monitor or hl.get_active_monitor()
    local r = m.reserved
    return {
        x = m.x + r.left,
        y = m.y + r.top,
        w = math.floor(m.width / m.scale + 0.5) - r.left - r.right,
        h = math.floor(m.height / m.scale + 0.5) - r.top - r.bottom,
    }
end

local function box(w, place)
    local a = area(w)
    local half = a.w // 2
    if place == "left" then return { x = a.x, y = a.y, w = half, h = a.h } end
    if place == "right" then return { x = a.x + half, y = a.y, w = a.w - half, h = a.h } end
    return a
end

-- even numbers, so nothing lands on half a pixel
local function small(a) return { w = a.w * 7 // 20 * 2, h = a.h * 19 // 50 * 2 } end

-- the taskbar may be restarting, then the screen is a bit taller than the window
local function is_at(w, b)
    local near = function(p, q, by) return math.abs(p - q) <= (by or 3) end
    return near(w.at.x, b.x) and near(w.at.y, b.y) and near(w.size.x, b.w) and near(w.size.y, b.h, 60)
end

-- a reload forgets the places, but not the tag, so read them back from where the window is
local function known(w)
    local ours = false
    for _, tag in ipairs(w.tags or {}) do ours = ours or tag:match("^placed") ~= nil end
    if ours and not places[w.address] then
        places[w.address] = "free"
        for _, place in ipairs({ "fill", "left", "right" }) do
            if is_at(w, box(w, place)) then places[w.address] = place end
        end
    end
    return places[w.address]
end

local function move(w, b)
    local r = ref(w.address)
    run(
        hl.dsp.window.resize({ x = b.w, y = b.h, window = r }),
        hl.dsp.window.move({ x = b.x, y = b.y, window = r })
    )
end

-- to the front, and its dialogs stay on top of it
local function raise(w)
    run(hl.dsp.window.alter_zorder({ mode = "top", window = ref(w.address) }))
    for _, o in ipairs(hl.get_workspace_windows(w.workspace)) do
        if o.pid == w.pid and o.address ~= w.address and o.floating and not known(o) then
            run(hl.dsp.window.alter_zorder({ mode = "top", window = ref(o.address) }))
        end
    end
end

-- a thin line, except around one that fills the screen, and round corners for a free one
local function look(w, place)
    local r = ref(w.address)
    run(
        hl.dsp.window.set_prop({ prop = "border_size", value = place == "fill" and "0" or "1", window = r }),
        hl.dsp.window.set_prop({ prop = "rounding", value = place == "free" and "10" or "0", window = r })
    )
end

-- the square button shows one square or two, see buttons/main.cpp. without it built nothing else changes
local function tell(w, full)
    local buttons = hl.plugin and hl.plugin.buttons
    if buttons then buttons.full(w.address, full) end
end

local function part(address)
    local other = partner[address]
    partner[address] = nil
    if other then partner[other] = nil end
    return other
end

local function put(w, place, b)
    local now = places[w.address]
    if now == "free" and place ~= "free" then
        free[w.address] = { x = w.at.x, y = w.at.y, w = w.size.x, h = w.size.y }
    end
    if place == "free" and not b then
        b = free[w.address]
        if not b then
            local a = area(w)
            local step = (opened % 5) * 28 -- so a few small ones don't hide each other
            opened = opened + 1
            b = small(a)
            b.x = a.x + (a.w - b.w) // 2 - 56 + step
            b.y = a.y + (a.h - b.h) // 2 - 56 + step
        end
    end
    places[w.address] = place
    look(w, place)
    move(w, b or box(w, place))
    tell(w, place == "fill")
end

-- filling it again is also what its partner then does
local function fill(w)
    local other = get(part(w.address))
    put(w, "fill")
    if other and places[other.address] ~= "free" then put(other, "fill") end
    raise(w)
end

-- the window you were in before this one, on the same workspace
local function previous(w)
    local best
    for _, o in ipairs(hl.get_workspace_windows(w.workspace)) do
        if o.address ~= w.address and known(o) and o.fullscreen == 0
            and (not best or o.focus_history_id < best.focus_history_id) then
            best = o
        end
    end
    return best
end

-- this one on one half, and the one before it on the other
local function half(w, side)
    local old = get(partner[w.address])
    local other = old or previous(w)
    part(w.address)
    if other then
        part(other.address)
        partner[w.address], partner[other.address] = other.address, w.address
        put(other, side == "left" and "right" or "left")
        raise(other)
    end
    put(w, side)
    raise(w)
end

-- the keys work on the window you are in, and never on dialogs
local function mine(fn)
    return function()
        local w = hl.get_active_window()
        if w and known(w) and w.fullscreen == 0 then fn(w) end
    end
end
windows.left = mine(function(w) half(w, "left") end)
windows.right = mine(function(w) half(w, "right") end)
windows.up = mine(fill)
windows.down = mine(function(w)
    if places[w.address] == "free" then return windows.minimize(w) end
    local other = get(part(w.address))
    put(w, "free")
    if other then put(other, "fill") end
    raise(w)
end)

local function adopt(w)
    if known(w) or w.pinned then return end
    if w.class == "org.quickshell" then -- settings, starts small and then works like the rest
        run(hl.dsp.window.tag({ tag = "+placed", window = ref(w.address) }))
        places[w.address] = "free"
        look(w, "free")
        return tell(w, false)
    end
    if w.floating then return tell(w, false) end -- a dialog, it knows its own size
    run(
        hl.dsp.window.float({ action = "on", window = ref(w.address) }),
        hl.dsp.window.tag({ tag = "+placed", window = ref(w.address) })
    )
    put(w, "fill")
end

hl.on("window.open", adopt)
-- minimized windows wait on a hidden workspace of their own, min1 for workspace 1 and so on
local moving = false
local function away(w) return w and w.workspace and tonumber((w.workspace.name or ""):match("^special:min(%d+)$")) end
-- its dialogs go along
local function send(w, workspace, resize)
    local all = { w }
    for _, o in ipairs(hl.get_workspace_windows(w.workspace)) do
        if o.pid == w.pid and o.address ~= w.address and not known(o) then all[#all + 1] = o end
    end
    moving = not resize
    for _, o in ipairs(all) do
        run(hl.dsp.window.move({ workspace = workspace, follow = false, window = ref(o.address) }))
    end
    moving = false
end
function window_to(address, n)
    if type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > 4 then return end
    local w = get(address)
    if not w or not w.workspace then return end
    local home = away(w)
    if (home or w.workspace.id) == n then return end
    -- a normal move also needs the move handler to fill both halves
    send(w, home and "special:min" .. n or n, not home)
end
function windows.minimize(w)
    if not w or not known(w) or away(w) or w.fullscreen ~= 0 or w.workspace.id < 1 then return end
    send(w, "special:min" .. w.workspace.id)
end
function windows.restore(w)
    local home = away(w)
    if not home then return end
    send(w, home)
    run(hl.dsp.focus({ window = ref(w.address) }))
end
hl.on("window.minimize", function(w, on)
    local address = w and w.address
    soon(1, function()
        local now = get(address)
        if on then windows.minimize(now) else windows.restore(now) end
    end)
end)
-- for the taskbar: put it away, bring it back or only go to it
function window_press(address, what)
    local w = get(address)
    if not w then return end
    if what == "minimize" then return windows.minimize(w) end
    if away(w) then return windows.restore(w) end
    run(hl.dsp.focus({ window = ref(address) }))
end

-- super+d: everything away, and the same ones back on the next press
local cleared = {}
function windows.desktop()
    local here = hl.get_active_workspace()
    if not here then return end
    local open = {}
    for _, w in ipairs(hl.get_workspace_windows(here)) do
        if known(w) and w.fullscreen == 0 then open[#open + 1] = w end
    end
    if #open > 0 then
        -- oldest first, so they come back in the same order
        table.sort(open, function(a, b) return a.focus_history_id > b.focus_history_id end)
        cleared[here.id] = {}
        for _, w in ipairs(open) do
            table.insert(cleared[here.id], w.address)
            windows.minimize(w)
        end
        return
    end
    for _, address in ipairs(cleared[here.id] or {}) do windows.restore(get(address)) end
    cleared[here.id] = nil
end

-- for the right end of the taskbar
function desktop_press() windows.desktop() end

hl.on("window.close", function(w)
    local other = get(part(w.address))
    places[w.address], free[w.address] = nil, nil
    if other and places[other.address] ~= "free" then put(other, "fill") end
end)

-- the square button. hyprland reads it as "maximize", which here means: small, or fill again
hl.on("window.fullscreen", function(w)
    if w.fullscreen ~= 1 then return end
    local address = w.address
    soon(1, function()
        local now = get(address)
        if not now then return end
        run(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, action = "set", window = ref(address) }))
        now = get(address)
        if not known(now) then return end
        if places[address] == "fill" then
            put(now, "free")
            raise(now)
        else
            fill(now)
        end
    end)
end)

-- the window you go to comes to the front, however you got there, and its other half with it
hl.on("window.active", function(w)
    if away(w) then -- an app brought itself to the front
        local address = w.address
        return soon(1, function() windows.restore(get(address)) end)
    end
    if not w or not w.floating or not w.workspace then return end
    local other = get(partner[w.address])
    if other and other.workspace and other.workspace.id == w.workspace.id then raise(other) end
    raise(w)
    if w.fullscreen == 2 then
        -- back in a full screen video: everything else goes under it, the newest highest
        local others = hl.get_workspace_windows(w.workspace)
        table.sort(others, function(a, b) return a.focus_history_id < b.focus_history_id end)
        for _, o in ipairs(others) do
            if o.address ~= w.address and o.floating then
                run(hl.dsp.window.alter_zorder({ mode = "bottom", window = ref(o.address) }))
            end
        end
    end
end)
hl.on("window.move_to_workspace", function(w)
    if moving then return end
    local other = w and get(part(w.address))
    if other and places[other.address] ~= "free" then put(other, "fill") end
    if w and places[w.address] and places[w.address] ~= "free" then put(w, "fill") end
end)

-- a new size of the screen or of the taskbar
local function again()
    for _, w in ipairs(hl.get_windows()) do
        local place = places[w.address]
        if place and place ~= "free" and w.fullscreen == 0 then move(w, box(w, place)) end
    end
end
hl.on("monitor.layout_changed", function() soon(50, again) end)
-- while it restarts there can be two taskbars for a moment, so look again once the old one is gone
for _, event in ipairs({ "layer.opened", "layer.closed" }) do
    hl.on(event, function(l)
        if l and l.namespace == "rice-bar" then
            soon(50, again)
            soon(500, again)
        end
    end)
end

-- dragging with the mouse: to an edge it takes that half, to the top it fills,
-- pulled away from its place it gets small, and the line between two halves moves both
local drag
function windows.press()
    local w = hl.get_active_window()
    drag = nil
    soon(1, function() -- the press may have gone to another window
        w = hl.get_active_window()
        if w and known(w) and w.fullscreen == 0 then
            drag = { address = w.address, x = w.at.x, y = w.at.y, w = w.size.x, h = w.size.y }
        end
    end)
end
function windows.release()
    local d = drag
    drag = nil
    if not d then return end
    soon(1, function()
        local w = get(d.address)
        if not w or w.fullscreen ~= 0 then return end
        local moved = math.abs(w.at.x - d.x) + math.abs(w.at.y - d.y) > 12
        local sized = math.abs(w.size.x - d.w) + math.abs(w.size.y - d.h) > 2
        local place, a, c = places[w.address], area(w), hl.get_cursor_pos()

        if sized then
            local other = get(partner[w.address])
            if place == "fill" then
                places[w.address] = "free"
                look(w, "free")
                tell(w, false)
            elseif other and (place == "left" or place == "right") then
                -- keep both against the edges, and let them meet where the mouse left it
                local line = place == "left" and w.at.x + w.size.x or w.at.x
                line = math.max(a.x + 300, math.min(a.x + a.w - 300, line))
                local l, r = place == "left" and w or other, place == "left" and other or w
                move(l, { x = a.x, y = a.y, w = line - a.x, h = a.h })
                move(r, { x = line, y = a.y, w = a.x + a.w - line, h = a.h })
            end
        elseif moved then
            local edge = c.x <= a.x + 8 or c.x >= a.x + a.w - 8 or c.y <= a.y + 4
            if edge and place == "free" then
                free[w.address] = d -- small again means where it was before this
                places[w.address] = "fill"
            end
            if c.x <= a.x + 8 then
                half(w, "left")
            elseif c.x >= a.x + a.w - 8 then
                half(w, "right")
            elseif c.y <= a.y + 4 then
                fill(w)
            elseif place ~= "free" then
                -- small, with the title bar still under the mouse
                local other = get(part(w.address))
                local b = free[w.address] or small(a)
                local along = (c.x - w.at.x) / w.size.x
                put(w, "free", { x = math.floor(c.x - along * b.w), y = math.max(a.y, w.at.y), w = b.w, h = b.h })
                if other then put(other, "fill") end
            end
        end
    end)
end

hl.on("config.reloaded", function()
    for _, w in ipairs(hl.get_windows()) do
        adopt(w)
        if places[w.address] then tell(w, places[w.address] == "fill") end
    end
end)

return windows
