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
hl.config({
    general={
        layout="master",gaps_in=5,gaps_out=11,border_size=ui.border,resize_on_border=true,
        col={ active_border={colors={theme.amber,theme.ember},angle=50},inactive_border=theme.line },
    },
    input={
        kb_layout="us",follow_mouse=1,repeat_delay=300,repeat_rate=34,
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
        shadow={enabled=true,range=6,render_power=2,color=0x42070507},
        blur={enabled=ui.blur,size=2,passes=1,new_optimizations=true},
    },
    animations={enabled=true},
    misc={disable_hyprland_logo=true,disable_splash_rendering=true},
})
hl.curve("sunset",{type="bezier",points={{0.16,1},{0.3,1}}})
hl.curve("tide",{type="bezier",points={{0.32,0.02},{0.15,1}}})
hl.curve("arrive",{type="bezier",points={{0.22,0.4},{0.32,1}}})
hl.curve("depart",{type="bezier",points={{0.25,0.1},{0.52,1}}})
hl.curve("glide",{type="bezier",points={{0.27,0.16},{0.33,1}}})
hl.curve("bloom",{type="spring",mass=1,stiffness=335,damping=29})
local function anim(leaf,speed,style,curve,enabled)
    local a={leaf=leaf,enabled=enabled~=false,speed=speed,style=style}
    if curve=="bloom" then a.spring=curve else a.bezier=curve or "sunset" end
    hl.animation(a)
end
local spring=ui.windows=="spring"
local moving=ui.windows~="off"
local styles={slide="slidefade 14%",fade="fade",vertical="slidefadevert 16%",off="slide"}
anim("global",2.6)
anim("windowsIn",2.4,spring and "popin 94%" or "popin 97%",spring and "bloom" or "arrive",moving)
anim("windowsOut",1.8,"popin 98%","depart",moving)
anim("windowsMove",2.4,nil,"glide",moving)
anim("border",1.8,nil,"glide",moving)
anim("fade",1.55)
anim("fadeIn",2.4,nil,"arrive",moving)
anim("fadeOut",1.8,nil,"depart",moving)
anim("workspaces",2.8,styles[ui.spaces],"glide",ui.spaces~="off")
anim("specialWorkspace",2.5,"slidefadevert 14%","tide",ui.spaces~="off")
anim("layersIn",1.9,"fade","arrive")
anim("layersOut",1.3,"fade","depart")
hl.layer_rule({match={namespace="^ambar(-notifications|-settings|-session|-wall)?$"},no_anim=true})
hl.window_rule({
    name="ambar-tiled-terminals",
    match={class="^(kitty|foot|footclient)$",modal=false},
    tile=true,suppress_event="maximize",
})
hl.gesture({fingers=3,direction="horizontal",action="workspace"})
hl.on("hyprland.start",function() hl.exec_cmd(run.."start") end)

local function key(keys,action,opts)
    hl.bind("SUPER + "..keys,action,opts)
end
key("Return",d.exec_cmd("umask 077 && exec kitty"))
key("CTRL + Return",d.exec_cmd("umask 077 && exec foot"))
for k,v in pairs({
    ["SHIFT + A"]="toggle 5",["SHIFT + N"]="toggle 4",comma="settings",
    Y="toggle 1",P="toggle 2",F7="toggle 3",["SHIFT + B"]="bar"
}) do key(k,d.exec_cmd(ipc..v.." || notify-send Ambar 'Press Super + Alt + A to restart Ambar'")) end
for k,v in pairs({
    B="browser",E="edit",O="files",
    I="network",R="run",D="apps",A="actions",
    ["SHIFT + R"]="record",["ALT + R"]="record-stop",["CTRL + SHIFT + R"]="recordings",
    F1="help",F4="project",F5="session",F6="pick-color",
    ["SHIFT + P"]="random",["CTRL + P"]="reset",["ALT + P"]="folder",
    bracketleft="previous",bracketright="next",U="privacy",
    ["CTRL + R"]="reload",["CTRL + Q"]="logout",Escape="power",X="lock",
    ["SHIFT + S"]="region",["SHIFT + V"]="paste",["CTRL + V"]="clear",
    ["SHIFT + D"]="quiet",["SHIFT + O"]="captures",["SHIFT + E"]="config",
    ["SHIFT + X"]="audio",["ALT + O"]="audio-output",["ALT + I"]="audio-input",["ALT + M"]="mic",
    ["ALT + T"]="timer",
    ["ALT + A"]="restart",["ALT + V"]="voice",["ALT + SHIFT + V"]="voice-notes",["ALT + K"]="awake"
}) do key(k,d.exec_cmd(run..v)) end
hl.bind("Print",d.exec_cmd(run.."screen"))
hl.bind("ALT + Print",d.exec_cmd(run.."window"))
hl.bind("ALT + Tab",d.exec_cmd(run.."switch"))
key("W",w.close())
key("F",w.fullscreen({mode="fullscreen"}))
key("CTRL + M",w.fullscreen({mode="maximized"}))
key("T",w.float({action="toggle"}))
key("C",function()
    local win=hl.get_active_window()
    if not win then return end
    local center=not win.floating
    hl.dispatch(w.float({action="toggle"}))
    if center then hl.dispatch(w.center()) end
end)
key("V",w.pin())
key("Space",w.cycle_next({next=true}))
key("SHIFT + Space",w.cycle_next({next=false}))
local function layout_action(master,dwindle)
    local ws=hl.get_active_workspace()
    if not ws or ws.special then return end
    if ws.tiled_layout=="master" then hl.dispatch(d.layout(master))
    elseif ws.tiled_layout=="dwindle" then hl.dispatch(d.layout(dwindle)) end
end
key("SHIFT + Return",function() layout_action("swapwithmaster master","togglesplit") end)
key("N",function() layout_action("mfact exact 0.50","splitratio 1 exact") end)
key("grave",d.focus({workspace="previous"}))
key("M",w.move({workspace="special:parked",follow=false}))
key("SHIFT + M",function()
    local parked=hl.get_workspace("special:parked")
    if not parked then return end
    local wins=hl.get_workspace_windows(parked)
    if #wins>0 then
        hl.dispatch(w.move({window=wins[#wins],workspace=hl.get_active_workspace().id,follow=true}))
    end
end)
for i=1,9 do
    key(tostring(i),d.focus({workspace=i}))
    key("SHIFT + "..i,w.move({workspace=i,follow=true}))
    key("ALT + "..i,w.move({workspace=i,follow=false}))
end
for _,a in ipairs({{"H","left",-36,0},{"J","down",0,36},{"K","up",0,-36},{"L","right",36,0}}) do
    key(a[1],d.focus({direction=a[2]}))
    key("SHIFT + "..a[1],w.move({direction=a[2]}))
    key("CTRL + "..a[1],w.resize({x=a[3],y=a[4],relative=true}),{repeating=true})
end
for _,step in ipairs({-1,1}) do
    local arrow=step==1 and "right" or "left"
    local function adjacent() return ((hl.get_active_workspace().id-1+step)%9)+1 end
    key(arrow,function() hl.dispatch(d.focus({workspace=adjacent()})) end)
    key("SHIFT + "..arrow,function() hl.dispatch(w.move({workspace=adjacent(),follow=true})) end)
    key("CTRL + "..arrow,d.focus({workspace=step==1 and "e+1" or "e-1"}))
    key(step==1 and "mouse_down" or "mouse_up",d.focus({workspace=step==1 and "e+1" or "e-1"}))
end
key("mouse:272",w.drag(),{mouse=true})
key("mouse:273",w.resize(),{mouse=true})

local layouts={"master","dwindle","monocle"}
local gapsets={{5,11},{8,18},{0,0}}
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
    hl.exec_cmd(ipc.."layout "..id.." "..name)
end
function ambar_layout(delta)
    local ws=hl.get_active_workspace()
    if not ws or ws.special then return end
    local index=1
    for i,name in ipairs(layouts) do
        if name==ws.tiled_layout then index=i end
    end
    set_layout(ws,layouts[(index-1+delta)%#layouts+1],delta==0)
end
local function tile_focused()
    local win=hl.get_active_window()
    if not win or win.hidden or not win.mapped then return end
    local ws=win.workspace
    if not ws or ws.special or not ws.id or ws.id<1 then return end
    if win.class=="ambar-shell" or win.class=="ambar-notes" or win.class=="ambar-stats" then return end
    if ws.tiled_layout~="master" then set_layout(ws,"master",false) end
    if (win.fullscreen or 0)~=0 then
        local mode=win.fullscreen==1 and "maximized" or "fullscreen"
        hl.dispatch(w.fullscreen({window=win,mode=mode,action="unset"}))
    end
    if win.pinned then hl.dispatch(w.pin({window=win,action="disable"})) end
    if win.floating then hl.dispatch(w.float({window=win,action="disable"})) end
end
key("CTRL + T",tile_focused)
key("Tab",function() ambar_layout(1) end)
key("SHIFT + Tab",function() ambar_layout(-1) end)
key("G",function() ambar_layout(0) end)
for _,a in ipairs({{"Z","shell",""},{"F2","notes",' nvim "$HOME/notes.md"'},{"F3","stats"," btop"}}) do
    local name="ambar-"..a[2]
    hl.window_rule({name=name,match={class="^"..name.."$"},workspace="special:"..name,
        float=true,center=true,size={"monitor_w * 0.76","monitor_h * 0.67"}})
    key(a[1],function()
        if hl.get_window("class:^"..name.."$") then
            hl.dispatch(d.workspace.toggle_special(name))
        else
            hl.exec_cmd("kitty --class "..name..a[3])
        end
    end)
end
for k,action in pairs({
    XF86AudioRaiseVolume="up",XF86AudioLowerVolume="down",XF86AudioMute="mute",
    XF86AudioMicMute="mic",XF86MonBrightnessUp="brighter",XF86MonBrightnessDown="darker",
    XF86AudioPlay="play",XF86AudioPause="play",XF86AudioPrev="prev-track",XF86AudioNext="next-track"
}) do
    hl.bind(k,d.exec_cmd(run..action),{locked=true,repeating=action=="up" or action=="down" or action=="brighter" or action=="darker"})
end
