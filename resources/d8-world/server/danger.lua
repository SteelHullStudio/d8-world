-- Why the wall round the middle of the capital (world/wall.lua) was built: behind it the game is harder than anywhere else. A danger zone of Day8Core over the squares the wall goes
-- round, made at every start and kept nowhere. Settings: danger in shared/city.lua, Config.City; danger = false: it is there as it is elsewhere.
local rules = City.Rules()
local danger = rules and rules.danger
local file = danger and GetWorldFile('streets')
local walls = file and file.walls
if not walls or not walls[1] then return end
if not AddDangerZone then return print('danger: behind the wall it is as it is elsewhere; Day8Core makes it harder from 0.7.258 on') end

local SQUARE, parts, options = 150, {}, {}
for _, wall in ipairs(walls) do
    local s = wall.squares
    for i = 1, #s, 2 do parts[#parts + 1] = { type = 'box', min = { x = s[i], z = s[i + 1] }, max = { x = s[i] + SQUARE, z = s[i + 1] + SQUARE } } end
end
for _, name in ipairs{ 'stage', 'many', 'run', 'most', 'group' } do if danger[name] then options[name] = danger[name] end end
local made, why = pcall(AddDangerZone, 'behind the wall', parts, options)
if not made then return print('danger: ' .. tostring(why)) end
print(('danger: %d squares behind the wall, game stage +%s, %s times as many dead in the street%s'):format(#parts, options.stage or 0, options.many or 1, options.run and ', and they run by day' or ''))
