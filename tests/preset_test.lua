-- luajit tests/preset_test.lua resources/d8-world: every preset loads, base works, and a drawn map fits in its world.
local folder = arg[1] or 'resources/d8-world'
local good, bad = 0, 0
local function check(ok, text) if ok then good = good + 1 print('ok   ' .. text) else bad = bad + 1 print('FAIL ' .. text) end end
json = { decode = function() error('not here') end }
local function fresh()
    Presets, Options, Docks, Config = nil, nil, {}, nil
    dofile(folder .. '/config.default.lua')
    dofile(folder .. '/shared/own.lua')
    dofile(folder .. '/shared/options.lua')
    for _, p in ipairs{ 'greatlake', 'green-island', 'heartland', 'vanilla', 'example' } do dofile(folder .. '/presets/' .. p .. '.lua') end
end
local said = {}
local function say(s) said[#said + 1] = s end
fresh()
for name in pairs(Presets) do
    Config.Preset, said = name, {}
    local P, got = WorldSettings(say)
    check(got == name and #said == 0 and P.base == nil, name .. ' is taken as it is written' .. (said[1] and ': ' .. said[1] or ''))
end
-- base
Config.Preset = 'example'
local E = WorldSettings(say)
Config.Preset = 'greatlake'
local G = WorldSettings(say)
check(E.edge.width == G.edge.width and E.rim.harm == G.rim.harm and E.streets == 'own' and E.towns.tiles.city.least == G.towns.tiles.city.least, 'example: what it does not say comes from greatlake')
check(E.towns.count.citybig == 0 and G.towns.count.citybig == 1 and E.towns.count.city == 1, 'example: its own count of towns, and that of greatlake is untouched')
check(E.drawing ~= G.drawing and E.drawing.height == nil and #E.drawing.towns == 5 and #G.drawing.towns == 19, 'example: a drawing is never mixed with another')
Presets.a, Presets.b, Presets.c = { base = 'b', drawing = {} }, { base = 'a' }, { base = 'nowhere', edge = { width = 9999 } }
for _, n in ipairs{ 'a', 'c' } do said = {} Config.Preset = n; local fine = pcall(WorldSettings, say) check(fine and #said > 0, 'a wrong base is told and does no harm: ' .. tostring(said[1])) end
fresh()
-- the drawn maps: everything inside, towns apart, every road begins and ends somewhere sensible
for name, half in pairs{ example = 3072, greatlake = 6144 } do
    local d = Presets[name].drawing
    check(Presets[name].size == half * 2, name .. ' says how large its world is')
    local free = half - 460
    local function inside(x, z, more) return math.abs(x) <= half + (more or 0) and math.abs(z) <= half + (more or 0) end
    local wrong = {}
    for _, t in ipairs(d.towns) do
        if math.abs(t.x) + 200 > free or math.abs(t.z) + 200 > free then wrong[#wrong + 1] = ('town %s in the rim'):format(t.name or '?') end
        for _, o in ipairs(d.towns) do if o ~= t and math.sqrt((o.x - t.x) ^ 2 + (o.z - t.z) ^ 2) < (o.radius + t.radius) * 0.9 then wrong[#wrong + 1] = ('%s and %s are too near'):format(t.name or '?', o.name or '?') end end
    end
    for i, r in ipairs(d.roads) do for _, p in ipairs(r.points) do if not inside(p[1], p[2], -8) then wrong[#wrong + 1] = 'road ' .. i .. ' leaves the world' end end end
    for i, r in ipairs(d.rails) do for _, p in ipairs(r.points) do
        if not inside(p[1], p[2], -8) then wrong[#wrong + 1] = 'line ' .. i .. ' leaves the world' end
        if name == 'example' then for _, t in ipairs(d.towns) do local far = math.sqrt((p[1] - t.x) ^ 2 + (p[2] - t.z) ^ 2) if far < t.radius + 150 then wrong[#wrong + 1] = ('the railway passes %s at %d m'):format(t.name, far) end end end
    end end
    check(#wrong == 0, name .. ': everything lies where it can' .. (#wrong > 0 and ': ' .. table.concat(wrong, ', ') or ''))
end
-- maps that are resources of their own (world_map in their resource.lua, GetProvided)
local function with(list, preset, launcher)
    fresh()
    GetProvided = function(key) return key == 'world_map' and list or {} end
    json = { decode = function() return launcher end }
    Config.Preset, Config.Settings, said = preset, launcher and '{}' or '', {}
    local P, got = WorldSettings(say)
    local again, same = WorldSettings(function() end)
    check(same == got, 'asked twice it is the same map: ' .. got)
    return P, got
end
local own = function() return { size = 4096, base = 'greatlake', drawing = { height = 'land/h.png', water = '@other/w.png', towns = {} } } end
local P, got = with({ { resource = 'my-map', file = 'map.lua', data = own() } }, 'heartland')
check(got == 'my-map' and P.size == 4096 and P.streets == 'own' and #said == 0, 'a started map is the map, whatever Preset says, with the name of its resource' .. (said[1] and ': ' .. said[1] or ''))
check(P.drawing.height == '@my-map/land/h.png' and P.drawing.water == '@other/w.png' and P.drawing.trees == nil, 'its pictures are looked for in its own resource')
P, got = with({ { resource = 'a', file = 'a.lua', data = own() }, { resource = 'b', file = 'b.lua', data = { Presets = { two = own(), one = own() } } } }, 'two')
check(got == 'two' and #said == 0, 'with more maps Preset says which: ' .. got .. (said[1] and ': ' .. said[1] or ''))
P, got = with({ { resource = 'a', file = 'a.lua', data = own() }, { resource = 'b', file = 'b.lua', data = { Presets = { two = own(), one = own() } } } }, 'heartland')
check(got == 'a' and #said == 1 and said[1]:find("3 maps are started ('a', 'one', 'two'): 'a' is used", 1, true), 'and else it is the first, which is told: ' .. tostring(said[1]))
P, got = with({ { resource = 'my-map', file = 'map.lua', data = own() } }, 'heartland', { preset = 'green-island' })
check(got == 'green-island' and P.drawing == nil, 'a map of ours that the launcher chose goes before it')
P, got = with({ { resource = 'my-map', file = 'map.lua', data = own() } }, 'heartland', { preset = 'vanilla' })
check(got == 'my-map' and P.size == 4096, 'vanilla from the launcher does not: launcher 0.6.36 says that for the start of the map resource too')
P, got = with({ { resource = 'copy', file = 'map.lua', data = { Presets = { example = own() } } } }, 'heartland')
check(got == 'example' and P.size == 4096 and said[1]:find("the map 'example' of copy is used in place of", 1, true), 'a copy of the example with its name unchanged counts: ' .. tostring(said[1]))
P, got = with({ { resource = 'bad', file = 'map.lua', data = { Presets = { x = 5 } } } }, 'vanilla')
check(got == 'vanilla' and said[1]:find("bad, map.lua: the map 'x' must be a table", 1, true), 'what is no map is told and left out: ' .. tostring(said[1]))
P, got = with({ { resource = 'shape', file = 'map.lua', data = { drawing = { towns = {} } } } }, 'vanilla')
check(got == 'shape' and #said == 0 and P.edge == nil, 'a map without a base is good as well')
GetProvided = nil
json = { decode = function() error('not here') end }
fresh()
-- the step that makes the land asks for level ground under every town
Config.Preset = 'example'
local steps, asked = {}, nil
function AddWorldStep(name, fn) steps[name] = steps[name] or fn end
RegisterRoadKind = nil
local loud = print
local lines = {}
print = function(t) lines[#lines + 1] = tostring(t) end
dofile(folder .. '/shared/sizes.lua')
dofile(folder .. '/shared/streets.lua')
dofile(folder .. '/world/land.lua')
local w = setmetatable({ size = 6144 }, { __index = function(_, k) return function(_, o) if k == 'land' then asked = o end return nil end end })
steps.land(w)
print = loud
check(#lines == 1 and lines[1] == "this world is made with 'example'", 'one line says what is made: ' .. tostring(lines[1]))
rawset(w, 'size', 6144)
check(asked and #asked.flat == 5 and asked.flat[1][3] == 460 and #asked.rivers == 2 and asked.height == nil, 'example: the land is asked in numbers, level under its five towns')
-- the banks of the roads: what Day8Core refuses is told once, and the slopes are straight
for _, old in ipairs({ false, true }) do
    Config.Preset, BankCover, lines = 'greatlake', nil, {}
    local kinds, told = {}, 0
    RegisterBridgeKind = function() end
    RegisterRoadKind = function(name, profile, o)
        for k in pairs(o) do if old and (k == 'rough' or k == 'banks') then error("RegisterRoadKind: '" .. k .. "' is not known") end end
        kinds[name] = o
    end
    print = function(t) lines[#lines + 1] = tostring(t) end
    local ok, why = pcall(dofile, folder .. '/world/land.lua')
    print = loud
    for _, l in ipairs(lines) do if l:find('drawing.banks of the map is not used', 1, true) then told = told + 1 end end
    if old then check(ok and kinds.village and kinds.village.climb == 0.08 and kinds.village.rough == nil and kinds.highway.banks == nil and kinds.highway.beside == 7 and BankCover == nil and told == 1, 'banks that cannot be: straight slopes, told once ' .. tostring(why))
    else check(ok and kinds.highway.rough == 0.4 and kinds.provincial.rough == 0.4 and kinds.village.rough == 0.3 and kinds.highway.banks.stones and BankCover and told == 0, 'greatlake: its roads have banks like land ' .. tostring(why)) end
end
print(bad == 0 and 'ALL PASSED' or bad .. ' FAILED')
os.exit(bad == 0 and 0 or 1)
