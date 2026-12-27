-- luajit tests/preset_test.lua resources/d8-world: every preset loads, base works, and a drawn map fits in its world.
local folder = arg[1] or 'resources/d8-world'
local good, bad = 0, 0
local function check(ok, text) if ok then good = good + 1 print('ok   ' .. text) else bad = bad + 1 print('FAIL ' .. text) end end
json = { decode = function() error('not here') end }
local function fresh()
    Presets, Options, Docks, Config = nil, nil, {}, nil
    dofile(folder .. '/config.default.lua')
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
-- the step that makes the land asks for level ground under every town
Config.Preset = 'example'
local steps, asked = {}, nil
function AddWorldStep(name, fn) steps[name] = steps[name] or fn end
RegisterRoadKind = nil
local loud = print
print = function() end
dofile(folder .. '/world/land.lua')
local w = setmetatable({ size = 6144 }, { __index = function(_, k) return function(_, o) if k == 'land' then asked = o end return nil end end })
steps.land(w)
print = loud
check(asked and #asked.flat == 5 and asked.flat[1][3] == 460 and #asked.rivers == 2 and asked.height == nil, 'example: the land is asked in numbers, level under its five towns')
print(bad == 0 and 'ALL PASSED' or bad .. ' FAILED')
os.exit(bad == 0 and 0 or 1)
