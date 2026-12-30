-- The game strews loose stones, bricks, tires, rubbish and cars over all asphalt and gravel painted in the ground, also in
-- the middle of a lane. Our roads through the land keep them off. A town counts as one large building, and there the game
-- does not ask. So where the streets are ours it strews nothing: what stands along them is in shared/streets.lua.
-- Config.Streets = { strewn = true } leaves it as the game has it.
local map = WorldSettings(function() end)       -- what is wrong in the settings is told by the server script

if map and map.streets == 'own' and not Street.Rules().strewn then
    PatchXml('biomes.xml', 'remove', '/worldgeneration/pois/poi/blockontop')
end
