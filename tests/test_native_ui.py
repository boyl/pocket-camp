"""原生 GUI 回调契约；不把模拟成功当作游戏稳定性结论。"""
from pathlib import Path
from lupa.lua54 import LuaRuntime
root=Path(__file__).parents[1]
path=root/'release-src/native_ui.lua'
assert path.exists(), 'Keyboard UI still runs through application callbacks instead of native GUI update'
lua=LuaRuntime()
lua.execute('''
hooks={};storage={};ticks=0;maintains={};failures={};active=false;pad=false
thread={get_hook_storage=function() return storage end}
re={on_pre_application_entry=function() error('No application callback writes') end}
q={get_address=function() return 101 end}
objects={
 [101]={get_type_definition=function() return {get_full_name=function() return 'snow.gui.QuestUIManager' end} end},
 [102]={get_type_definition=function() return {get_full_name=function() return 'snow.gui.QuestUIManager' end} end},
 [201]={get_type_definition=function() return {get_full_name=function() return 'snow.gui.GuiHud_ItemActionSlider' end} end},
 [301]={get_type_definition=function() return {get_full_name=function() return 'snow.gui.StmGuiMouseCursor' end} end},
 [999]={get_type_definition=function() return {get_full_name=function() return 'Unrelated' end} end}}
sdk={PreHookResult={CALL_ORIGINAL=1,SKIP_ORIGINAL=2},to_int64=function(v) return v end,
 to_managed_object=function(v) return objects[v] end,
 get_managed_singleton=function(n) assert(n=='snow.gui.QuestUIManager');return q end,
 find_type_definition=function(n) return {get_method=function(_,signature)
  return {key=n..'.'..signature,is_static=function() return false end,get_param_types=function() return {} end,
   get_return_type=function() return {get_full_name=function() return 'System.Void' end} end}
 end} end,
 hook=function(m,pre,post) hooks[m.key]={pre=pre,post=post} end}
''')
module=lua.execute(path.read_text(encoding='utf-8'))
lua.globals().NativeUi=module
lua.execute('''
local function install()
 return NativeUi.new(function() ticks=ticks+1 end,function(arm) maintains[#maintains+1]=arm and 'cursor' or 'hud' end,
 function() return active end,function(e) failures[#failures+1]=e end,function() return pad end)
end
local guard=install()
local qhook=hooks['snow.gui.QuestUIManager.update()']
local slider=hooks['snow.gui.GuiHud_ItemActionSlider.lateUpdate()']
local cursor=hooks['snow.gui.StmGuiMouseCursor.lateUpdate()']
assert(qhook and slider and cursor)
local ret={original=true}
assert(qhook.pre({[2]=102})==1);assert(qhook.post(ret)==ret and ticks==0)
assert(qhook.pre({[2]=101})==1);assert(ticks==0);assert(qhook.post(ret)==ret and ticks==1)
assert(guard and not guard.ready,'L3 allowed without a live field slider hook')
assert(slider.pre({[2]=999})==1 and not guard.ready)
slider.pre({[2]=201});cursor.pre({[2]=301});assert(#maintains==0,'Inactive/controller path touched mouse UI')
assert(guard.ready and guard.skipped==0)
pad=true
assert(slider.pre({[2]=201})==2 and guard.skipped==1)
assert(slider.pre({[2]=999})==1 and cursor.pre({[2]=301})==1)
assert(#maintains==0 and guard.skipped==1)
pad=false
active=true
slider.pre({[2]=999});cursor.pre({[2]=999});assert(#maintains==0,'Unrelated object modified')
assert(slider.pre({[2]=201})==1);assert(maintains[1]=='hud')
assert(cursor.pre({[2]=301})==1);assert(maintains[2]=='cursor')
assert(slider.post(ret)==ret and cursor.post(ret)==ret)
assert(#failures==0)
sdk.PreHookResult.SKIP_ORIGINAL=nil
local unsupported=install()
local unsupported_hook=hooks['snow.gui.GuiHud_ItemActionSlider.lateUpdate()']
assert(unsupported_hook.pre({[2]=201})==1 and not unsupported.ready and maintains[3]=='hud',
 'A missing skip contract must block L3 while preserving the F10 path')
sdk.PreHookResult.SKIP_ORIGINAL=2
active=false;pad=true
sdk.to_managed_object=function() error('unavailable owner') end
assert(slider.pre({[2]=201})==1 and not guard.ready and #failures==1,'Hook error was not reported')
''')
print('PASS: native update scheduling, exact owner filtering, return preservation, inactive/controller isolation')
