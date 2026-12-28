local dir = os.getenv("XDG_CONFIG_HOME")
if not dir or dir == "" then dir = os.getenv("HOME") .. "/.config" end
local theme = dofile(dir .. "/ambar/active/colors.lua")
local ui = dofile(dir .. "/ambar/active/desktop.lua")
local run = 'python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/control.py" '
local ipc = 'quickshell -p "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/ui/shell.qml" ipc call ambar '
local d = hl.dsp
local w = d.window

hl.monitor({output="",mode="preferred",position="auto",scale=1})
hl.env("XCURSOR_SIZE","24")
hl.env("HYPRCURSOR_SIZE","24")
hl.env("MOZ_ENABLE_WAYLAND","1")
local active = dir .. "/ambar/active"
local function prepend(key, first, fallback)
    local current = os.getenv(key)
    if not current or current == "" then current = fallback end
    if current:sub(1,#first+1) ~= first .. ":" then current = first .. ":" .. current end
    hl.env(key, current)
end
prepend("XDG_CONFIG_DIRS", active .. "/kde", "/etc/xdg")
prepend("XDG_DATA_DIRS", active .. "/share", "/usr/local/share:/usr/share")
hl.env("QT_QPA_PLATFORMTHEME","kde")
hl.env("KDE_COLOR_SCHEME_PATH",active .. "/share/color-schemes/Ambar.colors")
local grid = "lua:ambargrid"
local hasGrid = hl.layout and hl.layout.register
if hasGrid then
    hl.layout.register("ambargrid", {
        recalculate = function(ctx)
            local count = #ctx.targets
            if count == 0 then return end
            if count <= 2 then
                for i, target in ipairs(ctx.targets) do
                    target:place(ctx:column(i, count))
                end
                return
            end
            if count <= 4 then
                ctx.targets[1]:place(count == 3 and ctx:column(1, 2) or ctx:grid_cell(1, 2, 2))
                ctx.targets[2]:place(ctx:grid_cell(2, 2, 2))
                ctx.targets[3]:place(ctx:grid_cell(4, 2, 2))
                if count == 4 then ctx.targets[4]:place(ctx:grid_cell(3, 2, 2)) end
                return
            end
            local rows = math.ceil(count / math.ceil(math.sqrt(count)))
            local base = math.floor(count / rows)
            local extra = count % rows
            for row = 1, rows do
                local width = base + (row <= extra and 1 or 0)
                for col = 1, width do
                    local edge = math.max(row, col)
                    local square = (edge - 1) * (edge - 1)
                    local index
                    if edge <= 2 then
                        index = row == 1 and col or 5 - col
                    elseif edge > rows or row == 1 then
                        index = square + row
                    elseif row == edge and col < edge then
                        index = square + 1 + col
                    else
                        index = square + edge - 1 + row
                    end
                    ctx.targets[index]:place(ctx:grid_cell((row - 1) * width + col, width, rows))
                end
            end
        end,
    })
end
local defaultLayout = ui.tiling or "grid"
if defaultLayout=="grid" then defaultLayout=hasGrid and grid or "master" end
hl.config({
    general={
        layout=defaultLayout,gaps_in=ui.gapInner or 5,gaps_out=ui.gapOuter or 11,border_size=ui.border,resize_on_border=true,
        col={ active_border={colors={theme.amber,theme.ember},angle=50},inactive_border=theme.line },
    },
    input={
        kb_layout="us",follow_mouse=1,repeat_delay=300,repeat_rate=34,
        resolve_binds_by_sym=true,
        touchpad={natural_scroll=false,tap_to_click=true,disable_while_typing=true},
    },
    binds={hide_special_on_workspace_change=true},
    dwindle={preserve_split=true},
    master={
        orientation="left",mfact=0.50,new_status="slave",
        new_on_active="none",new_on_top=false,allow_small_split=false,
        always_keep_position=false,smart_resizing=false,
    },
    decoration={
        rounding=ui.corners,rounding_power=3,
        shadow={enabled=ui.shadow~=false,range=6,render_power=2,color=0x42070507},
        blur={enabled=ui.blur,size=2,passes=1,new_optimizations=true},
    },
    animations={enabled=ui.animations ~= false},
    misc={disable_hyprland_logo=true,disable_splash_rendering=true},
})
hl.curve("sunset",{type="bezier",points={{0.22,0.07},{0.19,1}}})
hl.curve("tide",{type="bezier",points={{0.24,0.06},{0.22,1}}})
hl.curve("arrive",{type="bezier",points={{0.22,0.72},{0.25,1}}})
hl.curve("depart",{type="bezier",points={{0.3,0.04},{0.45,1}}})
hl.curve("glide",{type="bezier",points={{0.22,0.68},{0.25,1}}})
hl.curve("bloom",{type="spring",mass=1,stiffness=380,damping=37})
local function anim(leaf,speed,style,curve,enabled)
    local a={leaf=leaf,enabled=enabled~=false,speed=speed*(ui.windowSpeed or 100)/100,style=style}
    if curve=="bloom" then a.spring=curve else a.bezier=curve or "sunset" end
    hl.animation(a)
end
local spring=ui.windows=="spring"
local moving=ui.windows~="off"
local zoom=ui.windows=="zoom"
local styles={pan="slide",slide="slidefade 21%",fade="fade",vertical="slidefadevert 16%",off="slide"}
anim("global",2.35)
anim("windowsIn",2.85,zoom and "popin 89%" or spring and "popin 96%" or "popin 95%",spring and "bloom" or "arrive",moving)
anim("windowsOut",2.1,zoom and "popin 92%" or "popin 96%","glide",moving)
anim("windowsMove",2.8,nil,"glide",moving)
anim("border",2.35,nil,"glide",moving)
anim("fade",1.75)
anim("fadeIn",2.65,nil,"glide",moving)
anim("fadeOut",2.1,nil,"glide",moving)
anim("workspaces",ui.spaces=="pan" and 3.2 or 2.8,styles[ui.spaces],"glide",ui.spaces~="off")
anim("specialWorkspace",2.65,"slidefadevert 14%","glide",ui.spaces~="off")
anim("layersIn",2.05,"fade","arrive")
anim("layersOut",1.65,"fade","depart")
hl.layer_rule({match={namespace="^ambar(-notifications|-settings|-wall|-gallery|-edge|-levels)?$"},no_anim=true})
hl.window_rule({
    name="ambar-tiled-terminals",
    match={class="^(kitty|foot|footclient)$",modal=false},
    tile=true,suppress_event="maximize",
})
hl.window_rule({
    name="ambar-floating-frame",
    match={float=true,fullscreen=false},
    rounding=math.min(ui.corners or 0,10),border_size=math.min(ui.border or 0,1),
})
hl.gesture({fingers=3,direction="horizontal",action="workspace"})
hl.on("hyprland.start",function() hl.exec_cmd(run.."start") end)

local function bind(keys, description, action, opts)
    opts = opts or {}
    opts.description = description
    hl.bind(keys, action, opts)
end
local function key(keys, description, action, opts)
    bind("SUPER + " .. keys, description, action, opts)
end
key("Return", "Open Kitty", d.exec_cmd("umask 077 && exec kitty"))
key("CTRL + Return", "Open Foot", d.exec_cmd('umask 077 && exec foot -c "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/active/foot.ini"'))
for _, shortcut in ipairs({
    {"R", "Find an application", "launcher"},
    {"comma", "Open Ambar Settings", "settings"},
    {"SHIFT + A", "Toggle the notch dashboard", "toggle 0"},
    {"SHIFT + N", "Toggle notifications", "toggle 4"},
    {"ALT + Left", "Toggle Notepad and Paint", "side 1"},
    {"ALT + Right", "Toggle Activity", "side 2"},
    {"G", "Show screen recording controls", "toggle 8"},
    {"P", "Open the wallpaper gallery", "toggle 2"},
    {"SHIFT + B", "Show or hide the bar", "bar"},
}) do
    key(shortcut[1], shortcut[2], d.exec_cmd(ipc .. shortcut[3] ..
        " || notify-send Ambar 'Press Super + Alt + A to restart Ambar'"))
end
for _, shortcut in ipairs({
    {"F1", "View keyboard shortcuts", "help"},
    {"B", "Open the browser", "browser"},
    {"E", "Open the editor", "edit"},
    {"O", "Open the file manager", "files"},
    {"I", "Manage network connections", "network"},
    {"X", "Open session actions", "power"},
    {"ALT + R", "Stop and save recording", "record-stop"},
    {"CTRL + SHIFT + R", "Open saved recordings", "recordings"},
    {"F6", "Pick and copy a screen color", "pick-color"},
    {"ALT + SHIFT + P", "Select a random wallpaper", "random"},
    {"CTRL + P", "Restore the default wallpaper", "reset"},
    {"ALT + P", "Open the wallpaper folder", "folder"},
    {"bracketleft", "Previous wallpaper", "previous"},
    {"bracketright", "Next wallpaper", "next"},
    {"U", "Show or hide the local IP", "privacy"},
    {"CTRL + R", "Reload Hyprland", "reload"},
    {"CTRL + Q", "Choose Log out in session actions", "logout"},
    {"SHIFT + S", "Capture a region", "region"},
    {"SHIFT + D", "Toggle Do Not Disturb", "quiet"},
    {"SHIFT + O", "Open the screenshots folder", "captures"},
    {"SHIFT + E", "Edit Hyprland configuration", "config"},
    {"SHIFT + X", "Open sound settings", "audio"},
    {"ALT + O", "Choose speakers or headphones", "audio-output"},
    {"ALT + I", "Choose a microphone", "audio-input"},
    {"ALT + M", "Mute or unmute the microphone", "mic"},
    {"ALT + A", "Restart Ambar", "restart"},
}) do key(shortcut[1], shortcut[2], d.exec_cmd(run .. shortcut[3])) end
bind("Print", "Capture the desktop", d.exec_cmd(run .. "screen"))
bind("ALT + Print", "Capture the focused window", d.exec_cmd(run .. "window"))
bind("ALT + Tab", "Focus the next window", w.cycle_next({next=true}))
bind("ALT + SHIFT + Tab", "Focus the previous window", w.cycle_next({next=false}))
key("W", "Close the focused window", w.close())
key("F", "Toggle fullscreen", w.fullscreen({mode="fullscreen"}))
key("CTRL + M", "Toggle maximization", w.fullscreen({mode="maximized"}))
key("T", "Toggle floating", w.float({action="toggle"}))
key("C", "Float and center or tile the window", function()
    local win=hl.get_active_window()
    if not win then return end
    local center=not win.floating
    hl.dispatch(w.float({action="toggle"}))
    if center then hl.dispatch(w.center()) end
end)
key("V", "Pin the focused floating window", w.pin())
local function layout_action(master,dwindle)
    local ws=hl.get_active_workspace()
    if not ws or ws.special then return end
    if ws.tiled_layout=="master" then hl.dispatch(d.layout(master))
    elseif ws.tiled_layout=="dwindle" then hl.dispatch(d.layout(dwindle)) end
end
key("SHIFT + Return", "Swap with Master or toggle Dwindle split", function() layout_action("swapwithmaster master","togglesplit") end)
key("N", "Restore a 50/50 split in Master or Dwindle", function() layout_action("mfact exact 0.50","splitratio 1 exact") end)
key("grave", "Return to the previous workspace", d.focus({workspace="previous"}))
key("M", "Park the focused window", w.move({workspace="special:parked",follow=false}))
key("SHIFT + M", "Retrieve a parked window", function()
    local parked=hl.get_workspace("special:parked")
    if not parked then return end
    local wins=hl.get_workspace_windows(parked)
    if #wins>0 then
        hl.dispatch(w.move({window=wins[#wins],workspace=hl.get_active_workspace().id,follow=true}))
    end
end)
for i=1,9 do
    key(tostring(i), "Go to workspace " .. i, d.focus({workspace=i}))
    key("SHIFT + "..i, "Move the window to workspace " .. i .. " and follow", w.move({workspace=i,follow=true}))
    key("ALT + "..i, "Send the window to workspace " .. i, w.move({workspace=i,follow=false}))
end
for _,a in ipairs({{"H","left",-36,0},{"J","down",0,36},{"K","up",0,-36},{"L","right",36,0}}) do
    key(a[1], "Focus " .. a[2], d.focus({direction=a[2]}))
    key("SHIFT + "..a[1], "Move the window " .. a[2], w.move({direction=a[2]}))
    key("CTRL + "..a[1], "Resize the window " .. a[2], w.resize({x=a[3],y=a[4],relative=true}), {repeating=true})
end
for _,step in ipairs({-1,1}) do
    local arrow=step==1 and "Right" or "Left"
    local label=step==1 and "next" or "previous"
    local existing=step==1 and "e+1" or "e-1"
    local function adjacent()
        local ws = hl.get_active_workspace()
        local id = ws and ws.id or 1
        if id < 1 then id = 1 end
        return (id - 1 + step) % 9 + 1
    end
    key(arrow, "Go to the " .. label .. " workspace", function() hl.dispatch(d.focus({workspace=adjacent()})) end)
    key("SHIFT + "..arrow, "Move the window to the " .. label .. " workspace", function()
        hl.dispatch(w.move({workspace=adjacent(),follow=true}))
    end)
    key("CTRL + "..arrow, "Go to the " .. label .. " occupied workspace", d.focus({workspace=existing}))
    key(step==1 and "mouse_down" or "mouse_up", "Scroll to the " .. label .. " occupied workspace", d.focus({workspace=existing}))
end
key("mouse:272", "Drag a window", w.drag(), {mouse=true})
key("mouse:273", "Resize a window", w.resize(), {mouse=true})

local layouts={"master","dwindle","monocle"}
if hasGrid then table.insert(layouts,1,grid) end
local gapsets={{ui.gapInner or 5,ui.gapOuter or 11},{8,18},{0,0}}
local workspaceStyles={}
local function set_layout(ws,name,changeGap)
    local id=ws.id
    if not id or ws.special or id<1 then return end
    local s=workspaceStyles[id] or {gap=1}
    if changeGap then s.gap=s.gap%#gapsets+1 end
    if s.rule then s.rule:set_enabled(false) end
    s.rule=hl.workspace_rule({workspace=tostring(id),layout=name,
        gaps_in=gapsets[s.gap][1],gaps_out=gapsets[s.gap][2]})
    workspaceStyles[id]=s
    hl.exec_cmd(ipc.."layout "..id.." "..(name==grid and "grid" or name))
end
function ambar_layout(delta)
    local ws=hl.get_active_workspace()
    if not ws or ws.special then return end
    if type(delta)=="string" then
        local wanted=delta=="grid" and grid or delta
        for _,name in ipairs(layouts) do
            if name==wanted then
                set_layout(ws,name,false)
                return
            end
        end
        return
    end
    local index=1
    for i,name in ipairs(layouts) do
        if name==ws.tiled_layout or (name==grid and ws.tiled_layout=="ambargrid") then index=i end
    end
    set_layout(ws,layouts[(index-1+delta)%#layouts+1],delta==0)
end
local function tile_focused()
    local win=hl.get_active_window()
    if not win or win.hidden or not win.mapped then return end
    local ws=win.workspace
    if not ws or ws.special or not ws.id or ws.id<1 then return end
    if win.class=="ambar-shell" or win.class=="ambar-notes" or win.class=="ambar-stats" then return end
    if ws.tiled_layout~=defaultLayout then set_layout(ws,defaultLayout,false) end
    if (win.fullscreen or 0)~=0 then
        local mode=win.fullscreen==1 and "maximized" or "fullscreen"
        hl.dispatch(w.fullscreen({window=win,mode=mode,action="unset"}))
    end
    if win.pinned then hl.dispatch(w.pin({window=win,action="disable"})) end
    if win.floating then hl.dispatch(w.float({window=win,action="disable"})) end
end
key("CTRL + T", "Tile the focused window in the default layout", tile_focused)
key("Tab", "Next tiling layout", function() ambar_layout(1) end)
key("SHIFT + Tab", "Previous tiling layout", function() ambar_layout(-1) end)
key("CTRL + G", "Cycle workspace gaps", function() ambar_layout(0) end)
for _,a in ipairs({
    {"Z","shell","","Toggle a scratch terminal"},
    {"F2","notes",' nvim "$HOME/notes.md"',"Toggle quick notes"},
    {"F3","stats"," btop","Toggle the system monitor"},
}) do
    local name="ambar-"..a[2]
    hl.window_rule({name=name,match={class="^"..name.."$"},workspace="special:"..name,
        float=true,center=true,size={"monitor_w * 0.76","monitor_h * 0.67"}})
    key(a[1],a[4],function()
        if hl.get_window("class:^"..name.."$") then
            hl.dispatch(d.workspace.toggle_special(name))
        else
            hl.exec_cmd("kitty --class "..name..a[3])
        end
    end)
end
for _, shortcut in ipairs({
    {"XF86AudioRaiseVolume","Increase volume","up"},
    {"XF86AudioLowerVolume","Decrease volume","down"},
    {"XF86AudioMute","Mute or unmute speakers","mute"},
    {"XF86AudioMicMute","Mute or unmute the microphone","mic"},
    {"XF86MonBrightnessUp","Increase screen brightness","brighter"},
    {"XF86MonBrightnessDown","Decrease screen brightness","darker"},
    {"XF86AudioPlay","Play or pause","play"},
    {"XF86AudioPause","Play or pause","play"},
    {"XF86AudioPrev","Previous track","prev-track"},
    {"XF86AudioNext","Next track","next-track"},
}) do
    local action = shortcut[3]
    local audio = action=="up" or action=="down" or action=="mute"
    local command = audio and (ipc.."audioKey "..action.." || "..run..action) or (run..action)
    bind(shortcut[1], shortcut[2], d.exec_cmd(command), {
        locked=true, repeating=action=="up" or action=="down" or action=="brighter" or action=="darker",
    })
end

local localPath = dir .. "/hypr/ambar.local.lua"
local localConfig = io.open(localPath, "r")
if localConfig then
    localConfig:close()
    dofile(localPath)
end
