-- Where the deadly rim of the world is. Only the place: what it does to a player is in edge.lua.
local P = WorldSettings(function() end)
local rim = P.rim           -- what is wrong in the settings is told by edge.lua
if rim and not (MadeHere() or rim.anywhere) then rim = nil end         -- a world that was made without d8-world stays as it is
local HELD = 54         -- metres from the edge of the world where the game itself pushes a walker back
local map, wide

-- Metres to go until the deadly chunks; below 0 = that deep in them. nil without a rim.
function ToRim(x, z)
    if not (rim and rim.on) then return nil end
    if not map then
        local m = GetMapInfo()
        if not m or m.maxX <= m.minX then return nil end        -- the world is not there yet
        map = m
        wide = DeadlyWidth(P, m.maxX - m.minX)
    end
    return math.min(x - map.minX, map.maxX - x, z - map.minZ, map.maxZ - z) - wide
end

-- How deadly a place is: 0 = safe, 1 = as far out as the game lets you walk.
function HowDeadly(x, z)
    local far = ToRim(x, z)
    if not far or far >= 0 then return 0 end
    return math.min(1, math.max(0.01, -far / (wide - HELD)))
end
exports('HowDeadly', HowDeadly)
