"""会话收尾必须放弃 Lua 所有权；不能手动释放后留下可再次终结的旧包装。"""
from pathlib import Path
from lupa.lua54 import LuaRuntime
import sys
root=Path(__file__).parents[1]
source=Path(sys.argv[1]) if len(sys.argv)>1 else root/'release-src/controller.lua'
lua=LuaRuntime()
for module in ('gesture','gamepad','hotkeys'):
    lua.globals()[module.capitalize()]=lua.execute((root/'release-src'/(module+'.lua')).read_text(encoding='utf8'))
lua.globals().Controller=lua.execute(source.read_text(encoding='utf-8'))
lua.execute('''
local now,key,scene,camp=0,false,12,false
os.clock=function() return now end
reframework={is_key_down=function() return key end,is_drawing_ui=function() return false end}
fs={read=function() return '' end}
local progress,report
local allocated,collected=0,0
local q={get_address=function() return 1 end,get_field=function(_,n)
 if n=='_currentProgress' then return progress elseif n=='_currentSceneId' then return scene end end,
 set_field=function(_,n,v) progress=v end,call=function(_,n,p) progress=p;scene=0;camp=true end}
sdk={get_managed_singleton=function(n)
 if n=='snow.gui.QuestUIManager' then return q end
 if n=='snow.gui.GuiManager' then return {call=function() return false end} end
 return {call=function() return {} end}
end,create_instance=function()
 allocated=allocated+1;local id=allocated
 return setmetatable({get_address=function() return id end,add_ref=function() end,set_field=function() end,
 release=function() error('Explicit release leaves a finalizable cached wrapper on affected runtimes') end},
 {__gc=function() collected=collected+1 end})
end}
local c=Controller.new(function() return {quest_status=2,player_type='snow.player.LongSword',
 quest_ui_present=true,quest_ui_state=2,scene_id=scene,additional_scene=12,camp_present=camp,camp_open=camp,
 action_flags={InTent={id=23,on=false}},motion_node='wait.main'} end,
 {poll=function() return false end},function(s) report=s end)
local function frame() now=now+0.2;c.tick();c.tick_keyboard() end
for i=1,3 do
 key=false;frame();key=true;frame();frame()
 assert(report.phase=='open');collectgarbage('collect')
 assert(collected==i-1,'Live menu lost its Progress')
 scene=12;camp=false;frame();frame()
 assert(report.phase=='closed' and progress==nil)
 collectgarbage('collect');collectgarbage('collect')
 assert(collected==i,'Closed menu retained a Progress')
end
assert(allocated==collected)
''')
print('PASS: open menu retains Progress; closed menu collects exactly once; repeated sessions do not retain objects')
