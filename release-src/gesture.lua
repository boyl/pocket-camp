-- 每个设备维护一份状态。键数从不齐到齐时开始，直到全部松开才允许下一次。
local M={}
function M.new(initial_device)
    local device,phase,started=initial_device,"idle",0
    return function(now,id,count,conflict,enabled,binding)
        if id~=device then device=id;phase="blocked" end
        if not enabled or not id or conflict or (phase=="holding" and now<started) then
            phase=count==0 and "idle" or "blocked"
            return false
        end
        local full=count==#binding.keys
        if phase=="idle" and full then
            if binding.mode=="press" then phase="blocked";return true end
            started=now;phase="holding"
        elseif phase=="holding" then
            -- 先把时间差舍入至微秒，避免 0.1 + 0.2 等临界值误判。
            local reached=math.floor((now-started)*1000000+0.5)>=binding.ticks*100000
            if reached or not full then
                phase=count==0 and "idle" or "blocked"
                if binding.mode=="tap" then return not reached end
                return full and reached
            end
        elseif phase=="blocked" and count==0 then
            phase="idle"
        end
        return false
    end
end
return M
