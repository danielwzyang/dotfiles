-- what settings changes: size, screens, mouse, touchpad and keyboard, kept in ~/.local/state/rice-look
-- settings calls `look()` after writing it
local file = os.getenv("HOME") .. "/.local/state/rice-look"

local before
function look()
    local v = { scale = "2", hz = "120", mirror = "0", speed = "0", natural = "1", tap = "1", mspeed = "0", maccel = "0", mscroll = "1", mnatural = "0", mleft = "0", caps = "escape", hold = "normal", pointer = "24", text = "1", still = "0", ttouch = "1", typing = "1", tscroll = "1", corner = "0", paste = "1", turn = "0", side = "right" }
    local f = io.open(file)
    if f then
        for line in f:lines() do
            local key, value = line:match("^(%w+)=([%w%.%-]+)$")
            if key then v[key] = value end
        end
        f:close()
    end

    -- 3200x2000, at 2 it looks like 1600x1000
    hl.monitor({ output = "eDP-1", mode = "3200x2000@" .. v.hz, position = "0x0", scale = tonumber(v.scale), transform = tonumber(v.turn) })
    hl.monitor({ output = "", mode = "preferred", position = "auto-" .. (({ left = "left", up = "up" })[v.side] or "right"), scale = "auto", mirror = v.mirror == "1" and "eDP-1" or "" })

    local now = v.still .. v.pointer .. v.text .. v.paste
    if now ~= before then
        before = now
        hl.config({ animations = { enabled = v.still ~= "1" } })
        local size, text = v.pointer:match("^%d+$") or "24", v.text:match("^[%d.]+$") or "1"
        hl.exec_cmd("hyprctl setcursor Windows " .. size .. "; gsettings set org.gnome.desktop.interface cursor-size " .. size
            .. "; gsettings set org.gnome.desktop.interface text-scaling-factor " .. text .. "; gsettings set org.gnome.desktop.interface enable-animations " .. tostring(v.still ~= "1") .. "; gsettings set org.gnome.desktop.interface gtk-enable-primary-paste " .. tostring(v.paste == "1"))
    end

    local hold = ({ slow = { 600, 20 }, normal = { 500, 30 }, fast = { 250, 45 } })[v.hold] or { 500, 30 }
    hl.config({
        input = {
            kb_options = v.caps == "escape" and "caps:escape" or "",
            repeat_delay = hold[1],
            repeat_rate = hold[2],
            -- any mouse, the touchpad gets its own below
            sensitivity = tonumber(v.mspeed),
            accel_profile = v.maccel == "1" and "adaptive" or "flat",
            scroll_factor = tonumber(v.mscroll),
            natural_scroll = v.mnatural == "1",
            left_handed = v.mleft == "1",
            touchpad = {
                natural_scroll = v.natural == "1",
                tap_to_click = v.tap == "1",
                clickfinger_behavior = v.corner ~= "1",
                disable_while_typing = v.typing == "1",
                scroll_factor = tonumber(v.tscroll),
            },
        },
    })
    for _, device in ipairs(hl.get_devices()) do
        local name = device.name or ""
        if name:lower():find("touchpad") then
            hl.device({ name = name, enabled = v.ttouch == "1", sensitivity = tonumber(v.speed), accel_profile = "adaptive", left_handed = false })
        end
    end
end
look()
hl.on("hyprland.start", function() -- the touchpad and the pointer aren't there yet the first time
    before = nil
    look()
end)
