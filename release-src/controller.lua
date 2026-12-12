-- Pocket Camp：菜单交给游戏，补齐野外入口缺失的角色退出收尾。
local M={version="1.0.1"}
function M.can_open(s)
    if s.quest_status~=2 or not s.player_type or s.player_type=="snow.player.PlayerLobbyBase" then return false,"Not in active quest" end
    if not s.quest_ui_present or s.quest_ui_state~=2 then return false,"Quest UI not ready" end
    if s.scene_id~=12 or s.additional_scene~=12 or s.camp_present or s.camp_open then return false,"A facility is already active" end
    if s.reframework_ui_open then return false,"Close REFramework first" end
    if not s.action_flags or s.action_flags.InTent.on~=false or (s.motion_node or ""):match("^tent%.") then return false,"Player has not left tent state" end
    return true
end
function M.new(capture, gamepad, publish, field_ui, pad_guard_ready)
    local state={version=M.version,phase="armed",calls=0,cleanup_calls=0,completed=0,events={}}
    local down=false
    local keyboard_pending=false
    local last_sample=0
    local active_q,owned_progress,previous_progress=nil,nil,nil
    local function scene_id(q)
        local value=q:get_field("_currentSceneId")
        if value~=nil and type(value)~="number" then value=value:get_field("value__") end
        return value
    end
    local function record(kind,detail,s)
        state.event=kind;state.detail=detail
        publish(state)
    end
    local function release_context(restore)
        if not owned_progress then return end
        local current=sdk.get_managed_singleton("snow.gui.QuestUIManager")
        if state.keyboard and field_ui then
            local matches=false
            if current and current:get_address()==active_q then
                local actual=current:get_field("_currentProgress")
                matches=actual~=nil and actual:get_address()==owned_progress:get_address()
            end
            -- 初始化失败时 Progress 尚未接入，但已关闭的 HUD 仍需恢复。
            local before_activate=current and current:get_address()==active_q and scene_id(current)==12
                and current:get_field("_currentProgress")==previous_progress
            field_ui.finish(restore and (matches or before_activate))
        end
        if restore and current and current:get_address()==active_q then
            local actual=current:get_field("_currentProgress")
            if actual and actual:get_address()==owned_progress:get_address() then
                current:set_field("_currentProgress",previous_progress)
            end
        end
        -- add_ref 由 REFramework 绑定到 Lua 包装；失去最后一个 Lua 引用后自动归还。
        -- 旧运行时的显式 release 会留下旧缓存包装，后续 GC 可能误释放复用地址。
        owned_progress,previous_progress,active_q=nil,nil,nil
    end
    local function activate(keyboard)
        local s=capture()
        local valid,reason=M.can_open(s)
        if not valid then record("rejected",reason,s);return end
        if keyboard and field_ui and field_ui.get_error() then
            record("rejected","Keyboard UI unavailable: "..field_ui.get_error(),s);return
        end
        if not keyboard and pad_guard_ready and not pad_guard_ready() then
            record("rejected","L3 unavailable: field item slider hook not ready",s);return
        end
        local current=sdk.get_managed_singleton("snow.gui.QuestUIManager")
        local gm=sdk.get_managed_singleton("snow.gui.GuiManager")
        if not gm or gm:call("IsStartMenuAndSubmenuOpen()") or gm:call("isOpenTalkWindow()") or gm:call("isOpenItemBoxWindow()") then
            record("rejected","Close other menus first",s);return
        end
        active_q=current:get_address()
        previous_progress=current:get_field("_currentProgress")
        -- 仅作菜单完成信号，不注册场景传感器或调用依赖营地对象的构造函数。
        owned_progress=assert(sdk.create_instance("snow.access.Progress",true),"Progress allocation failed")
        owned_progress:add_ref()
        owned_progress:set_field("<Status>k__BackingField",2)
        state.before=s;state.phase="opening";state.started=os.clock();state.calls=state.calls+1
        state.keyboard=keyboard
        if keyboard and field_ui then field_ui.begin() end
        record("call_activate","Private Progress for current quest, SceneId.Camp=0",s)
        current:call("activate(snow.access.Progress, snow.gui.QuestUIManager.SceneId)",owned_progress,0)
    end
    local instance={}
    local function owns_camp()
        if not owned_progress or (state.phase~="opening" and state.phase~="open") then return false end
        local q=sdk.get_managed_singleton("snow.gui.QuestUIManager")
        if not q or q:get_address()~=active_q or scene_id(q)~=0 then return false end
        local progress=q:get_field("_currentProgress")
        return progress~=nil and progress:get_address()==owned_progress:get_address()
    end
    function instance.owns_keyboard_menu() return state.keyboard==true and owns_camp() end
    function instance.owns_pad_menu() return state.keyboard==false and owns_camp() end
    local function finish_player(s)
        local current=sdk.get_managed_singleton("snow.gui.QuestUIManager")
        assert(current and current:get_address()==active_q and s.quest_status==2,"Quest changed during exit")
        state.phase="restoring";state.restore_started=os.clock()
        record("native_menu_closed","Checking player cleanup",s)
        local pm=sdk.get_managed_singleton("snow.player.PlayerManager")
        local player=assert(pm and pm:call("findMasterPlayer()"),"Player missing during exit")
        -- 换武器会更换玩家对象，必须重新获取本地主角，不复用打开前对象。
        if s.action_flags.InTent.on then
            player:get_field("<PlBaseActionFlags>k__BackingField"):call("off(System.UInt32)",s.action_flags.InTent.id)
            state.cleanup_calls=state.cleanup_calls+1
        end
        if (s.motion_node or ""):match("^tent%.") then
            player:call("resetMotionFsm()")
            state.cleanup_calls=state.cleanup_calls+1
        end
        record("player_cleanup_requested",nil,s)
    end
    -- 关闭事件可能完全落在两次采样之间。只认本次 Progress 的原生完成信号。
    local function keyboard_finished()
        local current=sdk.get_managed_singleton("snow.gui.QuestUIManager")
        if not owned_progress or not current or current:get_address()~=active_q then return false end
        local actual=current:get_field("_currentProgress")
        if not actual or actual:get_address()~=owned_progress:get_address() then return false end
        local value=actual:get_field("<Status>k__BackingField")
        if value~=nil and type(value)~="number" then value=value:get_field("value__") end
        return value==3
    end
    local function update_session()
        if owned_progress then
            local current=sdk.get_managed_singleton("snow.gui.QuestUIManager")
            if not current or current:get_address()~=active_q then
                release_context(false);state.phase="armed"
                record("quest_context_ended","Released old quest context without writing into new quest")
            end
        end
        if state.phase~="opening" and state.phase~="open" and state.phase~="restoring" then return end
        if os.clock()-last_sample<0.1 then return end
        last_sample=os.clock()
        local ok,s=pcall(capture)
        if not ok then state.phase="error";record("error",tostring(s));return end
        local closed=not s.camp_present and s.scene_id==12 and s.additional_scene==12
        local fast_close=state.phase=="opening" and state.keyboard and closed and s.quest_status==2
            and s.player_type and keyboard_finished()
        if fast_close then
            state.fast_closes=(state.fast_closes or 0)+1
            state.phase="open"
        end
        if state.phase=="opening" then
            if s.scene_id==0 and s.camp_present and (s.camp_open or
                    (state.keyboard and s.additional_scene~=nil and s.additional_scene~=12 and instance.owns_keyboard_menu())) then
                state.phase="open";record("native_menu_open",nil,s)
            elseif os.clock()-state.started>10 then
                if state.keyboard then release_context(s.scene_id==12) end
                state.phase=(state.keyboard and closed and M.can_open(s)) and "armed" or "timeout"
                record("open_timeout","No automatic retry",s)
            end
        elseif state.phase=="open" and closed then
            local restored,err=pcall(finish_player,s)
            if not restored then state.phase="error";record("cleanup_error",tostring(err),s) end
        elseif state.phase=="restoring" and s.action_flags.InTent.on==false and not (s.motion_node or ""):match("^tent%.") then
            release_context(true)
            state.phase="closed";state.after=s
            state.completed=state.completed+1
            if state.before.position and s.position then
                local a,b=state.before.position,s.position
                state.distance=math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
            end
            record("player_exit_complete",nil,s)
        elseif state.phase=="restoring" and os.clock()-state.restore_started>5 then
            state.phase="error";record("cleanup_timeout","Player still in tent state; no automatic retry",s)
        end
    end
    -- 输入仍在原帧回调采样；键鼠请求只排队，不在渲染边界修改原生界面。
    function instance.request_keyboard_open()
        if state.phase=="armed" or state.phase=="closed" then
            local s=capture()
            local valid,reason=M.can_open(s)
            if valid then keyboard_pending=true
            else keyboard_pending=false;record("rejected",reason,s) end
        end
    end
    local function run_activation(keyboard)
        local ok,err=pcall(activate,keyboard)
        if not ok then
            local q=sdk.get_managed_singleton("snow.gui.QuestUIManager")
            if state.keyboard and q and scene_id(q)==12 then release_context(true) end
            state.phase="error";record("error",tostring(err))
        end
    end
    function instance.tick()
        -- GUI 不存在时原生 update 不会执行，旧请求不能留到下一任务。
        if keyboard_pending then
            local valid,reason=M.can_open(capture())
            if not valid then keyboard_pending=false;record("rejected",reason) end
        end
        local pressed=reframework:is_key_down(0x79)==true
        local edge=pressed and not down;down=pressed
        local ready=state.phase=="armed" or state.phase=="closed"
        local pad_edge=gamepad:poll(os.clock(),ready and not reframework:is_drawing_ui())
        if ready and pad_edge then
            keyboard_pending=false
            record("input_trigger","gamepad_L3_short_release")
            run_activation(false)
        elseif ready and edge then
            record("input_trigger","keyboard_F10")
            instance.request_keyboard_open()
        end
        if not state.keyboard then update_session() end
    end
    function instance.tick_keyboard()
        if keyboard_pending then
            keyboard_pending=false
            if state.phase=="armed" or state.phase=="closed" then run_activation(true) end
        end
        if state.keyboard then update_session() end
    end
    function instance.ui()
        imgui.text(M.version.." / F10 or tap L3 / "..state.phase)
        imgui.text("Use the native Back/Leave command to close.")
    end
    record("armed","Repeated opening enabled after player exit completes",capture())
    return instance
end
return M
