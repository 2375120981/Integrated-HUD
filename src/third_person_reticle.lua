local supported={a4eff4fa='third',['30294946']='third',b697955d='third',['6cc38f79']='third',
 ['9c2e7f43']='first',['6b47e064']='first',b3246bb7='first',['15f1a9f0']='first'}
-- Reticle Color under Accessibility, in the order stored in the game profile.
local palette={[0]={255,255,255,255},{255,255,0,255},{0,255,0,255},{255,0,0,255}}
local visibility_modes={[0]='visible',[1]='dynamic',[2]='hidden'}
local shadow={0,0,0,230}
local canvas=require('mods/integrated_hud/mdl_gamesession/mdl_canvas')
local M={}

local function call(fn,...)
 if type(fn)=='function'then local ok,v=pcall(fn,...);if ok then return v end end
end
local function finite(n)
 return type(n)=='number'and n==n and math.abs(n)<math.huge
end
local function read_settings(dir,peer)
 if not dir or type(peer)~='string'or #peer~=16 or not peer:match('^%x+$')then return end
 local f=io.open(dir..'/saves/'..peer..'_user_settings.config','r')
 if not f then return end
 local data=f:read(65537)
 f:close()
 if not data or #data>65536 then return end
 local values={}
 for line in data:gmatch('[^\r\n]+')do
  local key,value=line:match('^%s*([%a_]+)%s*=%s*([%w.%-]+)%s*$')
  if key then values[key]=value end
 end
 local scale=tonumber(values.hud_scale)
 if not finite(scale)or scale<.5 or scale>2 then scale=1 end
 local visibility=values.hud_crosshair==nil and 'visible' or visibility_modes[tonumber(values.hud_crosshair)]or'hidden'
 return palette[tonumber(values.reticle_color)],values.reticle_outline=='true',scale,visibility,values.reticle_color
end
local function view_mode(aim,me)
 if type(aim)~='table'then return end
 local camera,position,forward=aim.camera,me.position,aim.forward
 if type(camera)~='table'or type(position)~='table'
  or not(finite(camera.x)and finite(camera.y)and finite(position.x)and finite(position.y))then return end
 local dx,dy=camera.x-position.x,camera.y-position.y
 local distance=math.sqrt(dx^2+dy^2)
 if distance>=1.4 then return 'third' end
 if distance<=.45 then return 'first' end
 if type(forward)~='table'or not(finite(forward.x)and finite(forward.y))then return end
 local horizontal=math.sqrt(forward.x^2+forward.y^2)
 if horizontal<.1 then return end
 local along=(dx*forward.x+dy*forward.y)/horizontal
 if along<=-.85 then return 'third' end
 if along>=-.35 and distance<=1.15 then return 'first' end
end
local circle={}
for i=0,24 do
 local a=i*math.pi/12
 circle[i+1]={math.cos(a),math.sin(a)}
end

function M.new(log)
 local c=canvas.new(24,'pixels',log)
 local base=os.getenv('APPDATA')
 local dir=base and base..'/Arrowhead/Helldivers2'
 local R={};local peer,ink,outline,scale,visibility,style,reported
 local next_settings=0;local key
 local provider,epoch,avatar,last_third,weapon,reticle_view
 function R.hide()
  if key then c.shutdown();key=nil end
 end
 function R.update(v,now,blocked)
  if blocked then last_third=nil;R.hide();return end
  local D=rawget(_G,'HD2Data')
  if type(D)~='table'or call(D.ready)~=true then last_third=nil;R.hide();return end
  local mission=call(D.mission)
  if type(mission)~='table'or mission.in_mission~=true then last_third=nil;R.hide();return end
  local me,aim=call(D.player),call(D.aim)
  if type(me)~='table'or me.life~='alive'then last_third=nil;R.hide();return end
  if provider~=D or epoch~=mission.epoch or avatar~=me.entity then
   provider,epoch,avatar,last_third=D,mission.epoch,me.entity,nil
   weapon,reticle_view=nil,nil
  end
  local held=type(me.weapon)=='table'and me.weapon.entity or nil
  if held~=weapon then weapon,reticle_view=held,nil end
  if held and v and v.entity==held and v.hash~=nil then reticle_view=supported[v.hash]end
  local view=view_mode(aim,me)
  if view=='third'then last_third=now
  elseif view=='first'or type(aim)=='table'and aim.aiming==true then last_third=nil end
  local aiming=type(aim)=='table'and aim.aiming==true
  if reticle_view=='first'then
   if view~='first'or not aiming or aim.weapon~=weapon then R.hide();return end
  -- A short camera gap during a third-person animation is not a scope change.
  elseif reticle_view~='third'or not last_third or now-last_third>.25 then R.hide();return end
  local after=call(D.mission)
  if rawget(_G,'HD2Data')~=D or type(after)~='table'or after.in_mission~=true
   or after.epoch~=mission.epoch then R.hide();return end
  if peer~=me.peer or now>=next_settings then
   peer=me.peer;next_settings=now+.5
   ink,outline,scale,visibility,style=read_settings(dir,peer)
   local status=ink and ('color='..style)or ('color_unavailable='..tostring(style))
   if log and reported~=status then log('RETICLE '..status)end
   reported=status
  end
  if not ink or visibility=='hidden'or visibility=='dynamic'and not aiming then R.hide();return end
  local screen=c.screen()
  if not screen then R.hide();return end
  local cx,cy=screen.w/2,screen.h/2
  local point=type(aim)=='table'and (aim.weapon==nil or aim.weapon==weapon)and aim.screen
  local x,y
  if type(point)=='table'and finite(point.x)and finite(point.y)
   and (point.depth==nil or finite(point.depth)and point.depth>0)
   and point.x>=0 and point.x<=screen.w and point.y>=0 and point.y<=screen.h then
   x,y=math.floor(point.x+.5),math.floor(screen.h-point.y+.5)
  end
  local s=math.min(screen.w/1920,screen.h/1080)*scale
  local next_key=table.concat({screen.w,screen.h,tostring(x),tostring(y),s,style,tostring(outline)},':')
  if next_key~=key then
   c.clear()
   if outline then c.add('rect',cx-2*s,cy-2*s,4*s,4*s,shadow)end
   c.add('rect',cx-s,cy-s,2*s,2*s,ink)
   if x then
    local function ring(width,color)
     for i=1,#circle-1 do
      local a,b=circle[i],circle[i+1]
      c.add('line',x+a[1]*9*s,y+a[2]*9*s,x+b[1]*9*s,y+b[2]*9*s,width*s,color)
     end
    end
    if outline then ring(3,shadow)end
    ring(1.5,ink)
   end
   key=next_key
  end
  c.commit()
 end
 function R.shutdown()
  c.shutdown();key=nil;peer=nil;next_settings=0
  provider,epoch,avatar,last_third=nil,nil,nil,nil
  weapon,reticle_view=nil,nil
 end
 return R
end
return M
