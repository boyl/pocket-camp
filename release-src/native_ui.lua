-- 键鼠新增操作跟随原生 GUI 工作线程；应用阶段和渲染回调只登记请求。
local M={}
function M.new(tick,maintain,owns_keyboard,on_error,owns_pad)
    local failed=false
    local guard={ready=false,skipped=0}
    local skip=sdk.PreHookResult.SKIP_ORIGINAL
    local function guarded(fn)
        if failed then return end
        local ok,err=pcall(fn)
        if not ok then failed=true;guard.ready=false;on_error(tostring(err)) end
    end
    local function method(type_name,signature)
        local t=assert(sdk.find_type_definition(type_name),type_name.." missing")
        local m=assert(t:get_method(signature),signature.." missing")
        assert(not m:is_static() and #m:get_param_types()==0
            and m:get_return_type():get_full_name()=="System.Void","Native GUI signature changed")
        return m
    end
    -- 所有签名先核对，再注册；未通过时不打开键鼠会话。
    local quest=method("snow.gui.QuestUIManager","update()")
    local slider=method("snow.gui.GuiHud_ItemActionSlider","lateUpdate()")
    local cursor=method("snow.gui.StmGuiMouseCursor","lateUpdate()")
    sdk.hook(quest,function(args)
        local storage=thread.get_hook_storage()
        storage.pocket_camp_quest=false
        guarded(function()
            local q=sdk.get_managed_singleton("snow.gui.QuestUIManager")
            storage.pocket_camp_quest=q~=nil and sdk.to_int64(args[2])==q:get_address()
        end)
        return sdk.PreHookResult.CALL_ORIGINAL
    end,function(retval)
        if thread.get_hook_storage().pocket_camp_quest then guarded(tick) end
        return retval
    end)
    local function before_update(m,type_name,arm)
        sdk.hook(m,function(args)
            local result=sdk.PreHookResult.CALL_ORIGINAL
            guarded(function()
                local pad=not arm and owns_pad()
                local keyboard=not pad and owns_keyboard()
                -- 注册返回不代表回调生效。首次见到真实道具栏后才接受 L3。
                if not keyboard and not pad and (arm or guard.ready) then return end
                local owner=sdk.to_managed_object(args[2])
                if not owner or owner:get_type_definition():get_full_name()~=type_name then return end
                if not arm and skip~=nil and skip~=sdk.PreHookResult.CALL_ORIGINAL then
                    guard.ready=true
                end
                if pad and guard.ready then
                    -- 整套换装可能暂时没有道具数据。仅冻结此帐篷内的野外道具栏，
                    -- 不依赖主角存在，也不触碰手柄输入、光标或 HUD 开关。
                    result=skip
                    guard.skipped=guard.skipped+1
                elseif keyboard then
                    maintain(arm)
                end
            end)
            return result
        end,function(retval) return retval end)
    end
    -- 换武器重建会重新打开道具栏，须在原生列表读取前关闭。
    before_update(slider,"snow.gui.GuiHud_ItemActionSlider",false)
    before_update(cursor,"snow.gui.StmGuiMouseCursor",true)
    return guard
end
return M
