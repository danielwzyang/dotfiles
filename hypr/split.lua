-- two windows side by side in the scrolling layout, where each window is a column
local split = {}

local function run(...)
    for _, d in ipairs({ ... }) do
        hl.dispatch(d)
    end
end

-- tiled windows of this workspace, left to right
local function columns()
    local list = {}
    for _, w in ipairs(hl.get_workspace_windows(hl.get_active_workspace())) do
        if not w.floating then
            list[#list + 1] = w
        end
    end
    table.sort(list, function(a, b) return a.at.x < b.at.x end)
    return list
end

-- put the focused window on one side and its neighbor on the other
local function half(side)
    local list, me = columns(), hl.get_active_window()
    if not me or me.floating or #list < 2 then
        return
    end

    local index
    for i, w in ipairs(list) do
        if w.address == me.address then
            index = i
        end
    end

    -- "left" needs someone on the right, and the other way round
    local other = side == "left" and "r" or "l"
    if not list[index + (side == "left" and 1 or -1)] then
        run(hl.dsp.layout("swapcol " .. (side == "left" and "l" or "r")))
    end

    run(
        hl.dsp.layout("colresize 0.5"),
        hl.dsp.layout("focus " .. other),
        hl.dsp.layout("colresize 0.5"),
        hl.dsp.layout("focus " .. (other == "r" and "l" or "r")),
        hl.dsp.layout("fit_into_view")
    )
end

function split.left() half("left") end
function split.right() half("right") end
function split.fill() run(hl.dsp.layout("colresize all 1.0")) end

-- closing one half gives the whole screen back to the other
hl.on("window.close", function(w)
    local screen = hl.get_active_monitor()
    if not w.floating and w.size.x < 0.7 * screen.width / screen.scale then
        hl.timer(split.fill, { timeout = 50, type = "oneshot" })
    end
end)

return split
