-- What stands along the streets of our towns (preset: streets = 'own'): lamps, trees, benches, bins, bollards, parked
-- cars, and what people left behind. Every one of them is a block of the game (w:block), so it looks and breaks like
-- everything else there, players can loot it, and nobody downloads a thing.
-- Which, how often and where is in shared/streets.lua (things, and along of each kind of street), or yours in Config.Streets.
local P = WorldSettings(function() end)     -- world/land.lua says what is wrong with them
if P.streets ~= 'own' then return end

local sin, cos, sqrt, abs, floor, ceil, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.ceil, math.max, math.min, math.pi
local DEG = 180 / pi
local PARKED = { exact = true }

local function Random(seed)
    local n = floor(abs(seed)) % 2147483646 + 1
    return function(a, b) n = n * 48271 % 2147483647 local r = n / 2147483647 return a and a + (b - a) * r or r end
end

AddWorldStep('ground', function(w)
    local rules = Street.Rules()
    if not rules.things then return end
    local all, greens = Street.Plan(w)
    if not all then return end
    local random, things = Random(w.seed * 3 + 101), rules.things
    -- buildings by squares of 16 metres; metres with a thing on them, by squares of 8
    local busy, taken, counts, total = {}, {}, {}, 0

    for _, b in ipairs(w:buildings()) do
        if b.kind ~= 'tile' then
            for cx = floor(b.x / 16), floor((b.x + b.width) / 16) do for cz = floor(b.z / 16), floor((b.z + b.depth) / 16) do
                local k = cx * 65536 + cz
                local c = busy[k]
                if not c then c = { n = 0 } busy[k] = c end
                local n = c.n
                c[n + 1], c[n + 2], c[n + 3], c[n + 4], c.n = b.x, b.z, b.x + b.width, b.z + b.depth, n + 4
            end end
        end
    end
    --- No building (nor its driveway) within r metres of a place, and no other thing within `apart` metres.
    local function Free(x, z, r, apart)
        for cx = floor((x - r) / 16), floor((x + r) / 16) do for cz = floor((z - r) / 16), floor((z + r) / 16) do
            local c = busy[cx * 65536 + cz]
            if c then for i = 1, c.n, 4 do if x > c[i] - r and x < c[i + 2] + r and z > c[i + 1] - r
                    and z < c[i + 3] + r then return false end end end
        end end
        local x0, x1, z0, z1 = floor(x - apart), floor(x + apart), floor(z - apart), floor(z + apart)
        for cx = (x0 - x0 % 8) / 8, (x1 - x1 % 8) / 8 do for cz = (z0 - z0 % 8) / 8, (z1 - z1 % 8) / 8 do
            local c = taken[cx * 65536 + cz]
            if c then for i = 1, c.n, 2 do if c[i] >= x0 and c[i] <= x1 and c[i + 1] >= z0
                    and c[i + 1] <= z1 then return false end end end
        end end
        return true
    end
    local function Take(x, z)       -- whole metres
        local k = (x - x % 8) / 8 * 65536 + (z - z % 8) / 8
        local c = taken[k]
        if not c then c = { n = 0 } taken[k] = c end
        c[c.n + 1] = x c[c.n + 2] = z c.n = c.n + 2
    end
    -- where the lanes and the cycle paths are: by squares of 16 metres the streets there, each with the places of its line
    local ways = {}
    for _, st in ipairs(all) do
        local X, Z, last, list = st.line.x, st.line.z, nil, nil
        for i = 1, st.line.n do
            local x, z = X[i], Z[i]
            local k = (x - x % 16) * 4096 + (z - z % 16) / 16         -- floor(x / 16) * 65536 + floor(z / 16)
            if k ~= last then
                local c = ways[k]
                if not c then c = { n = 0 } ways[k] = c end
                last, list = k, { n = 0 }
                c[c.n + 1] = st c[c.n + 2] = list c.n = c.n + 2
            end
            list.n = list.n + 1
            list[list.n] = i
        end
    end
    -- what is wider than its street, by the same squares: see below
    local more = {}
    --- Most places have but one street near them: the only one in the square of 16 metres and the eight round it. 0: none
    -- at all; false: more than one, or something wider than its street.
    local alone = {}
    local function Alone(x, z)
        local k = floor(x / 16) * 65536 + floor(z / 16)
        local st = alone[k]
        if st == nil then
            st = 0
            for i = k - 65536, k + 65536, 65536 do for q = i - 1, i + 1 do
                local c = ways[q]
                for n = 1, c and c.n or 0, 2 do st = (st == 0 or st == c[n]) and c[n] end
                if more[q] then st = false end
            end end
            alone[k] = st
        end
        return st
    end
    --- Is a place on the lanes or the cycle path of a street, or right beside them? Not counting the street `own`.
    -- whole: or on its pavements, and the bricks at its end.
    local function OnWay(x, z, own, whole)
        local only = Alone(x, z)
        if only == 0 or only and only == own then return false end
        for cx = floor((x - 10) / 16), floor((x + 10) / 16) do for cz = floor((z - 10) / 16), floor((z + 10) / 16) do
            local c = ways[cx * 65536 + cz]
            if c then for n = 1, c.n, 2 do
                local st = c[n]
                if st ~= own then
                    local list, l = c[n + 1], st.line
                    for q = 1, list.n do
                        local i = list[q]
                        local dx, dz, cos, sin = x - l.x[i], z - l.z[i], l.c[i], l.d[i]
                        local along = dx * sin + dz * cos
                        local from, to = -1.3, 1.3
                        if whole then
                            if i == 1 and st.first and st.first.yard then from = -5.5 elseif i == l.n and st.last
                                and st.last.yard then to = 5.5 end
                        end
                        if along < to and along > from then
                            local aside = dx * cos - dz * sin
                            if whole then
                                if aside > st.k.left - 0.5 and aside < st.k.right + 0.5 then return true end
                            else
                                local side = st.k.side[aside < 0 and -1 or 1]
                                if abs(aside) < (side.track and side.track[2] or side.low) + 0.6 then return true end
                            end
                        end
                    end
                end
            end end
        end end
        return false
    end

    -- ---- room for the crown of a tree ----

    --- How much wider the lanes of a street are s metres along it (shared/strips.lua): over the last sixteen metres in
    -- front of a roundabout, at the way into a town, where it goes on from a wider street, and where it comes through
    -- the grass beside another one.
    local function Wider(st, s, side)
        for q = 1, 2 do
            local e = (q == 1 and st.first or q == 2 and st.last) or nil
            local t, own = q == 1 and s or st.line.length - s, st.k.side[side].low
            if e and (e.swell or 0) > 0 and t < e.trim + 16 then
                return (abs(e.x[side]) - own) * min(1, (e.trim + 16 - t) / 12) end
            local a = e and e.over and e.on and all[e.on].k.side[e.side]
            if a and a.trees and a.trees[1] >= a.low - 0.01 and t < a.trees[2] + 1 then
                return min(1.5, a.trees.wide) * min(1, (a.trees[2] + 1 - t) / a.trees.wide) end
            if e and e.from and e.from.side and t < (e.start or 0) then
                local wide = e.from.side[side].lanes
                if e.cross then return max(0, max(wide, e.wide or 0) + 0.4 - own) end
                -- a metre more: what is asked here lies between two places of the line
                return max(0, wide - own) * max(0, min(1, 1 - (t - 1) / (e.near or e.start)))
            end
        end
        return 0
    end
    -- the same at each place of its line, worked out once
    local wider = {}
    local function WiderAt(st, i, side)
        local t = wider[st]
        if not t then t = { [-1] = {}, [1] = {} } wider[st] = t end
        local v = t[side][i]
        if not v then v = Wider(st, st.line.s[i], side) t[side][i] = v end
        return v
    end
    -- what a kind of street has beside each other: { from, to, true for what people drive on }
    local beds = {}
    local function Beds(k)
        if not beds[k] then
            local list = {}
            for _, p in ipairs(k) do
                local drive = p[1] == 'lane' or p[1] == 'brick' or p[1] == 'apron' or p[1] == 'cycle' and p.low or false
                if p[1] ~= 'trees' and p[1] ~= 'verge' then
                    local last = list[#list]
                    if last and last[3] == drive and abs(last[2] - p[2]) < 0.01 then last[2] = p[3] else list[#list + 1] = { p[2], p[3], drive } end
                end
            end
            beds[k] = list
        end
        return beds[k]
    end
    -- and what is wider than its street: the bricks where one ends, and the round corners where one comes out on another
    for _, st in ipairs(all) do for _, e in ipairs{ st.first or false, st.last or false } do
        if e then
            local list = {}
            if e.yard then
                local x, z, h = Street.Beyond(st, e, 0, 0)
                -- the bricks are as wide as the street; left and right as who drives out sees them
                local left, right = min(-5, st.k.left), max(5, st.k.right)
                if e.way > 0 then left, right = -right, -left end
                list[1] = { x = x, z = z, s = sin(h), c = cos(h), ring = Street.End(e).circle, drive = Street.End(e).drive,
                    left = left, right = right, deep = Street.Deep(e), far = max(10, Street.Deep(e), right - left) }
            end
            for q = -1, 1, 2 do local c = e.corner and e.corner[q] if c then list[#list + 1] = { x = c.x, z = c.z, far = c.r, corner = c } end end
            for _, t in ipairs(list) do
                for cx = floor((t.x - t.far) / 16), floor((t.x + t.far) / 16) do for cz = floor((t.z - t.far) / 16), floor((t.z + t.far) / 16) do
                    local k = cx * 65536 + cz
                    more[k] = more[k] or {}
                    table.insert(more[k], t)
                end end
            end
        end
    end end
    --- How far such a place is from the bricks or the asphalt there.
    local function Off(t, x, z)
        local dx, dz, c = x - t.x, z - t.z, t.corner
        if c then       -- the kerb goes round its middle, from the one street to the other
            local d = sqrt(dx * dx + dz * dz)
            if dx * (c.ax - c.x) + dz * (c.az - c.z) < 0 or dx * (c.bx - c.x) + dz * (c.bz - c.z) < 0 then return 99 end
            return max(0, c.r - d)
        end
        local along, aside = dx * t.s + dz * t.c, dx * t.c - dz * t.s
        if t.ring then
            local d = sqrt((along - t.ring[1] + 0.5) ^ 2 + aside * aside)
            return d < t.ring[2] and t.ring[2] - d or max(0, d - t.ring[1])
        end
        local a, b = max(0, -0.5 - along, along - 5), max(0, t.left - aside, aside - t.right)
        local d = sqrt(a * a + b * b)
        if t.drive and t.deep > 5 then a, b = max(0, -along, along - t.deep), max(0, abs(aside) - t.drive[1] / 2) d = min(d, sqrt(a * a + b * b)) end
        return d
    end
    -- how far any street reaches to the side of its line, with a widening
    local REACH = 11
    for _, st in ipairs(all) do REACH = max(REACH, 2 - st.k.left, 2 + st.k.right) end
    -- the place that is asked about, how far away anything is all the same, and what was found: metres to the nearest
    -- lane, to the nearest cycle path, pavement or place to park, and the longer of those two
    local X, Z, most, toLane, toPath, far
    --- What place i of the line of a street has near it.
    local function Near(st, i)
        local l, k = st.line, st.k
        local dx, dz, cos, sin = X - l.x[i], Z - l.z[i], l.c[i], l.d[i]
        local past = abs(dx * sin + dz * cos) - 1.1
        if past >= far then return end
        local aside = dx * cos - dz * sin
        if aside <= k.left - most or aside >= k.right + most then return end
        local bed, wide = Beds(k), WiderAt(st, i, aside < 0 and -1 or 1)
        for b = 1, #bed do
            local p = bed[b]
            local off, drive = p[1] - aside, p[3]
            if off < aside - p[2] then off = aside - p[2] end
            if drive then off = off - wide end
            if off < 0 then off = 0 end
            if past > 0 then off = sqrt(off * off + past * past) end
            if drive then if off < toLane then toLane = off end elseif off < toPath then toPath = off end
        end
        far = toLane > toPath and toLane or toPath
    end
    --- How near its own street comes to a place `at` metres along it. reach: further away than that is all the same.
    local function RoomBeside(x, z, reach, own, at)
        X, Z, most = x, z, reach + 0.2
        toLane, toPath, far = most, most, most
        local n, m = own.line.n, own.line.s
        local gap = own.line.length / max(1, n - 1)
        local i = max(1, min(n, floor(at / gap + 1.5)))
        while i > 1 and at + at < m[i] + m[i - 1] do i = i - 1 end          -- they do not all lie as far apart
        while i < n and at + at > m[i] + m[i + 1] do i = i + 1 end
        Near(own, i)
        if i > 1 then Near(own, i - 1) end
        if i < n then Near(own, i + 1) end
        -- unless there is a sharp bend, what lies further along is further away
        local c, d, a, b = own.line.c, own.line.d, max(1, i - 3), min(n, i + 3)
        if c[a] * c[i] + d[a] * d[i] > 0.97 and c[b] * c[i] + d[b] * d[i] > 0.97 then return end
        for q = 2, ceil((far * 1.5 + 3) / gap) do
            if i > q then Near(own, i - q) end
            if i + q <= n then Near(own, i + q) end
        end
    end
    --- And how near all other streets come to it, after RoomBeside. Without that: how near any street comes.
    local function Room(x, z, reach, own)
        if not own then
            X, Z, most = x, z, reach + 0.2
            toLane, toPath, far = most, most, most
        end
        local r = far + REACH
        if own and r <= 16 and Alone(x, z) == own then return end
        for cx = floor((x - r) / 16), floor((x + r) / 16) do for cz = floor((z - r) / 16), floor((z + r) / 16) do
            local c = ways[cx * 65536 + cz]
            for n = 1, c and c.n or 0, 2 do
                local st, list = c[n], c[n + 1]
                if st ~= own then for q = 1, list.n do Near(st, list[q]) end end
            end
        end end
        for cx = floor((x - most) / 16), floor((x + most) / 16) do for cz = floor((z - most) / 16), floor((z + most) / 16) do
            for _, t in ipairs(more[cx * 65536 + cz] or {}) do toLane = min(toLane, Off(t, x, z)) end
        end end
    end

    local shares = {}       -- of each list: name, how often, name, how often, sum, and how far its widest tree reaches
    local function Share(list)
        local share = shares[list]
        if not share then
            share = { sum = 0, n = 2 * #list, tree = 0 }
            for i, b in ipairs(list) do
                local often, name = type(b) == 'table' and b[2] or 1, type(b) == 'table' and b[1] or b
                share[2 * i - 1] = name share[2 * i] = often share.sum = share.sum + often
                share.tree = max(share.tree, Sizes.Tree(name) or 0)
            end
            shares[list] = share
        end
        return share
    end
    --- One of a list. Of its trees only one whose crown has room there: nothing of it hangs over a lane, and hardly
    -- anything over a cycle path or a pavement (shared/sizes.lua). near: metres to those, where they are known.
    local function Pick(list, x, z, near)
        if list[1] == nil then list = list[w:biome(x, z) or 'forest'] or list.forest or {} end
        local share = Share(list)
        local sum, lane, path = share.sum, 99, 99
        if share.tree > 0 then
            Room(x, z, share.tree)
            lane, path, sum = toLane - 0.1, near or toPath, 0        -- a little to spare: a street is measured every two metres
            for i = 1, share.n, 2 do if Sizes.Fits(share[i], lane, path) then sum = sum + share[i + 1] end end
        end
        local r = random() * sum
        for i = 1, sum > 0 and share.n or 0, 2 do
            if share.tree == 0 or Sizes.Fits(share[i], lane, path) then r = r - share[i + 1] if r <= 0 then return share[i] end end
        end
    end
    --- Is it a thing that grows: are there trees among its blocks?
    local grown = {}
    local function Grows(what)
        if what and grown[what] == nil then
            local list = (things[what] or {}).blocks or {}
            grown[what] = false
            for _, l in pairs(list[1] ~= nil and { list } or list) do if type(l) == 'table' and Share(l).tree > 0 then grown[what] = true end end
        end
        return what and grown[what] or false
    end
    --- One thing with its middle in the metre (x, z); it looks that way (radians). False when there is no such thing, or
    -- no room for it. o: name = the block, when that is known already; exact = its real middle comes there, not that of
    -- its metre; near: see Pick.
    local function Set(what, x, z, way, o)
        local t = things[what]
        local name = t and (o and o.name or Pick(t.blocks, floor(x) + 0.5, floor(z) + 0.5, o and o.near))
        if not name then return false end
        local yaw = way * DEG - (t.front or 0)
        if o and o.exact then
            local dx, dz = Sizes.Middle(name, yaw)
            x, z = floor(x - dx) + 0.5, floor(z - dz) + 0.5
            -- nothing else stands under it
            local a1, a2, l1, l2 = Sizes.Across(name, yaw, 0)
            for i = 0, ceil(a2 - a1) do for k = 0, ceil(l2 - l1) do Take(floor(x + min(a2, a1 + i)), floor(z + min(l2, l1 + k))) end end
        end
        if t.wide then      -- the game counts a block of two from its second metre, one of three from its middle
            local a = floor(yaw / 90 + 0.5) * 90 / DEG
            Take(floor(x), floor(z))
            if t.wide == 2 then x, z = floor(x + cos(a) * 0.5), floor(z - sin(a) * 0.5)
            else for n = -1, 1, 2 do Take(floor(x + cos(a) * n), floor(z - sin(a) * n)) end end
        end
        x, z = floor(x), floor(z)
        local up = 0
        local function Put(o) return Own.Block(w, o, 'Streets.things.' .. what) end
        if t.pole then for _ = 1, t.pole[2] do Put{ name = t.pole[1], x = x, z = z, up = up } up = up + 1 end end
        if not Put{ name = name, x = x, z = z, up = up, yaw = yaw, lit = t.lit and random() < t.lit or nil } then return false end
        -- and what stands on top of it
        for i, more in ipairs(t.over or {}) do Put{ name = more, x = x, z = z, up = up + i, yaw = yaw } end
        Take(x, z)
        counts[what], total = (counts[what] or 0) + 1, total + 1
        return true
    end
    --- Which kinds of a list have room at all between a and b metres beside the line of such a street, and how many. The
    -- others are not looked for there: a street is as wide all along, or wider.
    local chances = {}
    local function Chance(k, a, b, share)
        local at = chances[share]
        if not at then at = {} chances[share] = at end
        at[k] = at[k] or {}
        local key = a * 4096 + b
        local can = at[k][key]
        if not can then
            can = { n = 0 }
            at[k][key] = can
            local bed, most = Beds(k), share.tree + 0.2
            for q = 0, ceil((b - a) * 10) do
                local aside, lane, path = min(b, a + q / 10), most, most
                for _, p in ipairs(bed) do
                    local off = max(0, p[1] - aside, aside - p[2])
                    if p[3] then lane = min(lane, off) else path = min(path, off) end
                end
                for i = 1, share.n, 2 do if not can[i] and Sizes.Fits(share[i], lane, path + 0.1) then can[i], can.n = true, can.n + 1 end end
            end
        end
        return can
    end
    --- A tree or a shrub beside the line of a street, as Beside below. First the free metres there, each with its room; of
    -- all that fits in one of them one by how often it is to come; and then the first metre where it fits. So a tree that
    -- needs the whole of a strip comes as often as one that fits anywhere in it.
    local function Plant(st, what, s, a, b, way, room, r, apart)
        local x, z, h = Street.At(st.line, s)
        local list = things[what].blocks
        if list[1] == nil then list = list[w:biome(x, z) or 'forest'] or list.forest or {} end
        local share, n, seen, sum, placed = Share(list), 0, {}, 0, {}         -- placed: the first metre where each of them fits
        local can = Chance(st.k, a, b, share)
        local open = can.n              -- so many have no place yet
        for k = 0, 2 * room do
            local at = s + (k % 2 == 0 and k / 2 or -(k + 1) / 2)
            if at > 0 and at < st.line.length and n < 6 and open > 0 then      -- once each has a place, more metres change nothing
                x, z, h = Street.At(st.line, at)
                local c, d = cos(h), sin(h)
                for q = 0, b - a > 1.2 and 2 or 0 do
                    local aside = (a + b) / 2 + (q == 2 and -1 or q)
                    local bx, bz = floor(x + c * aside) + 0.5, floor(z - d * aside) + 0.5
                    local off, key = (bx - x) * c - (bz - z) * d, bx * 65536 + bz
                    if off >= a and off <= b and open > 0 and not seen[key] then
                        seen[key] = true
                        if Free(bx, bz, r, apart) and not OnWay(bx, bz, st) then
                            n = n + 1
                            -- its own street alone leaves no room for any that has no place yet: then this metre is none
                            RoomBeside(bx, bz, share.tree, st, at)
                            local some = false
                            for i = 1, share.n, 2 do if can[i] and not placed[i] and Sizes.Fits(share[i], toLane - 0.1, toPath) then some = true break end end
                            if some then
                                Room(bx, bz, share.tree, st)
                                local spot = { bx, bz, h }
                                for i = 1, share.n, 2 do if can[i] and not placed[i] and Sizes.Fits(share[i], toLane - 0.1, toPath) then placed[i], open = spot, open - 1 end end
                            end
                        end
                    end
                end
            end
        end
        for i = 1, share.n, 2 do if placed[i] then sum = sum + share[i + 1] end end
        local dice = random() * sum
        for i = 1, sum > 0 and share.n or 0, 2 do
            local p = placed[i]
            if p then
                dice = dice - share[i + 1]
                if dice <= 0 then return Set(what, p[1], p[2], p[3] + way, { name = share[i] }) end
            end
        end
        return false
    end
    --- A thing beside the line of a street, about s metres along it, with its middle from a to b metres to the right:
    -- the first metre that fits, at most `room` metres on. In a wide strip also the metres beside its middle.
    local function Beside(st, what, s, a, b, way, room, r, apart)
        if Grows(what) then return Plant(st, what, s, a, b, way, room, r, apart) end
        for k = 0, 2 * room do
            local at = s + (k % 2 == 0 and k / 2 or -(k + 1) / 2)
            if at > 0 and at < st.line.length then
                local x, z, h = Street.At(st.line, at)
                local c, d = cos(h), sin(h)
                for q = 0, b - a > 1.2 and 2 or 0 do
                    local aside = (a + b) / 2 + (q == 2 and -1 or q)
                    local bx, bz = floor(x + c * aside) + 0.5, floor(z - d * aside) + 0.5
                    local off = (bx - x) * c - (bz - z) * d       -- where the middle of that metre lies, seen from the line
                    if off >= a and off <= b and Free(bx, bz, r, apart) and not OnWay(bx, bz, st)
                        and Set(what, bx, bz, h + way) then return true end
                end
            end
        end
        return false
    end
    --- Is there room for a block with its own metre there: no house and nothing else in any of the metres it takes.
    local function Open(name, yaw, bx, bz, apart)
        local a1, a2, l1, l2 = Sizes.Across(name, yaw, 0)
        for i = 0, ceil(a2 - a1) do for q = 0, ceil(l2 - l1) do
            if not Free(bx + min(a2, a1 + i), bz + min(l2, l1 + q), 0.4, apart) then return false end
        end end
        return true
    end
    --- A car that went off the road there: beside the lanes, so they stay free, whichever way it stands. A block turns a
    -- quarter at a time, and its middle is not that of its metre: all of that is counted (shared/sizes.lua).
    local function Stray(st, what, s, side)
        local t, l, own = things[what], st.line, st.k.side[side]
        for n = 0, 9 do
            local at = s + (n % 2 == 0 and n or -(n + 1)) * 0.8
            if at > 5 and at < l.length - 5 then
                local x, z, h = Street.At(l, at)
                local name, way = Pick(t.blocks, x, z), h + (random() < 0.5 and 0 or pi)
                local yaw, c, d = way * DEG - (t.front or 0), cos(h), sin(h)
                local a1, a2 = Sizes.Across(name or '', yaw, h)
                local near, wide = side > 0 and a1 or -a2, a2 - a1          -- from the middle of its metre to its near side
                for k = 0, name and 3 or -1 do
                    local aside = side * (own.lanes - near + 0.1 + k * 0.4)
                    local bx, bz = floor(x + c * aside) + 0.5, floor(z - d * aside) + 0.5
                    local first = side * ((bx - x) * c - (bz - z) * d) + near          -- metres from the line to its near side
                    if first >= own.lanes + 0.05 and first + wide <= own.far + 1 then
                        if Open(name, yaw, bx, bz, 0.6) and not OnWay(bx, bz, st) then
                            local dx, dz = Sizes.Middle(name, yaw)
                            return Set(what, bx + dx, bz + dz, way, { name = name, exact = true })
                        end
                    end
                end
            end
        end
        return false
    end

    -- the wall of the capital first of all (world/wall.lua), for a piece of it that is missing is a hole in it
    local wall = Wall and Wall.Build(w, all, Set, Free, Take) or 0
    if wall > 0 then counts['of the wall'], total = wall, total + wall end
    -- then where people were at work (world/roadworks.lua): nothing else stands there
    local works = Roadworks and Roadworks.Streets(w, all, Free, OnWay, Take) or 0
    if works > 0 then counts['at roadworks'], total = works, total + works end
    -- and what belongs before the large buildings (world/city.lua), with dice of its own
    if City.Furnish then City.Furnish(Set, Free, function(x, z) return OnWay(x, z, nil, true) end, Random(w.seed * 5 + 77)) end

    for i, st in ipairs(all) do
        local k, l, e1, e2 = st.k, st.line, st.first or {}, st.last or {}
        local from, to = (e1.start or 0) + 1.5, l.length - (e2.start or 0) - 1.5
        --- Are people at work there: half of the street is shut, so nobody parks at the other side.
        local function Dug(s)
            for _, o in ipairs(Roadworks and Roadworks.streets or {}) do if o.street == i and s > o.from - 8 and s < o.to + 8 then return true end end
            return false
        end
        --- No street comes out at that side (0: at both) within r metres.
        local function Clear(s, side, r)
            if s < from + r - 1.5 or s > to - r + 1.5 then return false end
            for i = 1, #st.mouths do
                local m = st.mouths[i]
                if s > m.from - r and s < m.to + r and (side == 0 or m.side == side) then return false end
            end
            return true
        end
        -- where across it, for each side, s metres along it: from and to, metres to the right of the line. what: what
        -- comes there; a tree may stand anywhere in the strip where its crown has room
        local function Where(at, side, s, what)
            local own = k.side[side]
            local out, pave, trees = side > 0 and k.right or -k.left, own.pavement, own.trees
            if at == 'back' or at == 'kerb' and not pave then return out + 0.55, out + (Grows(what) and 2.35 or 1.35) end
            if at == 'kerb' then return pave[1] + 0.45, pave[1] + 1.05 end
            if at == 'trees' then
                if not trees then return end
                local more = Wider(st, s, side)
                -- in the middle of the grass that is left
                local middle, room = (trees[1] + more + trees[2]) / 2, more > 0.1 and 0.25 or 0.45
                if Grows(what) then room = max(room, (trees[2] - trees[1] - more) / 2 - 0.4) end
                return middle - room, middle + room
            end
            if at == 'gutter' then      -- behind the kerb: on the lanes it would stop a car
                local from = own.parking and pave and pave[1] or own.inner
                return from + 0.7, from + 1.4
            end
            if at == 'lane' then return own.inner / 2 - 0.5, own.inner / 2 + 0.7 end
        end
        for _, a in ipairs(rules.kinds[st.kind].along or {}) do
            local what, at = a[1], a.at
            local t = things[what]
            if not t then -- a kind of thing the owner took out
            elseif at == 'parking' then
                local long = Street.Park(st.kind)[1]
                -- so far a car may stick out of its place: enough of the lanes stays open for a truck
                local spare = k.side[1].inner + k.side[-1].inner - Sizes.Free
                if k.side[1].parking and k.side[-1].parking then spare = spare / 2 end
                for side = -1, 1, 2 do
                    local p = k.side[side].parking
                    -- places deeper than they are long: cars stand square in them, their nose to the lane or away from
                    -- it
                    local square = p and p.wide > long + 1
                    for _, bay in ipairs(p and Street.Bays(st, side) or {}) do
                        local n = floor((bay[2] - bay[1]) / long + 0.01)
                        for q = 1, n do
                            local s = bay[1] + (q - 0.5) * long
                            if random() < (a.share or 0.2) then
                                local x, z, h = Street.At(l, s)
                                -- a block stands square to the world
                                local askew = abs((h * DEG + 45) % 90 - 45)
                                if askew < 9 and not Dug(s) then
                                    local m = (p[1] + p[2]) / 2 * side
                                    local bx, bz = x + cos(h) * m, z - sin(h) * m
                                    local way = h + (square and pi / 2 or 0) + (random() < 0.8 and 0 or pi)
                                    local yaw = way * DEG - (t.front or 0)
                                    for _ = 1, Free(bx, bz, 1.2, square and 1 or 2) and 3 or 0 do
                                        local name = Pick(t.blocks, bx, bz)
                                        if not name then break end
                                        local dx, dz = Sizes.Middle(name, yaw)
                                        local a1, a2 = Sizes.Across(name, yaw, h)
                                        local mx, mz = floor(bx - dx) + 0.5, floor(bz - dz) + 0.5
                                        local off = (mx - x) * cos(h) - (mz - z) * sin(h)
                                        if k.side[side].inner - (side > 0 and off + a1 or -off - a2) < spare
                                            and Open(name, yaw, mx, mz, 0) then
                                            Set(what, bx, bz, way, { name = name, exact = true })
                                            break
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            elseif at == 'gaps' then        -- one on every piece of pavement between two rows of places
                for side = -1, 1, 2 do
                    local p, bays = k.side[side].parking, Street.Bays(st, side)
                    for q = 1, p and #bays - 1 or 0 do
                        local s, room = (bays[q][2] + bays[q + 1][1]) / 2, bays[q + 1][1] - bays[q][2]
                        if room < 4 then
                            local x, z, h = Street.At(l, s)
                            local m = (p[1] + p[2]) / 2 * side
                            local bx, bz = floor(x + cos(h) * m) + 0.5, floor(z - sin(h) * m) + 0.5
                            if Free(bx, bz, 0.8, 1) then Set(what, bx, bz, h, { near = room / 2 }) end
                        end
                    end
                end
            elseif a.between then       -- halfway between where two streets come out, or so many metres apart when that is far
                for side = -1, 1, 2 do
                    local list = {}
                    for _, m in ipairs(st.mouths) do if m.side == side then list[#list + 1] = m end end
                    table.sort(list, function(m, o) return m.at < o.at end)
                    for q, m in ipairs(list) do
                        local o = list[q + 1] or l.closed and list[1]
                        if o then
                            local first, long = m.to, o.from - m.to
                            if q == #list then long = long + l.length end           -- round to the first again
                            local n = max(1, floor((o.at - m.at + (q == #list and l.length or 0)) / a.between))
                            for k = 1, long > 3 and n or 0 do
                                local s = (first + long * (n == 1 and 0.5 or (k - 1) / (n - 1) * 0.8 + 0.1)) % l.length
                                local c, d = Where(at, side, s, what)
                                if c then Beside(st, what, s, side < 0 and -d or c, side < 0 and -c or d, -side * pi / 2, 2, 0.8,
                                        1.6) end
                            end
                        end
                    end
                end
            elseif a.every then
                for side = -1, 1, 2 do
                    if not a.turns or side == 1 then
                        local s, turn = from + random(0.15, 0.85) * min(a.every, to - from), a.turns
                            and (random() < 0.5 and 1 or -1) or side
                        while s < to do
                            if a.share and random() >= a.share then -- a gap
                            elseif at == 'aside' then
                                if Clear(s, turn, 6) then Stray(st, what, s, turn) end
                            elseif Where(at, turn, s, what) then
                                local lane, r = at == 'lane', at == 'lane' and 9 or at == 'gutter' and 1.5 or 2.5
                                -- a lamp moves on until there is room, for something else there is another place further on
                                for more = 0, a.turns and 10 or 0, 2 do
                                    local at = s + more
                                    if Clear(at, lane and 0 or turn, r) then
                                        local c, d = Where(a.at, turn, at, what)
                                        if turn < 0 then c, d = -d, -c end
                                        local way = lane and (turn > 0 and 0 or pi) + random(-0.5, 0.5)
                                            or (a.at == 'gutter' or Grows(what)) and random(0, 6.28) or -turn * pi / 2
                                        if Beside(st, what, at, c, d, way, 2, lane and 3 or 0.8, lane and 4 or 1.6) then break end
                                    end
                                end
                            end
                            s = s + a.every * (a.turns and 1 or random(0.7, 1.3))
                            if a.turns then turn = -turn end
                        end
                    end
                end
            end
        end
        -- where another street comes out: a post at each side on the pavement
        if rules.mouths and things[rules.mouths] then
            for _, m in ipairs(st.mouths) do
                local c, d = Where('kerb', m.side)
                if m.side < 0 then c, d = -d, -c end
                if k.side[m.side].pavement then for _, s in ipairs{ m.from - 1.6, m.to + 1.6 } do
                        Beside(st, rules.mouths, s, c, d, 0, 1, 0.6, 1) end end
            end
        end
    end

    -- where a street goes nowhere: what the kind of its end asks for (shared/streets.lua: ends, chosen in
    -- world/ends.lua), and a light beside it
    for _, st in ipairs(rules.yard and all or {}) do for _, e in ipairs{ st.first or false, st.last or false } do
        if e and e.yard then
            local kind, hand = Street.End(e), e.hand or 1
            local x, z, h = Street.Beyond(st, e, 0, 0)
            local till = e.long and not e.door and e.long - 0.6 or 1e9        -- a street lies there: nothing on its pavement
            --- A list of things from a place, for who comes there that way.
            local function Some(list, x, z, h) for _, t in ipairs(list or {}) do
                if t[2] < till and (not t[5] or random() < t[5]) then
                    local a, b = x + sin(h) * t[2] + cos(h) * t[3] * hand, z + cos(h) * t[2] - sin(h) * t[3] * hand
                    local long = (things[t[1]] or {}).long
                    local askew = abs((h * DEG + 45) % 90 - 45)
                    if Free(a, b, long and 1.2 or 0.6, 0) and not OnWay(a, b, st) and (not long or askew < 9) then
                        Set(t[1], a, b, h + pi + (t[4] or 0) / DEG * hand, long and PARKED or nil) end
                end
            end end
            -- fences and hedges: on whole metres and square to the world, with an opening where the bricks or a path go
            -- on; none of those: closed
            local q = floor(h / (pi / 2) + 0.5) * pi / 2
            local ox, oz = floor(sin(q) + 0.5), floor(cos(q) + 0.5)
            local open = e.path or (e.long or 0) > 5.05
            for _, r in ipairs(kind.rows or {}) do if r[2] < till then
                local bx, bz = Street.Beyond(st, e, r[2], 0)
                local base, side = ox ~= 0 and bz or bx, r[5] and r[5] * hand
                for m = floor(base - r[4]), floor(base + r[4]) do
                    local a = m + 0.5 - base
                    local right = (ox ~= 0 and -ox or oz) * a           -- metres to the right of who drives out
                    local off = side and right * side or abs(a)
                    if off > (not open and not side and -1 or r[3]) and off <= r[4] then
                        local px, pz = ox ~= 0 and floor(bx) + 0.5 or m + 0.5, ox ~= 0 and m + 0.5 or floor(bz) + 0.5
                        if Free(px, pz, 0.3, 0) and not OnWay(px, pz, st) then Set(r[1], px, pz, q) end
                    end
                end
            end end
            Some(kind.things, x, z, h)
            Some(kind.beside or rules.yard.beside, x, z, h)
            if e.goal then local c = e.path Some(kind.goal, c[7], c[8], math.atan2(c[7] - c[5], c[8] - c[6])) end
        end
    end end

    -- round the greens: g.long along the street, g.wide away from it
    for _, g in ipairs(greens or {}) do
        local nx, nz = g.nx or 0, g.nz or 1
        local want = rules.green and (g.main and rules.green.main or rules.green.court) or {}
        --- A place on the green, -1 to 1 both ways, and from there to its middle.
        local function Spot(a, b) return g.x + nz * g.long * a + nx * g.wide * b, g.z - nx * g.long * a + nz * g.wide * b end
        local function Some(what, how) for _ = 1, want[what] or 0 do for _ = 1, 8 do
            local x, z, way, r, apart = how()
            if Free(x, z, r, apart) and not OnWay(x, z) and Set(what, x, z, way) then break end
        end end end
        Some('tree', function() local x, z = Spot(random(-0.85, 0.85), random(-0.8, 0.8)) return x, z, random(0, 6.28), 2, 5 end)
        Some('bench', function()        -- along the long sides, looking to the middle
            local a, b = random(-0.7, 0.7), random() < 0.5 and -0.86 or 0.86
            local x, z = Spot(a, b)
            return x, z, math.atan2(nx * -b, nz * -b), 1, 2.5
        end)
        Some('bin', function() local x, z = Spot(random(-0.8, 0.8), random() < 0.5 and -0.9 or 0.9) return x, z, 0, 1, 1.6 end)
        Some('bicycle', function() local x, z = Spot(random() < 0.5 and -0.88 or 0.88, random(-0.6, 0.6))
                return x, z, random(0, 6.28), 1, 1.6 end)
        local posts = want.bollard or 0         -- evenly round it
        for q = 1, posts do
            local s = (q - 0.5) / posts * 4 * (g.long + g.wide)
            local a, b
            if s < 2 * g.long then a, b = s / g.long - 1, -1 elseif s < 2 * (g.long + g.wide) then
                a, b = 1, (s - 2 * g.long) / g.wide - 1
            elseif s < 4 * g.long + 2 * g.wide then a, b = 1 - (s - 2 * (g.long + g.wide)) / g.long, 1 else
            a, b = -1, 1 - (s - 4 * g.long - 2 * g.wide) / g.wide end
            local x, z = Spot(a, b)
            if Free(x, z, 0.6, 1) and not OnWay(x, z) then Set(rules.mouths or 'bollard', x, z, 0) end
        end
    end
    local list = {}
    for name, n in pairs(counts) do list[#list + 1] = n .. ' ' .. name end
    table.sort(list, function(a, b) return tonumber(a:match('%d+')) > tonumber(b:match('%d+')) end)
    print(('streets: %d things along them, such as trees, lamps, benches and cars'):format(total))
    Own.Detail('streets: ' .. table.concat(list, ', '))
end)
