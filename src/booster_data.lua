-- Join official per-player booster records by peer, never by array order.
local M={}
local names=require('mods/integrated_hud/mdl_gamesession/booster_names')
local function call(f,...)if type(f)=='function'then local ok,v=pcall(f,...);if ok then return v end end end
function M.peer(v)return type(v)=='string'and v:match('^%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x$')and v:lower()or nil end
local function slot(v)return type(v)=='number'and v>=0 and v<=3 and v==math.floor(v)end
function M.read(D,identity,now,want_index)
 if type(D)~='table'or call(D.ready)~=true then return nil end
 local before=call(D.mission)
 local roster=call(D.players,false);local buffs=call(D.buffs)
 local build=call(D.build)
 local native_build=type(build)=='table'and (build.build=='dump20261208'or build.key=='6B071448:0356E000:6B06E80F')
 local hub_rows=type(buffs)=='table'and type(buffs.players)=='table'and buffs.players or nil
 if type(roster)~='table'or (not hub_rows and not native_build)then return nil end
 local effects,rows,by_peer,slots={},{},{},{};local local_player=nil
 for _,p in pairs(hub_rows or{})do
  local id=type(p)=='table'and M.peer(p.peer)
  if id then
   if effects[id]==nil then effects[id]=p else effects[id]=false end
  end
 end
 for _,p in pairs(roster)do
  if type(p)~='table'then return nil end
  local id=M.peer(p.peer)
  if not id or by_peer[id]or not slot(p.slot)or slots[p.slot]or type(p.is_local)~='boolean'then return nil end
  slots[p.slot]=true
  local b=effects[id]
  if b and ((b.is_local~=nil and b.is_local~=p.is_local)or (b.booster~=nil and type(b.booster)~='table'))then b=nil end
  local r={peer=id,slot=p.slot,name=p.name,is_local=p.is_local,player_entity=p.player_entity,known=type(b)=='table'}
  if b then
   local v=b.booster;r.none=v==nil or v.id==0 or v.name=='None'or v.name=='Count'
   if not r.none then r.booster=v.name or names[v.id];r.id=v.id end
  end
  if r.is_local then if local_player then return nil end;local_player=r end
  rows[#rows+1]=r;by_peer[id]=r;if #rows>4 then return nil end
 end
 if not local_player then return nil end
 local need_native=false
 if native_build then
  for _,r in ipairs(rows)do if not r.known or r.none then need_native=true;break end end
 end
 local indexes,replicated
 if identity and (need_native or want_index)then
  local scope=type(before)=='table'and (tostring(before.epoch)..':'..tostring(before.in_mission))or ''
  indexes,replicated=identity.read(rows,now,need_native,scope)
 end
 local native_count=0
 if replicated then
  for _,r in ipairs(rows)do
   local id=replicated[r.peer]
   if (not r.known or r.none)and (id==0 or names[id])then
    r.id,r.booster,r.known,r.none=id,names[id],true,id==0
    native_count=native_count+1
   end
  end
 end
 local after=call(D.mission)
 if call(D.ready)~=true or rawget(_G,'HD2Data')~=D
  or(type(before)=='table'and(type(after)~='table'or before.epoch~=after.epoch or before.in_mission~=after.in_mission))then return nil end
 return {rows=rows,by_peer=by_peer,local_player=local_player,indexes=indexes,native_build=native_build,
  native_count=native_count,hub_available=hub_rows~=nil,
  epoch=type(after)=='table'and after.epoch,in_mission=type(after)=='table'and after.in_mission}
end
return M
