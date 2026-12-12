-- 唯一运行入口；无外部 require 或周期性磁盘扫描。
if _G.__PocketCampLoaded then return end
_G.__PocketCampLoaded=true
local status={version="1.0.1",phase="initializing"}
local controller,failure,keyboard_ui,slider_guard
local function persist()
    local ok,err=pcall(json.dump_file,"PocketCamp/status.json",status)
    if not ok then log.error("[Pocket Camp] Status write failed: "..tostring(err)) end
end
local function report(s)
    status.phase=s.phase;status.event=s.event;status.detail=s.detail
    status.calls=s.calls;status.completed=s.completed;status.cleanup_calls=s.cleanup_calls
    if s.event=="input_trigger" then status.last_input=s.detail end
    status.fast_closes=s.fast_closes
    status.pad_slider_skips=slider_guard and slider_guard.skipped or 0
    status.event_thread=thread.get_id()
    persist()
end
local function report_pad(s)
    -- 按键相位只用于输入判定，不逐帧写磁盘。
    if status.gamepad_available~=s.available or status.gamepad_error~=s.error then
        status.gamepad_available=s.available;status.gamepad_error=s.error;persist()
    end
end
local ok,err=pcall(function()
    local capture=Runtime.new()
    local ui_ok,field_ui=pcall(FieldUi.new,function() return controller and controller.owns_keyboard_menu() end,
        function(message) status.keyboard_error=message;persist();log.error("[Pocket Camp] "..message) end)
    if not ui_ok then
        local message=tostring(field_ui)
        status.keyboard_error=message;persist();log.error("[Pocket Camp] Keyboard UI disabled: "..message)
        field_ui={get_error=function() return message end,finish=function() end}
    end
    controller=Controller.new(capture,Gamepad.new(report_pad),report,field_ui,
        function() return slider_guard and slider_guard.ready end)
    keyboard_ui=field_ui
end)
if not ok then failure=tostring(err);status.phase="disabled";status.detail=failure;persist();log.error("[Pocket Camp] "..failure)
else log.info("[Pocket Camp] 1.0.1 loaded; F10 / tap L3") end
local function checked_tick(method)
    if failure or not controller then return end
    local tick_ok,tick_err=pcall(method)
    if not tick_ok then
        failure=tostring(tick_err);status.phase="disabled";status.detail=failure;persist()
        log.error("[Pocket Camp] "..failure)
    end
end
re.on_frame(function() if controller then checked_tick(controller.tick) end end)
if controller then
    local native_ok,native_result=pcall(NativeUi.new,
        function() checked_tick(controller.tick_keyboard) end,
        function(arm) keyboard_ui.maintain(arm) end,
        function() return not failure and controller.owns_keyboard_menu() end,
        function(message)
            status.keyboard_error=message
            keyboard_ui.get_error=function() return message end
            persist();log.error("[Pocket Camp] Native UI disabled: "..message)
        end,
        function() return controller.owns_pad_menu() end)
    if native_ok then
        slider_guard=native_result
    else
        local message=tostring(native_result)
        status.keyboard_error=message
        keyboard_ui.get_error=function() return message end
        persist();log.error("[Pocket Camp] Native UI unavailable: "..message)
    end
end
re.on_draw_ui(function()
    if imgui.tree_node("Pocket Camp") then
        imgui.text("Pocket Camp 1.0.1 | F10 / tap L3")
        imgui.text("State: "..status.phase)
        imgui.text("Close this overlay before using the shortcut.")
        imgui.text("Close the camp using its native Back / Leave command.")
        if status.detail then imgui.text(tostring(status.detail)) end
        if status.gamepad_error then imgui.text("Gamepad unavailable: "..status.gamepad_error) end
        imgui.tree_pop()
    end
end)
