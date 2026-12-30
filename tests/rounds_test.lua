-- luajit tests/rounds_test.lua <folder of d8-world> [names]: what stands in the middle of a roundabout (world/traffic_islands.lua): does it fit, does nothing stand in something
-- else, does every roundabout get another one? tests/block_sizes.lua has the metres each block of the game takes. `names` prints the blocks that are used.
local root = arg[1] or 'resources/d8-world'
local here = (arg[0] or ''):match('^(.*)/[^/]*$') or '.'
local floor, sqrt, abs, max, min = math.floor, math.sqrt, math.abs, math.max, math.min
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end

local steps = {}
function AddWorldStep(name, f) steps[name] = f end
local function Load(config, streets) Config, Street, steps = config, streets, {} dofile(root .. '/shared/own.lua') dofile(root .. '/shared/sizes.lua') dofile(root .. '/world/traffic_islands.lua') return RoundRules() end
local C = Load({})

local function Names(word) -- all the blocks a word can become
    local w, out = C.Words[word], {}
    if not w then return { word } end
    for _, v in pairs(w) do if type(v) == 'table' then for _, n in ipairs(v) do out[#out + 1] = n end else out[#out + 1] = v end end
    return out
end
if arg[2] == 'names' then
    local all, list = {}, {}
    for _, p in pairs(C.Pieces) do for _, b in ipairs(p) do for _, n in ipairs(Names(b[1])) do all[n] = true end end end
    for n in pairs(all) do list[#list + 1] = n end
    table.sort(list) print(table.concat(list, ' ')) os.exit(0)
end
local size = dofile(here .. '/block_sizes.lua')        -- { x0, x1, z0, z1, high, stands on a slope, may stand askew }

-- ---- every piece by itself, turned all four ways ----

local names = {}
for n in pairs(C.Pieces) do names[#names + 1] = n end
table.sort(names)
local unknown, clash, off, wide, low = {}, {}, {}, {}, {}
local blocks = 0
for _, name in ipairs(names) do
    local p = C.Pieces[name]
    blocks = blocks + #p
    for turn = 0, 3 do
        local cells, high = {}, 0
        for i, b in ipairs(RoundBlocks(p, 100, 200, turn, function(list) return list[1] or (list.forest or {})[1] end)) do
            local s = size[b[1]]
            for _, n in ipairs(Names(p[i][1])) do if not size[n] then unknown[n] = true end end
            if s then
                local q = floor(b[4] / 90 + 0.5) % 4
                if s[7] then q = 0 end
                local far = 0
                for cx = s[1], s[2] do for cz = s[3], s[4] do
                    local x, z = cx, cz
                    for _ = 1, q do x, z = z, -x end
                    x, z = b[2] + x, b[3] + z
                    far = max(far, sqrt((x - 100) ^ 2 + (z - 200) ^ 2))
                    for y = b[5], b[5] + s[5] - 1 do
                        local k = x .. ' ' .. y .. ' ' .. z
                        if cells[k] and not (b[1]:find('^tree') or cells[k]:find('^tree')) then clash[#clash + 1] = name .. ': ' .. b[1] .. ' in ' .. cells[k] end
                        cells[k] = b[1]
                    end
                end end
                if not s[6] and far > (p.flat or 3) + 0.9 then off[#off + 1] = ('%s: %s at %.1f m'):format(name, b[1], far) end
                if far > 8 then wide[#wide + 1] = ('%s: %s at %.1f m'):format(name, b[1], far) end
                high = max(high, b[5] + s[5])
            end
        end
        if turn == 0 and high + (p.hill or 0) < 3 then low[#low + 1] = ('%s %d m'):format(name, high + (p.hill or 0)) end
    end
end
local list = {} for n in pairs(unknown) do list[#list + 1] = n end
check(#list == 0, ('%d pieces of %d blocks; every block is one of the game %s'):format(#names, blocks, table.concat(list, ', ')))
check(#clash == 0, 'nothing stands in something else, however it is turned ' .. table.concat(clash, '; '):sub(1, 400))
check(#off == 0, 'what needs level ground stands on the level part ' .. table.concat(off, '; '):sub(1, 400))
check(#wide == 0, 'all of it within 8 m of the middle: a roundabout in a town has room for 9.4 m ' .. table.concat(wide, '; '):sub(1, 400))
check(#low == 0, 'every piece is at least 3 m high above the road, so one sees it from the car ' .. table.concat(low, '; '))

-- ---- a world with ten of them in towns and four outside ----

local function Circle(x, z, r) local l, n = {}, math.ceil(2 * math.pi * r / 2) for i = 0, n do local a = -2 * math.pi * i / n l[#l + 1] = x + math.sin(a) * r l[#l + 1] = 63.4 l[#l + 1] = z + math.cos(a) * r end return l end
local file, streets = { roads = {} }, {}
for i = 1, 4 do file.roads[i] = { kind = 'ring', line = Circle(i * 500 + 0.3, -1000, 18), closed = true } end
for i = 1, 10 do
    local l = Circle(i * 300, 1000.5, 14)
    local line = { x = {}, z = {}, n = #l / 3 }
    for k = 1, line.n do line.x[k], line.z[k] = l[k * 3 - 2], l[k * 3] end
    streets[i] = { k = { ring = true, left = -4.25 }, y = 80, line = line }
end
local made, shapes, clears
local function World(seed, config, biome)
    Load(config or {}, { Plan = function() return streets end })
    made, shapes, clears = {}, {}, {}
    local w = { seed = seed }
    function w:load(name) return name == 'roads' and file or nil end
    function w:block(o) made[#made + 1] = o return 1 end
    function w:shape(o) shapes[#shapes + 1] = o return {} end
    function w:clear(o) clears[#clears + 1] = o return true end
    function w:biome() return biome or 'forest' end
    local said, tell = '', print
    print = function(s) said = said .. tostring(s) .. '\n' end
    steps.ground(w)
    print = tell
    return said
end
local all = {}
for seed = 1, 40 do
    local places = RoundPlaces(file, streets)
    local seen, twice, wrong = {}, 0, 0
    for i, p in ipairs(RoundPlan(places, seed)) do
        if seen[p[1]] then twice = twice + 1 end
        seen[p[1]] = true
        local only = C.Pieces[p[1]].only
        if only and only ~= (places[i].town and 'town' or 'land') then wrong = wrong + 1 end
    end
    if #places ~= 14 or twice > 0 or wrong > 0 then all[#all + 1] = ('seed %d: %d places, %d twice, %d where they do not belong'):format(seed, #places, twice, wrong) end
end
check(#all == 0, 'with 40 seeds: 14 roundabouts, each with another piece ' .. table.concat(all, '; '):sub(1, 300))
local said = World(7)
local whole = true
for _, s in ipairs(shapes) do whole = whole and s.line[2] == floor(s.line[2]) and s.bed / 2 + s.reach < 12 and s.side >= 1 end
check(#made > 100 and #clears == 14 and #shapes >= 8, ('a world: %d blocks, %d of them get a mound or level ground'):format(#made, #shapes))
check(whole, 'every mound is level at a whole metre, and ends before the road')
-- no crown over the road round it, in any biome
local trees, over = 0, nil
for seed = 1, 40 do for _, biome in ipairs{ 'forest', 'desert', 'snow', 'burnt_forest', 'wasteland' } do
    World(seed, nil, biome)
    for _, b in ipairs(made) do
        local reach, near = Sizes.Tree(b.name), nil
        if reach then
            for _, p in ipairs(RoundPlaces(file, streets)) do
                local d = sqrt((b.x + 0.5 - p.x) ^ 2 + (b.z + 0.5 - p.z) ^ 2)
                if not near or d < near[1] then near = { d, p.room } end
            end
            trees = trees + 1
            if near[1] + reach > near[2] + 0.01 then over = ('%s %.1f m from the middle, the road begins at %.1f'):format(b.name, near[1], near[2]) end
        end
    end
end end
check(trees > 500 and not over, ('%d trees on roundabouts, none hangs over the road%s'):format(trees, over and ', but: ' .. over or ''))
World(7)
local first = {} for i, b in ipairs(made) do first[i] = b.name .. b.x .. ' ' .. b.z .. ' ' .. b.yaw end
World(7)
local same = #first == #made for i, b in ipairs(made) do same = same and first[i] == b.name .. b.x .. ' ' .. b.z .. ' ' .. b.yaw end
check(same, 'the same seed makes the same')
World(7, { Rounds = false })
check(#made == 0, 'Rounds = false: nothing')
World(7, { Rounds = { Pieces = { oak = false, mine = { hill = 0, flat = 3, { 'big', 0, 0 } } }, Hill = false } })
local mine, oak = false, false
for i = 1, 60 do for _, p in ipairs(RoundPlan(RoundPlaces(file, streets), i)) do mine, oak = mine or p[1] == 'mine', oak or p[1] == 'oak' end end
check(mine and not oak, 'a piece of the owner comes beside them, and one that is false never')

print(said:sub(1, 900))
print(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
