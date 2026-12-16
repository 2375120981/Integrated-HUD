-- The December game build changed the player-to-avatar network field and
-- avatar type. Use public Hub entity snapshots for vehicle identity and HP.
;(function()
 local builds=require('mods/integrated_hud/mdl_gamesession/hub_build')
 local bastion,bastion_network='16474112801385b6','gy7kqp'
 local storm='b0c9faf4af8903f9'
 local storm_network='seqbw5e'
 local extra_types={
  [bastion]='TANK',[storm]='TANK',
  ['79e4b3d2da5e45e3']='MECH',['bf4167fd26917ab1']='MECH',
  ['c2d449ecf7facab1']='MECH',['7b2326f6fd9c8069']='MECH',['35dbf54f016f3624']='MECH',
 }
 local fields={
  motion_enabled='d49efb40',r290mha='cd889dbc',network_mask='9256767e',
  terminal_interact='eef04e89',is_falling='1510fa6a',isxcmda='b2205a6e',
  pgqdzdb='20efbed4',gz3n3yj='6ff0e58a',
 }
 local tank_guns={['1fa1f596769225c2']=true,['439f9e65c18567da']=true}
 local frv_field_names={['9d550ad3']='b93vtpd',da1ad977='ujwrsce',['788b9753']='n5jmvf',
  ['9ddf0683']='byobdbc',cb0453ea='health'}
 local hub,epoch,avatar_id,next_probe
 local subscription,entity_links,next_subscribe=nil,{},0
 local damage_subscription,damage_due=nil,0
 local player_object,schema,schema_type,next_schema,next_lookup
 local role_on_foot
 local tank_diagnostic
 local hull_schemas={}
 local tank_search={}
 local bastion_search,bastion_seat_index={},nil
 local frv_search={}
 local storm_search={}
 local original_field_hash=hash_of_field
 hash_of_field=function(row)
  local id=type(row)=='table'and row.id
  if integer(id,4294967295)then id=string.format('%08x',id)
  elseif type(id)~='string'and id then id=call((sr.IdString32 or{}).to_hex,id)end
  return original_field_hash({id=id})
 end
 local function reset_network()
  player_object,schema,schema_type,next_schema,next_lookup=nil,nil,nil,0,0
  role_on_foot=nil
  tank_diagnostic=nil
  hull_schemas={}
  tank_search={}
  bastion_search,bastion_seat_index={},nil
  frv_search={}
  storm_search={}
 end
 local function reset_vehicle()
  if M.hub_vehicle then log('HUD_EXIT source=Hub entity='..M.hub_vehicle.id)end
  M.hub_vehicle=nil
  FRV.vehicle,FRV.profile,FRV.hp,FRV.max,FRV.data=nil,nil,nil,nil,nil
  FrvSeats.unknown()
  clear()
 end
 local function release_subscription()
  if subscription then call(subscription.unsubscribe,subscription)end
  if damage_subscription then call(damage_subscription.unsubscribe,damage_subscription)end
  subscription,entity_links,next_subscribe=nil,{},0
  damage_subscription,damage_due=nil,0
 end
 function M.release_hub_vehicle()
  release_subscription()
  hub=nil
 end
 local function track_vehicle_links(D)
  if subscription or M.clock<next_subscribe then return end
  next_subscribe=M.clock+2
  local sub=call(D.on,'entity_spawned',function(e)
   if hub~=D or type(e)~='table'or not integer(e.entity_id,4294967294)or type(e.type)~='string'then return end
   local resource=e.type:lower()
   if not (FRV.profiles[resource]or resource=='e9cd1d0d118886af'or extra_types[resource]or e.avatar==true)then return end
   local id=e.network_id
   if not integer(id,32766)or id==0 then id=nil end
   if not id and resource~=storm then return end
   local mission=call(D.mission)
   if type(mission)=='table'and mission.in_mission==true then
    local current=entity_links[e.entity_id]
    entity_links[e.entity_id]={id=id,resource=resource,epoch=mission.epoch,handle=e.entity,
     hp=current and current.epoch==mission.epoch and current.hp or nil,
     max=current and current.epoch==mission.epoch and current.max or nil}
   end
  end,{owner='mods/integrated_hud/mdl_gamesession/main',id='vehicle_network_identity'})
  if type(sub)=='table'then subscription=sub end
 end
 local function watch_storm_damage(D,active)
  if not active then
   if damage_subscription then call(damage_subscription.unsubscribe,damage_subscription);damage_subscription=nil end
   damage_due=0
   return
  end
  if damage_subscription or M.clock<damage_due then return end
  damage_due=M.clock+2
  local sub=call(D.on,'entity_damaged',function(e)
   local selected=M.hub_vehicle
   if D~=hub or not selected or selected.resource~=storm or type(e)~='table'
    or type(e.type)~='string'or e.type:lower()~=storm or not integer(e.entity_id,4294967294)
    or not FRV.body_valid(e.health,e.max_health)then return end
   local mission=call(D.mission)
   if type(mission)~='table'or mission.in_mission~=true or mission.epoch~=epoch then return end
   local old=entity_links[e.entity_id]
   local id=e.network_id
   if not integer(id,32766)or id==0 then id=old and old.id or nil end
   entity_links[e.entity_id]={id=id,resource=storm,epoch=epoch,handle=e.entity,hp=e.health,max=e.max_health}
  end,{owner='mods/integrated_hud/mdl_gamesession/main',id='storm_hull_damage'})
  if type(sub)=='table'then damage_subscription=sub end
 end
 local original_reset=full_reset
 full_reset=function()
  M.hub_vehicle=nil
  epoch,avatar_id,next_probe=nil,nil,0
  reset_network()
  original_reset()
 end
 reset_network()
 next_probe=0
 -- The second avatar type shares the first 72 fields with the original.
 -- Require either a local Hub link or the local player object's live reference.
 local function avatar_type(session,id)
  if not valid_goid(session,id)then return end
  if call(GS.game_object_is_type,session,id,'vvhx8ga')==true then return 'vvhx8ga' end
  if call(GS.game_object_is_type,session,id,'k891elc')==true then return 'k891elc' end
 end
 local function local_avatar(session,peer)
  local link=entity_links[avatar_id]
  if link and link.epoch==epoch then
   local kind=avatar_type(session,link.id)
   if kind then return link.id,kind end
  end
  if player_object~=nil then
   local av=call(GS.game_object_field,session,player_object,'u4d1h9a')
   local kind=avatar_type(session,av)
   if kind then return av,kind end
   player_object=nil
  end
  if M.clock<next_lookup then return end
  next_lookup=M.clock+.5
  local owned=call(GS.objects_owned_by,session,peer)
  if type(owned)~='table'then return end
  local checked,found,av,av_type=0,nil,nil,nil
  for _,id in pairs(owned)do
   checked=checked+1
   if checked>512 then return end
   if integer(id,32766)and call(GS.game_object_is_type,session,id,'un6y1d')==true then
    local ref=call(GS.game_object_field,session,id,'u4d1h9a')
    local kind=avatar_type(session,ref)
    if kind then
     if found~=nil and found~=id then return end
     found,av,av_type=id,ref,kind
    end
   end
  end
  player_object=found
  return av,av_type
 end
 local function seat_evidence(session,peer)
  local av,kind=local_avatar(session,peer)
  if not av then return end
  if kind~=schema_type then
   schema,schema_type,next_schema=nil,kind,0
   role_on_foot=nil
   log('IHUD_AVATAR entity='..avatar_id..' network='..av..' type='..kind)
  end
  if not schema and M.clock>=next_schema then
   next_schema=M.clock+1
   local info=call(Net.object_info,kind)
   if type(info)=='table'and type(info.fields)=='table'then
    schema={}
    for _,row in pairs(info.fields)do schema[hash_of_field(row)]=true end
   end
  end
  local function field(name)
   if schema and schema[fields[name]]then return call(GS.game_object_field,session,av,name)end
  end
  local terminal=field('terminal_interact')
  if (integer(terminal,32766)and terminal>0)or field('is_falling')==true then return false end
  local motion=field('motion_enabled')
  local flags=field('gz3n3yj')
  local word=type(flags)=='table'and flags[1]
  local role=type(word)=='string'and #word==16 and tonumber(word:sub(9,9),16)or nil
  local refs={}
  local function add(ref)
   if ref==av or not valid_goid(session,ref)then return end
   for _,id in ipairs(refs)do if id==ref then return end end
   refs[#refs+1]=ref
  end
  add(field('pgqdzdb'))
  local explicit=field('isxcmda')
  add(explicit)
  local seated=motion==false or field('network_mask')==0 or field('r290mha')==72
  if seated or #refs>0 then
   local f=sample(session,av)
   if type(f)=='table'then
    add(type(f[64])=='table'and f[64][25]or f[25])
   end
  end
  if motion==true and #refs==0 then return false,refs,role end
  if #refs>0 or field('network_mask')==0 or field('r290mha')==72 then return true,refs,role end
  if seated then return 'motion',refs,role end
  return nil,refs,role
 end
 local function close_to(a,b,range)
  if type(a)~='table'or type(b)~='table'then return false end
  for _,axis in ipairs({'x','y','z'})do
   if type(a[axis])~='number'or type(b[axis])~='number'then return false end
  end
  return (a.x-b.x)^2+(a.y-b.y)^2<=range^2 and math.abs(a.z-b.z)<=3.6
 end
 local function unit_position(unit)
  local U=sr.Unit or{}
  local n=call(U.num_scene_graph_items,unit)
  if not integer(n,65536)or n==0 then return end
  local pos=call(U.world_position,unit,n>1 and 1 or 0)
  if type(pos)=='table'then return {x=pos.x or pos[1],y=pos.y or pos[2],z=pos.z or pos[3]}end
  if pos~=nil and sr.Vector3 then
   local ok,x,y,z=pcall(function()return sr.Vector3.to_elements(pos)end)
   if ok then return {x=x,y=y,z=z}end
  end
 end
 local function unit_network_id(session,unit)
  local U=sr.UnitSynchronizer or{}
  local sync=session and call(GS.unit_synchronizer,session)
  local id=sync and call(U.unit_to_game_object_id,sync,unit)
  if valid_goid(session,id)and call(U.game_object_id_to_unit,sync,id)==unit then return id end
 end
 local function resource_units(resource,world)
  local rid=call((sr.IdString64 or{}).from_hex,resource)
  local units=rid and call(World.units_by_resource,world,rid)
  return type(units)=='table'and units or{}
 end
 local function storm_rows(world,session,me)
  local out={}
  local U=sr.Unit or{}
  local count=0
  for _,unit in pairs(resource_units(storm,world))do
   count=count+1;if count>16 then break end
   if call(U.alive,unit)==true then
    local pos=unit_position(unit)
    if close_to(me.position,pos,9)then
     local id=unit_network_id(session,unit)
     local event_id,event_row
     local ambiguous=false
     for entity,link in pairs(entity_links)do
      local handle=link.handle
      if link.resource==storm and link.epoch==epoch and type(handle)=='table'
       and call(handle.is_valid,handle)==true then
       local location=call(handle.position,handle)
       if (id and id==link.id)or (not id and close_to(pos,location,1.5))then
        if event_row then ambiguous=true;break end
        event_id,event_row=entity,link
       end
      end
     end
     if ambiguous then event_id,event_row=nil,nil end
     out[#out+1]={entity=event_id or 'storm:'..(id or count),type=storm,kind='vehicle',position=pos,
      network_id=id or event_row and event_row.id,health=event_row and event_row.hp,health_max=event_row and event_row.max}
    end
   end
  end
  -- Without a world-unit result, a live event handle plus an existing network
  -- object can still bind the local occupied hull by its direct seat reference.
  if #out==0 then
   for id,link in pairs(entity_links)do
    local e=link.handle
    if link.resource==storm and link.epoch==epoch and valid_goid(session,link.id)
     and type(e)=='table'and call(e.is_valid,e)==true then
     out[#out+1]={entity=id,type=storm,kind='vehicle',network_id=link.id,health=link.hp,health_max=link.max}
    end
   end
  end
  return out
 end
 local function is_storm_seated(seated,role)
  return seated~=false and (role==1 or role==2 or role==4)
 end
 local function choose_vehicle(rows,me,aim,seated,refs,role)
  local held=type(me.weapon)=='table'and me.weapon.entity or nil
  local aimed=type(aim)=='table'and aim.avatar==me.entity and aim.weapon or nil
  local exact,near,exact_count,near_count=nil,nil,0,0
  local tracked,tracked_count=nil,0
  local tank_gun,near_tank,tank_count=false,nil,0
  local nearby=false
  for _,row in ipairs(rows)do
   if type(row)=='table'and type(row.type)=='string'and tank_guns[row.type:lower()]
    and row.life~='dead'and row.entity~=nil and (row.entity==held or row.entity==aimed)then tank_gun=true end
   if type(row)=='table'and row.kind=='vehicle'and row.life~='dead'and row.health~=0
    and (type(row.type)~='string'or row.type:lower()~=storm or is_storm_seated(seated,role))
    and (integer(row.entity,4294967294)or row.type==storm and type(row.entity)=='string')
    and type(row.type)=='string'then
    local resource=row.type:lower()
    local profile=FRV.profiles[resource=='e9cd1d0d118886af'and'cc21c7ffd3ebefb9'or resource]
    local kind=profile and'FRV'or extra_types[resource]
    local candidate={id=row.entity,resource=resource,profile=profile,kind=kind,position=row.position}
    if resource==storm then candidate.storm_role=role end
    local link=entity_links[row.entity]
    candidate.network_id=row.network_id or (link and link.epoch==epoch and link.resource==resource and link.id)or nil
    if candidate.network_id then
     for _,ref in ipairs(refs)do
      if ref==candidate.network_id then tracked,tracked_count=candidate,tracked_count+1;break end
     end
    end
    if FRV.body_valid(row.health,row.health_max)then candidate.hp,candidate.max=row.health,row.health_max end
    for _,weapon in ipairs(type(row.weapons)=='table'and row.weapons or{})do
     if type(weapon)=='table'and weapon.entity~=nil and (weapon.entity==held or weapon.entity==aimed)then
      candidate.mounted=true;exact,exact_count=candidate,exact_count+1;break
     end
    end
    -- Include unknown vehicle types in the ambiguity check.
    local range=kind=='TANK'and 5.5 or 4.2
    if seated=='motion'then range=kind=='TANK'and 4.8 or 3.4 end
    if close_to(me.position,row.position,8)then nearby=true end
    if kind=='TANK'and close_to(me.position,row.position,8)then near_tank,tank_count=candidate,tank_count+1 end
    if (seated or role_on_foot==true and (role==1 or role==2 or role==4 or role==8))
     and close_to(me.position,row.position,range)then
     near,near_count=candidate,near_count+1
    end
   end
  end
  if seated==false and not nearby and role~=nil then
   if role~=0 then role_on_foot=false elseif role_on_foot~=false then role_on_foot=true end
  end
  local status=tank_count>0 and ('near='..tank_count..' seat='..tostring(seated)
   ..' role='..tostring(role)..' refs='..#refs..' gun='..tostring(tank_gun))or nil
  if status and status~=tank_diagnostic then log('IHUD_TANK_PROBE '..status)end
  tank_diagnostic=status
  if exact_count>0 then return exact_count==1 and exact.kind and exact or nil end
  if tracked_count>0 then return tracked_count==1 and tracked.kind and tracked or nil end
  if tank_gun and tank_count==1 and near_tank.resource~=storm then near_tank.mounted=true;return near_tank end
  return near_count==1 and near.kind and near or nil
 end
 local function storm_body(session,id)
  return session and valid_goid(session,id)and call(GS.game_object_is_type,session,id,storm_network)==true
 end
 local function find_storm_body(v,session,peer,refs,rows)
  if storm_body(session,v.network_id)then return v.network_id end
  for _,id in ipairs(refs)do if storm_body(session,id)then return id end end
  if not session or not peer then return end
  local count=0
  for _,row in ipairs(rows)do
   if type(row)=='table'and type(row.type)=='string'and row.type:lower()==storm and row.life~='dead'then count=count+1 end
  end
  if count~=1 then return end
  if storm_search.entity~=v.id or M.clock>=(storm_search.due or 0)then
   storm_search={entity=v.id,due=M.clock+.5}
   local owned=call(GS.objects_owned_by,session,peer)
   if type(owned)~='table'then return end
   local checked,found=0,nil
   for _,id in pairs(owned)do
    checked=checked+1
    if checked>512 then return end
    if storm_body(session,id)then
     if found and found~=id then return end
     found=id
    end
   end
   storm_search.id=found
  end
  if storm_body(session,storm_search.id)then return storm_search.id end
 end
 local function storm_health(v,session,id)
  if not id then return end
  -- Verified in Build 26926980's seqbw5e network declaration.
  local hp=call(GS.game_object_field,session,id,'health')
  local max=call(GS.game_object_field,session,id,'byobdbc')
  local mask=call(GS.game_object_field,session,id,'n5jmvf')
  if not FRV.body_valid(hp,max)or not integer(mask,15)then
   local f=sample(session,id)
   if type(f)~='table'then f={}end
   local nested=type(f[64])=='table'and f[64]or {}
   if not FRV.body_valid(hp,max)then hp,max=nested[30]or f[30],nested[14]or f[14]end
   if not integer(mask,15)then mask=nested[22]or f[22]end
  end
  if FRV.body_valid(hp,max)then v.hp,v.max=hp,max;v.health_source='network' end
  if integer(mask,15)then v.mask=mask end
 end
 local function frv_schema(p,session,id)
  local known=call(GS.game_object_is_type,session,id,p.t)==true
  local actual=known and p.t or call(GS.game_object_type,session,id)
  if not actual then return end
  local key=tostring(actual)
  if hull_schemas[key]~=nil then return hull_schemas[key]or nil end
  local info=call(Net.object_info,actual)
  if type(info)~='table'or type(info.fields)~='table'then
   if not known then return end
   local indexes={}
   for i,hash in ipairs(p.fields)do indexes[hash]=i end
   return indexes,true
  end
  local indexes={}
  for i,row in pairs(info.fields)do if integer(i,128)and i>0 then indexes[hash_of_field(row)]=i end end
  if not (indexes['9d550ad3']and (known or indexes.da1ad977 and indexes.cb0453ea))then
   hull_schemas[key]=false;return
  end
  hull_schemas[key]=indexes
  return indexes
 end
 local function packed_word(value)
  -- Compound network fields can expose their first word as a hex string.
  if type(value)=='table'then value=value[1]end
  if type(value)=='string'then
   local hex=value:lower():gsub('^0x','')
   if not hex:match('^%x+$')or #hex>16 then return end
   value=tonumber(hex:sub(-8),16)
  end
  return value
 end
 local wheel_hashes={'fed0a478','f3cb00ad','c6bf05a9','f12186b7'} -- LF, RF, LR, RR
 local function frv_zones(D,v,network)
  if type(D.zones)~='function'then return network,0 end
  local zones=call(D.zones,v.id)
  local data={precision='HUB_ZONES',hp={},max={},damage={}}
  local seen,count={},0
  for _,z in pairs(type(zones)=='table'and zones or {})do
   local index=type(z)=='table'and z.index
   local i=integer(index,3)and index+1 or nil
   if i then
    local hash=integer(z.hash,4294967295)and string.format('%08x',z.hash)
     or type(z.hash)=='string'and z.hash:lower():gsub('^0x','')
    if hash==wheel_hashes[i]then
     if seen[i]then
      if data.hp[i]~=nil then count=count-1 end
      data.hp[i],data.max[i],data.damage[i]=nil,nil,nil
     else
      seen[i]=true
      local hp=z.health
      if z.destroyed==true and type(hp)=='number'and hp<=0 and hp>-math.huge then hp=0 end
      if FRV.body_valid(hp,z.max)then
       data.hp[i],data.max[i]=hp,z.max
       if hp==0 and z.destroyed==true then data.damage[i]=2 end
       count=count+1
      end
     end
    end
   end
  end
  for i,damage in pairs(network and network.damage or {})do
   if damage==2 then data.damage[i]=2 end
  end
  return data,count
 end
 local function vehicle_unit_ref(v,world,session)
  local found,count=nil,0
  for _,unit in pairs(resource_units(v.resource,world))do
   count=count+1;if count>16 then return end
   if call((sr.Unit or{}).alive,unit)==true and close_to(v.position,unit_position(unit),1.5)then
    local id=unit_network_id(session,unit)
    if id then
     if found and found~=id then return end
     found=id
    end
   end
  end
  return found
 end
 local function bastion_body(session,id)
  return session and valid_goid(session,id)and call(GS.game_object_is_type,session,id,bastion_network)==true
 end
 local function owned_bastion(v,session,peer,rows)
  if not peer then return end
  local count=0
  for _,row in ipairs(rows)do
   if type(row)=='table'and type(row.type)=='string'and row.type:lower()==v.resource
    and row.life~='dead'and row.health~=0 then count=count+1 end
  end
  if count~=1 then return end
  local owned=call(GS.objects_owned_by,session,peer)
  local checked,found=0,nil
  for _,id in pairs(type(owned)=='table'and owned or {})do
   checked=checked+1;if checked>512 then return end
   if bastion_body(session,id)then
    if found and found~=id then return end
    found=id
   end
  end
  return found
 end
 local function find_bastion_body(v,session,peer,refs,rows,world)
  if not session then return end
  if bastion_body(session,v.network_id)then return v.network_id end
  local body
  for _,id in ipairs(refs)do
   if bastion_body(session,id)then
    if body and body~=id then return end
    body=id
   end
  end
  if body then return body end
  if bastion_search.entity~=v.id or M.clock>=bastion_search.due then
   local id=vehicle_unit_ref(v,world,session)
   if not bastion_body(session,id)then id=owned_bastion(v,session,peer,rows)end
   bastion_search={entity=v.id,id=id,due=M.clock+.4}
  end
  if bastion_body(session,bastion_search.id)then return bastion_search.id end
 end
 local function bastion_seats(session,id)
  if not bastion_seat_index then
   local info=call(Net.object_info,bastion_network)
   for i,row in pairs(type(info)=='table'and type(info.fields)=='table'and info.fields or {})do
    if integer(i,128)and i>0 and hash_of_field(row)=='788b9753'then bastion_seat_index=i;break end
   end
  end
  local i=bastion_seat_index
  if not i then return end
  local mask=packed_word(call(GS.game_object_field,session,id,'n5jmvf'))
  if integer(mask,15)then return mask end
  local f=sample(session,id)
  local nested=type(f)=='table'and type(f[64])=='table'and packed_word(f[64][i])
  if integer(nested,15)then return nested end
  local flat=type(f)=='table'and packed_word(f[i])
  if integer(flat,15)then return flat end
 end
 local function owned_frv_ref(v,session,peer,rows)
  local count=0
  for _,row in ipairs(rows)do
   if type(row)=='table'and row.kind=='vehicle'and row.life~='dead'and row.health~=0 and type(row.type)=='string'then
    local resource=row.type:lower()
    if FRV.profiles[resource=='e9cd1d0d118886af'and'cc21c7ffd3ebefb9'or resource]==v.profile then count=count+1 end
   end
  end
  if count~=1 then return end
  local owned=call(GS.objects_owned_by,session,peer)
  if type(owned)~='table'then return end
  local checked,found=0,nil
  for _,id in pairs(owned)do
   checked=checked+1;if checked>512 then return end
   if integer(id,32766)and id>0 and call(GS.game_object_is_type,session,id,v.profile.t)==true
    and valid_goid(session,id)then
    if found and found~=id then return end
    found=id
   end
  end
  return found
 end
 local function frv_read(v,session,refs)
  local failure=#refs==0 and 'no_body_reference'or 'wrong_body_or_schema'
  for _,id in ipairs(refs)do
   local indexes,named_only=frv_schema(v.profile,session,id)
   if indexes then
    failure='wheel_field_unavailable'
    local f=not named_only and sample(session,id)or {}
    local function read(hash)
     local i=indexes[hash]
     if not i then return nil end
     local nested=i and i<64 and type(f[64])=='table'and f[64][i]
     if nested~=nil and nested~=false then return nested end
     if f[i]~=nil then return f[i]end
     return call(GS.game_object_field,session,id,frv_field_names[hash])
    end
    local q=Lua51.wheel_bands(packed_word(read('9d550ad3')))
    -- Named and batched reads of a compound field can return different shapes.
    if not q then q=Lua51.wheel_bands(packed_word(call(GS.game_object_field,session,id,frv_field_names['9d550ad3'])))end
    local p=v.profile
    local detach_index=p.wheel_damage_index or (p.name=='supply_frv'and 52 or 53)
    local damage=Lua51.wheel_damage(p,{[detach_index]=packed_word(read('da1ad977'))})
    local mask=read('788b9753')
    if q or damage or integer(mask,255)then
     v.mask=integer(mask,255)and mask or nil
     v.bit=v.mask and Lua51.only_seat_bit(v.mask,'FRV',p)or nil
     if v.hp==nil then
      local hp,max=read('cb0453ea'),read('9ddf0683')
      if FRV.body_valid(hp,max)then FRV.hp,FRV.max=hp,max end
     end
     return id,{q=q,damage=damage,precision='NETWORK_QUANTIZED'}
    end
   end
  end
  return nil,nil,failure
 end
 local function tank_read(session,refs)
  for _,ref in ipairs(refs)do
   local f=sample(session,ref)
   local id=ref
   if not hull_sig(f)then
    local child=f
    id,f=resolve_weapon_hull(session,ref)
    if not (id and hull_has_ref(f,ref))then
     id,f=nil,nil
     local shape=Tank.shape(child)
     if shape=='gatling'or shape=='rack'then
      if tank_search.ref~=ref then tank_search={ref=ref,next=1}end
      for _=1,2 do
       local candidate=ref+tank_search.next
       local value,why=sample(session,candidate)
       if why=='budget'then break end
       tank_search.next=tank_search.next%5+1
       if hull_sig(value)and hull_has_ref(value,ref)then id,f=candidate,value;break end
      end
     end
    end
   end
   local mask=id and seat_mask(f)
   if mask and mask~=15 and f[30]>0 and not storm_body(session,id)then return id,f,mask end
  end
 end
 local function tank_seat(v,previous,role)
  if v.mounted then return 2 end
  local mask=v.mask
  local role_bit=role==2 and 1 or role==4 and 2 or nil
  if role_bit and (mask==nil or Lua51.seat_occupied(mask,role_bit))then return role_bit end
  if previous and previous.bit and mask~=nil then
   if Lua51.seat_occupied(mask,previous.bit)then return previous.bit end
   local changed=Lua51.new_seat_bit(previous.mask,mask,'TANK')
   if changed then return changed end
  end
  return Lua51.only_seat_bit(mask,'TANK')
 end
 local function apply_vehicle(D,v,session,refs,role)
  if not v then if M.hub_vehicle then reset_vehicle()end;return end
  if M.hub_vehicle and M.hub_vehicle.id~=v.id then reset_vehicle()end
  if not M.hub_vehicle then
   log('HUD_ENTER source=Hub kind='..v.kind..' entity='..v.id..' proof='..(v.mounted and'mounted_weapon'or'local_seat'))
  end
  local previous=M.hub_vehicle
  M.hub_vehicle=v
  if v.kind=='FRV'then
   local p=v.profile
   FRV.profile,FRV.identity_key=p,'hub:'..v.id
   FRV.hp,FRV.max,FRV.data=v.hp,v.max,nil
   local id,telemetry,failure=frv_read(v,session,refs)
   if telemetry then v.wheel_at=M.clock
   elseif previous and previous.wheel_at and M.clock-previous.wheel_at<=.35 and #refs==0 then
    id,telemetry,v.wheel_at=previous.wheel_ref,previous.wheel_data,previous.wheel_at
   end
   v.wheel_ref,v.wheel_data=id,telemetry
   local wheel_data,count=frv_zones(D,v,telemetry)
   local state=(type(D.zones)=='function'and ('zones='..count..'/4 ')or '')..
    (id and ('network '..id)or failure or 'network_unavailable')
   if not previous or previous.wheel_state~=state then
    log('IHUD_WHEELS entity='..v.id..' source='..state..' refs='..#refs)
   end
   v.wheel_state=state
   FRV.vehicle={entity=v.id,goid=id or v.id,unit='hub',resource=v.resource}
   FRV.data=wheel_data
   local slots={}
   for i,bit in ipairs(Lua51.frv_cabin_bits(p))do
    local status='UNKNOWN'
    if v.mask then status=v.bit==bit and'SELF'or (Lua51.seat_occupied(v.mask,bit)and'OTHER'or'EMPTY')end
    slots[i]={kind=status}
   end
   FrvSeats.publish(slots,'HUB_VEHICLE')
  elseif v.kind=='TANK'then
   v.bit=tank_seat(v,previous,role)
   if not previous or previous.mask~=v.mask or previous.bit~=v.bit or previous.seat_ref~=v.seat_ref then
    log('IHUD_TANK_SEATS entity='..v.id..' resource='..tostring(v.resource)..' hull='..tostring(v.seat_ref)
     ..' mask='..tostring(v.mask)..' self='..tostring(v.bit)..' role='..tostring(role))
   end
  end
 end
 function M.update_hub_vehicle(session,peer,worlds,world,in_session)
  local D=rawget(_G,'HD2Data')
  if type(D)~='table'or type(D.entities)~='function'or not builds.supports_december(call(D.build))then
   if M.hub_vehicle then reset_vehicle()end
   if hub then M.release_hub_vehicle()end
   return false
  end
  if hub~=D then
   if M.hub_vehicle then reset_vehicle()end
   release_subscription()
   hub,epoch,avatar_id,next_probe=D,nil,nil,0
   reset_network()
  end
  local mission=call(D.ready)==true and call(D.mission)
  if mission then track_vehicle_links(D)end
  local me=type(mission)=='table'and mission.in_mission==true and call(D.player)
  if type(me)~='table'or me.is_local~=true or me.life~='alive'or not integer(me.entity,4294967294)then
   if M.hub_vehicle then reset_vehicle()end
   watch_storm_damage(D,false)
   epoch,avatar_id,next_probe=nil,nil,0
   return true
  end
  if epoch~=mission.epoch or avatar_id~=me.entity then
   if M.hub_vehicle then reset_vehicle()end
   epoch,avatar_id,next_probe=mission.epoch,me.entity,0
   for id,link in pairs(entity_links)do if link.epoch~=epoch then entity_links[id]=nil end end
   reset_network()
  end
  if M.clock+1e-7>=next_probe then
   next_probe=M.clock+.1
   local raw_rows=call(D.entities)
   local rows={}
   for _,row in ipairs(type(raw_rows)=='table'and raw_rows or {})do rows[#rows+1]=row end
   local seated,refs,role
   if session and peer and in_session~=false then seated,refs,role=seat_evidence(session,peer)end
   refs=refs or {}
   local storm_seated=is_storm_seated(seated,role)
   local stale_storm_ref=false
   if not storm_seated then
    for _,id in ipairs(refs)do if storm_body(session,id)then stale_storm_ref=true;break end end
   end
   if storm_seated then
    local has_storm=false
    for _,row in ipairs(rows)do
     if type(row)=='table'and type(row.type)=='string'and row.type:lower()==storm then has_storm=true;break end
    end
    if not has_storm then
     for _,row in ipairs(storm_rows(world,session,me))do rows[#rows+1]=row end
    end
   end
   local v=choose_vehicle(rows,me,call(D.aim),seated,refs,role)
   if v and v.network_id and session and in_session~=false and valid_goid(session,v.network_id)then
    local listed=false
    for _,id in ipairs(refs)do if id==v.network_id then listed=true;break end end
    if not listed then table.insert(refs,1,v.network_id)end
   end
   if v and v.kind=='FRV'and session and peer and in_session~=false then
    local usable=false
    for _,id in ipairs(refs)do if frv_schema(v.profile,session,id)then usable=true;break end end
    if not usable then
     if frv_search.entity~=v.id or M.clock>=(frv_search.due or 0)then
      local id=vehicle_unit_ref(v,world,session)or owned_frv_ref(v,session,peer,rows)
      frv_search={entity=v.id,id=id,due=M.clock+.4}
     end
     local id=frv_search.id
     if not valid_goid(session,id)then id=nil end
     if id then refs[#refs+1]=id end
    end
   end
   local previous=M.hub_vehicle
   local body
   if v and v.resource==storm then
    local id=find_storm_body(v,session,peer,refs,rows)
    v.seat_ref=id
    storm_health(v,session,id)
    local source=v.health_source or (v.hp~=nil and 'damage_event')or(id and 'health_unavailable'or'no_body_reference')
    if not previous or previous.id~=v.id or previous.health_source~=source then
     log('IHUD_STORM_HEALTH entity='..v.id..' source='..source..' refs='..#refs)
    end
    v.health_source=source
    if v.hp==0 then v=nil end
   elseif v and v.resource==bastion and in_session~=false then
    body=find_bastion_body(v,session,peer,refs,rows,world)
    if body then v.seat_ref=body;v.mask=bastion_seats(session,body)end
   end
   if (v and v.kind=='TANK'and v.resource~=storm and not body)
    or (not v and not stale_storm_ref and (not previous or previous.resource~=storm))then
    local id,f,mask=tank_read(session,refs)
    if id then
     v=v or {id='tank:'..id,kind='TANK'}
     if v.hp==nil then v.hp,v.max=f[30],f[15]end
     v.mask,v.seat_ref=mask,id
    end
   end
   if v then
    v.at=M.clock
    apply_vehicle(D,v,session,refs,seated~=false and role or nil)
   elseif not previous or previous.kind~='TANK'or previous.resource==storm or stale_storm_ref
    or seated==false or M.clock-previous.at>.35 then
    apply_vehicle(D,nil)
   end
   watch_storm_damage(D,v and v.resource==storm)
  end
  local v=M.hub_vehicle
  if not v then return true end
  if sr.Window and call(sr.Window.show_cursor)==true then clear();return true end
  if ensure_gui(worlds,world)then
   local w,h=call(App.back_buffer_size)
   if type(w)=='number'and type(h)=='number'and w>0 and h>0 then render_view(v.kind,w,h)end
  end
  return true
 end
 local weapon_blocked=M.integrated_weapon_blocked
 M.integrated_weapon_blocked=function()
  local v=M.hub_vehicle
  if not v then return weapon_blocked()end
  local key=v.kind=='FRV'and (v.profile.seat_kind or (v.profile.name=='hmg_frv'and'HMG')or'FRV')or v.kind
  local seat=seat_labels[key]and seat_labels[key][v.bit]
  return v.kind=='MECH'or (v.kind=='TANK'and (v.mounted or seat=='driver'or seat=='gunner'
   or v.storm_role==2 or v.storm_role==4))
   or (v.kind=='FRV'and seat=='driver')or false
 end
end)()
