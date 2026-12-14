-- 运行时配置与录制。只在启动、用户修改和保存校验时读取文件。
local M={}
local path="PocketCamp/hotkeys.json"
local vk,keyboard_order,pad_labels={},{},{}
local function add(code,name)
    vk[name]=code;keyboard_order[#keyboard_order+1]=name
end
add(17,"Ctrl");add(16,"Shift");add(18,"Alt")
for i=65,90 do add(i,string.char(i)) end
for i=48,57 do add(i,string.char(i)) end
for i=1,24 do add(111+i,"F"..i) end
for i=0,9 do add(96+i,"Num "..i) end
for _,entry in ipairs({
    {8,"Backspace"},{9,"Tab"},{13,"Enter"},{19,"Pause"},{20,"Caps Lock"},{32,"Space"},
    {33,"Page Up"},{34,"Page Down"},{35,"End"},{36,"Home"},{37,"Left"},{38,"Up"},{39,"Right"},{40,"Down"},
    {46,"Delete"},{106,"Num *"},{107,"Num +"},{109,"Num -"},{110,"Num ."},{111,"Num /"},
    {186,";"},{187,"="},{188,","},{189,"-"},{190,"."},{191,"/"},{192,"Grave"},{219,"["},{220,"Backslash"},{221,"]"},{222,"Quote"},
    {1,"Mouse 1"},{2,"Mouse 2"},{4,"Mouse 3"}
}) do add(entry[1],entry[2]) end
for _,item in ipairs(Gamepad.names) do pad_labels[item[1]]=item[2] end

local function defaults()
    return {version=1,language="en",
        keyboard={enabled=true,keys={"F10"},mode="press",ticks=4},
        pad={enabled=true,keys={"LStickPush"},mode="tap",ticks=4}}
end
local function valid(c)
    if type(c)~="table" or c.version~=1 then return false end
    if c.language~=nil and c.language~="zh" and c.language~="en" then return false end
    for _,kind in ipairs({"keyboard","pad"}) do
        local b=c[kind]
        if type(b)~="table" or type(b.enabled)~="boolean" or
            (b.mode~="press" and b.mode~="tap" and b.mode~="hold") or
            type(b.ticks)~="number" or b.ticks%1~=0 or b.ticks<1 or b.ticks>30 or
            type(b.keys)~="table" or #b.keys<1 or #b.keys>4 then return false end
        local known=kind=="pad" and pad_labels or vk
        local seen={}
        for i,name in pairs(b.keys) do
            if type(i)~="number" or i%1~=0 or i<1 or i>#b.keys or not known[name] or seen[name] then return false end
            seen[name]=true
        end
        for i=1,#b.keys do if not b.keys[i] then return false end end
    end
    return true
end
local function label(kind,keys)
    if kind=="keyboard" then return table.concat(keys," + ") end
    local names={}
    for i,k in ipairs(keys) do names[i]=pad_labels[k] end
    return table.concat(names," + ")
end
local function load_config()
    local raw=fs.read(path)
    if raw=="" then return nil end
    local data=json.load_string(raw)
    assert(valid(data),"Invalid hotkeys.json")
    data.language=data.language or "en"
    return data
end
local function save(c)
    assert(json.dump_file(path,c))
    local saved=assert(load_config())
    assert(saved.language==c.language)
    for _,kind in ipairs({"keyboard","pad"}) do
        local a,b=c[kind],saved[kind]
        assert(a.enabled==b.enabled and a.mode==b.mode and a.ticks==b.ticks and
            table.concat(a.keys,"|")==table.concat(b.keys,"|"))
    end
end
local function read_keys()
    local held={}
    for _,name in ipairs(keyboard_order) do
        if reframework:is_key_down(vk[name]) then held[#held+1]=name end
    end
    return "keyboard",held
end
function M.new(pad)
    local ok,config=pcall(load_config)
    local h={config=ok and config or defaults(),dirty=false}
    if not ok then
        h.error="Cannot load hotkeys.json. Using defaults."
        h.invalid=true
    end
    local keyboard=ok and config and Gesture.new() or Gesture.new("keyboard")
    local due
    function h.label(kind) return label(kind,h.config[kind].keys) end
    function h.missing_button()
        for _,key in ipairs(h.config.pad.keys) do
            if not pad.buttons[key] then return pad_labels[key] end
        end
    end
    function h.flush()
        if not h.dirty then return end
        due=nil
        if pcall(save,h.config) then
            h.dirty=false;h.error=nil;h.message="Saved"
        else
            h.error="Save failed. Changes are in memory only."
        end
    end
    local function changed()
        keyboard=Gesture.new();pad.reset()
        h.error=nil;h.invalid=nil;h.message=nil
        h.dirty=true;due=os.clock()+0.35
    end
    function h.reset()
        local language=h.config.language
        h.recording=nil;h.config=defaults();h.config.language=language;changed()
    end
    function h.language(language)
        assert(language=="zh" or language=="en")
        h.config.language=language
        if not h.invalid then changed() end
    end
    function h.set(kind,key,value)
        h.config[kind][key]=value
        assert(valid(h.config),"Invalid binding")
        changed()
    end
    function h.start(kind)
        h.recording={kind=kind,deadline=os.clock()+10}
        h.message=nil
    end
    function h.cancel(reason)
        h.recording=nil;h.message=reason or "Cancelled"
    end
    function h.listen(now)
        local r=h.recording
        if not r then return end
        r.skipped=false
        if reframework:is_key_down(27) then return h.cancel() end
        if now>=r.deadline then return h.cancel("Timed out. Try again.") end
        local id,keys
        if r.kind=="keyboard" then id,keys=read_keys() else id,keys=pad.listen() end
        if not id then return h.cancel("No controller input. Connect a controller and retry.") end
        if r.device and r.device~=id then return h.cancel("Controller changed. Try again.") end
        r.device=id
        if not r.ready then
            r.ready=#keys==0
            return
        end
        if #keys>4 then return h.cancel("Up to four keys. Try again.") end
        if #keys==0 then
            if r.held then
                h.recording=nil
                h.set(r.kind,"keys",r.held)
            end
            return
        end
        if r.held then
            -- 只允许逐渐加键，再逐渐松键，避免把先后两次按压拼成组合。
            local smaller,larger=r.last,keys
            if #keys<#r.last then r.releasing=true;smaller,larger=keys,r.last
            elseif r.releasing and #keys>#r.last then return h.cancel("Hold the keys together. Try again.") end
            for _,name in ipairs(smaller) do
                local found=false
                for _,other in ipairs(larger) do if name==other then found=true;break end end
                if not found then return h.cancel("Hold the keys together. Try again.") end
            end
        end
        r.last=keys
        if not r.releasing then r.held=keys;r.preview=label(r.kind,keys) end
    end
    function h.poll(now,ready)
        local overlay=reframework:is_drawing_ui()
        if h.recording then
            -- Script Generated UI 整体折叠时框架会停止发送绘制回调。
            if not overlay or h.recording.skipped then h.cancel()
            elseif now>=h.recording.deadline then h.cancel("Timed out. Try again.")
            else h.recording.skipped=true end
        end
        if due and (not overlay or now>=due) then h.flush() end
        local enabled=ready and not overlay
        local b=h.config.keyboard
        local count=0
        if b.enabled then
            for _,name in ipairs(b.keys) do
                if reframework:is_key_down(vk[name]) then count=count+1 end
            end
        end
        local key=keyboard(now,"keyboard",count,false,enabled and b.enabled,b)
        local button=pad:poll(now,enabled,h.config.pad)
        return button,key
    end
    function h.describe(kind)
        local b=h.config[kind]
        if kind=="keyboard" and h.label(kind)=="F10" and b.mode=="press" then return "keyboard_F10" end
        if kind=="pad" and #b.keys==1 and b.keys[1]=="LStickPush" and b.mode=="tap" then return "gamepad_L3_short_release" end
        return kind.." "..h.label(kind).." "..b.mode
    end
    return h
end
return M
