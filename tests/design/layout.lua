local function simulate(withGrid, listShortcuts)
    local config, lastMessage, rule
    local ws = {id = 3, tiled_layout = withGrid and "lua:ambargrid" or "master"}
    local binds, descriptions, seen = {}, {}, {}
    local gridLayout
    local window = {mapped = true, workspace = ws}
    local function chord(key)
        local modifiers = {}
        for part in key:upper():gmatch("[^ +]+") do table.insert(modifiers, part) end
        local symbol = table.remove(modifiers)
        table.sort(modifiers)
        return table.concat(modifiers, "+") .. ":" .. symbol
    end
    local function noop() end
    local function dispatcher(value) return value or {} end
    local function dispatchers(t)
        return setmetatable(t, {__index = function() return dispatcher end})
    end
    hl = {
        dsp = dispatchers({window = dispatchers({}), workspace = dispatchers({})}),
        monitor = noop, env = noop, curve = noop, animation = noop,
        window_rule = noop, layer_rule = noop, gesture = noop, on = noop,
        layout = withGrid and {register = function(_, spec) gridLayout = spec end} or nil,
        dispatch = noop,
        get_active_window = function() return window end,
        get_workspace = function() return {special = true} end,
        get_workspace_windows = function() return {window} end,
        get_window = function() return nil end,
        config = function(opts) config = opts end,
        bind = function(key, action, opts)
            assert(action, "Missing action " .. key)
            local normalized = chord(key)
            assert(not seen[normalized], "Duplicate shortcut " .. key)
            seen[normalized] = true
            assert(opts and opts.description and opts.description ~= "", "Missing description for " .. key)
            binds[key] = action
            table.insert(descriptions, {key, opts.description})
        end,
        get_active_workspace = function() return ws end,
        workspace_rule = function(opts)
            assert(opts.workspace == tostring(ws.id))
            assert(not rule or not rule.enabled)
            rule = {enabled = true, set_enabled = function(self, on) self.enabled = on end}
            ws.tiled_layout = opts.layout
            return rule
        end,
        exec_cmd = function(cmd) lastMessage = cmd end,
    }
    dofile(arg[1])
    assert(config.input.resolve_binds_by_sym)
    assert(binds["SUPER + R"]:find("launcher", 1, true))
    assert(binds["ALT + Tab"].next and binds["ALT + SHIFT + Tab"].next == false)
    for key, action in pairs(binds) do
        if type(action) == "string" and action:find(" launcher", 1, true) then
            assert(key == "SUPER + R", "Duplicate launcher shortcut " .. key)
        end
    end
    assert(binds["SUPER + X"]:match(" power$"))
    assert(binds["SUPER + SHIFT + A"]:find("toggle 0", 1, true))
    assert(binds["SUPER + G"]:find("toggle 8", 1, true))
    assert(binds["SUPER + P"]:find("toggle 2", 1, true))
    assert(binds["SUPER + ALT + Left"]:find("side 1", 1, true))
    assert(binds["SUPER + ALT + Right"]:find("side 2", 1, true))
    assert(binds["SUPER + SHIFT + N"]:find("toggle 4", 1, true))
    assert(binds["SUPER + comma"]:find("settings", 1, true))
    for _, old in ipairs({
        "ALT + V", "ALT + SHIFT + V", "ALT + N", "ALT + B", "ALT + J",
        "Escape", "Y", "F7", "SHIFT + P", "SHIFT + R", "SHIFT + T",
        "A", "F4", "F5", "ALT + T", "ALT + K", "Space", "SHIFT + Space",
    }) do
        assert(not binds["SUPER + " .. old], "Obsolete shortcut " .. old)
    end
    if listShortcuts then
        local names = {
            SUPER="Super", SHIFT="Shift", CTRL="Ctrl", ALT="Alt", Return="Enter", comma=",",
            bracketleft="[", bracketright="]", mouse_down="Wheel down", mouse_up="Wheel up",
            ["mouse:272"]="Left click", ["mouse:273"]="Right click",
        }
        for _, item in ipairs(descriptions) do
            local keys = item[1]:gsub("[^ +]+", function(key) return names[key] or key end)
            print(string.format("%-28s %s", keys, item[2]))
        end
    end
    if gridLayout then
        for count = 1, 100 do
            local placed, targets, area = {}, {}, 0
            local function cell(_, position, cols, rows)
                return {x = (position - 1) % cols / cols, y = math.floor((position - 1) / cols) / rows,
                        width = 1 / cols, height = 1 / rows}
            end
            for index = 1, count do
                targets[index] = {place = function(_, rect)
                    assert(not placed[index], "Duplicate grid target " .. index)
                    assert(rect.x >= 0 and rect.y >= 0 and rect.x + rect.width <= 1.00001 and rect.y + rect.height <= 1.00001)
                    for _, other in pairs(placed) do
                        assert(rect.x + rect.width <= other.x + 1e-6 or other.x + other.width <= rect.x + 1e-6
                            or rect.y + rect.height <= other.y + 1e-6 or other.y + other.height <= rect.y + 1e-6,
                            "Overlap in grid of " .. count)
                    end
                    placed[index] = rect
                    area = area + rect.width * rect.height
                end}
            end
            gridLayout.recalculate({targets = targets, grid_cell = cell,
                column = function(ctx, pos, cols) return cell(ctx, pos, cols, 1) end})
            assert(#placed == count and math.abs(area - 1) < 0.00001, "Incomplete grid " .. count)
        end
    end
    local original = ws.tiled_layout
    for key, action in pairs(binds) do
        if type(action) == "function" then
            action()
        elseif arg[2] == "--commands" and type(action) == "string" then
            print(key .. "\t" .. action)
        end
    end
    if arg[2] == "--commands" then return end
    for _, layout in ipairs({"master", "dwindle", "monocle"}) do
        ws.tiled_layout = layout
        binds["SUPER + N"]()
        binds["SUPER + SHIFT + Return"]()
        binds["SUPER + CTRL + G"]()
    end
    ws.tiled_layout = original
    if not listShortcuts then
        print(#descriptions .. " atajos únicos comprobados " .. (withGrid and "con Grid" or "sin Grid"))
    end
    local cycle = {"master", "dwindle", "monocle"}
    if withGrid then table.insert(cycle, 1, "lua:ambargrid") end
    for _, delta in ipairs({1, -1}) do
        local key = delta == 1 and "SUPER + Tab" or "SUPER + SHIFT + Tab"
        for i = 1, #cycle do
            lastMessage = nil
            binds[key]()
            local expected = cycle[(i * delta) % #cycle + 1]
            assert(ws.tiled_layout == expected, key .. " → " .. expected)
            local label = expected == "lua:ambargrid" and "grid" or expected
            assert(lastMessage:match("layout 3 " .. label .. "$"))
        end
    end
    ws.special = true
    lastMessage = nil
    binds["SUPER + Tab"]()
    assert(not lastMessage)
end

simulate(true, arg[2] == "--shortcuts")
if arg[2] ~= "--shortcuts" then
    simulate(false)
    print("Atajos y rotación de layouts en Lua verificados con y sin Grid.")
end
