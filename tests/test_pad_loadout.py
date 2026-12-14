"""对单文件实跑 L3 短按识别及两次开闭，模拟第二次换装时的道具栏空窗。"""
from pathlib import Path
import sys

from lupa.lua54 import LuaRuntime


root = Path(__file__).resolve().parents[1]
bundle = Path(sys.argv[1]) if len(sys.argv) > 1 else root / 'release-build/reframework/autorun/PocketCamp.lua'
fixture = r'''
local now, pushed, calls, mutations = 0, false, 0, 0
local opening_result
local camp, player, scene, progress, qid, slider_open = nil, nil, 12, nil, 11, true
local hooks, frames, storage = {}, {}, {}
local slider_type = 'snow.gui.GuiHud_ItemActionSlider'
local quest_type = 'snow.gui.QuestUIManager'
local function object(name, id)
    return {get_address=function() return id end,
        get_type_definition=function() return {get_full_name=function() return name end} end}
end
local slider = object(slider_type, 301)
local unrelated = object(slider_type..'Other', 302)
local cursor = object('snow.gui.StmGuiMouseCursor', 303)
local objects = {[301]=slider, [302]=unrelated, [303]=cursor}
local q = {get_address=function() return qid end}
function q:get_field(name)
    if name=='_state' then return 2 end
    if name=='_currentSceneId' then return scene end
    if name=='_AdditionalSceneId' then return camp and camp.child or 12 end
    if name=='_currentProgress' then return progress end
end
function q:set_field(name, value)
    assert(name=='_currentProgress')
    progress=value
end
function q:call(method, p, target)
    assert(method=='activate(snow.access.Progress, snow.gui.QuestUIManager.SceneId)')
    assert(progress==nil and target==0)
    calls=calls+1
    scene,progress=target,p
    camp={child=12, call=function(self,n) assert(n=='isOpenCamp()'); return self.child==12 end}
    -- 已切至 Camp 场景，但下一次采样还没将 opening 改成 open。
    local h=hooks[slider_type..'.lateUpdate()']
    opening_result=h.pre({[2]=301})
    if h.post then h.post(0) end
end
local function hunter(kind, in_tent)
    local p=object('snow.player.'..kind, 501)
    local node=in_tent and 'tent.sit' or 'wait.main'
    local flags={call=function(_,m,id)
        assert(id==23)
        if m=='isOn(System.UInt32)' then return in_tent end
        assert(m=='off(System.UInt32)'); in_tent=false
    end}
    function p:get_field(n)
        if n=='<PlBaseActionFlags>k__BackingField' then return flags end
        if n=='_RefMotionFsm2' then return {call=function() return node end} end
        if n=='_isInput' then return true end
    end
    function p:call(m)
        if m=='resetMotionFsm()' then node='wait.main' else mutations=mutations+1 end
    end
    return p
end
local gm=object('snow.gui.GuiManager',20)
function gm:call(m)
    if m=='isOpenItemActionSlider()' then return slider_open end
    if m=='isOpenHud()' then return true end
    if m=='IsStartMenuAndSubmenuOpen()' or m=='isOpenTalkWindow()' or m=='isOpenItemBoxWindow()' then return false end
    mutations=mutations+1
end
local pad=object('via.hid.GamePadDevice',80)
function pad:call(method, button)
    assert(method=='isDown(via.hid.GamePadButton)')
    return (button==1 or (custom and button==16)) and pushed
end
local values={LTrigTop=16,LStickPush=1,RStickPush=2,InTent=23}
local function method(owner, name)
    local params={}
    if name:match('^deactivate%(') then params={quest_type..'.SceneId'} end
    if name:match('^setMouseCursorVisibleFlag%(') then params={'snow.gui.StmGuiMouseCursor.MouseAvaGUI','System.Boolean'} end
    local function typename(n) return {get_full_name=function() return n end} end
    return {key=owner..'.'..name,is_static=function() return false end,
        get_return_type=function() return typename(name:match('^is') and 'System.Boolean' or 'System.Void') end,
        get_param_types=function() local t={};for i,v in ipairs(params) do t[i]=typename(v) end;return t end}
end
local managers={[quest_type]=q,['snow.gui.GuiManager']=gm,
    ['snow.QuestManager']={get_field=function() return 2 end},
    ['snow.player.PlayerManager']={call=function() return player end}}
local call,skip={},{}
sdk={PreHookResult={CALL_ORIGINAL=call,SKIP_ORIGINAL=skip},
    get_managed_singleton=function(n) return managers[n] end,
    get_native_singleton=function(n) assert(n=='via.hid.GamePad'); return pad end,
    call_native_func=function(_,_,n) assert(n=='get_LastInputDevice()'); return pad end,
    find_type_definition=function(n)
        return {get_method=function(_,m) return method(n,m) end,get_field=function(_,f)
            return {get_data=function() if f=='_Instance' then return camp end; return values[f] end}
        end}
    end,
    create_instance=function(n,raw)
        assert(n=='snow.access.Progress' and raw)
        local p=object(n, 100+calls)
        function p:add_ref() end
        function p:set_field(k,v) self[k]=v end
        function p:get_field(k) return self[k] end
        return p
    end,
    hook=function(m,pre,post) hooks[m.key]={pre=pre,post=post} end,
    to_int64=function(v) return v end,to_ptr=function(v) return v end,
    to_managed_object=function(id) return objects[id] end}
thread={get_id=function() return 7 end,get_hook_storage=function() return storage end}
fs={read=function() return custom and 'configured' or '' end}
json={dump_file=function(_,s) status=s end,load_string=function()
    return {version=1,keyboard={enabled=true,keys={'Ctrl','K'},ticks=4,mode='press'},
        pad={enabled=true,keys={'LTrigTop','LStickPush'},ticks=1,mode='hold'}}
end}
log={info=function() end,error=function(e) error(e) end}
reframework={is_key_down=function(_,key)
    return custom and pushed and simultaneous and (key==17 or key==75)
end,is_drawing_ui=function() return false end}
re={on_script_reset=function() end,on_frame=function(f) frames[#frames+1]=f end,on_draw_ui=function() end}
os.clock=function() return now end
player=hunter('DualBlades',false)
local function frame(l3)
    now=now+0.15; pushed=l3==true
    for _,f in ipairs(frames) do f() end
    local update=hooks[quest_type..'.update()']
    assert(update.pre({[2]=qid})==call)
    update.post(0)
end
local function check_slider(expected, why, id)
    local h=hooks[slider_type..'.lateUpdate()']
    assert(h.pre({[2]=id or 301})==expected,why)
    if h.post then h.post(0) end
end
local function check_cursor()
    local h=hooks['snow.gui.StmGuiMouseCursor.lateUpdate()']
    assert(h.pre({[2]=303})==call)
    if h.post then h.post(0) end
    assert(hooks['snow.gui.StmGuiMouseCursor.isAllMouseGUIClosed()'].post(1)==1)
end
function run_pad_loadout()
    assert(status.gamepad_available and #frames==1)
    -- 框架可能只在日志中报告注册失败。没看见正确类型的更新前，不能承接 L3。
    check_slider(call,'Unrelated callback blocked before L3',302)
    frame(false); frame(true); if custom then frame(true) end; frame(false)
    assert(status.event=='rejected' and calls==0 and not progress and mutations==0,
        'L3 allowed before the field slider hook actually ran')
    check_slider(call,'Field slider blocked before first L3')
    for i=1,2 do
        frame(false);frame(true);assert(calls==i-1,'L3 fired before release')
        if custom then
            simultaneous=true;frame(true);simultaneous=false
            assert(calls==i,'Controller hold did not fire at threshold')
        end
        frame(false);frame(false)
        assert(status.last_input==(custom and 'pad LB + L3 hold' or 'gamepad_L3_short_release') and status.phase=='open' and calls==i)
        check_cursor()
        if i==2 then
            -- 进入猎人个人组合，角色已移除而野外道具栏仍处于打开状态。
            camp.child=1;player=nil;frame(false)
            assert(status.phase=='open' and slider_open)
            check_slider(skip,'L3 rebuild allowed native item slider read with no hunter')
            assert(opening_result==skip,'L3 opening exposed the field slider')
            check_slider(call,'Unrelated lateUpdate suppressed',302)
            local owned=progress
            progress=object('snow.access.Progress',999)
            check_slider(call,'Foreign Progress suppressed')
            progress=owned;qid=22
            check_slider(call,'Other quest suppressed')
            qid=11;scene=1
            check_slider(call,'Other facility suppressed')
            scene=0;player=hunter('LongSword',true);frame(false)
            check_slider(skip,'New hunter exposed before camp exit')
            check_cursor()
        end
        local close=hooks[quest_type..'.deactivate(snow.gui.QuestUIManager.SceneId)']
        assert(close.pre({[2]=qid,[3]=0})==call)
        scene=12;camp=nil
        check_slider(call,'Slider still blocked after native close')
        frame(false);frame(false)
        assert(status.phase=='closed' and status.completed==i and progress==nil)
        assert(mutations==0,'L3 changed mouse, HUD or player input')
        check_slider(call,'Field slider not restored')
    end
    assert(status.cleanup_calls==2,'Replacement hunter not cleaned up exactly once')
    assert(status.pad_slider_skips==4,'Unexpected field slider skip count')
    scene=0;progress=object('snow.access.Progress',1000)
    camp={child=12,call=function() return true end}
    check_slider(call,'Normal tent entry suppressed')
    check_cursor()
    assert(mutations==0)
end
'''
for custom in (False, True):
    lua = LuaRuntime()
    lua.globals().custom=custom
    lua.execute(fixture)
    lua.execute(bundle.read_text(encoding='utf-8'))
    lua.globals().run_pad_loadout()
print('PASS: L3 and LB + L3 hold, simultaneous priority, real poll, slider isolation during hunter rebuild, native controls restored')
