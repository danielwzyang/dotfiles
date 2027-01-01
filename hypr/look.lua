-- what settings changes: size, refresh rate and touchpad, kept in ~/.local/state/rice-look
-- settings calls `look()` after writing it
local file = os.getenv("HOME") .. "/.local/state/rice-look"

function look()
    local v = { scale = "2", hz = "120", speed = "0", natural = "1", tap = "1" }
    local f = io.open(file)
    if f then
        for line in f:lines() do
            local key, value = line:match("^(%w+)=([%d%.%-]+)$")
            if key then v[key] = value end
        end
        f:close()
    end

    -- 3200x2000, at 2 it looks like 1600x1000
    hl.monitor({ output = "eDP-1", mode = "3200x2000@" .. v.hz, position = "0x0", scale = tonumber(v.scale) })
    hl.config({
        input = {
            touchpad = {
                natural_scroll = v.natural == "1",
                tap_to_click = v.tap == "1",
                clickfinger_behavior = true,
            },
            sensitivity = tonumber(v.speed),
        },
    })
end
look()
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
