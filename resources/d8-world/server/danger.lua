-- Why the wall round the middle of the capital (world/wall.lua) was built: behind it the game is harder than anywhere else. A danger zone of Day8Core over the squares the wall goes
-- round, made at every start and kept nowhere. Settings: danger in shared/city.lua, Config.City; danger = false: it is there as it is elsewhere.
local rules = City.Rules()
local danger = rules and rules.danger
local file = danger and GetWorldFile('streets')
local walls = file and file.walls
if not walls or not walls[1] then return end
if not AddDangerZone then return print('danger: behind the wall it is as it is elsewhere; Day8Core makes it harder from 0.7.259 on') end

local SQUARE = 150
for n, wall in ipairs(walls) do
    local s, parts, options = wall.squares, {}, {}
    for i = 1, #s, 2 do parts[#parts + 1] = { type = 'box', min = { x = s[i], z = s[i + 1] }, max = { x = s[i] + SQUARE, z = s[i + 1] + SQUARE } } end
    for _, name in ipairs{ 'stage', 'many', 'run', 'most', 'group' } do if danger[name] then options[name] = danger[name] end end
    if type(options.group) == 'table' then options.group = options.group[GetBiomeAt(s[1] + SQUARE / 2, s[2] + SQUARE / 2)] or nil end
    local made, why = pcall(AddDangerZone, 'behind the wall ' .. n, parts, options)
    if not made then return print('danger: ' .. tostring(why)) end
    print(('danger: %d squares behind the wall, game stage +%s, %s times as many dead in the street%s%s'):format(#parts, options.stage or 0, options.many or 1,
        options.group and ' from ' .. options.group or '', options.run and ', and they run by day' or ''))
end
