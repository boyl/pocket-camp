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
end,hook=function(m,prehook,posthook)
 if m==methods['deactivate(snow.gui.QuestUIManager.SceneId)'] then return end
 assert(m==methods['isAllMouseGUIClosed()'],'Mouse support must not override global start-menu permission');gate=posthook end,to_int64=function(v) return v end,to_ptr=function(v) return v end,
get_managed_singleton=function(n)
 if n=='snow.gui.GuiManager' then return gm elseif n=='snow.gui.QuestUIManager' then return q
 elseif n=='snow.player.PlayerManager' then return {call=function() return player end}
 elseif n=='snow.access.ObjectAccessManager' then return {call=function(_,m,owner) assert(owner==1);return sensor end} end
end,create_instance=function() return {get_address=function() return 100 end,add_ref=function() end,release=function() end,
 set_field=function(self,n,v) self[n]=v end,get_field=function(self,n) return self[n] end} end}
function capture() return {quest_status=2,quest_ui_present=true,quest_ui_state=2,scene_id=scene,additional_scene=12,
 camp_present=camp,camp_open=camp,player_type='snow.player.LongSword',action_flags={InTent={id=23,on=false}},motion_node='wait.main'} end
''')
lua.execute(prefix+'''
local controller
local ui=FieldUi and FieldUi.new(function() return controller and controller.owns_keyboard_menu() end,function(e) error(e) end)
controller=Controller.new(capture,{poll=function() local p=pad;pad=false;return p end},function(s) report=s end,ui)
key=true;controller.tick()
assert(writes==0 and scene==12 and player.input,'F10 performed native GUI writes in render callback')
controller.tick_keyboard();assert(scene==0 and not hud and not player.input)
now=now+0.2;controller.tick_keyboard()
assert(report.phase=='open')
scene=12;camp=false;now=now+0.2
controller.tick();assert(report.phase=='open' and not hud,'Render callback performed keyboard cleanup')
controller.tick_keyboard();assert(report.phase=='restoring')
now=now+0.2;controller.tick_keyboard()
assert(report.phase=='closed' and hud and slider and player.input)
-- 打开并返回发生在两次状态采样之间，原生 Progress 已完成。
for i=1,20 do
 key=false;controller.tick();key=true;controller.tick();controller.tick_keyboard()
 assert(report.phase=='opening' and camp and not player.input)
 progress:set_field('<Status>k__BackingField',3)
 scene=12;camp=false;now=now+0.11;controller.tick_keyboard()
 assert(report.phase=='restoring','Fast close between samples was lost')
 now=now+0.11;controller.tick_keyboard()
 assert(report.phase=='closed' and report.completed==i+1 and hud and slider and player.input and progress==nil)
end
-- 原生没有完成信号时，不计作成功。超时后必须由下一次按键重新发起。
key=false;controller.tick();key=true;controller.tick();controller.tick_keyboard()
scene=12;camp=false;now=now+0.2;controller.tick_keyboard()
assert(report.phase=='opening' and report.completed==21)
now=now+11;controller.tick_keyboard()
assert(report.phase=='armed' and report.event=='open_timeout' and report.completed==21 and hud and slider and player.input and progress==nil)
controller.tick();controller.tick_keyboard();assert(report.calls==22,'Timeout retried automatically')
key=false;controller.tick();key=true;controller.tick();scene=9
now=now+0.2;controller.tick_keyboard();assert(report.event=='rejected' and report.calls==22)
scene=12;key=false;controller.tick();pad=true
local before=writes;controller.tick()
assert(report.calls==23 and scene==0 and writes==before,'L3 was rerouted through keyboard UI')
''')
print('PASS: keyboard writes wait for update phase; render cleanup excluded; 20 rapid closes; safe timeout rearm; queued requests revalidated; L3 unchanged')
