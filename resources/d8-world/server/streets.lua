-- The look of the streets in towns, laid as models along the lines world/streets.lua made (GetWorldFile('streets')). In the heights of the roads outside
-- (server/roads.lua), so one goes on in the other. What they are made of: shared/strips.lua; its surfaces and how far it is seen: shared/streets.lua, Config.Streets.
local file = GetWorldFile('streets')
if not file or (Config and Config.Roads == false) then return end

local rules, all = Street.Rules(), file.streets

-- the surfaces of the game, when this Day8Core knows them
local names = { concrete = true, metal = true, wood = true, asphalt = true, white = true, red = true, yellow = true }
if GetGameSurfaces then for _, s in ipairs(GetGameSurfaces()) do names[s.name] = true end end
local materials = {}
for what, list in pairs(rules.look) do
    materials[what] = 'concrete'
    for _, name in ipairs(type(list) == 'table' and list or { list }) do if names[name] then materials[what] = name break end end
end

-- All streets of a map are seconds of work: it is done in small pieces, so the game goes on. Nobody there yet: longer ones.
local busy, slice = 0, 0.004
function Street.Rest()
    if (os.clock() or 0) - busy < slice then return end
    Wait(0)
    slice = #GetPlayers() == 0 and 0.025 or 0.004
    busy = os.clock() or 0
end

local lines, boxes = 0, 0
local function Lay(places, b, part, closed)
    for i = 1, #b do b[i].material = materials[b[i].what] end
    local range = rules.range[part == 'small' and 3 or 1]
    local made, why = PlaceTrackLine(places, { track = false, tolerance = 0.02, closed = closed or nil, range = range, build = b })
    if not made then print('streets: a line cannot be laid: ' .. tostring(why)) return end
    lines, boxes = lines + 1, boxes + #b
    Street.Rest()
end

CreateThread(function()
    busy = os.clock() or 0
    Street.Ready(all)
    Street.Boxes(all, file.lower or 0.08, Lay)
    print(('streets: %d streets, %d lines, %d boxes'):format(#all, lines, boxes))
end)
