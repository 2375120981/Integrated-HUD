-- Alternate health-only view using DRIVER HUD's tank meter proportions.
-- The vehicle reader remains responsible for ownership, seat and health data.
do
 local white={255,255,255}
 local wheel_positions={{3,22},{228,22},{3,-12},{228,-12}} -- LF, RF, LR, RR
 local function number(value)
  return type(value)=='number'and value>=0 and value<=10000000
   and tostring(math.floor(value+.5))or '--'
 end
 local function meter(x,y,s,width,height,inset,stroke,ratio,upper)
  local a=C.alpha
  tank_outline(x,y,width*s,height*s,a,stroke*s)
  local left,bottom=x+inset*s,y+inset*s
  local w,h=(width-2*inset)*s,(height-2*inset)*s
  FRV.bar(left,bottom,w,h,.12,white)
  if ratio then
   FRV.bar(left,bottom,w*ratio,h,a*.66,white)
   if upper and upper>ratio then
    FRV.bar(left+w*ratio,bottom,w*(upper-ratio),h,a*.23,white)
   end
  end
 end
 local function draw_bars(kind,w,h,hp,max,frv)
  local label=number(hp)..' / '..number(max)
  local key_parts={'vehicle_bars',kind,w,h,tostring(hp),tostring(max),C.scale,C.offset_y,C.alpha}
  local wheels
  if frv then
   local data=FRV.data
   wheels={}
   for i=1,#wheel_positions do
    local model=FRV.wheel_model(data,i)
    if model.kind=='hub'then model.ratio=0 end
    wheels[i]=model
    key_parts[#key_parts+1]=tostring(model.ratio)..':'..tostring(model.upper)
   end
  end
  local key=table.concat(key_parts,':')
  if key==M.draw_key then return end
  clear()
  local ds=math.min(w/1920,h/1080)
  local s=ds*C.scale
  local x=w/2-150*s
  -- Keep the layout near the native gear HUD, with room for the rear tires.
  local top=kind=='MECH'and (.875-12/1080) or (.865-22/1080)
  local y=h*(1-top)-16*s+(C.offset_y-155-18)*ds
  y=math.max((frv and 20 or 8)*s,math.min(y,h-47*s))
  meter(x,y,s,300,16,3,1.5,FRV.body_valid(hp,max)and hp/max or nil)
  HudNumber.draw(label,w/2,y+28*s,12*s,C.alpha,white,'center')
  if wheels then
   for i,model in ipairs(wheels)do
    local p=wheel_positions[i]
    meter(x+p[1]*s,y+p[2]*s,s,69,8,2,1,model.ratio,model.upper)
   end
  end
  M.draw_key=key
 end
 HudViews.FRV_BARS=function(w,h)
  if not FRV.vehicle or not FRV.integrated_visible()then clear();return end
  draw_bars('FRV',w,h,FRV.hp,FRV.max,true)
 end
 HudViews.TANK_BARS=function(w,h)
  local v=M.hub_vehicle or M
  draw_bars('TANK',w,h,v.hp,v.max)
 end
 HudViews.MECH_BARS=function(w,h)
  local v=M.integrated_mech_snapshot()
  if not v then clear();return end
  draw_bars('MECH',w,h,v.hp,v.max)
 end
end
