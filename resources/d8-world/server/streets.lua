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

local lines, boxes, things = 0, 0, 0
--- What is seen from far away and what only near by become lines of their own: a player's game has the small things only where they can be seen.
local function Lay(places, b, part, closed)
    local by, ranges = {}, {}
    for i = 1, #b do
        local range = rules.range[b[i].with or b[i].what] or 200
        if part == 'small' then range = math.min(range, rules.range.small or range) end
        if not by[range] then by[range] = {} ranges[#ranges + 1] = range end
        local list = by[range]
        b[i].material = b[i].material and (names[b[i].material] and b[i].material or 'asphalt') or materials[b[i].what]
        list[#list + 1] = b[i]
    end
    local along = b.things and (by[rules.range.kerb or 200] and (rules.range.kerb or 200) or ranges[1])         -- leaves and paper go with the kerbs
    for _, range in ipairs(ranges) do
        local rows = range == along and b.things or nil
        local made, why = PlaceTrackLine(places, { track = false, tolerance = 0.02, closed = closed or nil, range = range, build = by[range], props = rows })
        if made then lines, boxes, things = lines + 1, boxes + #by[range], things + (rows and #rows or 0) else print('streets: a line cannot be laid: ' .. tostring(why)) end
        Street.Rest()
    end
end

CreateThread(function()
    busy = os.clock() or 0
    Street.Ready(all)
    local works = GetWorldFile('roadworks')         -- where a street is dug up (world/roadworks.lua)
    for _, o in ipairs(works and works.streets or {}) do
        local st = all[o.street]
        if st then st.works = st.works or {} st.works[#st.works + 1] = o end
    end
    Street.Boxes(all, file.lower or 0.08, Lay, Wear and Wear.On and Wear or nil)
    print(('streets: %d streets, %d lines, %d boxes, %d rows of things'):format(#all, lines, boxes, things))
end)
