-- Game builds supported by the December vehicle and replicated booster readers.
local M={}
local keys={
 ['6B071448:0356E000:6B06E80F']=true, -- December 8
 ['6B1875F4:0356E000:6B18354F']=true, -- December 11
}
local builds={[26926980]=true,[27243501]=true,dump20261208=true}

function M.supports_december(info)
 if type(info)~='table'then return false end
 -- Prefer the binary fingerprint when Hub provides it.
 if type(info.key)=='string'and info.key~=''then return keys[info.key:upper()]==true end
 return builds[info.build]==true or builds[tonumber(info.build)]==true
end

return M
