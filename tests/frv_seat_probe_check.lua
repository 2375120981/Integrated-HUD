-- Run with Lua 5.1 from the project root. In-memory log and mock MDL only.
local code=assert(loadfile('tools/frv_seat_probe/mod.lua'))
local env=setmetatable({}, {__index=_G})
env._G=env
setfenv(code,env)
local logs,drawn,closed,removed,destroyed={}, {},0,0,0
env.os={getenv=function()return 'temp'end,date=function()return 'mock'end}
env.io={open=function(path,mode)
 assert(path=='temp/Arrowhead/Helldivers2/IntegratedHUD-FRV-SeatProbe.log' and mode=='a')
 return {write=function(self,s)logs[#logs+1]=s;return self end,flush=function()end,close=function()closed=closed+1 end}
end}
local function has(s)return table.concat(logs):find(s,1,true)end
local pos={x=0,y=0,z=0}
local me={entity=547,is_local=true,life='alive',position=pos,player_entity=5}
local car={entity=809,kind='vehicle',type='CC21C7FFD3EBEFB9',position={x=6,y=0,z=0},health=1200,health_max=2000}
local phase={epoch=1,in_mission=true}
local rows={car}
local sub
env.MDL3={gui={canvas=function()return {
 begin=function()end,rect=function()end,finish=function()end,
 text=function(_,s)drawn[#drawn+1]=s end,destroy=function()destroyed=destroyed+1 end}end}}
env.HD2Data={ready=function()return true end,player=function()return me end,
 mission=function()return phase end,entities=function()return rows end,
 on=function(name,cb)
  assert(name=='entity_spawned' and not sub)
  sub=cb;return {unsubscribe=function()sub=nil;removed=removed+1 end}
 end}
local typed={[0]='un6y1d',[10]='vvhx8ga',[678]='MJAkcNku'}
local seated=false
local function field(_,id,k)
 if id==0 and k=='u4d1h9a' then return 10 end
 if id==10 then
  return ({motion_enabled=not seated,network_mask=seated and 0 or 255,
   pgqdzdb=seated and 678 or 32767,gz3n3yj={seated and '0000000020000000' or '0000000000000000'}})[k]
 end
 if id==678 then return ({n5jmvf=seated and 1 or 0,health=1200,byobdbc=2000})[k] end
end
env.stingray={Network={game_session=function()return 1 end,peer_id=function()return 'local'end},
 GameSession={in_session=function()return true end,objects_owned_by=function()return {0,10,678}end,
 game_object_exists=function(_,id)return typed[id]~=nil end,
 game_object_is_type=function(_,id,t)return typed[id]==t end,game_object_field=field,
 game_object_field_batched=function(_,id)
  if id==10 then return {[64]={[25]=field(nil,10,'pgqdzdb')}} end
  if id==0 then return {[2]=10}end
  return {[15]=seated and 1 or 0,[25]=1200,[10]=2000}
 end}}
local mod=code()
local function tick()mod.on_update({},.11)end
mod.on_enable();tick();assert(has('seat=false role=0 refs=0'))
sub({entity_id=809,type=car.type,network_id=678})
seated=true;pos.x=6;tick()
assert(has('seat=true role=2 refs=1') and has('source=hub+seat') and has('mask=1 hp=1200/2000'))
assert(has('nested25=678') and has('within4.2=true'))
seated=false;tick()
assert(logs[#logs]:find('mask=0',1,true))
typed[10]='k891elc';tick();assert(has('expected=false type=k891elc'))
typed[10]=nil;rows={};tick()
assert(has('avatars=10/missing') and has('FRV=0 near=0'))
phase.in_mission=false;tick();assert(not sub)
mod.on_disable();assert(closed==1 and destroyed==1 and removed==1)
local n=#logs;tick();assert(#logs==n)
phase.in_mission=true;phase.epoch=2;mod.on_enable();tick();mod.on_disable()
assert(closed==2 and removed==2 and destroyed==2 and has('MISSION epoch=2'))
assert(not has('ERROR') and #drawn>0 and has('STOP lines='))
return #logs
