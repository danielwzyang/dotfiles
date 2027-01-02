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
    local x, y, width, height = place:match("^(%d+),(%d+),(%d+),(%d+)$") -- any other part of it, in twelfths
    if x then
        local left, top = a.w * x // 12, a.h * y // 12
        return { x = a.x + left, y = a.y + top, w = a.w * (x + width) // 12 - left, h = a.h * (y + height) // 12 - top }
    end
    return a
end
-- every part that ../shell/ui/SnapCard.qml has, to know them again after a reload
local parts = { "fill", "left", "right" }
for _, across in ipairs({ "0,4", "0,6", "0,8", "4,4", "4,8", "6,6", "8,4" }) do
    local x, width = across:match("(%d+),(%d+)")
    for _, down in ipairs({ "0,12", "0,6", "6,6" }) do
        local y, height = down:match("(%d+),(%d+)")
        parts[#parts + 1] = x .. "," .. y .. "," .. width .. "," .. height
    end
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
        for i = #parts, 1, -1 do -- the first ones win
            if is_at(w, box(w, parts[i])) then places[w.address] = parts[i] end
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

-- super+t: stays above the others on its workspace. the tag is there to know it after a reload
local ontop = {}
local function tagged(w, name)
    for _, tag in ipairs(w and w.tags or {}) do
        if tag:match("^" .. name) then return true end
    end
    return false
end
local function keep(w, on)
    ontop[w.address] = on or nil
    local r = ref(w.address)
    run(
        hl.dsp.window.tag({ tag = (on and "+" or "-") .. "ontop", window = r }),
        hl.dsp.window.set_prop({ prop = "active_border_color", value = on and "rgba(82b1f0ff)" or "rgba(3d3a35ff)", window = r }),
        hl.dsp.window.set_prop({ prop = "inactive_border_color", value = on and "rgba(82b1f080)" or "rgba(2c2a25ff)", window = r }),
        hl.dsp.event("rice-top," .. w.address .. "," .. (on and 1 or 0))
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
    for _, o in ipairs(hl.get_workspace_windows(w.workspace)) do
        if ontop[o.address] and o.address ~= w.address then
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

-- windows that were put next to each other from the layouts come forward together
local team = {} -- address -> all of their addresses
local function leave(address)
    for i, a in ipairs(team[address] or {}) do
        if a == address then table.remove(team[address], i) break end
    end
    team[address] = nil
end

-- the shell is asking what goes next to this one, see ../shell/Beside.qml
local picking
local function pick(w, empty)
    picking = w and w.address
    run(hl.dsp.event("rice-pick," .. (picking or "") .. "," .. table.concat(empty or {}, ";")))
end

local function put(w, place, b)
    if picking == w.address then pick() end
    if place == "fill" and ontop[w.address] then keep(w, false) end -- it would hide everything
    leave(w.address)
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

-- minimized windows wait on a hidden workspace of their own, min1 for workspace 1 and so on
local function away(w) return w and w.workspace and tonumber((w.workspace.name or ""):match("^special:min(%d+)$")) end

-- with more than one to pick from it asks. one that is minimized never comes back by itself
local function choice(w, room)
    local open, hidden = 0, 0
    for _, o in ipairs(hl.get_windows()) do
        if o.address ~= w.address and o.workspace and known(o) and o.fullscreen == 0 then
            if o.workspace.id == w.workspace.id then open = open + 1 end
            if away(o) == w.workspace.id then hidden = hidden + 1 end
        end
    end
    return open + hidden > room or hidden > 0
end

-- this one on one half, and another on the other
local function half(w, side)
    local old = get(partner[w.address])
    if not old and choice(w, 1) then
        put(w, side)
        raise(w)
        return pick(w, { side == "left" and "6,0,6,12" or "0,0,6,12" })
    end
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

-- window 1 in part i of a layout, and the ones you used before it in the other parts
function window_snap(address, i, layout)
    local w = get(address)
    if not w or not known(w) or w.fullscreen ~= 0 or (w.workspace.id or 0) < 1 or not layout[i] then return end
    if #layout == 2 and layout[1] == "0,0,6,12" and layout[2] == "6,0,6,12" then return half(w, i == 1 and "left" or "right") end
    if choice(w, #layout - 1) then
        local other, empty = get(part(address)), {}
        put(w, layout[i])
        if other and places[other.address] ~= "free" then put(other, "fill") end
        raise(w)
        run(hl.dsp.focus({ window = ref(address) }))
        for k, place in ipairs(layout) do if k ~= i then empty[#empty + 1] = place end end
        return pick(w, empty)
    end
    local rest = {}
    for _, o in ipairs(hl.get_workspace_windows(w.workspace)) do
        if o.address ~= address and known(o) and o.fullscreen == 0 then rest[#rest + 1] = o end
    end
    table.sort(rest, function(a, b) return a.focus_history_id < b.focus_history_id end)
    local to, n = { { w, layout[i] } }, 0
    for k, place in ipairs(layout) do
        if k ~= i then
            n = n + 1
            if rest[n] then to[#to + 1] = { rest[n], place } end
        end
    end
    local all, alone = {}, {}
    for k, one in ipairs(to) do
        all[k] = one[1].address
        alone[#alone + 1] = part(one[1].address)
    end
    for k = #to, 1, -1 do
        put(to[k][1], to[k][2])
        raise(to[k][1])
    end
    if #all > 1 then for _, a in ipairs(all) do team[a] = all end end
    for _, a in ipairs(alone) do -- the other half of one of them has the screen for itself again
        local o = get(a)
        if o and not team[a] and places[a] ~= "free" then put(o, "fill") end
    end
    run(hl.dsp.focus({ window = ref(address) }))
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

local function top(w)
    if ontop[w.address] then return keep(w, false) end
    local other = get(part(w.address))
    if places[w.address] == "fill" then put(w, "free") end
    if other and places[other.address] ~= "free" then put(other, "fill") end
    keep(w, true)
    raise(w)
end
windows.top = mine(top)
function window_top(address) -- from the taskbar
    local w = get(address)
    if w and known(w) and w.fullscreen == 0 then top(w) end
end
function window_tops() -- the shell asks when it starts
    for address in pairs(ontop) do run(hl.dsp.event("rice-top," .. address .. ",1")) end
end

-- super+`: one terminal that comes down over everything and keeps running when it is away
local asked = false -- its window isn't there yet
local function dropped()
    for _, w in ipairs(hl.get_windows()) do
        if tagged(w, "dropped") then return w end
    end
end
local function is_down()
    local m = hl.get_active_monitor()
    local special = m and m.active_special_workspace
    return special ~= nil and special.name == "special:drop"
end
local function fit(w)
    local a = area(w)
    move(w, { x = a.x, y = a.y, w = a.w, h = a.h // 2 })
end
function windows.terminal()
    local w = dropped()
    if w then
        if not is_down() then fit(w) end
        return run(hl.dsp.workspace.toggle_special("drop"))
    end
    if asked then return end
    asked = true
    soon(5000, function() asked = false end)
    run(hl.dsp.exec_cmd("if command -v ghostty >/dev/null; then exec ghostty --gtk-single-instance=false; fi; gnome-terminal --window || ptyxis --new-window || foot"))
end
function terminal_press() windows.terminal() end -- for ../test.py
local function up() if is_down() then run(hl.dsp.workspace.toggle_special("drop")) end end

local function adopt(w)
    if known(w) or w.pinned or tagged(w, "dropped") then return end
    local class = (w.class or ""):lower()
    if asked and (class:match("terminal") or class:match("ptyxis") or class:match("ghostty") or class == "foot") then
        asked = false
        local r = ref(w.address)
        run(
            hl.dsp.window.float({ action = "on", window = r }),
            hl.dsp.window.tag({ tag = "+dropped", window = r }),
            hl.dsp.window.set_prop({ prop = "rounding", value = "0", window = r }),
            hl.dsp.window.set_prop({ prop = "no_anim", value = "1", window = r }),
            hl.dsp.window.move({ workspace = "special:drop", follow = false, window = r })
        )
        fit(w)
        tell(w, false)
        return soon(30, function()
            if not get(w.address) then return end
            run(hl.dsp.window.set_prop({ prop = "no_anim", value = "unset", window = r }))
            if not is_down() then run(hl.dsp.workspace.toggle_special("drop")) end
        end)
    end
    if w.workspace and w.workspace.name == "special:drop" then -- started from that terminal
        local here = hl.get_active_workspace()
        if not here then return end
        run(hl.dsp.window.move({ workspace = here.id, follow = false, window = ref(w.address) }))
        up()
        run(hl.dsp.focus({ window = ref(w.address) }))
        w = get(w.address) or w
    end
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
local moving = false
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

-- ../shell/Fly.qml shows a picture of the window going into its icon and back out of it. it says when the
-- picture is there and when it has landed, and without an answer all of it just happens
local flying = {}
local function prop(address, all)
    if not get(address) then return end
    for name, value in pairs(all) do run(hl.dsp.window.set_prop({ prop = name, value = value, window = ref(address) })) end
end
local function wait_for(address, ms, fn)
    local function go(answered)
        if flying[address] ~= go then return end
        flying[address] = nil
        fn(answered)
    end
    flying[address] = go
    soon(ms, go)
end
function window_ready(address, answered) if flying[address] then flying[address](answered) end end
local function fly(w, how, fn)
    wait_for(w.address, 200, fn)
    run(hl.dsp.event(table.concat({ "rice-fly", how, w.address, w.at.x, w.at.y, w.size.x, w.size.y, places[w.address] == "free" and 10 or 0 }, ",")))
end

local function hide(w)
    if w and not away(w) and w.workspace and w.workspace.id > 0 then send(w, "special:min" .. w.workspace.id) end
end
function windows.minimize(w, others) -- the others go with it, without a picture
    if not w or not known(w) or away(w) or w.fullscreen ~= 0 or w.workspace.id < 1 or flying[w.address] then return end
    local address = w.address
    if picking == address then pick() end
    fly(w, "shrink", function(answered)
        if answered then prop(address, { no_anim = "1" }) end
        for _, a in ipairs(others or {}) do hide(get(a)) end
        hide(get(address))
        if answered then soon(100, function() prop(address, { no_anim = "unset" }) end) end
    end)
end
function windows.restore(w, quiet)
    if not away(w) or flying[w.address] then return end
    local address = w.address
    local function back()
        local now = get(address)
        local home = away(now)
        if not home then return end
        send(now, home)
        if not quiet then run(hl.dsp.focus({ window = ref(address) })) end
    end
    fly(w, "grow", function(answered)
        if not answered then return back() end
        -- there and focused at once, only not to be seen until the picture has its place
        prop(address, { no_anim = "1" })
        prop(address, { opacity = "0", opacity_inactive = "0" })
        back()
        wait_for(address, 200 + 300 * (slowness or 1), function()
            prop(address, { opacity = "1", opacity_inactive = "1" })
            soon(100, function() prop(address, { no_anim = "unset" }) end)
        end)
    end)
end

-- picked in the shell: `other` goes next to this one
function window_beside(address, other, place, last)
    local w, o = get(address), get(other)
    if last and picking == address then picking = nil end
    if not w or not o or not known(o) or o.fullscreen ~= 0 then return end
    if away(o) then send(o, w.workspace.id) end
    local alone = get(part(other))
    if alone and places[alone.address] ~= "free" then put(alone, "fill") end
    place = ({ ["0,0,6,12"] = "left", ["6,0,6,12"] = "right" })[place] or place
    put(o, place)
    raise(o)
    local mine = places[address]
    if (mine == "left" and place == "right") or (mine == "right" and place == "left") then
        partner[address], partner[other] = other, address
    else
        local all = team[address] or { address }
        all[#all + 1] = other
        team[address], team[other] = all, all
    end
    run(hl.dsp.focus({ window = ref(address) }))
end
function window_alone(address) if picking == address then picking = nil end end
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
        for i, w in ipairs(open) do cleared[here.id][i] = w.address end
        -- the one in front is seen going, and its other half
        local top = open[#open].address
        local other, rest = partner[top], {}
        for _, w in ipairs(open) do
            if w.address ~= top and w.address ~= other then rest[#rest + 1] = w.address end
        end
        windows.minimize(get(other))
        return windows.minimize(get(top), rest)
    end
    local back = cleared[here.id] or {}
    local top = back[#back]
    for _, address in ipairs(back) do
        local w = get(address)
        local home = away(w)
        if address == top or address == partner[top or ""] then windows.restore(w, address ~= top) elseif home then send(w, home) end
    end
    cleared[here.id] = nil
end

-- for the right end of the taskbar
function desktop_press() windows.desktop() end

hl.on("window.close", function(w)
    if picking == w.address then pick() end
    flying[w.address] = nil
    ontop[w.address] = nil
    local other = get(part(w.address))
    leave(w.address)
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
    if known(w) and is_down() then up() end -- you went on somewhere else
    local other = get(partner[w.address])
    if other and other.workspace and other.workspace.id == w.workspace.id then raise(other) end
    for _, a in ipairs(team[w.address] or {}) do
        local o = a ~= w.address and get(a)
        if o and o.workspace and o.workspace.id == w.workspace.id then raise(o) end
    end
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
-- resting on the square button shows the layouts. apps draw their buttons themselves, so this goes by where they always are
local resting = 0
local function rest()
    local w, c = hl.get_active_window(), hl.get_cursor_pos()
    local on = false
    if w and c and not drag and known(w) and w.fullscreen == 0 then
        local right, down = w.at.x + w.size.x - c.x, c.y - w.at.y
        on = right >= 33 and right <= 58 and down >= 8 and down <= 40
    end
    resting = on and resting + 1 or 0
    if resting == 3 then hl.dispatch(hl.dsp.global("quickshell:snap-hover")) end
    soon(150, rest)
end
soon(1000, rest)

function windows.press()
    local t = is_down() and dropped()
    if t then -- a click outside the terminal puts it away
        local c = hl.get_cursor_pos()
        if c.x < t.at.x - 8 or c.x > t.at.x + t.size.x + 8 or c.y < t.at.y - 8 or c.y > t.at.y + t.size.y + 8 then
            soon(120, function() if not get(t.address) then return end up() end) -- its own menus can hang out of it, they get the click first
        end
    end
    if resting >= 3 then hl.dispatch(hl.dsp.global("quickshell:snap-away")) end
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
            local side = (c.x <= a.x + 8 and "0") or (c.x >= a.x + a.w - 8 and "6")
            local level = (c.y <= a.y + a.h * 0.12 and "0") or (c.y >= a.y + a.h * 0.88 and "6")
            if side and level then -- a corner takes a quarter
                local other = get(part(w.address))
                put(w, side .. "," .. level .. ",6,6")
                if other then put(other, "fill") end
                raise(w)
            elseif c.x <= a.x + 8 then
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

-- see ../shell/start.sh: every hidden window on one workspace while the shell starts, and back after
local gathered = {}
function shell_gather()
    local names, all = {}, {}
    for _, w in ipairs(hl.get_windows()) do
        local name = w.workspace and w.workspace.name or ""
        if name:match("^special:") then
            all[#all + 1] = { w.address, name }
            if not names[name] then names[name] = true; names[#names + 1] = name end
        end
    end
    if #names < 2 then return end
    up()
    moving = true
    for _, it in ipairs(all) do
        if it[2] ~= "special:min1" then
            gathered[it[1]] = it[2]
            run(hl.dsp.window.move({ workspace = "special:min1", follow = false, window = ref(it[1]) }))
        end
    end
    moving = false
end
function shell_scatter()
    moving = true
    for address, name in pairs(gathered) do
        if get(address) then run(hl.dsp.window.move({ workspace = name, follow = false, window = ref(address) })) end
    end
    moving = false
    gathered = {}
end

hl.on("config.reloaded", function()
    for _, w in ipairs(hl.get_windows()) do
        if tagged(w, "ontop") and not ontop[w.address] then keep(w, true) end
        adopt(w)
        if places[w.address] then tell(w, places[w.address] == "fill") end
    end
end)

return windows
