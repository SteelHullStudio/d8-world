-- luajit tests/city_test.lua resources/d8-world: the largest buildings of the game (shared/city.lua, world/city.lua), in made-up towns. Each stands once, on a square of its own with one
-- way in, its front at a street, its own drives where they are in the building; before it nothing stands in a building, a part or on a street that does not belong there; the tall
-- ones stand in the middle, apart from each other; an older Day8Core gets the same town without the names; all of it can be taken out, and a world of before keeps what it had.
local root = arg[1] or 'resources/d8-world'
local abs, floor, max, min, sqrt = math.abs, math.floor, math.max, math.min, math.sqrt
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end
local HERE = arg[0]:match('^(.*)/[^/]*$') or 'tests'
local Town, Make = dofile(HERE .. '/towns.lua')(root)
local BLOCKS = dofile(HERE .. '/block_sizes.lua')
local T = 150
--- The scripts again, with other settings: they keep them.
local function Again(city) Config.City = city for _, f in ipairs{ 'shared/city', 'world/city', 'world/wall' } do dofile(root .. '/' .. f .. '.lua') end end
local function Quiet(f, ...) local p, said = print, {} print = function(s) said[#said + 1] = tostring(s) end local good, r = pcall(f, ...) print = p if not good then error(r, 0) end return r, said end

--- A town with a middle of three by three squares of tall buildings, the way the capital has one.
local function Capital(kind, columns, rows, seed)
    local w = Town(kind, columns, rows, { { 'provincial', 'south', floor(columns / 2) }, { 'provincial', 'east', floor(rows / 2) } }, seed)
    local cx, cz = w.town.x, w.town.z
    for _, q in ipairs(w.town.squares) do if abs(q.x + 75 - cx) < 230 and abs(q.z + 75 - cz) < 230 then q.district = 'downtown' end end
    return w
end

local OUT = { north = { 0, 1 }, east = { 1, 0 }, south = { 0, -1 }, west = { -1, 0 } }
local large, tall, seen, bad, courts, pairs_ = 0, 0, {}, {}, {}, 0
local function Bad(why) bad[#bad + 1] = why end
local heights = {}
for _, m in ipairs(City.Rules().middle.buildings) do heights[m[1]] = m end
local rules = {}
for _, r in ipairs(City.Rules().landmarks) do rules[r[1]] = r end
-- a town of whole rows has four squares that can get one, at its corners: with other buildings each time, so that every one of them comes
local shapes, big = { { 'citybig', 8, 7 }, { 'citybig', 7, 7 }, { 'city', 5, 5 }, { 'town', 4, 4 }, { 'countrytown', 4, 3 } }, 2
for i = 1, #City.Rules().landmarks, 3 do shapes[#shapes + 1] = { 'citybig', 7 + i % 2, 6, i } big = big + 1 end
local ALL = City.Rules().landmarks
for n, s in ipairs(shapes) do for seed = 1, 2 do
    local few
    if s[4] then few = {} for i = s[4], s[4] + 2 do local r = ALL[i] if r then local own = {} for k, v in pairs(r) do own[k] = v end own.towns = { 'citybig' } few[#few + 1] = own end end end
    Again(few and { landmarks = few } or nil)
    local world = Capital(s[1], s[2], s[3], seed * 101 + n)
    local out, said = Quiet(Make, world)
    for _, line in ipairs(said) do if line:find('no room') then Bad(s[1] .. ': ' .. line) end end
    local once = {}
    local streets = out.streets
    local seats = {}
    for _, p in ipairs(out.plots) do if p.name then
        if once[p.name] then Bad(p.name .. ' stands twice') end
        once[p.name], seen[p.name] = true, true
        local home
        for _, q in ipairs(world.town.squares) do if p.x >= q.x and p.z >= q.z and p.x + p.width <= q.x + T and p.z + p.depth <= q.z + T then home = q end end
        if not rules[p.name] then           -- those of the middle may lie over the side between two squares
            for _, q in ipairs(world.town.squares) do if p.x + p.width / 2 >= q.x and p.z + p.depth / 2 >= q.z and p.x + p.width / 2 < q.x + T and p.z + p.depth / 2 < q.z + T then home = q end end
        end
        if rules[p.name] then
            large = large + 1
            local rule = rules[p.name]
            courts[rule.court] = true
            if p.width ~= 100 or not home then Bad(p.name .. ' does not lie inside one square') end
            if home then
                -- how many streets come over the sides of its square
                local ways = 0
                for _, st in ipairs(streets) do
                    local l, was = st.line, nil
                    for i = 1, l.n do
                        local now = l.x[i] > home.x and l.x[i] < home.x + T and l.z[i] > home.z and l.z[i] < home.z + T
                        if was ~= nil and now ~= was then ways = ways + 1 end
                        was = now
                    end
                end
                if ways ~= 1 then Bad(('%s has %d ways in'):format(p.name, ways)) end
            end
            -- its front lies along a street, and its drives come out there
            local o = OUT[p.front]
            local fx, fz = p.x + 50 + o[1] * 50, p.z + 50 + o[2] * 50
            local lx, lz = -o[2], o[1]           -- to the right as you stand before it and look at it: the way (-o) turned to the right
            for _, u in ipairs(rule.drives) do
                local x, z, found = fx + lx * (u - 50), fz + lz * (u - 50), false
                for _, st in ipairs(streets) do
                    local l = st.line
                    if st.kind == 'drive' and abs(l.x[l.n] - x) < 0.3 and abs(l.z[l.n] - z) < 0.3 then found = true end
                end
                if not found then Bad(('%s: no drive at %.1f'):format(p.name, u)) end
            end
            local near = 1e9
            for _, st in ipairs(streets) do if st.kind == 'village' then for i = 1, st.line.n do near = min(near, sqrt((st.line.x[i] - fx) ^ 2 + (st.line.z[i] - fz) ^ 2)) end end end
            if near > 7 then Bad(('%s stands %.0f m from its street'):format(p.name, near)) end
        elseif heights[p.name] then         -- a name that is none of these is a post before a gate of the wall (tests/wall_test.lua)
            tall = tall + 1
            local m = heights[p.name]
            if not home or home.district ~= 'downtown' then Bad(p.name .. ' is not in the middle') end
            if p.width ~= (m.size or 60) then Bad(p.name .. ' got a plot of ' .. p.width) end
            seats[#seats + 1] = { p.x + p.width / 2, p.z + p.width / 2, p.name }
        end
    end end
    for i, a in ipairs(seats) do for k = i + 1, #seats do local b = seats[k] pairs_ = min(pairs_ == 0 and 1e9 or pairs_, sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)) end end
    -- no plot and no part on another, and no block in one of them
    local all = {}
    for _, p in ipairs(out.plots) do all[#all + 1] = p end
    for _, p in ipairs(out.parts) do all[#all + 1] = p end
    for i, a in ipairs(all) do for k = i + 1, #all do local b = all[k]
        if a.x < b.x + b.width and b.x < a.x + a.width and a.z < b.z + b.depth and b.z < a.z + a.depth then Bad(('%s on %s at %d, %d'):format(a.name or 'a plot', b.name or 'a plot', b.x, b.z)) end
    end end
    local sites = City.Sites()
    for _, b in ipairs(out.blocks) do
        for _, l in ipairs(sites) do
            local dx, dz = b.x + 0.5 - l.x, b.z + 0.5 - l.z
            local r, d = dx * l.uz - dz * l.ux, dx * l.ux + dz * l.uz
            if abs(r) < 75 and d > 0 and d < 150 then
                for _, p in ipairs(all) do if b.x >= p.x and b.x < p.x + p.width and b.z >= p.z and b.z < p.z + p.depth then Bad(('%s stands in %s'):format(b.name, p.name or 'a plot')) end end
                -- large things keep off the lanes, but for the barriers of a gate; a school bus and a police car wait at the kerb, and three metres beside them stay free
                local s, waits = BLOCKS[b.name], b.name == 'cntBusSchool' or b.name == 'cntPoliceCar01'
                if s and s[2] - s[1] > 0 and s[4] - s[3] > 3 and not b.name:find('Helper') then
                    for _, st in ipairs(streets) do if st.kind ~= 'carpark' then for i = 1, st.line.n do
                        if sqrt((st.line.x[i] - b.x - 0.5) ^ 2 + (st.line.z[i] - b.z - 0.5) ^ 2) < (waits and 4.5 - (st.k.side[1].low or 2) or (st.k.side[1].low or 2) + 0.5) then Bad(('%s stands on a %s'):format(b.name, st.kind)) break end
                    end end end
                end
            end
        end
    end
end end
Again(nil)
local some, missing = {}, {}
for _, r in ipairs(ALL) do if not seen[r[1]] then missing[#missing + 1] = r[1] end end
for name in pairs(courts) do some[#some + 1] = name end
for name in pairs(City.Rules().courts) do if not courts[name] then missing[#missing + 1] = name end end
table.sort(some)
check(large >= 60, ('%d large buildings in %d towns, with these courts: %s'):format(large, #shapes * 2, table.concat(some, ', ')))
check(#missing == 0, 'every building and every court was there' .. (missing[1] and ', but not ' .. table.concat(missing, ', ') or ''))
check(tall == big * 2 * #City.Rules().middle.buildings, ('%d tall buildings in the middle of %d cities, the nearest two %.0f m apart'):format(tall, big * 2, pairs_))
local list, told = {}, {}
for _, why in ipairs(bad) do if not told[why] then told[why] = true list[#list + 1] = why end end
check(#bad == 0, 'each once, on a square of its own with one way in, at its street, with its drives, and nothing on top of anything' .. (bad[1] and (', but %d times not: '):format(#bad) .. table.concat(list, '; ', 1, min(5, #list)) or ''))

-- the same town twice, for an older Day8Core, with nothing of it, with one taken out, and from the file of a world that was made before
local function Capital1() return Capital('citybig', 8, 7, 77) end
local a, b = Quiet(Make, Capital1()), Quiet(Make, Capital1())
local same = #a.plots == #b.plots and #a.blocks == #b.blocks
for i, p in ipairs(a.plots) do local o = b.plots[i] if not o or o.x ~= p.x or o.z ~= p.z or o.name ~= p.name then same = false end end
check(same, 'the same seed gives the same town')
local old = Quiet(Make, Capital1(), true)
local names = 0
for i, p in ipairs(old.plots) do if p.name then names = names + 1 end if p.x ~= a.plots[i].x or p.z ~= a.plots[i].z then same = false end end
check(same and names == 0 and #old.plots == #a.plots, 'a Day8Core that knows no names gets the same plots, for the game to choose')
local first, second = nil, 0
for _, p in ipairs(a.plots) do if p.name and rules[p.name] then first = first or p.name end end
Again{ never = { first } }
local less = Quiet(Make, Capital1())
local there = false
for _, p in ipairs(less.plots) do if p.name == first then there = true end if p.name and rules[p.name] then second = second + 1 end end
check(first and not there and second > 0, ('never = { %s }: it is not there, %d others are'):format(tostring(first), second))
Again(false)
local none = Quiet(Make, Capital1())
local any = 0
for _, p in ipairs(none.plots) do if p.name and not p.name:find('^trader_') then any = any + 1 end end      -- traders: tests/traders_test.lua
for _, st in ipairs(none.streets) do if st.kind == 'carpark' or st.kind == 'drive' then any = any + 1 end end
check(any == 0 and #none.plots > #a.plots * 0.9, ('City = false: none of it, and %d plots (with it %d)'):format(#none.plots, #a.plots))
Again(nil)
print(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
