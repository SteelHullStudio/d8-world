-- luajit tests/own_test.lua resources/d8-world: what an owner writes in config.lua is used where it fits, and every mistake is told in one line that names it.
local root = arg[1] or 'resources/d8-world'
local good, bad = 0, 0
local function check(ok, text) if ok then good = good + 1 print('ok   ' .. text) else bad = bad + 1 print('FAIL ' .. text) end end
local said, real = {}, print
local function Quiet(f) said, print = {}, function(s) said[#said + 1] = tostring(s) end local ok, why = pcall(f) print = real if not ok then check(false, tostring(why)) end end
local function Told(text) for _, s in ipairs(said) do if s:find(text, 1, true) then return true end end return false end
function CreateThread() end
json = { decode = function() error('not here') end }

-- a file with a mistake in nearly every line
Config = { Preset = 'heartland', Wrecs = {}, Roads = 'no', Wrecks = { Wlid = 3, Wild = 'many', Town = 3, Jam = { Long = 50, Evry = 2 }, Lorry = false }, Lamps = { Village = 0, Exits = 3 }, Rounds = false,
    Wear = { main = { 1, 2 }, village = { 0, 0, 0 }, Plants = { desert = { 'x' } } }, Signs = { Names = { 'A', 'B' }, Speed = { highway = 45 }, ExitBefore = { 400 } },
    Streets = { ends = { circle = false, track = false, posts = { ofen = 12, often = 9 }, mine = { behind = 'field' } }, kinds = { main = { humps = 30, corner = 'x' } }, look = { lane = { 'x' } }, yard = false, gapp = 2 },
    City = { share = 10, wall = { gates = 6, hihg = 1 }, never = { 'prison_01' }, danger = false } }
local W, L, R
Quiet(function()
    dofile(root .. '/shared/own.lua')
    W = Own.Over('Wrecks', { Enabled = true, Wild = 650, Town = 140, Jam = { Long = 90, Every = 7 }, Lorry = true }, { least = { Wild = 15, Town = 15, ['Jam.Every'] = 6 } })
    L = Own.Over('Lamps', { Village = 36, Exits = 46 }, { none = { Village = true, Exits = true }, least = { Village = 5, Exits = 5 } })
    R = Own.Over('Rounds', { Hill = true })
    dofile(root .. '/shared/options.lua') dofile(root .. '/presets/heartland.lua')
    for _, f in ipairs{ 'pause', 'city', 'streets', 'wear', 'signs', 'roadside' } do dofile(root .. '/shared/' .. f .. '.lua') end
    Street.Rules() City.Rules()
end)
check(Config.Roads == nil and Told('Roads must be true or false') and Told('no setting Wrecs'), 'a wrong name or kind at the top is told and does no harm')
check(W.Wild == 650 and W.Town == 140 and W.Jam.Long == 50 and W.Jam.Every == 7 and W.Lorry == false and W.Enabled, 'numbers: what fits is used, the rest stays as it was')
check(Told('Wrecks.Wlid') and Told("Wrecks.Wild must be a number from 15, not 'many'") and Told('Wrecks.Town must be a number from 15') and Told('Wrecks.Jam.Evry'), 'and each mistake has its line')
check(L.Village == 0 and L.Exits == 46 and Told('Lamps.Exits must be a number from 5, or 0 for none'), '0 may mean none')
check(R.Enabled == false, 'false switches a part off')
local S = Street.Rules()
check(S.ends.circle == false and S.ends.posts.often == 9 and S.ends.mine.behind == 'field' and S.kinds.main.humps == 30 and S.kinds.main.corner == 8 and S.yard == false and S.look.lane[1] == 'x', 'streets: over the standard, with ends of your own')
check(Told('Streets.ends.posts.ofen') and Told('Streets.gapp') and Told('Streets.kinds.main.corner'), 'streets: every mistake is told')
check(Wear.Config.main[3] == 1 and Wear.Config.village[1] == 0 and Wear.Config.Plants.desert[1] == 'x' and Wear.On and Told('Wear.main must be a list of 3 numbers'), 'wear: a list is used as a whole or not at all')
check(#Signs.Config.Names == 2 and Signs.Config.Speed.highway == 45 and Signs.Config.Speed.village == 35 and #Signs.Config.ExitBefore == 1, 'signs: a list of any length')
local C = City.Rules()
check(C and C.share == 10 and C.wall.gates == 6 and not C.danger and Told('City.wall.hihg'), 'the city: over the standard')
for _, s in ipairs(said) do check(not s:find('\n') and #s < 420 and s:find('^config%.lua: ') ~= nil, 'one line that names the file: ' .. s:sub(1, 70)) end

-- the file as it comes: nothing to say, and nothing else than without a file
local function Parts()
    for _, f in ipairs{ 'own', 'pause', 'options', 'city', 'streets', 'wear', 'signs', 'roadside' } do dofile(root .. '/shared/' .. f .. '.lua') end
    dofile(root .. '/presets/heartland.lua')
    return { Street.Rules(), City.Rules(), Wear.Config, Signs.Config, Roadside and Roadside.Config }
end
local function same(a, b, at)
    if type(a) ~= type(b) then return at end
    if type(a) ~= 'table' then return a ~= b and at or nil end
    for k, v in pairs(a) do local no = same(v, b[k], at .. '.' .. tostring(k)) if no then return no end end
    for k in pairs(b) do if a[k] == nil then return at .. '.' .. tostring(k) end end
end
Config = {}
local without, with
Quiet(function() without = Parts() end)
Quiet(function() dofile(root .. '/config.default.lua') with = Parts() end)
check(#said == 0, 'config.default.lua has no mistake of its own' .. (said[1] and ': ' .. said[1] or ''))
local other = same(without, with, 'settings')
check(other == nil, 'and says the same as the scripts themselves' .. (other and ': not at ' .. other or ''))

-- names of the owner's own
Config = { Names = { Hoofdstad = 'Kingsport', Nergens = 'X', Meerdorp = 5 } }
local list = { { name = 'Hoofdstad', x = 1, z = 2 }, { name = 'Meerdorp', x = 3, z = 4 }, { x = 5, z = 6 } }
Quiet(function() dofile(root .. '/shared/own.lua') Own.CheckNames('greatlake', list) end)
local named = Own.Named(list)
check(named[1].name == 'Kingsport' and named[1].x == 1 and list[1].name == 'Hoofdstad' and named[2].name == 'Meerdorp' and named[3].name == nil, 'Names: the town gets the name of the owner, the map itself keeps its own')
check(#said == 2 and Told("there is no 'Nergens' on the map 'greatlake'. It has: Hoofdstad, Meerdorp") and Told('Names.Meerdorp must be a text'), 'Names: a name that is not on the map is told, with those that are')
Quiet(function() Own.CheckNames('heartland', {}) end)
check(#said == 1 and Told('Only a drawn map has them'), 'Names: a map without names says so')
-- a name with letters that the signs do not have
Config = { Names = { Hoofdstad = 'Größe', Meerdorp = 'Жуковка' } }
Quiet(function() dofile(root .. '/shared/own.lua') dofile(root .. '/shared/signs.lua') Own.CheckNames('greatlake', list) end)
check(#said == 1 and Told("the signs cannot show all of 'Жуковка'"), 'a name with letters that the signs do not have is told')
-- a name in the place of a list, and what a preset has switched off
Config = { City = { danger = { group = 'ZombiesDowntown', many = 11 } } }
Quiet(function() dofile(root .. '/shared/own.lua') dofile(root .. '/shared/city.lua') C = City.Rules() end)
check(C.danger.group == 'ZombiesDowntown' and C.danger.many == 2 and #said == 1 and Told('City.danger.many must be a number up to 10, not 11'), 'one group of the dead for every biome')
Presets.heartland.city = { wall = false, danger = { group = false } }
Config = { City = { wall = { gates = 3 }, danger = { group = { snow = 'ZombiesNight' } } } }
Quiet(function() dofile(root .. '/shared/own.lua') dofile(root .. '/shared/options.lua') dofile(root .. '/shared/city.lua') C = City.Rules() end)
check(#said == 0 and C.wall and C.wall.gates == 3 and C.wall.high and C.danger.group.snow == 'ZombiesNight', 'what a preset has switched off comes back with what config.lua says' .. (said[1] and ': ' .. said[1] or ''))
Config = { City = { way = 'boulevard' }, Streets = { towns = { town = { through = 'boulevard' } }, kinds = { main = { along = { { 'statue', every = 30, at = 'back' } } } } } }
Quiet(function() dofile(root .. '/shared/own.lua') dofile(root .. '/shared/streets.lua') dofile(root .. '/shared/city.lua') S = Street.Rules() C = City.Rules() end)
check(S.kinds[C.way] and S.kinds[S.towns.town.through] and Told("City.way: there is no kind of street 'boulevard'. There are: ") and Told("Streets.towns.town.through: there is no kind of street 'boulevard'"), 'a kind of street that is not there is told, with those that are')
check(Told("Streets.kinds.main.along: there is no thing 'statue'"), 'and a thing that is not there too')
real((bad == 0 and 'ALL PASSED' or 'FAILED') .. (' (%d good, %d bad)'):format(good, bad))
os.exit(bad == 0 and 0 or 1)
