-- HD2-Addon: mods/integrated_hud/frv_seat_probe/main
-- Standalone MDL library mod. No writes to the game, the Hub or HUD state.
local OWNER='mods/integrated_hud/frv_seat_probe/main'
local sr=stingray or {}
local N,G=sr.Network or {},sr.GameSession or {}
local models={
 ['cc21c7ffd3ebefb9']='MJAkcNku',['e9cd1d0d118886af']='MJAkcNku',
 ['9b2140378640432e']='3LHk6DNB',['2d85bfe3d8717fe5']='UnZB55KL',
}
local labels={MJAkcNku='机枪', ['3LHk6DNB']='补给',UnZB55KL='喷火'}
local kinds={'un6y1d','vvhx8ga','k891elc','MJAkcNku','3LHk6DNB','UnZB55KL'}
local fields={
 {2,'r290mha','cd889dbc'}, {3,'gz3n3yj','6ff0e58a'}, {15,'terminal_interact','eef04e89'},
 {18,'network_mask','9256767e'}, {25,'pgqdzdb','20efbed4'}, {27,'motion_enabled','d49efb40'},
 {32,'is_falling','1510fa6a'}, {64,'isxcmda','b2205a6e'}
}
local active,writer,panel,shown,clock,due,provider,epoch,session,avatar,sub,subDue
local last,links,owned,job,rescan,heartbeat,errors,lines
local function call(fn,...)
 if type(fn)~='function' then return nil end
 local ok,a=pcall(fn,...)
 if ok then return a end
 if errors then errors[tostring(a):sub(1,120)]=true end
 return nil
end
local function val(v)
 if type(v)=='table' then return '{'..tostring(v[1])..','..tostring(v[2])..'}' end
 return tostring(v):sub(1,80)
end
local function log(s)
 if not writer then return end
 local ok=call(writer.write,writer,string.format('%.3f %s\n',clock,s))
 if ok then lines=lines+1;call(writer.flush,writer)
 else call(writer.close,writer);writer=nil end
end
local function change(tag,s)
 if last[tag]~=s then log(tag..' '..s);last[tag]=s end
end
local function reset()
 last,links,owned,job,rescan,heartbeat,errors={},{},{},nil,0,0,{}
 avatar,session=nil,nil
end
local function valid(id)
 return type(id)=='number' and id>=0 and id<32767 and math.floor(id)==id
end
local function exists(id)
 return session and valid(id) and call(G.game_object_exists,session,id)==true
end
local function is(id,t)
 return call(G.game_object_is_type,session,id,t)==true
end
local function get(id,name)
 return call(G.game_object_field,session,id,name)
end
local function batch(id)
 local f=call(G.game_object_field_batched,session,id,{})
 return type(f)=='table' and f or {}
end
local function at(f,i)
 if i<64 and type(f[64])=='table' and f[64][i]~=nil then return f[64][i] end
 return f[i]
end
local function schema(t)
 local info=call(N.object_info,t)
 if type(info)~='table' or type(info.fields)~='table' then return 'missing' end
 local out={}
 for _,pair in ipairs(fields)do
  local row=info.fields[pair[1]]
  local id=type(row)=='table' and row.id or nil
  if type(id)=='number' then id=string.format('%08x',id%4294967296)
  elseif id and type(id)~='string' then id=call((sr.IdString32 or {}).to_hex,id) end
  id=tostring(id):lower():gsub('^0x','')
  if id~=pair[3] then out[#out+1]=pair[1]..'='..id end
 end
 return 'fields='..#info.fields..' mismatches='..(#out==0 and 'none' or table.concat(out,','))
end
local function subscribe()
 if sub or not provider or clock<subDue then return end
 subDue=clock+2
 local D=provider
 local token=call(D.on,'entity_spawned',function(e)
  if not active or provider~=D or type(e)~='table' or type(e.entity_id)~='number' then return end
  local k=tostring(e.type):lower()
  if not (e.avatar==true or e.kind=='vehicle' or models[k]) then return end
  links[e.entity_id]=e.network_id
  log('SPAWN entity='..e.entity_id..' type='..k..' avatar='..val(e.avatar)..' net='..val(e.network_id))
 end,{owner=OWNER,id='seat_probe_spawn'})
 if type(token)=='table' then sub=token end
 change('SUBSCRIBE',sub and 'ok' or 'unavailable')
end
local function unsubscribe()
 if sub then call(sub.unsubscribe,sub) end
 sub,subDue=nil,0
end

-- Scan local objects in small batches. Do not use Hub entity IDs as GameSession IDs.
local function scan(peer)
 if not job and clock>=rescan then
  local list=call(G.objects_owned_by,session,peer)
  if type(list)~='table' then change('SCAN','owned_unavailable');rescan=clock+1;return end
  local ids={}
  for _,id in pairs(list) do
   if valid(id) then ids[#ids+1]=id end
   if #ids>=2048 then break end
  end
  table.sort(ids)
  job={ids=ids,pos=1,result={}}
 end
 if not job then return end
 for i=1,12 do
  local id=job.ids[job.pos]
  if not id then
   owned=job.result
   local text={}
   for _,o in ipairs(owned)do text[#text+1]=o.kind..'/'..o.id end
   change('SCAN','count='..#job.ids..' limit512='..tostring(#job.ids>512)..' types='..table.concat(text,','))
   job=nil;rescan=clock+1.5;return
  end
  job.pos=job.pos+1
  if exists(id) then
   for _,t in ipairs(kinds)do
    if is(id,t) then job.result[#job.result+1]={kind=t,id=id};break end
   end
  end
 end
end
local function distance(me,row)
 local a,b=me.position,row.position
 if type(a)=='table' and type(b)=='table' and a.x and a.y and a.z and b.x and b.y and b.z then
  return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2),math.abs(a.z-b.z)
 end
 return math.huge,math.huge
end
local function inspectAvatar(id,source,refs)
 if not exists(id) then return 'missing' end
 local kind=is(id,'vvhx8ga') and 'vvhx8ga' or is(id,'k891elc') and 'k891elc'
 local key='AVATAR/'..id
 change(key,'via='..source..' expected='..val(kind=='vvhx8ga')..' type='..val(kind or call(G.game_object_type,session,id)))
 if not kind then return 'unknown_type' end
 local raw=batch(id)
 local named,flat={},{}
 for _,p in ipairs(fields)do
  local v=get(id,p[2]);named[p[2]]=v
  flat[#flat+1]=p[1]..'='..val(at(raw,p[1]))
 end
 local word=type(named.gz3n3yj)=='table' and named.gz3n3yj[1]
 local role=type(word)=='string' and #word==16 and tonumber(word:sub(9,9),16) or nil
 local refCount=0
 for _,ref in pairs({named.pgqdzdb,named.isxcmda,at(raw,25)})do
  if ref~=id and valid(ref) and ref>0 and exists(ref) and not refs[ref] then
   refs[ref]=true;refCount=refCount+1
  end
 end
 local seat='nil'
 if (valid(named.terminal_interact) and named.terminal_interact>0) or named.is_falling==true then seat='blocked'
 elseif named.motion_enabled==true and refCount==0 then seat='false'
 elseif refCount>0 or named.network_mask==0 or named.r290mha==72 then seat='true'
 elseif named.motion_enabled==false then seat='motion' end
 local summary='seat='..seat..' role='..val(role)..' refs='..refCount
 change('SEAT/'..id,summary..' motion='..val(named.motion_enabled)..' mask='..val(named.network_mask)
  ..' state='..val(named.r290mha)..' flags='..val(named.gz3n3yj)..' terminal='..val(named.terminal_interact)
  ..' falling='..val(named.is_falling)..' body='..val(named.pgqdzdb)..' explicit='..val(named.isxcmda))
 change('BATCH/'..id,table.concat(flat,' ')..' flat25='..val(raw[25])..' nested25='..val(type(raw[64])=='table' and raw[64][25] or nil))
 return summary
end
local function network(me,rows,peer)
 scan(peer)
 local candidates,refs,bodies={},{},{}
 local function candidate(id,via)
  if valid(id) and not candidates[id] then candidates[id]=via end
 end
 candidate(links[me.entity],'spawn')
 candidate(me.network_id,'hub')
 local players=0
 for _,o in ipairs(owned)do
  if exists(o.id) and is(o.id,o.kind) then
   if o.kind=='un6y1d' then
    players=players+1
    local ref=get(o.id,'u4d1h9a')
    local raw=at(batch(o.id),2)
    change('PLAYER/'..o.id,'avatar='..val(ref)..' batch='..val(raw)..' live='..val(exists(ref))..' expected='..val(exists(ref) and is(ref,'vvhx8ga')))
    candidate(ref,'player');candidate(raw,'player_batch')
   elseif labels[o.kind] then bodies[o.id]='owned' end
  end
 end
 for _,o in ipairs(owned)do
  if o.kind=='vvhx8ga' or o.kind=='k891elc' then candidate(o.id,'owned') end
 end
 local summaries={}
 for id,via in pairs(candidates)do
  if #summaries==3 then break end
  summaries[#summaries+1]=id..'/'..inspectAvatar(id,via,refs)
 end
 table.sort(summaries)
 local reftext={}
 for ref in pairs(refs)do
  bodies[ref]='seat';reftext[#reftext+1]=tostring(ref)
 end
 table.sort(reftext)
 local state='players='..players..' avatars='..table.concat(summaries,',')..' targets='..table.concat(reftext,',')
 change('LOCAL',state)
 for _,row in ipairs(rows)do
  local net=row.network_id or links[row.entity]
  if valid(net) then bodies[net]=refs[net] and 'hub+seat' or 'hub' end
 end
 local count=0
 for id,via in pairs(bodies)do
  if count>=4 then break end
  if exists(id) then
   local kind
   for t in pairs(labels)do if is(id,t) then kind=t;break end end
   local s='source='..via..' type='..val(kind or call(G.game_object_type,session,id))
   if kind then
    count=count+1
    local raw=batch(id)
    local mask,hp,max=get(id,'n5jmvf'),get(id,'health'),get(id,'byobdbc')
    s=s..' mask='..val(mask)..' hp='..val(hp)..'/'..val(max)..' batchMask='..val(at(raw,15))
      ..' batchHP='..val(at(raw,kind=='3LHk6DNB' and 24 or 25))..'/'..val(at(raw,10))
   end
   change('BODY/'..id,s)
  else change('BODY/'..id,'missing via='..via) end
 end
 return state,count
end
local function sample()
 local D=rawget(_G,'HD2Data')
 if D~=provider then unsubscribe();reset();provider,epoch=D,nil end
 if type(D)~='table' or call(D.ready)~=true then
  change('WAIT','hub');return '等待 HD2 Data Hub'
 end
 local phase=call(D.mission)
 if type(phase)~='table' or phase.in_mission~=true then
  if epoch~=nil then unsubscribe();reset();epoch=nil end
  change('WAIT','mission');return '等待进入任务'
 end
 if phase.epoch~=epoch then
  reset();epoch=phase.epoch
  local b=call(D.build) or {}
  log('MISSION epoch='..val(epoch)..' build='..val(b.key or b.build)..' hub='..val(D.version))
 end
 subscribe()
 local me=call(D.player)
 local all=call(D.entities)
 if type(me)~='table' or me.is_local~=true or me.life~='alive' or not me.entity then
  change('WAIT','avatar');return '等待本地角色'
 end
 local s,peer=call(N.game_session),call(N.peer_id)
 local inGame=s and call(G.in_session,s)
 if session~=s or avatar~=me.entity then
  if session and s~=session then links={} end
  session,avatar=s,me.entity
  last,owned,job,rescan,heartbeat={},{},nil,0,0
  log('LOCAL_CHANGE entity='..val(avatar)..' player='..val(me.player_entity)..' type='..val(me.type))
 end
 local netOK=s and peer and inGame~=false
 change('GATES','session='..tostring(s~=nil)..' peer='..tostring(peer~=nil)..' in_session='..val(inGame)
   ..' entity_api='..type(all)..' spawn='..val(links[avatar])..' hub_net='..val(me.network_id))
 local rows,near,vehicles={},0,{}
 local best,dist=nil,math.huge
 local held=type(me.weapon)=='table' and me.weapon.entity or nil
 local aim=call(D.aim)
 local aimed=type(aim)=='table' and aim.avatar==me.entity and aim.weapon or nil
 for _,row in ipairs(type(all)=='table' and all or {})do
  local key=type(row)=='table' and tostring(row.type):lower()
  if key and (models[key] or row.kind=='vehicle') then
   local xy,dz=distance(me,row)
   local live=row.life~='dead' and row.health~=0
   local range=xy<=4.2 and dz<=3.6
   if live and range and row.kind=='vehicle' then near=near+1 end
   if models[key] or xy<=12 then
    local mounted=false
    for _,w in pairs(type(row.weapons)=='table' and row.weapons or {})do
     if type(w)=='table' and w.entity and (w.entity==held or w.entity==aimed) then mounted=true end
    end
    vehicles[#vehicles+1]=val(row.entity)..'/'..key
    change('HUB/'..val(row.entity),'type='..key..' kind='..val(row.kind)..' life='..val(row.life)
      ..' hp='..val(row.health)..'/'..val(row.health_max)..' net='..val(row.network_id)..' spawn='..val(links[row.entity])
      ..' within4.2='..val(range)..' within3.4='..val(xy<=3.4 and dz<=3.6)..' mounted='..val(mounted))
    if models[key] then
     rows[#rows+1]=row
     if live and xy<dist then best,dist=row,xy end
    end
   end
  end
 end
 table.sort(vehicles)
 change('VEHICLES','FRV='..#rows..' near='..near..' list='..table.concat(vehicles,','))
 change('HELD','entity='..val(held)..' aim='..val(aimed)..' slot='..val(type(me.weapon)=='table' and me.weapon.slot or nil))
 local state,count='network_wait',0
 if netOK then state,count=network(me,rows,peer) end
 if clock>=heartbeat then
  heartbeat=clock+2
  if netOK then change('SCHEMA',schema('vvhx8ga')) end
  local xy,dz=distance(me,best or {})
  log('TICK entity='..val(avatar)..' FRV='..#rows..' typed='..count..' near='..near..' closest='..val(best and best.entity)
    ..string.format(' xy=%.2f dz=%.2f ',xy,dz)..state)
  for err in pairs(errors)do change('API_ERROR/'..err,'observed') end
  errors={}
 end
 if best then
  return labels[models[best.type:lower()]]..' FRV #'..val(best.entity)..'  HP '..val(best.health)..'/'..val(best.health_max)..'  '..string.format('%.1f m',dist)
 end
 return 'Hub 未找到有效 FRV  /  网络车体 '..count
end
local function draw(status)
 local mdl=rawget(_G,'MDL3') or rawget(_G,'MDL')
 if not panel and type(mdl)=='table' and type(mdl.gui)=='table' then
  panel=call(mdl.gui.canvas,{layer=95,units='reference'})
 end
 if not panel then return end
 local title=writer and 'FRV 上下车诊断  ·  记录中' or 'FRV 上下车诊断  ·  日志打开失败'
 if shown==title..status then return end
 panel:begin()
 panel:rect(32,118,438,60,{14,18,22,220})
 panel:text(title,44,125,{size=16,color=writer and {135,237,191} or {255,150,130}})
 panel:text(status,44,150,{size=15,color={240,242,240}})
 panel:finish()
 shown=title..status
end
local function stop()
 active=false
 unsubscribe()
 if panel then call(panel.destroy,panel) end
 if writer then log('STOP lines='..lines);call(writer.close,writer) end
 panel,writer,shown,provider,epoch=nil,nil,nil,nil,nil
 reset()
end
return {
 name='FRV 上下车诊断',version='0.1.0',author='2375120981',
 description='配合集成 HUD 记录本地座位、角色引用和 FRV 血量。需要 HD2 Data Hub。',
 on_enable=function()
  stop()
  clock,due,lines,active=0,0,0,true
  local root=call(os.getenv,'APPDATA')
  if root then writer=call(io.open,root..'/Arrowhead/Helldivers2/IntegratedHUD-FRV-SeatProbe.log','a') end
  log('START version=0.1.0 utc='..val(call(os.date,'!%Y-%m-%dT%H:%M:%SZ'))..' pid='..val(call((sr.Application or {}).process_id)))
 end,
 on_update=function(_,dt)
  if not active then return end
  clock=clock+(type(dt)=='number' and dt>0 and math.min(dt,.5) or 1/60)
  if clock<due then return end
  due=clock+.1
  local ok,status=pcall(sample)
  if not ok then change('ERROR',val(status));status='采样异常，详情见日志' end
  call(draw,status)
 end,
 on_disable=stop
}
