local events, rules, bindings, animations = {}, {}, {}, {}
local workspace = {id=1, tiled_layout="master", special=false}
local window = {mapped=true, workspace=workspace, class="kitty"}
local function action(name)
    return function(params) return {name=name, params=params} end
end
local function ns()
    return setmetatable({}, {__index=function(_,name) return action(name) end})
end
local noop=function() end
local config={}
local env={}
hl={
    monitor=noop, env=function(k,v) env[k]=v end, curve=noop, gesture=noop, on=noop, exec_cmd=noop,
    layer_rule=function(rule) rules.layers=rule end,
    animation=function(anim) animations[anim.leaf]=anim end,
    config=function(c) config=c end,
    bind=function(key,callback) assert(not bindings[key],key) bindings[key]=callback end,
    workspace_rule=function(opts)
        workspace.tiled_layout=opts.layout
        return {set_enabled=noop}
    end,
    window_rule=function(rule) rules[rule.name]=rule end,
    get_active_workspace=function() return workspace end,
    get_active_window=function() return window end,
    dispatch=function(event) table.insert(events,event) end,
    dsp=setmetatable({window=ns(),workspace=ns()},{__index=function(_,name) return action(name) end}),
}
local load=dofile
dofile=function(path)
    if path:find("/colors.lua",1,true) then return {amber="rgb(ffffff)",ember="rgb(aaaaaa)",line="rgb(111111)"} end
    if path:find("/desktop.lua",1,true) then return {border=2,corners=15,windows="glide",spaces="slide",blur=true} end
    error("Unexpected file: "..path)
end
load("hyprland.lua")
dofile=load
assert(rules.layers.no_anim and rules.layers.match.namespace:find("ambar"))
assert(animations.windowsMove.speed==animations.windowsIn.speed)
assert(animations.windowsIn.speed==animations.fadeIn.speed)
assert(animations.windowsOut.speed==animations.fadeOut.speed)
assert(animations.workspaces.style=="slidefade 14%")
assert(bindings["SUPER + SHIFT + A"].params:find("ipc call ambar toggle 5",1,true))
assert(env.QT_QPA_PLATFORMTHEME=="kde")
assert(env.XDG_CONFIG_DIRS:find("/ambar/active/kde:",1,true))
assert(env.XDG_DATA_DIRS:find("/ambar/active/share:",1,true))
assert(env.KDE_COLOR_SCHEME_PATH:find("Ambar.colors",1,true))
for key,cmd in pairs({["ALT + I"]="audio-input",["ALT + O"]="audio-output",["ALT + M"]="mic",["ALT + V"]="voice",["ALT + SHIFT + V"]="voice-notes"}) do
    assert(bindings["SUPER + "..key].params:match(" (%S+)$")==cmd)
end
assert(config.general.layout=="master" and config.master.orientation=="left")
assert(config.master.new_status=="slave" and config.master.mfact==0.50)
assert(rules["ambar-tiled-terminals"].tile and rules["ambar-tiled-terminals"].match.modal==false)
assert(rules["ambar-shell"].float and rules["ambar-notes"].float and rules["ambar-stats"].float)
local function press(key) bindings["SUPER + "..key]() end
press("G")
assert(workspace.tiled_layout=="master")
press("Tab")
assert(workspace.tiled_layout=="dwindle")
press("SHIFT + Return")
assert(events[1].params=="togglesplit")
press("Tab")
assert(workspace.tiled_layout=="monocle")
events={}
window.floating=true
window.pinned=true
window.fullscreen=1
press("CTRL + T")
assert(workspace.tiled_layout=="master")
assert(#events==3 and events[1].name=="fullscreen" and events[2].name=="pin" and events[3].name=="float")
for _,e in ipairs(events) do assert(e.params.window==window and e.params.action==(e.name=="fullscreen" and "unset" or "disable")) end
events={}
window.floating=false
window.pinned=false
window.fullscreen=0
press("CTRL + T")
assert(#events==0)
press("SHIFT + Return")
press("N")
assert(events[1].params=="swapwithmaster master" and events[2].params=="mfact exact 0.50")
events={}
window.floating=true
workspace.special=true
press("CTRL + T")
assert(#events==0)
workspace.special=false
window.class="ambar-shell"
press("CTRL + T")
assert(#events==0)
print("Layout bindings OK")
