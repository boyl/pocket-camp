-- F10 专用：关闭野外 HUD/角色输入，仅在自有菜单内纠正鼠标隐藏判定。
-- 不读取或写入玩法传感器；不修改手柄入口。
local M={}
function M.new(owns_menu,on_error)
    local t=assert(sdk.find_type_definition("snow.gui.GuiManager"),"GuiManager type missing")
    local function validate(signature,params,result,owner)
        local m=assert((owner or t):get_method(signature),"Missing UI method: "..signature)
        local actual=m:get_param_types()
        assert(not m:is_static() and #actual==#params and m:get_return_type():get_full_name()==result,
            "UI method signature changed: "..signature)
        for i,p in ipairs(params) do assert(actual[i]:get_full_name()==p,"UI parameter changed: "..signature) end
        return m
    end
    for _,n in ipairs({"isOpenHud","isOpenItemActionSlider"}) do validate(n.."()",{},"System.Boolean") end
    for _,n in ipairs({"openHud","closeHud","openItemActionSlider","closeItemActionSlider"}) do validate(n.."()",{},"System.Void") end
    local cursor_signature="setMouseCursorVisibleFlag(snow.gui.StmGuiMouseCursor.MouseAvaGUI, System.Boolean)"
    validate(cursor_signature,{"snow.gui.StmGuiMouseCursor.MouseAvaGUI","System.Boolean"},"System.Void")
    local quest=assert(sdk.find_type_definition("snow.gui.QuestUIManager"))
    local deactivate=validate("deactivate(snow.gui.QuestUIManager.SceneId)",{"snow.gui.QuestUIManager.SceneId"},"System.Void",quest)
    local cursor_type=assert(sdk.find_type_definition("snow.gui.StmGuiMouseCursor"),"Mouse cursor type missing")
    local gate=assert(cursor_type:get_method("isAllMouseGUIClosed()"),"Mouse GUI predicate missing")
    assert(not gate:is_static() and #gate:get_param_types()==0
        and gate:get_return_type():get_full_name()=="System.Boolean","Mouse GUI predicate signature changed")
    local session,failed
    local instance={}
    local function current_player()
        local pm=assert(sdk.get_managed_singleton("snow.player.PlayerManager"),"Player manager unavailable")
        return pm:call("findMasterPlayer()")
    end
    local function block_player()
        local player=current_player()
        if not player then return false end
        local enabled=player:get_field("_isInput")
        assert(type(enabled)=="boolean","Unexpected player input field")
        if enabled then player:call("setInput(System.Boolean)",false) end
        return true
    end
    local function fail(err)
        failed=tostring(err);on_error(failed)
    end
    -- 原生帐篷在 deactivate 前已重开角色输入。保持隔离至 finish，避免离开点击触发攻击。
    sdk.hook(deactivate,function(args)
        if session and not failed then
            local ok,err=pcall(function()
                if sdk.to_int64(args[2])~=session.quest or (sdk.to_int64(args[3]) & 0xffffffff)~=0 then return end
                if not owns_menu() then return end
                local gm=sdk.get_managed_singleton("snow.gui.GuiManager")
                if gm and gm:get_address()==session.gui then block_player() end
            end)
            if not ok then fail(err) end
        end
        return sdk.PreHookResult.CALL_ORIGINAL
    end,function(retval) return retval end)
    -- 只影响光标自己的判断，不修改全局开始菜单权限。原方法仍执行。
    -- Bool 仅取低字节；未持有自有 F10 菜单时完整透传。
    sdk.hook(gate,nil,function(retval)
        if failed or not session or (sdk.to_int64(retval) & 0xff)==0 then return retval end
        local ok,owned=pcall(owns_menu)
        if not ok then fail(owned);return retval end
        if owned then return sdk.to_ptr(0) end
        return retval
    end)
    local function enter_phase(arm_cursor)
        if failed or not session then return end
        local ok,err=pcall(function()
            if not owns_menu() then return end
            local gm=assert(sdk.get_managed_singleton("snow.gui.GuiManager"))
            assert(gm:get_address()==session.gui,"GUI context changed")
            -- 换武器重建会重新开启 HUD；在其原生更新前维持菜单隔离。
            if gm:call("isOpenHud()") then gm:call("closeHud()") end
            if gm:call("isOpenItemActionSlider()") then gm:call("closeItemActionSlider()") end
            if not block_player() then
                -- 实测原生重建存在无主角的短暂间隙，恢复后只重新开启一次光标。
                session.cursor_armed=false
                session.rebuild_started=session.rebuild_started or os.clock()
                assert(os.clock()-session.rebuild_started<10,"Player rebuild timed out")
                return
            end
            session.rebuild_started=nil
            if arm_cursor and not session.cursor_armed then
                local gm=assert(sdk.get_managed_singleton("snow.gui.GuiManager"))
                assert(gm:get_address()==session.gui,"GUI context changed")
                gm:call(cursor_signature,42,true)
                session.cursor_armed=true
            end
        end)
        if not ok then fail(err) end
    end
    -- 由原生道具栏/光标更新前调用，不能在帧回调线程修改 GUI。
    instance.maintain=enter_phase
    function instance.get_error() return failed end
    function instance.begin()
        assert(not failed,failed)
        assert(not session,"Previous field UI session still active")
        local gm=assert(sdk.get_managed_singleton("snow.gui.GuiManager"))
        local q=assert(sdk.get_managed_singleton("snow.gui.QuestUIManager"))
        session={gui=gm:get_address(),quest=q:get_address(),
            hud=gm:call("isOpenHud()"),slider=gm:call("isOpenItemActionSlider()")}
        session.input=assert(current_player(),"Player unavailable at menu entry"):get_field("_isInput")
        assert(type(session.input)=="boolean","Unexpected player input field")
        block_player()
        if session.hud then gm:call("closeHud()") end
        if session.slider then gm:call("closeItemActionSlider()") end
        assert(not gm:call("isOpenHud()") and not gm:call("isOpenItemActionSlider()"),"Field HUD did not close; camp not opened")
    end
    function instance.finish(restore)
        if not session then return end
        local gm=sdk.get_managed_singleton("snow.gui.GuiManager")
        local q=sdk.get_managed_singleton("snow.gui.QuestUIManager")
        if restore and gm and q and gm:get_address()==session.gui and q:get_address()==session.quest then
            -- 配装可能更换主角对象，恢复当前主角而不是保留旧的托管对象。
            assert(current_player(),"Player unavailable at menu exit"):call("setInput(System.Boolean)",session.input)
            if session.hud then gm:call("openHud()");session.hud=false end
            if session.slider then gm:call("openItemActionSlider()");session.slider=false end
        end
        session=nil
    end
    return instance
end
return M
