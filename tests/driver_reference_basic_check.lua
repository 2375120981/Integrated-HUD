-- One bounded original-core workflow. No appdata IO or game process access.
local sr={Application={},Network={},GameSession={},World={},Gui={}}
local A,N,G,W,Q=sr.Application,sr.Network,sr.GameSession,sr.World,sr.Gui
sr.Vector2=function(...)return {...}end;sr.Vector3=function(...)return {...}end;sr.Color=function(...)return {...}end
sr.Window={show_cursor=function()return false end}
local world_main,world_overlay='simulation','overlay'
A.worlds=function()return {world_main,world_overlay}end;A.main_world=function()return world_main end
A.back_buffer_size=function()return 1920,1080 end
A.can_get=function()return true end
sr.IdString64={from_hex=function(s)return s end}
N.game_session=function()return 1 end;N.peer_id=function()return 0 end
local native={batch=0,field=0,owned=0};local per_id={}
local measurements={}
local motion=true;local types={[0]='un6y1d',[10]='gl7xl2w',[100]='3LHk6DNB'}
local fields={[10]={[64]={[25]=32767}},[100]={[10]=2400,[15]=127,[20]={},[24]=2400,[25]=255,[52]=0}}
G.in_session=function()return true end;G.objects_owned_by=function()native.owned=native.owned+1;return {0,10,100}end
G.game_object_exists=function(_,id)return types[id]~=nil end
G.game_object_is_type=function(_,id,t)return types[id]==t end
G.game_object_field=function(_,id,key)
 native.field=native.field+1
 if id==0 and key=='baegche'then return 10 end
 if id==10 then if key=='motion_enabled'then return motion elseif key=='rotation_enabled'then return true
  elseif key=='gls4w9b'then return 100 elseif key=='state'then return 0 end end
end
G.game_object_field_batched=function(_,id)native.batch=native.batch+1;per_id[id]=(per_id[id]or 0)+1;return fields[id]end
-- Use the declaration carried by the original core, not our previous adapter.
local declaration=assert(CORE_SOURCE:match('%["9b2140378640432e"%]=%{name="supply_frv",t="3LHk6DNB",fields=%{([^}]+)%}'))
N.object_info=function(t)
 if FLAMER_FRV_SOURCE and t=='UnZB55KL'then
  local spec=assert(loadstring(FLAMER_FRV_SOURCE))();local f={}
  for i,h in ipairs(spec.fields)do f[i]={id=h}end;return {fields=f}
 end
 if t=='3LHk6DNB'then local f={};for h in declaration:gmatch('"([0-9a-f]+)"')do f[#f+1]={id=h}end;return {fields=f}end
end
local pools={};local serial,created,destroyed=0,0,0;local gui_world
W.create_screen_gui=function(world,option,x,y)
 assert(option=='scale'and x==1 and y==1);gui_world=world;local gui={};pools[gui]={};return gui
end
W.destroy_gui=function(world,gui)assert(pools[gui]);pools[gui]=nil end
Q.triangle=function(gui,a,b,c,z,color,material,...)
 assert(pools[gui]and material=='mods/driver_hud/solid');serial=serial+1;pools[gui][serial]={a,b,c,color};created=created+1;return serial
end
Q.destroy_triangle=function(gui,id)assert(pools[gui]and pools[gui][id]);pools[gui][id]=nil;destroyed=destroyed+1 end
local native_texts,native_icons={},{}
local baked_texts,baked_icons={},{}
Q.text_extents=function(_,text,font,size)
 assert(font=='content/fonts/fs_sinclair_medium_runtime')
 return {0,0},{#text*size*.5,size*.75}
end
local function native_handle(gui,color)
 serial=serial+1;created=created+1
 pools[gui][serial]={{-10,0,-10},{-10,0,-10},{-10,0,-10},color}
 return serial
end
Q.text=function(gui,text,font,size,material,at,color)
 assert(font=='content/fonts/fs_sinclair_medium_runtime'and material=='content/fonts/runtime_font')
 native_texts[#native_texts+1]=text;return native_handle(gui,color)
end
Q.bitmap_uv=function(gui,material,uv0,uv1,at,size,color)
 assert(at[3]==4 and size[1]>0 and uv0[1]==0 and uv1[1]==1)
 native_icons[#native_icons+1]=material;return native_handle(gui,color)
end
Q.destroy_text=Q.destroy_triangle;Q.destroy_bitmap=Q.destroy_triangle
local env
local weapon_view={value=nil}
env=setmetatable({stingray=sr,os={getenv=function()return nil end},io={},update=function()end,shutdown=function()end,
 require=function(name)
  if NATIVE_UI_SOURCE and name=='mods/integrated_hud/driver_reference/weapon_art_ui'then
   local f=assert(loadstring(NATIVE_UI_SOURCE));setfenv(f,env);local module=f();local new=module.new
   module.new=function(...)
    local obj=new(...);local text,icon=obj.text,obj.icon
    obj.text=function(gui,emit,s,...)baked_texts[#baked_texts+1]=s;return text(gui,emit,s,...)end
    obj.icon=function(gui,emit,s,...)baked_icons[#baked_icons+1]=s;return icon(gui,emit,s,...)end
    return obj
   end
   return module
  end
  if FLAMER_FRV_SOURCE and name=='mods/integrated_hud/driver_reference/flamer_frv_data'then return assert(loadstring(FLAMER_FRV_SOURCE))()end
  if WEAPON_ART_SOURCE and name=='mods/integrated_hud/driver_reference/weapon_art'then return assert(loadstring(WEAPON_ART_SOURCE))()end
  if PRESENTATION_SOURCE and name=='mods/integrated_hud/driver_reference/weapon_presentation'then return assert(loadstring(PRESENTATION_SOURCE))()end
  if WEAPON_SOURCE and name=='mods/integrated_hud/driver_reference/weapon_reader'then
   if WEAPON_RENDER_TEST then return {new=function()return {update=function()if weapon_view.fail then error("simulated weapon read failure")end;return weapon_view.value end,hide=function()end}end}end
   local f=assert(loadstring(WEAPON_SOURCE));setfenv(f,env);return f()
  end
  if WEAPON_DATA_SOURCE and name=='mods/integrated_hud/driver_reference/weapon_data'then return assert(loadstring(WEAPON_DATA_SOURCE))()end
  if WEAPON_LAYOUT_SOURCE and name=='mods/integrated_hud/driver_reference/weapon_layout'then return assert(loadstring(WEAPON_LAYOUT_SOURCE))()end
  if MECH_STYLE_SOURCE and name=='mods/integrated_hud/driver_reference/mech_style_data'then return assert(loadstring(MECH_STYLE_SOURCE))()end
  if MECH_BINDING_SOURCE and name=='mods/integrated_hud/driver_reference/mech_binding'then
   local module=assert(loadstring(MECH_BINDING_SOURCE));setfenv(module,env);return module()
  end
  if MECH_SOURCE and name=='mods/integrated_hud/driver_reference/mech_trace'then
   local module=assert(loadstring(MECH_SOURCE));setfenv(module,env);return module()
  end
  assert(STYLE_SOURCE and name=='mods/integrated_hud/driver_reference/own_style_data','unexpected require')
  return assert(loadstring(STYLE_SOURCE))()
 end},{__index=_G})
env._G=env
local f=assert(loadstring(CORE_SOURCE,'@original_driver_core'));setfenv(f,env)
local result=f();assert(result.installed and env.__DRIVER_HUD_INSTALLED)
local function check_view_switch(kind)
 if not result.set_views then return end
 result.set_views(kind~='FRV',kind~='TANK',kind~='MECH')
 for _,pool in pairs(pools)do assert(next(pool)==nil,'view switch did not clear immediately: '..kind)end
 for _=1,2 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'disabled view was redrawn: '..kind)end
 result.set_views(true,true,true)
 for _=1,2 do env.update(.1)end
 local active=0;for _,pool in pairs(pools)do for _ in pairs(pool)do active=active+1 end end
 assert(active>0,'view did not recover: '..kind)
 measurements['independent_'..kind..'_switch']=true
end
for _=1,30 do env.update(.1)end
motion=false;fields[100][15]=119
for _=1,30 do env.update(.1)end
assert(gui_world==world_overlay,'original non-main-world GUI selection not exercised')
assert(created>0,'original FRV renderer did not create geometry')
check_view_switch('FRV')
local before=created
for _=1,20 do env.update(.1)end
assert(created==before,'unchanged original FRV unexpectedly rebuilt')
fields[100][24]=1200
for _=1,5 do env.update(.1)end
assert(created>before and destroyed>0,'original health change did not replace geometry')
motion=true;fields[100][15]=127
for _=1,10 do env.update(.1)end
for _,pool in pairs(pools)do assert(next(pool)==nil,'original exit did not clear geometry')end
-- Reproduce both captured no-direct-reference supply-FRV rear entries.
for _,rear_mask in ipairs({126,125})do
 fields[100][15]=127;motion=true
 for _=1,12 do env.update(.1)end
 fields[100][15]=rear_mask;motion=false
 for _=1,15 do env.update(.1)end
 local active,self_color=0,false
 for _,pool in pairs(pools)do for _,tri in pairs(pool)do
  active=active+1
  if tri[4][2]==255 and tri[4][3]==145 and tri[4][4]==48 then self_color=true end
 end end
 assert(active>0 and self_color,'captured supply FRV rear entry or local seat highlight failed')
 motion=true;fields[100][15]=127
 for _=1,10 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'supply rear exit did not clear')end
end
if FLAMER_FRV_SOURCE then
 -- Same proven binding and renderer, new exact schema, only two front cells.
 G.objects_owned_by=function()native.owned=native.owned+1;return {0,10,200}end
 types[200]='UnZB55KL';fields[200]={[10]=2900,[15]=7,[20]={509,510},[25]=2900,[26]=-1,[53]=0}
 motion=true;for _=1,15 do env.update(.1)end
 local function active_geometry()
  local count,orange=0,false
  for _,pool in pairs(pools)do for _,tri in pairs(pool)do
   count=count+1;if tri[4][2]==255 and tri[4][3]==145 and tri[4][4]==48 then orange=true end
  end end
  return count,orange
 end
 fields[200][15]=5;motion=false;for _=1,15 do env.update(.1)end
 local count,orange=active_geometry();assert(count>0 and orange,'flamer driver binding/highlight missing')
 before=created;for _=1,10 do env.update(.1)end;assert(created==before,'stable flamer GUI rebuilt')
 fields[200][15]=3;for _=1,10 do env.update(.1)end
 count,orange=active_geometry();assert(count>0 and orange,'flamer passenger binding/highlight missing')
 fields[200][15]=6;for _=1,10 do env.update(.1)end
 assert(active_geometry()==0,'flamer gunner should not draw vehicle HUD')
 fields[200][15]=5;for _=1,10 do env.update(.1)end
 assert(active_geometry()>0,'flamer front HUD did not recover from gunner')
 motion=true;fields[200][15]=7;for _=1,10 do env.update(.1)end
 assert(active_geometry()==0,'flamer exit left stale HUD')
 types[200]=nil;fields[200]=nil
 G.objects_owned_by=function()native.owned=native.owned+1;return {0,10,100}end
 measurements.flamer_front_seats_and_gunner_hidden=true
 measurements.flamer_cached_gui_and_exit=true
end
if STYLE_SOURCE then
 -- The styled tank still uses the original core's binding, GUI and cleanup.
 types[298]='rHVbvgIu';types[299]='fZwFCDKT';types[300]='tank'
 fields[300]={[15]=8000,[22]=14,[30]=8000,[56]={298,299}}
 fields[10][64][25]=300
 G.objects_owned_by=function()native.owned=native.owned+1;return {0,10,298,299}end
 motion=false
 for _=1,30 do env.update(.1)end
 local active=0;local self_color=false
 for _,pool in pairs(pools)do for _,tri in pairs(pool)do
  active=active+1
  for i=1,3 do local p=tri[i]
   assert(p[1]>=1300 and p[1]<=1440 and p[3]>=15 and p[3]<=200,'tank is outside the FRV anchor or emitted old geometry')
  end
  if tri[4][2]==255 and tri[4][3]==145 and tri[4][4]==48 then self_color=true end
 end end
 assert(active>100 and self_color,'tank shape or local seat absent')
 check_view_switch('TANK')
 local weapon_before=(per_id[298]or 0)+(per_id[299]or 0)
 before=created;for _=1,10 do env.update(.1)end;assert(created==before,'unchanged styled tank rebuilt')
 measurements.metric_old_tank_steady_weapon_batches=(per_id[298]or 0)+(per_id[299]or 0)-weapon_before
 if PERF_EXPECTED then assert(measurements.metric_old_tank_steady_weapon_batches==0,'unused old tank weapons still sampled')end
 fields[300][22]=13;fields[300][30]=4000
 for _=1,10 do env.update(.1)end;assert(created>before,'styled tank seat/health change failed')
 motion=true;fields[300][22]=15
 for _=1,10 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'styled tank exit did not clear')end
end
-- A fresh five-child tank with no avatar reference and no legacy weapon
-- types must bind on its first gunner entry, before visiting any other seat.
if MECH_BINDING_SOURCE then
 local children={681,684,686,690,696}
 for _,id in ipairs(children)do types[id]='new_tank_child';fields[id]={}end
 types[700]='new_tank_hull'
 fields[700]={[15]=8000,[22]=15,[30]=8000,[56]=children}
 fields[10][64][25]=32767
 G.objects_owned_by=function()native.owned=native.owned+1;return {0,10,681,684,686,690,696,700}end
 motion=true
 for _=1,20 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'tank discovery displayed while walking')end
 fields[700][22]=13;motion=false
 for _=1,20 do env.update(.1)end
 local active,self_color=0,false
 for _,pool in pairs(pools)do for _,tri in pairs(pool)do
  active=active+1
  if tri[4][2]==255 and tri[4][3]==145 and tri[4][4]==48 then self_color=true end
 end end
 assert(active>100 and self_color,'fresh tank gunner entry needs previous seat visit')
 local weapon_before=0;for _,id in ipairs(children)do weapon_before=weapon_before+(per_id[id]or 0)end
 for _=1,10 do env.update(.1)end
 local after=0;for _,id in ipairs(children)do after=after+(per_id[id]or 0)end
 measurements.metric_new_tank_steady_child_batches=after-weapon_before
 if PERF_EXPECTED then assert(after==weapon_before,'unused new tank children still sampled')end
 -- Health and destruction still have to work without weapon/variant updates.
 fields[700][30]=4000;before=created
 for _=1,5 do env.update(.1)end;assert(created>before,'optimized tank health did not redraw')
 fields[700][30]=0
 for _=1,5 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'zero-health tank remained visible')end
 motion=true;fields[700][22]=15
 for _=1,10 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'fresh tank gunner exit did not clear')end
end
if MECH_BINDING_SOURCE then
 types[498]='arm';types[499]='arm';types[500]='mech';fields[498]={};fields[499]={}
 fields[500]={[19]={[3]=6000,[6]={498,499}},[27]=10,[28]='position',[56]=1800,[65]=1800,[76]=3}
 fields[100][15]=127
 fields[10][64][25]=32767;G.objects_owned_by=function()native.owned=native.owned+1;return {0,10,100,498,499,500}end
 -- Exercise the real original-core idle hook before entry, no walking GUI.
 for _=1,10 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'prewarm drew while walking')end
 motion=false
 for _=1,6 do env.update(.1)end
 local active=0;for _,pool in pairs(pools)do for _,tri in pairs(pool)do
  active=active+1
  for i=1,3 do assert(tri[i][1]>1270 and tri[i][1]<1470 and tri[i][3]>=0 and tri[i][3]<210,'mech outside shared vehicle anchor')end
 end end
 assert(active>100 and active<500,'whole mech did not render or unexpected module geometry')
 check_view_switch('MECH')
 local owned_before,field_before=native.owned,native.field
 before=created;for _=1,10 do env.update(.1)end;assert(created==before,'stable whole mech rebuilt')
 measurements.metric_mech_steady_owned_calls=native.owned-owned_before
 measurements.metric_mech_steady_field_calls=native.field-field_before
 if PERF_EXPECTED then assert(native.owned-owned_before<=5,'mech ownership cache not used')end
 -- A remote player enters the remembered FRV while the local mech stays put.
 before=created;fields[100][15]=119
 for _=1,15 do env.update(.1)end
 assert(created==before,'teammate FRV seat change stole the proven local mech HUD')
 fields[500][56]=1170;for _=1,5 do env.update(.1)end;assert(created>before,'mech total health redraw failed')
 measurements.mech_priority_over_remote_frv_seat_change=true
 motion=true;for _=1,10 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'mech exit did not clear')end
end
if WEAPON_RENDER_TEST then
 -- Functional GUI lifecycle check: stable arcs reuse handles; vehicle entry
 -- and menu opening remove the foot layer without touching stale GUI owners.
 G.objects_owned_by=function()return {0,10}end
 motion=true
 weapon_view.value={id=20,ammo_ratio=.6,heat_ratio=.4,mode='AUTO',rounds=18}
 for _=1,5 do env.update(.1)end
 local active=0;for _,pool in pairs(pools)do for _ in pairs(pool)do active=active+1 end end
 assert(active>0,'weapon arc did not draw')
 assert(#baked_texts>0 and #native_texts==0,'bundled font did not replace native text')
 for _,s in ipairs(baked_texts)do assert(s~='AUTO'and s~='SEMI','fire mode label still visible')end
 weapon_view.value.weapon_mode='FLAK';env.update(.1)
 assert(baked_icons[#baked_icons]=='FLAK' and #native_icons==0,'bundled FLAK icon was not selected')
 local standalone=assert(loadstring(NATIVE_UI_SOURCE))()
 local all_art=assert(loadstring(WEAPON_ART_SOURCE))()
 for name in pairs(all_art.icons)do
  local xmin,ymin,xmax,ymax=math.huge,math.huge,-math.huge,-math.huge
  local ui=standalone.new(all_art,function(x0,y0,x1,y1,x2,y2,a,c)
   if c[1]~=218 then return end
   xmin=math.min(xmin,x0,x1,x2);xmax=math.max(xmax,x0,x1,x2)
   ymin=math.min(ymin,y0,y1,y2);ymax=math.max(ymax,y0,y1,y2)
  end,function()end)
  ui.icon(nil,nil,name,0,0,34,1)
  assert(xmax-xmin<=34.001 and ymax-ymin<=34.001,'icon exceeds shared size box: '..name)
  if name=='FLAK'then assert(ymax-ymin>33 and ymax-ymin<=34.001,'FLAK reference height changed')end
 end
 weapon_view.value.functional_status='SAFE';env.update(.1)
 assert(baked_texts[#baked_texts]=='SAFE','safe status not restored')
 weapon_view.value.functional_status='';env.update(.1)
 local mode_calls=#baked_icons
 weapon_view.value.rounds=17;env.update(.1)
 assert(#baked_icons==mode_calls,'ammo change rebuilt unchanged icon group')
 local function check_single_arc(r,g,b)
  local count=0
  for _,pool in pairs(pools)do for _,tri in pairs(pool)do
   if tri[1][1]>1090 and tri[1][1]<1125 and tri[1][3]>480 and tri[4][2]~=0 and tri[4][1]>100 then
    count=count+1
    assert(tri[4][2]==r and tri[4][3]==g and tri[4][4]==b,'wrong arc state or stacked arcs')
   end
  end end
  assert(count>0 and count<=40,'expected one partially filled 20-segment ring')
 end
 check_single_arc(236,190,72)
 weapon_view.value.overheated=true;env.update(.1);check_single_arc(235,60,45)
 weapon_view.value.heat_ratio=nil;weapon_view.value.overheated=false;env.update(.1);check_single_arc(218,222,219)
 weapon_view.value.reloading=true;env.update(.1)
 for _,pool in pairs(pools)do assert(next(pool)==nil,'weapon HUD remained during reload')end
 weapon_view.value.reloading=false;env.update(.1);check_single_arc(218,222,219)
 before=created;for _=1,5 do env.update(.1)end;assert(created==before,'stable weapon arcs rebuilt every tick')
 weapon_view.fail=true;env.update(.1)
 for _,pool in pairs(pools)do assert(next(pool)==nil,'weapon read failure left stale geometry')end
 weapon_view.fail=false;env.update(.1)
 sr.Window.show_cursor=function()return true end
 for _=1,3 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'weapon HUD stayed on menu')end
 sr.Window.show_cursor=function()return false end
 for _=1,3 do env.update(.1)end
 motion=false
 for _=1,10 do env.update(.1)end
 for _,pool in pairs(pools)do assert(next(pool)==nil,'weapon HUD stayed inside vehicle')end
 weapon_view.value=nil
end
if result.set_views and CORE_SOURCE:find('update_hub_vehicle',1,true)then
 local old_field,old_info=G.game_object_field,N.object_info
 local scene={in_mission=true,epoch=30}
 local pos={x=1,y=2,z=3}
 local me={entity=59001,is_local=true,life='alive',position=pos}
 local frv={entity=59002,type='9B2140378640432E',kind='vehicle',life='alive',position=pos,health=1200,health_max=2400}
 local tank={entity=59003,type='16474112801385B6',kind='vehicle',life='alive',position=pos,health=5000,health_max=8000,
  weapons={{entity=59004}}}
 local mech={entity=59005,type='79E4B3D2DA5E45E3',kind='vehicle',life='alive',position=pos,health=950,health_max=1800}
 local rows={frv}
 local ref,body_ref,terminal,spawn,new_wheel_band,damage
 local role=0
 local unsubscribed=false
 types[10]='vvhx8ga'
 fields[10]={[64]={[25]=32767}}
 fields[100][24]=frv.health
 fields[100][15]=119
 G.objects_owned_by=function()return {0,10,100}end
 G.game_object_field=function(s,id,name)
  if id==0 and name=='u4d1h9a'then return 10 end
  if id==10 then
   if name=='isxcmda'then return ref end
   if name=='pgqdzdb'then return body_ref end
   if name=='network_mask'then return motion and 255 or 0 end
   if name=='terminal_interact'then return terminal end
   if name=='gz3n3yj'then return {'00000000'..role..'0000000'}end
  end
  if id==100 and name=='b93vtpd'then return new_wheel_band end
  return old_field(s,id,name)
 end
 N.object_info=function(t)
  if t=='vvhx8ga'then return {fields={{id=0xd49efb40},{id='9256767e'},{id='b2205a6e'},{id='eef04e89'},{id='20efbed4'},{id='6ff0e58a'}}}end
  if t=='3LHk6DNB'then return {fields={[10]={id='9ddf0683'},[15]={id='788b9753'},
    [24]={id='cb0453ea'},[28]={id='9d550ad3'},[55]={id='da1ad977'}}}end
  if t=='gy7kqp'then return {fields={[27]={id=0x788b9753}}}end
  return old_info(t)
 end
 env.HD2Data={
  ready=function()return true end,build=function()return {key='6b1875f4:0356e000:6b18354f'}end,
  mission=function()return scene end,player=function()return me end,entities=function()return rows end,
  on=function(name,callback)
   if name=='entity_damaged'then
    damage=callback
    return {unsubscribe=function()damage=nil end}
   end
   assert(name=='entity_spawned');spawn=callback
   return {unsubscribe=function()unsubscribed=true end}
  end,
 }
 local function drawn()
  for _,pool in pairs(pools)do if next(pool)then return true end end
  return false
 end
 motion=true
 env.update(.1);assert(not drawn(),'standing beside a vehicle enabled the HUD')
 -- Supply FRV, 2026-12-16. No avatar spawn link, no direct seat reference.
 -- The body has a separate spawn link. All passenger roles are 1.
 do
  local info,read= N.object_info,G.game_object_field
  local lookups=0
  N.object_info=function(t)
   if t=='k891elc'then lookups=lookups+1;return info('vvhx8ga')end
   return info(t)
  end
  G.game_object_field=function(s,id,name)
   if id==10 then
    if name=='pgqdzdb'then return 32767 end
    if name=='isxcmda'then return 'isxcmda' end
    if name=='network_mask'then return motion and 1 or 0 end
   end
   return read(s,id,name)
  end
  types[10]='k891elc';terminal=32767
  frv.position={x=1.75,y=2,z=3.53};frv.health=2400
  fields[100][24]=2400;fields[100][15]=127
  spawn({entity_id=frv.entity,type=frv.type,network_id=100})
  result.set_views(true,true,true,'bars')
  for _,mask in ipairs({119,111,126,125,119})do
   motion=false;role=mask==119 and 2 or 1;fields[100][15]=mask
   env.VEHICLE_TEXT_TEST={}
   for i=1,8 do env.update(.1)end
   assert(drawn()and env.VEHICLE_TEXT_TEST['2400 / 2400'],'missing FRV health with k891elc mask '..mask)
   assert(result.weapon_blocked()==(mask==119),'wrong FRV driver status for '..mask)
   if mask==119 then
    frv.health=2300;env.update(.1)
    assert(env.VEHICLE_TEXT_TEST['2300 / 2400'],'FRV health did not refresh')
    frv.health=2400
   end
   motion=true;role=0;fields[100][15]=127
   env.update(.1);assert(not drawn(),'FRV bars remained after exit')
  end
  assert(lookups==1,'must use and cache the actual avatar schema')
  types[10]='unknown';motion=false;role=2
  for i=1,8 do env.update(.1)end
  assert(not drawn(),'unknown avatar activated FRV proximity fallback')
  types[10]='vvhx8ga';motion=true;role=0;terminal=nil
  N.object_info,G.game_object_field=info,read
  frv.health=1200;frv.position=pos;fields[100][24]=1200;fields[100][15]=119
  result.set_views(true,true,true,'silhouette')
  for i=1,8 do env.update(.1)end
  measurements.frv_alternate_avatar_five_seat_entries=true
 end
 motion=false;body_ref=100
 fields[100][64]={[28]=255,[55]=0}
 env.update(.1);assert(drawn()and result.weapon_blocked(),'Hub FRV and local driver did not bind')
 check_view_switch('FRV')
 before=created;frv.health=1100;fields[100][24]=1100
 env.update(.1);assert(created>before,'Hub FRV health update did not redraw')
 before=created;fields[100][64][28]=252
 env.update(.1);assert(created>before,'shifted nested wheel band did not update wheel HUD')
 before=created;fields[100][64][55]=16384
 env.update(.1);assert(created>before,'shifted detachment flag did not update wheel HUD')
 body_ref=nil
 assert(spawn,'vehicle identity events not subscribed')
 spawn({entity_id=frv.entity,type=frv.type,network_id=100})
 fields[100][64][28]=nil;fields[100][10]=1500;new_wheel_band=243
 before=created
 env.update(.1);assert(created>before,'Hub network link or named wheel field fallback failed on max HP mismatch')
 -- The seat can point at a gun. The only local typed hull of the only live
 -- matching Hub model still supplies wheel data, including compound fields.
 frv.entity=59012
 types[98]='frv_turret';body_ref=98
 fields[100][64][28]={'00000000000000fc'}
 env.update(.1)
 before=created;fields[100][64][28]={'00000000000000f0'}
 env.update(.1);assert(created>before,'wrong seat reference blocked compound wheel state from the local hull')
 local function zone(index,hash,hp,dead)
  return {index=index,hash=hash,health=hp,max=350,destroyed=dead==true}
 end
 local zones={zone(3,'f12186b7',350),zone(1,4090167469,86),
  zone(0,'0xFED0A478',218),zone(2,3334407593,0,true)}
 env.HD2Data.zones=function(entity)
  assert(entity==frv.entity,'wheel zones queried on an unrelated entity')
  return zones
 end
 body_ref=nil
 G.objects_owned_by=function()return {0,10}end
 for i,resource in ipairs({'CC21C7FFD3EBEFB9','E9CD1D0D118886AF','9B2140378640432E','2D85BFE3D8717FE5'})do
  frv.entity,frv.type=59020+i,resource
  env.FRV_WHEEL_TEST={}
  env.update(.1)
  local wheels=env.FRV_WHEEL_TEST
  assert(wheels[1] and wheels[1].ratio==218/350 and wheels[1].precision=='HUB_ZONES','left front HP missing: '..resource)
  assert(wheels[2].ratio==86/350 and wheels[4].ratio==1,'right tire HP assigned to wrong slot: '..resource)
  assert(wheels[3].kind=='hub','destroyed left rear did not show a rim: '..resource)
 end
 env.VEHICLE_TEXT_TEST={}
 env.VEHICLE_METER_TEST={}
 env.FRV_WHEEL_TEST={}
 result.set_views(true,true,true,'bars')
 assert(not drawn(),'old FRV style remained after switching')
 env.update(.1)
 local labels,meters=env.VEHICLE_TEXT_TEST,env.VEHICLE_METER_TEST
 local hp_label='1100 / 2400'
 local text=labels[hp_label]
 assert(text and next(labels)==hp_label and next(labels,hp_label)==nil,'wheel health drew individual numeric labels')
 assert(#meters==5 and meters[1].width==300,'FRV health-bar style omitted hull or tire meters')
 local hull,lf,rf,lr,rr=unpack(meters)
 assert(lf.ratio==218/350 and rf.ratio==86/350 and lr.ratio==0 and rr.ratio==1,
  'FRV tire meters did not follow the four wheel positions')
 assert(lf.x==lr.x and rf.x==rr.x and lf.x+lf.width<960 and rf.x>960
  and lf.y==rf.y and lr.y==rr.y and lf.y>hull.y+16 and lr.y+8<hull.y,
  'FRV tire meters were not arranged at the corners of the hull meter')
 assert(math.abs(text.x+#hp_label*text.size*.3-960)<.01 and text.valign=='middle'
  and math.abs(1080-text.y-hull.y-28)<.01,'hull text was not centered above the meter')
 assert(math.abs(hull.y-133.8)<.01,'health-bar group did not use the lowered anchor')
 assert(next(env.FRV_WHEEL_TEST)==nil,'FRV silhouette was rendered in health-bar style')
 before=created;env.update(.1);assert(created==before,'stable health bars were redrawn')
 result.set_views(true,true,true,'silhouette')
 env.update(.1);assert(env.FRV_WHEEL_TEST[1]and drawn(),'switching back did not restore the silhouette')
 zones={zone(0,'fed0a478',218),zone(0,'fed0a478',86),zone(1,'fed0a478',218),
  zone(2,'c6bf05a9',0),zone(3,'f12186b7',math.huge)}
 env.update(.1)
 local wheels=env.FRV_WHEEL_TEST
 assert(wheels[1].kind=='unknown'and wheels[2].kind=='unknown'and wheels[4].kind=='unknown',
  'duplicate, mismatched or invalid wheel zone accepted')
 assert(wheels[3].kind=='tire'and wheels[3].ratio==0,'zero HP without destruction drew a rim')
 zones=nil
 frv.entity,frv.type=59025,'9B2140378640432E'
 body_ref=100;fields[100][64][28]=nil;new_wheel_band=nil
 fields[100][64][55]={'0000000000010000'}
 env.update(.1)
 assert(env.FRV_WHEEL_TEST[2].kind=='hub'and env.FRV_WHEEL_TEST[1].kind=='unknown',
  'missing zones did not retain only the validated detachment bit')
 assert(result.weapon_blocked(),'missing wheel bands lost FRV seat identification')
 env.HD2Data.zones=nil
 G.objects_owned_by=function()return {0,10,100}end
 body_ref=nil;rows={frv,tank}
 env.update(.1);assert(not drawn(),'ambiguous nearby vehicle was shown')
 motion=true;me.weapon={entity=59004}
 env.update(.1);assert(drawn()and result.weapon_blocked(),'exact mounted weapon did not identify tank')
 check_view_switch('TANK')
 env.VEHICLE_TEXT_TEST={};env.TANK_SEAT_TEST={}
 result.set_views(true,true,true,'bars')
 env.update(.1)
 assert(env.VEHICLE_TEXT_TEST['5000 / 8000']and next(env.TANK_SEAT_TEST)==nil,
  'tank bars omitted hull health or drew seat indicators')
 result.set_views(true,false,true,'bars')
 env.update(.1);assert(not drawn()and result.weapon_blocked(),'health-bar style bypassed tank visibility')
 result.set_views(true,true,true,'silhouette')
 me.weapon={entity=59006}
 rows={tank,{entity=59006,type='1FA1F596769225C2',kind='sentry',life='alive',position=pos}}
 tank.weapons=nil
 env.update(.1);assert(drawn()and result.weapon_blocked(),'standalone Bastion cannon did not identify nearby tank')
 assert(env.TANK_SEAT_TEST[2]=='SELF'and env.TANK_SEAT_TEST[1]=='UNKNOWN',
  'confirmed mounted cannon did not display gunner without a hull mask')
 local bastion_unit={}
 sr.Unit={alive=function(unit)return unit==bastion_unit end,num_scene_graph_items=function()return 2 end,
  world_position=function()return pos end}
 G.unit_synchronizer=function()return 'sync'end
 sr.UnitSynchronizer={unit_to_game_object_id=function(_,unit)if unit==bastion_unit then return 302 end end,
  game_object_id_to_unit=function(_,id)if id==302 then return bastion_unit end end}
 W.units_by_resource=function(_,resource)if resource=='16474112801385b6'then return {bastion_unit}end end
 types[302]='gy7kqp';fields[302]={[64]={[27]='000000000000000c'}}
 for _=1,5 do env.update(.1)end
 assert(env.TANK_SEAT_TEST[2]=='SELF'and env.TANK_SEAT_TEST[1]=='OTHER'and env.TANK_SEAT_TEST[4]=='EMPTY',
  'world-linked Bastion did not read the shifted occupancy mask')
 motion=false;me.weapon=nil;role=2;body_ref=302
 fields[302][64][27]=10
 env.update(.1)
 assert(env.TANK_SEAT_TEST[1]=='SELF'and env.TANK_SEAT_TEST[4]=='OTHER'and env.TANK_SEAT_TEST[2]=='EMPTY',
  'Bastion driver and passenger occupancy not displayed after switching seats')
 role=0;fields[302][64][27]=3
 env.update(.1)
 assert(env.TANK_SEAT_TEST[8]=='SELF'and env.TANK_SEAT_TEST[4]=='OTHER',
  'Bastion did not identify the newly occupied passenger position')
 W.units_by_resource=nil
 types[300]='tank';fields[300]={[15]=8000,[22]=14,[30]=4900,[56]={298,299}}
 motion=false;me.weapon=nil;body_ref=300;rows={}
 MDL_VEHICLE_FONT_AVAILABLE=false
 env.update(.1);assert(drawn()and result.weapon_blocked(),'tank seat reference did not recover missing Hub row')
 MDL_VEHICLE_FONT_AVAILABLE=true
 -- Hub does not publish Storm in entities(). Resolve its public world unit
 -- while seated and hide the HUD on a confirmed on-foot exit.
 local storm_unit={}
 sr.Unit={alive=function(unit)return unit==storm_unit end,num_scene_graph_items=function()return 2 end,
  world_position=function()return pos end}
 W.units_by_resource=function(world,resource)
  assert(world==world_main)
  if resource=='b0c9faf4af8903f9'then return {storm_unit}end
 end
 types[301]='seqbw5e'
 fields[301]={[14]=9600,[15]=0,[22]=14,[30]=7500}
 body_ref=301;role=0
 env.update(.1);assert(not drawn(),'nearby Storm accepted stale hull reference while on foot')
 role=2
 env.update(.1);assert(drawn()and MDL_VEHICLE_LAST_TEXT=='7500','occupied Storm did not display health from its own network layout')
 assert(env.TANK_SEAT_TEST[1]=='SELF','Storm driver seat not highlighted')
 fields[301][30]=6100
 env.update(.1);assert(MDL_VEHICLE_LAST_TEXT=='6100','Storm network health did not update')
 types[301]=nil;body_ref=nil
 assert(damage,'Storm damage fallback was not subscribed while seated')
 damage({entity_id=59016,type='B0C9FAF4AF8903F9',health=5800,max_health=9600,
  entity={is_valid=function()return true end,position=function()return pos end}})
 env.update(.1);assert(MDL_VEHICLE_LAST_TEXT=='5800','Storm health did not recover through identified damage event')
 role=0;motion=true
 env.update(.1);assert(not drawn()and not damage,'Storm HUD or damage subscription survived leaving the seat')
 W.units_by_resource=nil
 body_ref=nil
 motion=false;me.weapon=nil;rows={mech}
 env.update(.1);assert(drawn()and result.weapon_blocked(),'Hub mech did not draw')
 check_view_switch('MECH')
 env.VEHICLE_TEXT_TEST={}
 result.set_views(true,true,true,'bars')
 env.update(.1)
 assert(next(env.VEHICLE_TEXT_TEST)=='950 / 1800'and next(env.VEHICLE_TEXT_TEST,'950 / 1800')==nil,
  'mech bars did not show hull only')
 result.set_views(true,true,true,'silhouette')
 mech.health=nil;mech.health_max=nil
 env.update(.1);assert(drawn(),'unknown mech health hid the entire HUD')
 terminal=100;env.update(.1);assert(not drawn(),'terminal interaction was mistaken for a seat')
 terminal=nil;env.update(.1);assert(drawn(),'HUD did not resume on re-entry')
 scene.in_mission=false;env.update(.1);assert(not drawn()and not result.weapon_blocked(),'mission exit retained a vehicle')
 env.shutdown();assert(unsubscribed,'vehicle identity subscription survived shutdown')
 measurements.hub_december_frv_tank_mech_and_cleanup=true
 measurements.hub_frv_shifted_wheel_fields_and_tank_hull_fallback=true
 measurements.hub_vehicle_network_id_named_wheels_and_separate_bastion_gun=true
 measurements.hub_storm_world_and_frv_compound_wheels=true
 measurements.frv_wheel_zones_all_profiles_shutdown_and_network_detachment=true
 measurements.storm_requires_active_role_and_reads_native_or_event_health=true
 measurements.bastion_shifted_seat_mask_and_local_highlight=true
 measurements.vehicle_hull_and_frv_wheel_bars_and_live_style_switch=true
end
env.shutdown()
local checks={original_core_attaches=true,original_non_main_world_selected=true,original_frv_draws=true,
 original_cache_reuses_primitives=true,original_health_redraw=true,original_exit_clears=true,captured_supply_rear_entries_and_local_highlight=true,final_tank_style=STYLE_SOURCE~=nil,
 whole_mech_view=MECH_BINDING_SOURCE~=nil,fresh_five_child_tank_first_gunner_entry=MECH_BINDING_SOURCE~=nil,weapon_arcs_cache_menu_and_vehicle_cleanup=WEAPON_RENDER_TEST==true,weapon_bundled_monocraft_and_function_icons=WEAPON_RENDER_TEST==true,weapon_firemode_label_removed=WEAPON_RENDER_TEST==true}

for k,v in pairs(measurements)do checks[k]=v end
return checks
