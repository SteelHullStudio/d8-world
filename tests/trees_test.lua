-- luajit tests/trees_test.lua resources/d8-world: a truck gets through. Every tree the scripts lay in made-up towns, in every biome, against every lane, with how far its crown reaches (shared/sizes.lua): nothing of it
-- over a lane up to 4.5 metres high, and next to nothing over a cycle path or a pavement up to 2.5 metres high. The same for the trees on roundabouts. And no wreck, parked car, rubbish or roadworks leaves less of a street
-- open than Config.Sizes.Free.
local root = arg[1] or 'resources/d8-world'
local HERE = arg[0]:match('^(.*)/[^/]*$') or 'tests'
local abs, floor, max, min, sqrt, sin, cos, pi = math.abs, math.floor, math.max, math.min, math.sqrt, math.sin, math.cos, math.pi
local fails, quiet = 0, print
print = function(s) if not tostring(s):match('^streets: ') then quiet(s) end end       -- not what the scripts themselves tell
local function check(ok, what) if ok then quiet('ok   ' .. what) else fails = fails + 1 quiet('FAIL ' .. what) end end
local LANE, PATH = { lane = 1, brick = 1, hump = 1 }, { cycle = 2, pavement = 2 }
local BOTH = {} for k, v in pairs(LANE) do BOTH[k] = v end for k, v in pairs(PATH) do BOTH[k] = v end

--- How far a place is from a piece of a band.
local function Far(p, x, z)
    local dx, dz = x - p[1], z - p[2]
    local s, a = dx * p[3] + dz * p[4], dx * p[4] - dz * p[3]
    local t = max(p[5], min(p[6], s))
    local u = (t - p[5]) / max(1e-6, p[6] - p[5])
    local m, half = p[7] + (p[9] - p[7]) * u, (p[8] + (p[10] - p[8]) * u) / 2
    local e, f = max(0, abs(a - m) - half), s - t
    return sqrt(e * e + f * f)
end

local function Look(name, own, towns, wants)
    local Town, Make, Pieces = dofile(HERE .. '/towns.lua')(root, own)
    local trees, over, deep, path, most, kinds, first, seen, metres, narrow, blocked = 0, 0, 0, 0, 0, {}, nil, 0, 0, 0, {}
    for n, t in ipairs(towns) do for _, biome in ipairs{ 'forest', 'desert', 'snow', 'burnt_forest', 'wasteland' } do
        local world = Town(t[1], t[2], t[3], t[4], t[5])
        world.biome = function() return biome end
        local out = Make(world)
        local grid, mine = {}, {}
        for _, b in ipairs(out.blocks) do if Sizes.Tree(b.name) then
            local x, z = b.x + 0.5, b.z + 0.5
            local k = floor(x / 16) * 65536 + floor(z / 16)
            grid[k] = grid[k] or {}
            mine[#mine + 1] = { b.name, x, z, 99, 99 }
            table.insert(grid[k], mine[#mine])
            kinds[biome] = kinds[biome] or {}
            kinds[biome][b.name] = (kinds[biome][b.name] or 0) + 1
        end end
        Pieces(out, BOTH, function(what, x, z, dx, dz, from, to, c1, w1, c2, w2)
            local p = { x, z, dx, dz, from, to, c1, w1, c2, w2 }
            local mx, mz, r = x + dx * (from + to) / 2, z + dz * (from + to) / 2, (to - from) / 2 + max(abs(c1) + w1 / 2, abs(c2) + w2 / 2) + 9
            for a = floor((mx - r) / 16), floor((mx + r) / 16) do for b = floor((mz - r) / 16), floor((mz + r) / 16) do for _, q in ipairs(grid[a * 65536 + b] or {}) do
                local i = LANE[what] and 4 or 5
                q[i] = min(q[i], Far(p, q[2], q[3]))
            end end end
        end)
        -- what is open of every street, a metre at a time: the widest gap between what stands on its lanes
        local boxes = {}
        for _, b in ipairs(out.blocks) do if not b.up or b.up < 2 then
            local x, z = b.x + 0.5, b.z + 0.5
            local k = floor(x / 16) * 65536 + floor(z / 16)
            boxes[k] = boxes[k] or {}
            table.insert(boxes[k], { b.name, x, z, b.yaw or 0 })
        end end
        for i, st in ipairs(out.streets) do
            local l, k = st.line, st.k
            local a, b = -k.side[-1].inner, k.side[1].inner
            if k.ring then a, b = k.lanes[1], k.lanes[2] end
            local want = min(Sizes.Free, b - a - 0.4)
            for s = 0, l.length do
                local x, z, h = Street.At(l, s)
                local c, d, shut = cos(h), sin(h), {}
                for cx = floor((x - 16) / 16), floor((x + 16) / 16) do for cz = floor((z - 16) / 16), floor((z + 16) / 16) do for _, t in ipairs(boxes[cx * 65536 + cz] or {}) do
                    local dx, dz = t[2] - x, t[3] - z
                    if dx * dx + dz * dz < 196 then
                        local a1, a2, l1, l2 = Sizes.Across(t[1], t[4], h)
                        local along, aside = dx * d + dz * c, dx * c - dz * d
                        if along + l1 < 0.5 and along + l2 > -0.5 and aside + a2 > a and aside + a1 < b then shut[#shut + 1] = { aside + a1, aside + a2, t[1] } end
                    end
                end end end
                table.sort(shut, function(p, q) return p[1] < q[1] end)
                local at, gap, what = a, 0, nil
                for _, t in ipairs(shut) do if t[1] - at > gap then gap = t[1] - at end if t[2] > at then at, what = t[2], t[3] end end
                gap = max(gap, b - at)
                metres = metres + 1
                if gap < want then
                    narrow = narrow + 1
                    local key = st.kind .. ' ' .. tostring(what)
                    if not blocked[key] then blocked[key] = { 0, ('%.1f m at %.0f, %.0f of %s'):format(gap, x, z, t[1]) } end
                    blocked[key][1] = blocked[key][1] + 1
                end
            end
        end
        for _, q in ipairs(mine) do
            local reach, low = Sizes.Tree(q[1])
            trees = trees + 1
            if reach > q[4] + 0.02 then over = over + 1 if reach - q[4] > deep then deep, first = reach - q[4], ('%s at %.1f, %.1f, %.2f m from a lane (%s, %s)'):format(q[1], q[2], q[3], q[4], t[1], biome) end end
            -- one on a pavement stands on an island between the places of a car park
            if low > q[5] + 0.02 and q[5] > 0 then path, most = path + 1, max(most, low - q[5]) end
        end
        seen = seen + 1
    end end
    check(over == 0, ('%s: %d trees in %d towns, none over a lane%s'):format(name, trees, seen, over > 0 and (', but %d are: %s'):format(over, first) or ''))
    check(most <= Sizes.Over + 0.3, ('%s: %d of them hang over a cycle path or a pavement, %.2f m at most'):format(name, path, most))
    local list = {} for k, v in pairs(blocked) do list[#list + 1] = ('%d by %s, %s'):format(v[1], k, v[2]) end
    check(narrow == 0, ('%s: %.1f km of street, a truck gets through everywhere%s'):format(name, metres / 1000, narrow > 0 and (', but not at %d metres: %s'):format(narrow, table.concat(list, '; ')) or ''))
    for biome, list in pairs(kinds) do
        local n, all, text = 0, 0, {}
        for k, v in pairs(list) do n, all = n + 1, all + v text[#text + 1] = { v, k } end
        table.sort(text, function(a, b) return a[1] > b[1] end)
        local top = text[1][1] / all
        for i, v in ipairs(text) do text[i] = v[2] .. ' ' .. v[1] end
        if wants then check(n >= 5 and top < 0.6, ('%s, %s: %s'):format(name, biome, table.concat(text, ', '))) end
    end
    return trees
end
local TOWNS = { { 'countrytown', 2, 2, { { 'provincial', 'west', 0, true }, { 'village', 'north', 1 } }, 11 }, { 'town', 3, 4, { { 'provincial', 'west', 1 }, { 'provincial', 'east', 2, true }, { 'highway', 'south', 1, true } }, 5 },
    { 'citybig', 5, 5, { { 'highway', 'west', 2, true }, { 'highway', 'east', 1 }, { 'provincial', 'north', 3 }, { 'provincial', 'south', 1, true }, { 'village', 'north', 0 } }, 77 } }
Look('as it is', nil, TOWNS, true)
-- more of them, for what stands before the large buildings, the car parks and the ends of streets: other sizes, other seeds
local MORE = {}
for i = 1, 6 do
    local n, m = 3 + i % 4, 3 + (i * 7) % 5
    MORE[#MORE + 1] = { i % 3 == 0 and 'citybig' or i % 3 == 1 and 'city' or 'town', n, m, { { 'provincial', 'west', i % m }, { 'highway', 'east', (i * 3) % m, true }, { 'village', 'north', i % n } }, 100 + 37 * i }
end
Look('more towns', nil, MORE)
-- and with other widths: a narrow strip gets only what fits there, or nothing
local narrow = { { 'pavement', 3 }, { 'cycle', 2 }, { 'trees', 2 }, { 'lane', 3 }, { 'lane', 3 }, { 'trees', 2 }, { 'cycle', 2 }, { 'pavement', 3 } }
Look('a strip of 2 metres', { Streets = { kinds = { main = { bands = narrow } } } }, { TOWNS[2] })
quiet(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
