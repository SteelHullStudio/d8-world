-- luajit tests/ends_test.lua resources/d8-world: how the streets of towns end that go nowhere, over thirty made-up villages. Each end becomes one of the kinds in
-- shared/streets.lua, never that of its neighbour; a garden path or a drive reaches the house, a way through reaches the other street; a path keeps off houses, streets, water
-- and steep ground; what stands there stands in no house, on no street, and not in the way of the bricks; every kind can be taken out; and a world of before keeps its yards.
local root = arg[1] or 'resources/d8-world'
local sin, cos, sqrt, abs, floor, max, min = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.max, math.min
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end
local Town, Make = dofile((arg[0]:match('^(.*)/[^/]*$') or 'tests') .. '/towns.lua')(root)
local quiet = print
print = function(s) if not tostring(s):match('^streets: ') then quiet(s) end end       -- not what the scripts themselves tell

local SHAPES = { { 'countrytown', 2, 2, { { 'provincial', 'west', 0, true }, { 'village', 'north', 1 } } }, { 'countrytown', 3, 2, { { 'provincial', 'east', 1 }, { 'village', 'south', 0, true } } },
    { 'countrytown', 3, 3, { { 'village', 'west', 1, true }, { 'provincial', 'north', 2 } } }, { 'town', 3, 3, { { 'provincial', 'west', 1 }, { 'provincial', 'east', 1, true } } }, { 'countrytown', 2, 3, { { 'village', 'north', 0 } } } }
local function Worlds(each) for seed = 1, 30 do local s = SHAPES[(seed - 1) % #SHAPES + 1] each(Make(Town(s[1], s[2], s[3], s[4], seed * 7)), seed) end end
local function Ends(out) local list = {} for i, st in ipairs(out.streets) do for _, e in ipairs{ st.first or false, st.last or false } do if e and e.yard then
    local x, z, h = Street.Beyond(st, e, 0, 0) list[#list + 1] = { st = st, e = e, i = i, x = x, z = z, h = h } end end end return list end
--- Metres a place lies inside a plot (below 0: outside), and on a street that is not number `but`: what of it.
local function InPlot(out, x, z) local most = -1e9 for _, p in ipairs(out.plots) do most = max(most, min(x - p.x, p.x + p.width - x, z - p.z, p.z + p.depth - z)) end return most end
local function OnStreet(out, x, z, but)
    for i, st in ipairs(out.streets) do if i ~= but then
        local l = st.line
        for n = 1, l.n do
            local dx, dz = x - l.x[n], z - l.z[n]
            if abs(dx) < 12 and abs(dz) < 12 then
                local along, aside = dx * l.d[n] + dz * l.c[n], dx * l.c[n] - dz * l.d[n]
                if abs(along) < 1.1 and aside > st.k.left and aside < st.k.right then return i end
            end
        end
    end end
end

local kinds, ends, plain, same, pairs_, bad, reach, drives = {}, 0, 0, nil, 0, {}, nil, 0
local paths, joined, off, standing = 0, 0, nil, 0
Worlds(function(out, seed)
    local list = Ends(out)
    for n, o in ipairs(list) do
        local e, kind = o.e, Street.End(o.e)
        ends = ends + 1
        if e.kind then kinds[e.kind] = (kinds[e.kind] or 0) + 1 else plain = plain + 1 end
        local near, by = 250, nil
        for m, q in ipairs(list) do local d = sqrt((q.x - o.x) ^ 2 + (q.z - o.z) ^ 2) if m ~= n and d < near then near, by = d, q end end
        if by and e.kind then pairs_ = pairs_ + 1 if by.e.kind == e.kind then same = ('%s and %s %.0f m apart in village %d'):format(e.kind, by.e.kind, near, seed) bad[same] = true end end
        -- the bricks go on to the house, or to the other street
        if e.long then
            drives = drives + 1
            local lean = math.tan(abs((o.h * 180 / math.pi + 45) % 90 - 45) * math.pi / 180) * kind.drive[1] / 2          -- askew only a corner of it touches the house
            local x, z = Street.Beyond(o.st, e, e.long + 0.1 + max(0, lean - 0.2), 0)
            local a, b = Street.Beyond(o.st, e, e.long - 0.25, 0)
            local hit = e.door and InPlot(out, x, z) > 0 and InPlot(out, a, b) < 0.1 or not e.door and OnStreet(out, x, z, o.i)
            if not hit then reach = ('%s at %.0f, %.0f of village %d'):format(e.kind, o.x, o.z, seed) end
        end
        -- a path
        if e.path then
            paths = paths + 1
            local l = Street.Line(e.path, 1)
            local range = kind.path or kind.track
            local x, z = Street.Beyond(o.st, e, 5.2, 0)
            local why = sqrt((l.x[1] - x) ^ 2 + (l.z[1] - z) ^ 2) > 0.1 and 'does not begin at the yard' or e.goal and (l.length < range[2] - 1 or l.length > range[3] * 1.2) and ('is %.0f m long'):format(l.length) or l.length > 90 and 'is far too long'
            for i = 1, l.n do
                if InPlot(out, l.x[i], l.z[i]) > -1 then why = 'touches a house' end
                local on = OnStreet(out, l.x[i], l.z[i], o.i)
                if on and (e.goal or l.length - l.s[i] > 1.5) then why = 'crosses a street' end
                if i == l.n and not e.goal then if on then joined = joined + 1 else why = 'ends before the other street' end end
            end
            if why then off = ('the one of %s at %.0f, %.0f of village %d %s'):format(e.kind, o.x, o.z, seed, why) end
        end
    end
    -- what stands around the ends
    local at = {}
    for _, b in ipairs(out.blocks) do
        for _, o in ipairs(list) do
            local x, z = b.x + 0.5, b.z + 0.5
            local t, a = (x - o.x) * sin(o.h) + (z - o.z) * cos(o.h), (x - o.x) * cos(o.h) - (z - o.z) * sin(o.h)
            if t > 0.3 and t < 9 and abs(a) < 8 and (b.up or 0) == 0 then
                standing = standing + 1
                local why = at[b.x .. ',' .. b.z] and 'stands in ' .. at[b.x .. ',' .. b.z] or InPlot(out, x, z) > 0 and 'stands in a house' or OnStreet(out, x, z, o.i) and t > 5 and 'stands on a street'
                at[b.x .. ',' .. b.z] = b.name
                local kind, wide = Street.End(o.e), 0
                if (o.e.long or 0) > 5.05 and kind.drive then wide = kind.drive[1] / 2 elseif o.e.path then wide = (kind.path or kind.track)[1] / 2 - 0.4 end
                if t > 5 and abs(a) < wide - 0.3 and not b.name:find('Bollard') and b.name ~= 'metalRailing' then why = why or 'stands in the way' end
                if why then bad['a ' .. b.name .. ' at ' .. b.x .. ', ' .. b.z .. ' of village ' .. seed .. ' (' .. tostring(o.e.kind) .. ') ' .. why] = true end
            end
        end
    end
end)
local words = {}
for name, n in pairs(kinds) do words[#words + 1] = name .. ' ' .. n end
table.sort(words)
check(ends > 60 and plain < ends * 0.05, ('%d ends in 30 villages, %d only a yard: %s'):format(ends, plain, table.concat(words, ', ')))
local missing = {}
for name in pairs(Street.Rules().ends) do if not kinds[name] then missing[#missing + 1] = name end end
check(#missing == 0, 'every kind is there' .. (missing[1] and ', but not ' .. table.concat(missing, ', ') or ''))
check(not same, ('%d ends with another near by, none like the nearest%s'):format(pairs_, same and ', but ' .. same or ''))
check(not reach and drives > 20, ('%d drives and garden paths, each up to the house or the other street%s'):format(drives, reach and ', but not the one of ' .. reach or ''))
check(not off and paths > 5, ('%d paths, %d of them to another street, clear of houses, water and hills%s'):format(paths, joined, off and ', but ' .. off or ''))
local list = {} for why in pairs(bad) do if why ~= same then list[#list + 1] = why end end
table.sort(list)
check(#list == 0 and standing > 200, ('%d blocks stand there, each in a place of its own%s'):format(standing, list[1] and (', but %d do not: '):format(#list) .. table.concat(list, '; ', 1, min(4, #list)) or ''))

-- each kind can be taken out, and all of them
local rules, still = Street.Rules(), nil
local all = rules.ends
for name in pairs(all) do
    local less = {}
    for k, v in pairs(all) do less[k] = k ~= name and v end
    rules.ends = less
    for _, n in ipairs{ 1, 2, 3 } do local s = SHAPES[n] for _, o in ipairs(Ends(Make(Town(s[1], s[2], s[3], s[4], n * 7)))) do if o.e.kind == name then still = name end end end
end
rules.ends = false
local out = Make(Town(SHAPES[1][1], 2, 2, SHAPES[1][4], 7))
for _, o in ipairs(Ends(out)) do if o.e.kind then still = o.e.kind end end
rules.ends = all
check(not still, 'a kind that is taken out does not come' .. (still and ', but ' .. still .. ' does' or ''))
-- a world of before: a yard of ten by five metres, as it had
local st = { kind = 'lane', y = 60, mouths = {}, curve = { 0, 0, 0, 20, 0, 40, 0, 60 }, last = { yard = true } }
Street.Ready{ st }
local yard
Street.Boxes({ st }, 0.08, function(places, boxes) for _, b in ipairs(boxes) do if b.width == 10 then yard = abs(b.to - b.from - 5.5) < 0.01 and abs(places[#places - 1] - 65) < 0.01 end end end)
check(yard, 'a world without kinds of ends keeps its yards')
quiet(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
