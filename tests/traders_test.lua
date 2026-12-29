-- luajit tests/traders_test.lua resources/d8-world: every town has its trader (traders in shared/streets.lua), in a made-up world of nineteen towns. The square where the highway comes
-- in has it when there is one, else it is near a way in; it stands outside the wall; the five of them come in turn and far from their own kind; and it can all be set.
local root = arg[1] or 'resources/d8-world'
local HERE = arg[0]:match('^(.*)/[^/]*$') or 'tests'
local abs, floor, max, min, sqrt = math.abs, math.floor, math.max, math.min, math.sqrt
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end
local function Quiet(f, ...) local p, said = print, {} print = function(s) said[#said + 1] = tostring(s) end local good, r = pcall(f, ...) print = p if not good then error(r, 0) end return r, said end
local T = 150
local KINDS = { { 'citybig', 8, 7 }, { 'city', 5, 5 }, { 'city', 5, 5 }, { 'city', 5, 4 }, { 'town', 4, 4 }, { 'town', 4, 4 }, { 'town', 4, 3 }, { 'town', 3, 4 },
    { 'countrytown', 4, 3 }, { 'countrytown', 3, 3 }, { 'countrytown', 3, 3 }, { 'countrytown', 3, 3 }, { 'countrytown', 3, 3 },
    { 'forest_countrytown', 3, 3 }, { 'forest_countrytown', 3, 2 }, { 'forest_countrytown', 2, 3 }, { 'forest_countrytown', 3, 3 }, { 'forest_countrytown', 2, 2 }, { 'forest_countrytown', 3, 2 } }

--- The world of nineteen towns, 2400 metres apart, with these settings of config.lua: the plots that name a trader, each with its town.
local function World(own, seed, biome)
    local Town, Make = dofile(HERE .. '/towns.lua')(root, own)
    local world = { towns = {}, laid = {}, seed = seed, biome = biome }
    for n, k in ipairs(KINDS) do
        local one = Town(k[1], k[2], k[3], { { 'provincial', 'south', floor(k[2] / 2) }, { 'provincial', 'east', floor(k[3] / 2) } }, seed)
        local dx, dz = (n - 1) % 5 * 2400 - 4800, floor((n - 1) / 5) * 2400 - 4800
        one.town.id, one.town.x, one.town.z = n, one.town.x + dx, one.town.z + dz
        for _, q in ipairs(one.town.squares) do
            q.x, q.z = q.x + dx, q.z + dz
            if k[1] == 'citybig' and abs(q.x + 75 - one.town.x) < 230 and abs(q.z + 75 - one.town.z) < 230 then q.district = 'downtown' end
            if n % 3 > 0 and q.south == 'road' then q.district = 'gateway' end         -- two in three have a square for it
        end
        for _, r in ipairs(one.laid) do
            for i = 1, #r.line, 3 do r.line[i], r.line[i + 2] = r.line[i] + dx, r.line[i + 2] + dz end
            world.laid[#world.laid + 1] = r
        end
        world.towns[n] = one.town
    end
    world.town = world.towns[1]
    local out, said = Quiet(Make, world)
    local list = {}
    for _, p in ipairs(out.plots) do if p.name and p.name:find('^trader_') then
        for _, t in ipairs(world.towns) do for _, q in ipairs(t.squares) do
            if p.x + 30 >= q.x and p.x + 30 < q.x + T and p.z + 30 >= q.z and p.z + 30 < q.z + T then list[#list + 1] = { name = p.name, x = p.x + 30, z = p.z + 30, wide = p.width, town = t, q = q } end
        end end
    end end
    return list, world, said
end
local function Far(a, b) return sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end
local function Count(list) local by, n = {}, 0 for _, p in ipairs(list) do if not by[p.name] then n = n + 1 end by[p.name] = (by[p.name] or 0) + 1 end return by, n end

local first = {}
for seed = 11, 14 do
    local list, world, said = World(nil, seed)
    local of, bad, like, doors, away = {}, {}, 1e9, 0, 0
    for _, p in ipairs(list) do of[p.town] = of[p.town] or {} table.insert(of[p.town], p) if p.wide ~= 60 then bad[#bad + 1] = p.name .. ' has a plot of ' .. p.wide end end
    for i, a in ipairs(list) do for k = i + 1, #list do if list[k].name == a.name then like = min(like, Far(a, list[k])) end end end
    for n, t in ipairs(world.towns) do
        local here, want = of[t] or {}, (t.type == 'city' or t.type == 'citybig') and 2 or 1
        if #here ~= want then bad[#bad + 1] = ('town %d (%s) has %d'):format(n, t.type, #here) end
        if here[2] and Far(here[1], here[2]) < 300 then bad[#bad + 1] = ('two of town %d are %.0f m apart'):format(n, Far(here[1], here[2])) end
        local gate = false
        for _, q in ipairs(t.squares) do if q.district == 'gateway' then gate = q end end
        if here[1] and gate and here[1].q == gate then doors = doors + 1 end
        if here[1] and gate and here[1].q ~= gate then bad[#bad + 1] = ('the one of town %d is not where the highway comes in'):format(n) end
        for _, p in ipairs(here) do
            local near = 1e9
            for _, q in ipairs(t.squares) do for d, o in pairs{ north = { 0, 1 }, south = { 0, -1 }, east = { 1, 0 }, west = { -1, 0 } } do
                if q[d] == 'road' then near = min(near, Far(p, { x = q.x + 75 + o[1] * 75, z = q.z + 75 + o[2] * 75 })) end
            end end
            away = max(away, near)
            if p.q.district == 'downtown' then bad[#bad + 1] = ('one of town %d stands in the middle'):format(n) end
        end
    end
    local by, kinds = Count(list)
    local low, high = 1e9, 0
    for _, v in pairs(by) do low, high = min(low, v), max(high, v) end
    first[list[1].name] = true
    check(#bad == 0 and #list == 23, ('seed %d: %d traders in %d towns, %d of them where the highway comes in, none further than %.0f m from a way in%s'):format(seed, #list, #world.towns, doors, away, bad[1] and '; but ' .. table.concat(bad, '; ') or ''))
    check(kinds == 5 and high - low <= 1 and like > 2000, ('seed %d: all five, each %d or %d times, the nearest two of a kind %.0f m apart'):format(seed, low, high, like))
    check(#said == 3, ('and only what is always in the log (%d lines)'):format(#said) .. (#said == 3 and '' or ': ' .. table.concat(said, ' / ')))
end
local n = 0
for _ in pairs(first) do n = n + 1 end
check(n > 1, ('another world begins with another of them (%d in four)'):format(n))

local none = { traders = 0 }
check(#World({ Streets = { towns = { default = none, city = none, citybig = none } } }, 11) == 0, 'none anywhere: the game says where they come')
local few = World({ Streets = { towns = { forest_countrytown = none } } }, 11)
check(#few == 17, ('none in the villages of the forest, by that one word: %d in the others'):format(#few))
local mine, seen = World({ Streets = { traders = { forest = 'trader_mine', more = 'trader_more' } } }, 11), nil
seen = Count(mine)
check(seen.trader_mine and seen.trader_more and not seen.trader_rekt and #mine == 23, 'another in the place of one of them, and one more')
local list = World({ Change = { traders = 'own biome' } }, 11, function(x) return x < -1500 and 'snow' or x > 3000 and 'burnt_forest' or 'forest' end)
local wrong = 0
for _, p in ipairs(list) do if p.name ~= (p.x < -1500 and 'trader_hugh' or p.x > 3000 and 'trader_jen' or 'trader_rekt') then wrong = wrong + 1 end end
check(#list == 23 and wrong == 0, ('own biome: %d traders, %d of them not the one of their biome'):format(#list, wrong))
local odd, _, said = World({ Streets = { towns = { town = { traders = 9 } }, traders = { snow = 5 } } }, 11)
check(#odd == 23 and #said == 5, 'what cannot be is told: ' .. said[1] .. ' / ' .. said[2])

print(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
