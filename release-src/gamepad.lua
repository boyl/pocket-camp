-- 仅查询游戏实际提供的数字按键。名称用于配置，枚举值只在本次加载有效。
local M={}
M.names={
    {"LTrigTop","LB"},{"RTrigTop","RB"},{"LTrigBottom","LT"},{"RTrigBottom","RT"},
    {"LStickPush","L3"},{"RStickPush","R3"},
    {"LUp","D-pad Up"},{"LDown","D-pad Down"},{"LLeft","D-pad Left"},{"LRight","D-pad Right"},
    {"RDown","A / Cross"},{"RRight","B / Circle"},{"RLeft","X / Square"},{"RUp","Y / Triangle"},
    {"CLeft","View"},{"CRight","Menu"}
}
function M.new(publish)
    local state={available=false}
    local singleton,padtype
    local buttons={}
    local function disable(err)
        state.available=false;state.error=tostring(err);publish(state)
    end
    local ok,err=pcall(function()
        padtype=assert(sdk.find_type_definition("via.hid.GamePad"),"GamePad type missing")
        singleton=assert(sdk.get_native_singleton("via.hid.GamePad"),"GamePad singleton missing")
        local enum=assert(sdk.find_type_definition("via.hid.GamePadButton"),"GamePadButton missing")
        local seen={}
        for _,entry in ipairs(M.names) do
            local field=enum:get_field(entry[1])
            local value=field and field:get_data(nil)
            if type(value)=="number" and value~=0 and not seen[value] then
                buttons[entry[1]]=value;seen[value]=true
            end
        end
        assert(next(buttons),"No supported GamePadButton fields")
        state.available=true
    end)
    if ok then publish(state) else disable(err) end

    local function down(device,name)
        return device:call("isDown(via.hid.GamePadButton)",buttons[name])==true
    end
    local function read(keys)
        local device=sdk.call_native_func(singleton,padtype,"get_LastInputDevice()")
        if not device then return nil end
        local id=device:get_address()
        if not keys then
            -- 只在录制期间查询全部可用按键。
            local held={}
            for _,entry in ipairs(M.names) do
                local name=entry[1]
                if buttons[name] and down(device,name) then held[#held+1]=name end
            end
            return id,held
        end
        local count=0
        for _,name in ipairs(keys) do
            if not buttons[name] then return nil end
            if down(device,name) then count=count+1 end
        end
        -- 保留单独 L3 的历史排除规则。显式录制的组合按用户设置判断。
        local conflict=#keys==1 and keys[1]=="LStickPush" and buttons.RStickPush and down(device,"RStickPush")
        return id,count,conflict
    end
    local function sample(keys)
        if not state.available then return nil end
        local success,id,value,conflict=pcall(read,keys)
        if not success then disable(id);return nil end
        return id,value,conflict
    end
    local advance=Gesture.new()
    local pad={buttons=buttons,listen=function() return sample(nil) end}
    function pad:poll(now,enabled,binding)
        if not binding.enabled then return advance(now,nil,0,false,false,binding) end
        local id,count,conflict=sample(binding.keys)
        return advance(now,id,count or 0,conflict,enabled,binding)
    end
    function pad.reset() advance=Gesture.new() end
    return pad
end
return M
