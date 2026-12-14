-- 仅本面板使用随包字体。缺少字形时仍可用英文设置。
local M={}
local font
local zh=false
local function t(en,cn) if zh then return cn end;return en end
local modes={"Press","Tap","Hold"}
local chinese_modes={"按下即触发","短按松开","长按触发"}
local values={"press","tap","hold"}
local indices={press=1,tap=2,hold=3}
local phases={initializing="加载中",armed="就绪",opening="打开中",open="帐篷内",
    restoring="恢复中",closed="已退出",timeout="已超时",error="发生错误",disabled="不可用"}
local feedback={
    ["Saved"]={"Saved","已保存"},
    ["Cancelled"]={"Cancelled","已取消"},
    ["Timed out. Try again."]={"Timed out. Try again.","录制超时，请重试"},
    ["No controller input. Connect a controller and retry."]={"Connect a controller and retry.","请连接手柄后重试"},
    ["Controller changed. Try again."]={"Controller changed. Try again.","手柄已切换，请重试"},
    ["Up to four keys. Try again."]={"Use up to 4 keys.","最多同时按四个键"},
    ["Hold the keys together. Try again."]={"Press all keys together.","请同时按住组合键"},
    ["Not in active quest"]={"Enter a quest first.","请先进入任务"},
    ["Quest UI not ready"]={"Wait for the quest HUD.","请等待任务界面就绪"},
    ["A facility is already active"]={"Close other menus first.","请先关闭其他菜单"},
    ["Close REFramework first"]={"Close the overlay first.","请先关闭框架面板"},
    ["Player has not left tent state"]={"Wait for the hunter to stand.","请等待角色起身"},
    ["Controller unavailable: field item slider hook not ready"]={"Wait for the item bar.","请等待道具栏就绪"},
    ["Close other menus first"]={"Close other menus first.","请先关闭其他菜单"}
}
local function message(key)
    local pair=feedback[key]
    if pair then imgui.text(t(pair[1],pair[2])) end
end
local function display(keys)
    if not zh then return keys end
    return (keys:gsub("Mouse 1","鼠标左键"):gsub("Mouse 2","鼠标右键"):gsub("Mouse 3","鼠标中键")
        :gsub("D%-pad Up","十字键上"):gsub("D%-pad Down","十字键下")
        :gsub("D%-pad Left","十字键左"):gsub("D%-pad Right","十字键右"))
end
local function show_keys(keys)
    local line=""
    for key in (display(keys).." + "):gmatch("(.-) %+ ") do
        local trial=line=="" and key or line.." + "..key
        if #trial>27 then imgui.text(line.." +");line=key else line=trial end
    end
    imgui.text(line)
end
local function section(h,kind,title)
    imgui.separator()
    local b=h.config[kind]
    local id="##"..kind
    local changed,on=imgui.checkbox(title..id,b.enabled)
    if changed then h.set(kind,"enabled",on) end
    if b.enabled then
        imgui.same_line()
        if imgui.button(t("Rebind","重新绑定")..id) then h.start(kind);return end
    end
    show_keys(h.label(kind))
    if not b.enabled then return end
    if kind=="pad" then
        local missing=h.missing_button()
        if missing then imgui.text(t("Unavailable - ","不可用按键  ")..display(missing)) end
    end
    local selected,i=imgui.combo(t("Trigger","触发")..id,indices[b.mode],zh and chinese_modes or modes)
    if selected then h.set(kind,"mode",values[i]) end
    if b.mode~="press" then
        local moved,seconds=imgui.slider_float(t("Duration","时长")..id,b.ticks/10,0.1,3.0,t("%.1f s","%.1f 秒"))
        if moved then
            local ticks=math.max(1,math.min(30,math.floor(seconds*10+0.5)))
            if ticks~=b.ticks then h.set(kind,"ticks",ticks) end
        end
        if b.mode=="tap" then imgui.text(t("Release before the limit.","到时前松开触发"))
        else imgui.text(t("Hold all keys until the limit.","按住全部按键，到时触发")) end
    end
end
local function panel(h,status,can_translate)
    local r=h and h.recording
    if not r and h then
        if can_translate then
            if imgui.button(t("简体中文","English")) then h.language(t("zh","en")) end
            imgui.same_line()
        end
        imgui.text(t("Pocket Camp ","随身营地 ")..status.version)
        if not can_translate and h.config.language=="zh" then imgui.text("Install PocketCamp-SC.otf") end
    end
    if r then
        local now=os.clock()
        imgui.text(r.kind=="pad" and t("Controller","手柄") or t("Keyboard / Mouse","键盘与鼠标"))
        imgui.text(t("Hold 1 to 4 keys together.","同时按住一至四个键"))
        imgui.text(t("Release all to save.","全部松开后保存"))
        if r.kind=="keyboard" then imgui.text(t("Esc cancels. Insert is reserved.","Esc 取消，Insert 为保留键")) end
        if r.preview then show_keys(r.preview)
        else imgui.text(r.ready and t("Listening...","等待输入…") or t("Release all keys first.","请先松开所有按键")) end
        imgui.text(t("Time left  %.0f s","剩余 %.0f 秒"):format(math.max(0,r.deadline-now)))
        if imgui.button(t("Cancel","取消")) then h.cancel() else h.listen(now) end
        return
    end
    imgui.text(t("State  ","状态  ")..(zh and phases[status.phase] or status.phase))
    if status.event=="rejected" then message(status.detail) end
    if status.keyboard_error then imgui.text(t("Keyboard menu unavailable.","键鼠菜单不可用")) end
    if status.gamepad_error then imgui.text(t("Controller unavailable.","手柄不可用")) end
    if not h or status.phase=="disabled" or status.phase=="error" or status.phase=="timeout" then
        imgui.text(t("Check PocketCamp/status.json","请检查 PocketCamp/status.json"))
        if not h then return end
    end
    imgui.text(t("Close this panel before use.","使用快捷键前请关闭面板"))
    if not h.invalid then
        section(h,"keyboard",t("Keyboard / Mouse","键盘与鼠标"))
        section(h,"pad",t("Controller","手柄"))
    end
    imgui.separator()
    if imgui.button(t("Restore defaults","恢复默认按键")) then h.reset() end
    if h.error then
        if h.invalid then
            imgui.text(t("Invalid hotkeys.json","无法读取 hotkeys.json"))
            imgui.text(t("Repair and reload or reset.","修复后重载或恢复默认按键"))
        else
            imgui.text(t("Changes not saved to disk.","设置仅临时生效，未写入文件"))
            if imgui.button(t("Retry save","重新保存")) then h.flush() end
        end
    elseif h.dirty then imgui.text(t("Saving...","保存中…"))
    elseif h.message then message(h.message) end
    if not h.config.keyboard.enabled and not h.config.pad.enabled then imgui.text(t("Both shortcuts disabled.","两种快捷键均已停用")) end
end
function M.draw(h,status)
    if not font and imgui.load_font then
        local ok,id=pcall(imgui.load_font,"PocketCamp-SC.otf",17,
            {0x20,0x7e,0x2000,0x206f,0x3000,0x303f,0x4e00,0x9fff,0xff00,0xffef,0})
        font=ok and id or nil
    end
    local available=false
    if font then
        imgui.push_font(font)
        available=imgui.calc_text_size("中文").x>imgui.calc_text_size("??").x*1.2
        if not available then imgui.pop_font() end
    end
    zh=available and h and h.config.language=="zh"
    local ok,err=pcall(panel,h,status,available)
    if available then imgui.pop_font() end
    if not ok then error(err) end
end
return M
