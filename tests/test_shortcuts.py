"""直接从候选单文件验证按键时间、录制、设置与切换设备。"""
from pathlib import Path
from lupa.lua54 import LuaRuntime
root=Path(__file__).parents[1]
prefix=(root/'release-build/reframework/autorun/PocketCamp.lua').read_text(encoding='utf8').split('-- ENTRY\n')[0]
lua=LuaRuntime()
lua.execute(prefix+"""
assert(Hotkeys, 'Missing customizable inputs in built script')
-- 十进制时间恰到临界点，避免浮点累计误差将长按当成短按。
for ticks=1,30 do
 for _,mode in ipairs({'tap','hold'}) do
  local b={keys={'L3'},ticks=ticks,mode=mode}
  local step=Gesture.new(1)
  assert(not step(0.1,1,1,false,true,b))
  local fired=step((ticks+1)/10,1,mode=='tap' and 0 or 1,false,true,b)
  assert(fired==(mode=='hold'),'Boundary mismatch at '..ticks..' ticks')
 end
end
local keyboard,buttons,overlay,now={}, {},false,0
local saved,writes,bad_write=nil,0,false
os.clock=function() return now end
reframework={is_drawing_ui=function() return overlay end,is_key_down=function(_,k) return keyboard[k]==true end}
fs={read=function(path) assert(path=='PocketCamp/hotkeys.json');return saved and 'saved' or '' end}
local function copy(t)
 if type(t)~='table' then return t end
 local v={};for k,x in pairs(t) do v[k]=copy(x) end;return v
end
json={load_string=function(s) assert(s=='saved');return copy(saved) end,
 dump_file=function(path,v)
  assert(path=='PocketCamp/hotkeys.json');writes=writes+1
  if not bad_write then saved=copy(v) end
  return true
 end}
local values={LStickPush=4,RStickPush=8,LTrigTop=16,RTrigTop=32,RDown=256}
local device=1
local pad={get_address=function()return device end,call=function(_,m,v)
 assert(m=='isDown(via.hid.GamePadButton)' and v);return buttons[v]==true end}
sdk={get_native_singleton=function() return {} end,find_type_definition=function()
 return {get_field=function(_,name) if values[name] then return {get_data=function()return values[name] end} end end} end,
 call_native_func=function() if device then return pad end end}
local function fresh()
 return Hotkeys.new(Gamepad.new(function(s) assert(s.available,s.error) end))
end
local h=fresh()
local function poll(t,k,p,expected,ready)
 now=t;keyboard=k or {};buttons=p or {}
 local gamepad,key=h.poll(now,ready~=false)
 local result=gamepad and 'pad' or key and 'key' or '-'
 assert(result==(expected or '-'),('t=%s expected %s got %s'):format(t,expected or '-',result))
end
local f10={[121]=true};local l3={[4]=true};local lb={[16]=true}
local combo={[4]=true,[16]=true};local ctrl={[17]=true};local both={[17]=true,[75]=true}
poll(0);poll(1,f10,nil,'key');poll(2,f10);poll(3)
poll(4,nil,l3);poll(4.399,nil,nil,'pad')
poll(5,nil,l3);poll(5.4)
poll(6,nil,l3);poll(6.1,nil,{[4]=true,[8]=true});poll(6.2)
assert(writes==0)
-- 录制时忽略打开按钮的鼠标，先按 Ctrl，后按 K。
overlay=true
local function record(kind,k,p)
 h.start(kind);h.listen(now) -- wait for neutral
 keyboard=k or {};buttons=p or {};h.listen(now)
end
keyboard={[1]=true};h.start('keyboard');h.listen(now)
keyboard={};h.listen(now);keyboard=ctrl;h.listen(now);keyboard=both;h.listen(now)
keyboard=ctrl;h.listen(now);keyboard={};h.listen(now)
assert(h.label('keyboard')=='Ctrl + K' and not h.recording)
record('pad',nil,combo);buttons={};h.listen(now)
assert(h.label('pad')=='LB + L3' and not h.recording)
h.set('pad','mode','hold');h.set('pad','ticks',8)
h.set('keyboard','mode','tap');h.set('keyboard','ticks',3)
h.flush();assert(writes>0 and not h.error)
h=fresh();assert(h.label('keyboard')=='Ctrl + K' and h.label('pad')=='LB + L3')
overlay=false
poll(7);poll(8,f10,l3);poll(8.1);poll(9,ctrl,lb);poll(10,both,combo)
poll(10.299,ctrl,combo,'key');poll(10.4,nil,combo);poll(10.8,nil,combo,'pad')
poll(11,nil,combo);poll(12,nil,lb);poll(13,nil,combo);poll(14,nil,combo);poll(15)
poll(16,both,combo);poll(16.3);poll(17,nil,combo);poll(17.79,nil,l3);poll(18)
poll(19,nil,combo);device=2;poll(20,nil,combo);poll(21,nil,combo);poll(22)
poll(23,nil,combo);device=nil;poll(24);device=2;poll(25,nil,combo);poll(26,nil,combo);poll(27)
poll(28,both,combo);overlay=true;poll(28.1,both,combo)
overlay=false;poll(29,both,combo);poll(29.1);poll(30,nil,combo);poll(31,nil,combo,nil,false)
poll(32,nil,combo);poll(33)
assert(not h.recording)
-- 取消、超时、过多按键和断连均保留旧配置。
overlay=true;record('keyboard',f10);keyboard={[27]=true};h.listen(now);keyboard={}
assert(not h.recording and h.label('keyboard')=='Ctrl + K')
h.start('pad');h.listen(now+11);assert(not h.recording)
record('pad',nil,l3);device=nil;h.listen(now);device=1;buttons={}
assert(not h.recording and h.label('pad')=='LB + L3')
record('keyboard',{[65]=true,[66]=true,[67]=true,[68]=true,[69]=true})
assert(not h.recording and h.label('keyboard')=='Ctrl + K')
keyboard={};h.start('keyboard');h.poll(now,true);h.poll(now+0.02,true)
assert(not h.recording and h.label('keyboard')=='Ctrl + K')
record('keyboard',{[17]=true,[16]=true,[18]=true,[74]=true});keyboard={};h.listen(now)
assert(h.label('keyboard')=='Ctrl + Shift + Alt + J')
record('keyboard',{[4]=true});keyboard={};h.listen(now)
assert(h.label('keyboard')=='Mouse 3')
h.set('keyboard','mode','hold');h.set('keyboard','ticks',1)
h.set('pad','enabled',false);overlay=false;poll(34);poll(35,{[4]=true},combo)
poll(35.1,{[4]=true},combo,'key');poll(37,{[4]=true},combo);poll(38)
h.set('keyboard','enabled',false);poll(39,{[4]=true},combo);poll(40,{[4]=true},combo)
h.flush();h=fresh();assert(not h.config.keyboard.enabled and not h.config.pad.enabled)
bad_write=true;h.reset();h.flush();assert(h.error and h.dirty)
bad_write=false;h.flush();assert(not h.error and not h.dirty)
h=fresh();assert(h.label('keyboard')=='F10' and h.label('pad')=='L3')
local valid=copy(saved)
for _,bad in ipairs({{keys={}}, {keys={'LStickPush','LStickPush'}},{keys={'Bogus'}},{ticks=31},{ticks=0},{ticks=2.1},{mode='auto'},{enabled='true'}}) do
 saved=copy(valid);for k,v in pairs(bad) do saved.pad[k]=v end
 h=fresh();assert(h.error and not h.dirty)
end
saved=copy(valid);saved.language=nil
h=fresh();assert(not h.error and h.config.language=='en' and h.label('pad')=='L3')
h.language('zh');h.flush()
h=fresh();assert(h.config.language=='zh')
saved.language='corrupt';h=fresh();assert(h.invalid and not h.dirty)
saved=copy(valid);saved.version=999;local before=writes
h=fresh();assert(h.error and writes==before)
""")
print('PASS: defaults, combos, timing, one-shot, capture, cancel, disconnect, persistence, bad config and write recovery')
