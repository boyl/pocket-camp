"""真实阶段边界的有限模型：HUD、传感器借用恢复和 L3 隔离。"""
from pathlib import Path
from lupa.lua54 import LuaRuntime
import sys
root=Path(__file__).parents[1]
bundle=Path(sys.argv[1]) if len(sys.argv)>1 else root/'release-build/reframework/autorun/PocketCamp.lua'
prefix=bundle.read_text(encoding='utf-8').split('-- ENTRY\n')[0]
lua=LuaRuntime()
lua.execute('''
now=0;os.clock=function() return now end
fs={read=function() return '' end}
key=false;pad=false;scene=12;camp=false;progress=nil;qid=11;gmid=21
hud=true;slider=true;writes=0;report={};resets={};pre={};post={};sensor_writes=0;cursor_marks=0
reframework={is_key_down=function() return key end,is_drawing_ui=function() return false end}
re={on_pre_application_entry=function(n,f) pre[n]=f end,on_application_entry=function(n,f) post[n]=f end,
on_script_reset=function(f) resets[#resets+1]=f end}
local function method(n,params,ret)
 return {is_static=function() return false end,get_param_types=function()
 local out={};for _,v in ipairs(params) do out[#out+1]={get_full_name=function() return v end} end;return out end,
 get_return_type=function() return {get_full_name=function() return ret end} end}
end
methods={}
for _,n in ipairs({'isOpenHud','isOpenItemActionSlider','openHud','closeHud','openItemActionSlider','closeItemActionSlider'}) do
 methods[n..'()']=method(n,{},n:match('^is') and 'System.Boolean' or 'System.Void')
end
methods['isAllMouseGUIClosed()']=method('mouse_closed',{},'System.Boolean')
methods['deactivate(snow.gui.QuestUIManager.SceneId)']=method('deactivate',{'snow.gui.QuestUIManager.SceneId'},'System.Void')
methods['isCanOpenStartMenu(System.Boolean, System.Boolean)']=method('gate',{'System.Boolean','System.Boolean'},'System.Boolean')
methods['setMouseCursorVisibleFlag(snow.gui.StmGuiMouseCursor.MouseAvaGUI, System.Boolean)']=method('cursor',{'snow.gui.StmGuiMouseCursor.MouseAvaGUI','System.Boolean'},'System.Void')
gm={get_address=function() return gmid end,call=function(_,n,a,b)
 if n=='isOpenHud()' then return hud elseif n=='isOpenItemActionSlider()' then return slider end
 if n=='closeHud()' then hud=false elseif n=='openHud()' then hud=true
 elseif n=='closeItemActionSlider()' then slider=false elseif n=='openItemActionSlider()' then slider=true
 elseif n:match('^setMouseCursorVisibleFlag') then assert(a==42 and b);cursor_marks=cursor_marks+1
 else return false end;writes=writes+1
end}
function new_sensor(value)
 return {occupied=value,get_field=function(self,n) assert(n=='<IsAccessing>k__BackingField');return self.occupied end,
 set_field=function(self,n,v) assert(n=='<IsAccessing>k__BackingField');self.occupied=v;sensor_writes=sensor_writes+1 end}
end
sensor=new_sensor(false)
player={input=true,get_field=function(self,n) assert(n=='_isInput');return self.input end,
call=function(self,n,v) assert(n=='setInput(System.Boolean)');self.input=v end}
q={get_address=function() return qid end,get_field=function(_,n)
 if n=='_currentProgress' then return progress elseif n=='_currentSceneId' then return scene end
end,set_field=function(_,n,v) assert(n=='_currentProgress');progress=v end,
call=function(_,n,p) progress=p;scene=0;camp=true end}
sdk={find_type_definition=function(n)
 assert(n=='snow.gui.GuiManager' or n=='snow.gui.StmGuiMouseCursor' or n=='snow.gui.QuestUIManager');return {get_method=function(_,n) return methods[n] end}
end,PreHookResult={CALL_ORIGINAL=1},hook=function(m,prehook,posthook)
 if m==methods['deactivate(snow.gui.QuestUIManager.SceneId)'] then close_hook=prehook;return end
 assert(m==methods['isAllMouseGUIClosed()'],'Mouse support must not override global start-menu permission');gate=posthook end,to_int64=function(v) return v end,to_ptr=function(v) return v end,
get_managed_singleton=function(n)
 if n=='snow.gui.GuiManager' then return gm elseif n=='snow.gui.QuestUIManager' then return q
 elseif n=='snow.player.PlayerManager' then return {call=function() return player end}
 elseif n=='snow.access.ObjectAccessManager' then return {call=function(_,m,owner) assert(owner==1);return sensor end} end
end,create_instance=function() return {get_address=function() return 100 end,add_ref=function() end,release=function() end,set_field=function() end} end}
function capture() return {quest_status=2,quest_ui_present=true,quest_ui_state=2,scene_id=scene,additional_scene=12,
 camp_present=camp,camp_open=camp,player_type='snow.player.LongSword',action_flags={InTent={id=23,on=false}},motion_node='wait.main'} end
''')
lua.execute(prefix+'''
local controller
local ui=FieldUi and FieldUi.new(function() return controller and controller.owns_keyboard_menu() end,function(e) error(e) end)
controller=Controller.new(capture,{poll=function() local p=pad;pad=false;return p end},function(s) report=s end,ui)
local render_tick=controller.tick
controller.tick=function() render_tick();controller.tick_keyboard() end
function frame() now=now+0.2;controller.tick() end
function enter(use_pad)
 key=false;frame();pad=use_pad;key=not use_pad;frame();frame();assert(report.phase=='open')
end
function leave() scene=12;camp=false;frame();frame();assert(report.phase=='closed') end
enter(false)
assert(player.input==false,'Mouse menu click also reaches player attack input')
assert(not slider,'HUD item list reads null item data during loadout rebuild')
assert(not hud)
assert(next(pre)==nil,'Field UI must not modify GUI from application callbacks')
ui.maintain(false);assert(sensor_writes==0,'Mouse UI must not mutate gameplay sensor occupancy')
assert(gate and gate(1)==0,'F10 must retain native mouse GUI permission')
assert(gate(0x100)==0x100,'False bool with nonzero upper bits must pass unchanged')
ui.maintain(true);assert(cursor_marks==1)
ui.maintain(true);assert(cursor_marks==1,'Do not force cursor every frame')
assert(close_hook,'Missing camp close hook')
player.input=true -- 游戏在 deactivate 前自行重新启用角色输入
assert(close_hook({[2]=qid+1,[3]=0})==1)
assert(close_hook({[2]=qid,[3]=1})==1 and player.input)
assert(close_hook({[2]=qid,[3]=0})==1 and not player.input,'Leave click can reach player before UI restoration')
-- 退出先于 Controller tick 时，不再占用传感器。
scene=12;camp=false;local sw=sensor_writes;ui.maintain(true);assert(sensor_writes==sw);assert(gate(1)==1,'Exit before controller tick must release gate')
frame();frame();assert(hud and slider and report.phase=='closed' and player.input)
-- 手柄与任意原生菜单不进入新增路径。
local w=writes;sw=sensor_writes;enter(true);ui.maintain(true);assert(gate(1)==1,'L3 must not alter keyboard gate')
assert(close_hook({[2]=qid,[3]=0})==1 and player.input);leave()
assert(writes==w and sensor_writes==sw and hud and slider)
assert(player.input,'L3 must preserve existing input flow')
-- 换武器重建出的主角也须阻止按键穿透；退出恢复会话开始前的输入状态。
enter(false)
local old=player;player={input=true,get_field=old.get_field,call=old.call}
player=nil;hud=true;slider=true
ui.maintain(false)
assert(not hud and not slider,'Weapon rebuild reopened field HUD')
ui.maintain(true);assert(not ui.get_error(),'Transient rebuild gap disabled mouse support')
player={input=true,get_field=old.get_field,call=old.call}
ui.maintain(false);assert(not player.input)
local marks=cursor_marks;ui.maintain(true);assert(cursor_marks==marks+1,'Rebuilt player needs cursor restored once')
leave();assert(player.input)
player.input=false;enter(false);leave();assert(not player.input);player.input=true
for _,h in ipairs({false,true}) do for _,s in ipairs({false,true}) do
 hud=h;slider=s;enter(false);ui.maintain(true);leave();assert(hud==h and slider==s)
end end
-- 外部 Progress 与新任务不借用或恢复到别人的上下文。
hud=true;slider=true;enter(false);progress={get_address=function() return 999 end}
player.input=true;assert(close_hook({[2]=qid,[3]=0})==1 and player.input)
sw=sensor_writes;ui.maintain(true);assert(sensor_writes==sw);assert(gate(1)==1,'Foreign Progress must release gate')
qid=12;w=writes;frame();assert(writes==w)
scene=12;camp=false;progress=nil;hud=true;slider=true
enter(false);ui.maintain(true);for _,f in ipairs(resets) do f() end;assert(not sensor.occupied);leave()
''')
print('PASS: close click isolated; no gameplay sensor writes; mouse-only predicate scoped to F10; global start-menu permission unchanged; bool ABI; rebuild gap; HUD/input restoration; L3 and foreign context isolation')
