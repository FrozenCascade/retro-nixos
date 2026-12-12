----------------------------------------------------------------------
-- Workspaces
----------------------------------------------------------------------
-- Laptop screen: one workspace, on `
hl.workspace_rule({ workspace = "name:" .. LAPTOP_WS, monitor = LAPTOP, default = true, persistent = true })
hl.bind(mod .. " + grave",         hl.dsp.focus({ workspace = "name:" .. LAPTOP_WS }))
hl.bind(mod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "name:" .. LAPTOP_WS }))

-- External monitor: 1..WS_COUNT
for i = 1, WS_COUNT do
    hl.workspace_rule({ workspace = tostring(i), monitor = EXTERNAL, default = (i == 1) })
    hl.bind(mod .. " + " .. i,         hl.dsp.focus({ workspace = tostring(i) }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = tostring(i) }))
end

-- The workspace `delta` places away in 1..WS_COUNT (wrapping), as a string. nil on the laptop
-- workspace or inside a hidden one. Shared by the scroll binds below and the Super + , / . binds (shortcuts.lua).
local function neighbour_workspace(delta)
    local ws = hl.get_active_workspace()
    if ws == nil or ws.special or ws.id < 1 or ws.id > WS_COUNT then
        return nil
    end
    return tostring(((ws.id - 1 + delta) % WS_COUNT) + 1)
end

-- Super + scroll, Super + , and Super + . : go to the neighbouring workspace
local function step_workspace(delta)
    local target = neighbour_workspace(delta)
    if target then
        hl.dispatch(hl.dsp.focus({ workspace = target }))
    end
end

-- Super + Shift + , and Super + Shift + . : send the focused window to the neighbouring workspace
-- ---- edit here ----
local FOLLOW_MOVED_WINDOW = true    -- true = you go along, so pressing again keeps moving the same window
local function move_window_step(delta)
    local target = neighbour_workspace(delta)
    if target and hl.get_active_window() then
        hl.dispatch(hl.dsp.window.move({ workspace = target, follow = FOLLOW_MOVED_WINDOW }))
    end
end

hl.bind(mod .. " + mouse_up",   function() step_workspace(-1) end)
hl.bind(mod .. " + mouse_down", function() step_workspace(1)  end)
