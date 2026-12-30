-- luajit tests/wear_test.lua resources/d8-world [<streets.lua> <roads.lua>]: the wear of streets and roads, on a small made-up town and road, or on the files of a real world written as Lua.
-- Mended places stay on their lanes and under the white lines; dirt lies along kerbs and not across the mouth of a street; nothing that looks different lies at one height (less
-- than 1.5 mm apart); leaves lie on the asphalt and not in it; an alley has moss and no asphalt; a quiet road is worn in stretches only, away from its ends and from exits; the same at
-- every start; and Config.Wear = false leaves nothing. Measured with arithmetic of its own.
local root, streetfile, roadfile = arg[1] or 'resources/d8-world', arg[2], arg[3]
local abs, max, min, sqrt, floor = math.abs, math.max, math.min, math.sqrt, math.floor
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end

local biome = 'pine_forest'
function GetBiomeAt() return biome end
function Wait() end
function GetGameTimer() return 0 end
function CreateThread(f) f() end
function GetPlayers() return {} end
function GetTerrainHeightAt() return 60 end
exports = setmetatable({}, { __index = function() return setmetatable({}, { __index = function() return function() end end }) end })
local SURFACES = { 'Asphalt', 'Dirt', 'Sand', 'Snow', 'Rubble', 'Burnt_ground', 'Sidewalk_wasteland', 'Concrete_trim', 'Brick_pavers', 'Flagstone', 'Concrete_blue' }
function GetGameSurfaces() local t = {} for _, s in ipairs(SURFACES) do t[#t + 1] = { name = s } end return t end

--- A place where a street and a road are dug up, one of every kind, as world/roadworks.lua writes them.
local function Works(streets, roads)
    local out, seen = { streets = {}, roads = {} }, {}
    local function Strips(at, x1, x2) return { { 'Sand', at - 4, at + 4, x1, x2 }, { 'Dirt', at - 3, at + 3, x1 + 0.6, x2 - 0.6, '#a0a0a0' } } end
    for i, st in ipairs(streets and streets.streets or {}) do
        if not seen[st.kind] and st.line.length > 90 and (st.kind == 'main' or st.kind == 'village' or st.kind == 'residential') then
            local side = st.k.side[1].inner
            seen[st.kind] = true out.streets[#out.streets + 1] = { street = i, from = st.line.length / 2 - 8, to = st.line.length / 2 + 8, strips = Strips(st.line.length / 2, side - 2.45, side - 0.35) }
        end
    end
    for i, r in ipairs(roads and roads.roads or {}) do
        if not seen[r.kind] and (r.kind == 'highway' or r.kind == 'provincial') then seen[r.kind] = true out.roads[#out.roads + 1] = { road = i, from = 292, to = 308, strips = Strips(300, r.kind == 'highway' and 7 or 3, r.kind == 'highway' and 9.8 or 5.1) } end
    end
    return out
end
local dug

--- Everything the server lays with these settings: { places, options, who }.
local function Lay(streets, roads, wear, works)
    dofile(root .. '/config.default.lua')
    if wear ~= nil then Config.Wear = wear end
    Street, StreetRules, Signs, Roadside, Wear = nil, nil, nil, nil, nil
    for _, f in ipairs{ 'own', 'pause', 'streets', 'strips', 'wear', 'roadside', 'signs' } do dofile(root .. '/shared/' .. f .. '.lua') end
    local lines, who = {}, nil
    local town, land = streets and streets() or nil, roads and roads() or nil
    for _, st in ipairs(town and town.streets or {}) do st.works = nil end          -- the made-up town is the same table every time
    if works then
        if town and not (town.streets[1].line or {}).length then Street.Ready(town.streets) end
        dug = Works(town, land)
    end
    function GetWorldFile(name) if name == 'streets' then return town elseif name == 'roads' then return land elseif name == 'roadworks' then return works and dug or nil end end
    function PlaceTrackLine(p, o) lines[#lines + 1] = { p, o, who } return { #lines } end
    local out, old = {}, print
    print = function(...) out[#out + 1] = table.concat({ ... }, ' ') end
    if streets then who = 'streets' dofile(root .. '/server/streets.lua') end
    if roads then who = 'roads' dofile(root .. '/server/roads.lua') end
    print = old
    for _, s in ipairs(out) do if s:find('cannot') or s:find('is not there') then check(false, s) end end
    return lines
end

-- ---- a small town and a road, when no real ones are given ----

local steps = {}
local function Small()
    function AddWorldStep(name, f) steps[name] = steps[name] or {} table.insert(steps[name], f) end
    dofile(root .. '/config.default.lua') dofile(root .. '/shared/own.lua') dofile(root .. '/shared/options.lua')
    for _, p in ipairs{ 'greatlake', 'green-island', 'heartland', 'vanilla' } do dofile(root .. '/presets/' .. p .. '.lua') end
    Config.Preset = 'greatlake'
    for _, f in ipairs{ 'shared/city', 'shared/streets', 'shared/strips', 'world/city', 'world/streets' } do dofile(root .. '/' .. f .. '.lua') end
    local T, X, Z, at, squares = 150, -300, 450, {}, {}
    for i = 0, 3 do for j = 0, 3 do
        local q = { x = X + i * T, y = 60, z = Z + j * T, own = true, district = (i == 2 and j == 2) and 'downtown' or 'residential' }
        at[i .. ',' .. j] = q squares[#squares + 1] = q
    end end
    for i = 0, 3 do for j = 0, 3 do
        for name, o in pairs{ north = at[i .. ',' .. j + 1] or false, south = at[i .. ',' .. j - 1] or false, east = at[i + 1 .. ',' .. j] or false, west = at[i - 1 .. ',' .. j] or false } do if o then at[i .. ',' .. j][name] = 'street' end end
    end end
    at['1,0'].south = 'road'
    local l = {} for k = 0, 40 do l[#l + 1], l[#l + 2], l[#l + 3] = X + T * 1.5, 60, Z - (40 - k) * 5 end
    local file
    local w = { seed = 77 }
    function w:laid() return { { kind = 'provincial', line = l } } end
    function w:towns() return { { id = 1, type = 'town', x = X + 2 * T, z = Z + 2 * T, squares = squares } } end
    function w:tile() return true end function w:save(name, t) if name == 'streets' then file = t end end function w:load() return file end function w:buildings() return {} end
    function w:shape() end function w:paint() end function w:clear() end function w:biome() return 'forest' end
    for _, f in ipairs(steps.towns) do f(w) end
    local function Long(kind, n, x, more) local r = { kind = kind, line = {} } for k = 0, n do r.line[#r.line + 1], r.line[#r.line + 2], r.line[#r.line + 3] = x, 60, 4000 + k * 8 end for k, v in pairs(more or {}) do r[k] = v end return r end
    return function() return file end, function() return { version = 2, lane = 200, taper = 60, roads = { Long('highway', 900, 3000, { exits = { { at = 2000, way = 1, side = 1 }, { at = 5000, way = -1, side = -1 } } }), Long('provincial', 900, 3400, { first = 'town', last = 'round' }), Long('village', 500, 3800) } } end
end
local streets, roads
if streetfile then streets, roads = function() return dofile(streetfile) end, roadfile and function() return dofile(roadfile) end or nil else streets, roads = Small() end

-- ---- what is there ----

local lines, bare = Lay(streets, roads), Lay(streets, roads, false)
local function Worn(b) return b.height <= 0.0051 and b.material ~= 'white' and b.material ~= 'yellow' end
local n = { mended = 0, dirt = 0, rows = 0, streets = 0, roads = 0 }
for _, l in ipairs(lines) do
    for _, b in ipairs(l[2].build or {}) do if Worn(b) then n[b.material == 'Asphalt' and 'mended' or 'dirt'] = n[b.material == 'Asphalt' and 'mended' or 'dirt'] + 1 n[l[3]] = n[l[3]] + 1 end end
    if l[3] == 'streets' then for _, t in ipairs(l[2].props or {}) do n.rows = n.rows + 1 end end
end
check(n.mended > 0 and n.dirt > 0 and n.rows > 0 and n.streets > 0 and (n.roads > 0 or not roads), ('%d mended places and %d strips of dirt or moss, %d of them in towns and %d on roads; %d rows of leaves and paper'):format(n.mended, n.dirt, n.streets, n.roads, n.rows))
check(#lines == #bare, ('no line more than without wear: %d'):format(#lines))
local left, same = 0, 0
for i, l in ipairs(bare) do
    for _, b in ipairs(l[2].build or {}) do if Worn(b) then left = left + 1 end end
    local others = 0 for _, b in ipairs(lines[i] and lines[i][2].build or {}) do if not Worn(b) then others = others + 1 end end
    if others ~= #(l[2].build or {}) then same = same + 1 end
end
check(left == 0 and same == 0, 'Config.Wear = false: nothing worn, and all the rest is the same')
local again = Lay(streets, roads)
local function Text(all) local t = {} for _, l in ipairs(all) do for _, b in ipairs(l[2].build or {}) do if Worn(b) then t[#t + 1] = ('%s %.3f %.3f %.2f %.2f %.2f %.2f'):format(b.material, b.x, b.width, b.from, b.to, b.every or 0, b.grown and b.grown[1] or 0) end end end return table.concat(t, '\n') end
check(Text(lines) == Text(again), 'the same at every start')

-- ---- where it lies ----

--- The stretches of box b: { from, to }, metres along its line.
local function Each(b, f) if b.every then for m = b.from, b.to + 0.001, b.every do f(m - b.long / 2, m + b.long / 2) end else f(b.from, b.to) end end
local off, over, flicker, short, wide, first = 0, 0, 0, 0, 0, {}
local function Note(k, l, b, m) if not first[k] then first[k] = ('%s x %.2f wide %.2f top %.4f at %.1f m, line of %s from %.0f, %.0f'):format(b.material, b.x, b.width, b.top, m, l[3], l[1][1], l[1][3]) end end
local function Same(p, q) return #p == #q and p[1] == q[1] and p[3] == q[3] and p[#p] == q[#q] and p[#p - 3] == q[#q - 3] end
for i, l in ipairs(lines) do
    local list = {}
    for _, b in ipairs(l[2].build or {}) do if Worn(b) then list[#list + 1] = b end end
    if list[1] then
        -- all that lies along the same places: a street has its lanes and its kerbs in two lines
        local all = {}
        for k = max(1, i - 3), min(#lines, i + 3) do if Same(lines[k][1], l[1]) then for _, b in ipairs(lines[k][2].build or {}) do all[#all + 1] = b end end end
        for _, b in ipairs(list) do Each(b, function(m1, m2)
            if m2 - m1 < 0.049 then short = short + 1 Note('short', l, b, m1) end
            for _, m in ipairs{ m1 + 0.02, (m1 + m2) / 2, m2 - 0.02 } do local mx = b.x + ((b.x2 or b.x) - b.x) * (b.every and 0 or (m - b.from) / max(1e-6, b.to - b.from)) for _, x in ipairs{ mx - b.width / 2 + 0.01, mx, mx + b.width / 2 - 0.01 } do
                local under, near = nil, 9
                for _, o in ipairs(all) do if o ~= b and (o.material ~= b.material or o.color ~= b.color) then
                    local a, c = o.from, o.to
                    if o.every then local k = floor((m - o.from) / o.every + 0.5) k = max(0, min(floor((o.to - o.from) / o.every + 0.001), k)) a, c = o.from + k * o.every - o.long / 2, o.from + k * o.every + o.long / 2 end
                    if m > a and m < c then
                        local t = o.every and 0 or (m - o.from) / max(1e-6, o.to - o.from)
                        local mid, w = o.x + ((o.x2 or o.x) - o.x) * t, o.width + ((o.width2 or o.width) - o.width) * t
                        if abs(x - mid) < w / 2 then
                            near = min(near, abs(o.top - b.top))
                            if not Worn(o) and o.material ~= 'white' and (not under or o.top > under.top) then under = o end
                        end
                    end
                end end
                -- on asphalt or bricks, not in the air and not under anything but a line, a kerb or a hump
                if not under then off = off + 1 Note('off', l, b, m)
                elseif b.top - under.top > 0.02 then over = over + 1 Note('over', l, b, m) end
                if near < 0.00149 then flicker = flicker + 1 Note('flicker', l, b, m) end
            end end
        end) end
    end
end
local corners = streetfile and 0.02 or 0.02
local points = 0 for _, l in ipairs(lines) do for _, b in ipairs(l[2].build or {}) do if Worn(b) then Each(b, function() points = points + 9 end) end end end
check(off <= points * corners, ('of %d places looked at %d are not on the road itself (at a mouth the asphalt is another line); first: %s'):format(points, off, first.off or '-'))
check(over == 0, ('%d hang in the air; first: %s'):format(over, first.over or '-'))
check(flicker == 0, ('%d lie less than 1.5 mm over or under what looks different; first: %s'):format(flicker, first.flicker or '-'))
check(short == 0, ('%d shorter than 5 cm; first: %s'):format(short, first.short or '-'))

-- what grows is narrow and keeps to the edges, its straight side against them, the green 1.5 mm over the bare dirt; two of one look never lie over each other, nor a mended place over another
local broad, loose, whole, crossed, layers, strips, shares, metres, clean, along = 0, 0, 0, 0, 0, 0, {}, 0, 0, 0
for _, l in ipairs(lines) do
    local list, at = {}, {}         -- at: every single one: { mended, its left and right at a place, from, to, box }
    for _, b in ipairs(l[2].build or {}) do if Worn(b) and b.top < 0.0655 and not (b.top > 0.063) then list[#list + 1] = b end end
    for _, b in ipairs(list) do
        local mended = b.material == 'Asphalt'
        if mended then
            -- a clean edge, or one for long along the lines of the road, looks painted
            if not b.grown or b.every then clean = clean + 1 Note('clean', l, b, b.from) end
            if b.width > 0.1 and b.to - b.from > 5 or b.to - b.from > 45 then along = along + 1 Note('along', l, b, b.from) end
        else
            strips, broad, metres = strips + 1, max(broad, b.width, b.width2 or 0), metres + b.to - b.from
            if not b.grown or b.every or not (b.grown[1] >= 0.05 and b.grown[1] <= 1) then whole = whole + 1 Note('whole', l, b, b.from) else shares[floor(b.grown[1] * 20 + 0.5)] = true end
            -- the side it grows against is straight
            local q = b.grown and b.grown[2] and (b.grown[2] == 'left' and -1 or 1)
            if q and abs((b.x + q * b.width / 2) - ((b.x2 or b.x) + q * (b.width2 or b.width) / 2)) > 0.0021 then loose = loose + 1 Note('loose', l, b, b.from) end
        end
        Each(b, function(m1, m2)
            local function Sides(m)
                if b.every then m = (m1 + m2) / 2 end
                local t = b.to > b.from and max(0, min(1, (m - b.from) / (b.to - b.from))) or 0
                local x, w = b.x + ((b.x2 or b.x) - b.x) * t, b.width + ((b.width2 or b.width) - b.width) * t
                return x - w / 2, x + w / 2
            end
            at[#at + 1] = { mended, Sides, m1, m2, b }
        end)
    end
    table.sort(at, function(p, q) return p[3] < q[3] end)
    for i, p in ipairs(at) do
        local k = i + 1
        while at[k] and at[k][3] < p[4] - 0.001 do
            local q, meet = at[k], false
            local a, c = q[3], min(p[4], q[4])
            for t = 0, 1, 0.125 do                              -- each of them goes evenly from its begin to its end
                local p1, p2 = p[2](a + (c - a) * t) local q1, q2 = q[2](a + (c - a) * t)
                if p1 < q2 - 0.0021 and p2 > q1 + 0.0021 then meet = true break end
            end
            if meet then
                if abs(p[5].top - q[5].top) > 0.00149 and not (p[1] or q[1]) then layers = layers + 1 else crossed = crossed + 1 Note('crossed', l, p[5], p[3]) end
            end
            k = k + 1
        end
    end
end
local kinds = 0 for _ in pairs(shares) do kinds = kinds + 1 end
check(broad > 0.05 and broad <= 0.25 and whole == 0 and kinds >= 5, ('%d strips of moss and dirt along %.1f km, none wider than %.0f cm, each of them grown and %d times as full as another; first that is not: %s'):format(strips, metres / 1000, broad * 100, kinds, first.whole or '-'))
check(loose == 0 and layers > 0, ('%d of them not straight along their edge, %d places with green over bare dirt; first: %s'):format(loose, layers, first.loose or '-'))
check(crossed == 0, ('%d lie across another one; first: %s'):format(crossed, first.crossed or '-'))
check(clean == 0 and along == 0, ('%d mended places with a clean edge, %d spots or cracks that go on for too long; first: %s'):format(clean, along, first.clean or first.along or '-'))

-- leaves and paper lie on the asphalt: over it, and not over a crossing cycle path (5.8 cm)
local low, high, most, plants, deep = 9, 0, 0, 0, 0
local function Plant(t) return t.models[1]:find('/Plants/') ~= nil end
for _, l in ipairs(lines) do if l[3] == 'streets' then for _, t in ipairs(l[2].props or {}) do
    if Plant(t) then plants = plants + 1 if t.up < 0.01 or t.up > 0.05 or t.away > 60 then deep = deep + 1 end
    else low, high, most = min(low, t.up), max(high, t.up), max(most, #t.models) end
end end end
check(plants > 0 and deep == 0, ('%d rows of little plants, their foot just in the ground, and only near by'):format(plants))
check(low > 0.04 and high < 0.06, ('leaves and paper %.4f to %.4f m over the ground of the lanes, %d kinds'):format(low, high, most))

-- a road through the land: in stretches, away from its ends and exits
if roads then
    local file, length, worn, wrong = roads(), 0, 0, 0
    for _, r in ipairs(file.roads) do if Wear.Config[r.kind] and #r.line > 12 then
        local total = 0 for i = 4, #r.line - 2, 3 do total = total + sqrt((r.line[i] - r.line[i - 3]) ^ 2 + (r.line[i + 2] - r.line[i - 1]) ^ 2) end
        length = length + total
        for _, s in ipairs(Wear.Worn(r, total)) do worn = worn + s[2] - s[1] if s[1] < 40 or s[2] > total - 40 or r.first == 'town' and s[1] < 80 or r.last == 'round' and s[2] > total - 45 then wrong = wrong + 1 end end
    end end
    check(wrong == 0 and worn > 0.1 * length and worn < 0.6 * length, ('%.1f of %.1f km of road is worn, none of it at an end'):format(worn / 1000, length / 1000))
    -- no mended asphalt from 40 m before a slip road to 40 m behind its lane, at that side of the highway
    local near, there = 0, 0
    for _, r in ipairs(file.roads) do for _, e in ipairs(r.exits or {}) do
        local a, c, m = min(e.at, e.at + e.way * file.lane) - 40, max(e.at, e.at + e.way * file.lane) + 40, 0
        for _, l in ipairs(lines) do if l[3] == 'roads' then
            local x, z = l[1][1], l[1][3]                   -- how far along the road this line begins
            local begin, d = nil, 0
            for i = 1, #r.line - 2, 3 do
                if i > 1 then d = d + sqrt((r.line[i] - r.line[i - 3]) ^ 2 + (r.line[i + 2] - r.line[i - 1]) ^ 2) end
                if sqrt((r.line[i] - x) ^ 2 + (r.line[i + 2] - z) ^ 2) < 4.1 then begin = d break end
            end
            if begin then for _, b in ipairs(l[2].build or {}) do if Worn(b) and b.material == 'Asphalt' then Each(b, function(m1, m2)
                if b.x * e.side > 0 then there = there + 1 if begin + m2 > a + 4 and begin + m1 < c - 4 then near = near + 1 Note('exit', l, b, m1) end end
            end) end end end
        end end
    end end
    check(near == 0, ('%d of %d mended places near a slip road; first: %s'):format(near, there, first.exit or '-'))
end

-- where it was dug up: in the lines that are there, over all else that lies on the asphalt, and also without wear
for _, wear in ipairs{ true, false } do
    local some, strips, right, under = Lay(streets, roads, not wear and false or nil, true), 0, 0, 0
    for _, l in ipairs(some) do for _, b in ipairs(l[2].build or {}) do if Worn(b) and b.top > 0.063 and b.top < 0.0655 then
        strips = strips + 1
        if b.to - b.from > 5.9 and b.to - b.from < 8.1 then right = right + 1 end
        for _, o in ipairs(l[2].build) do if o ~= b and not o.every and o.material ~= b.material and o.from < b.from and o.to > b.to and abs(o.x - b.x) < b.width / 2 and o.top > b.top - 0.00149 and o.top < b.top + 0.05 then under = under + 1 end end
    end end end
    check(#some == #lines and strips == 2 * (#dug.streets + #dug.roads) and right == strips and under == 0, ('%d strips dug up in %d streets and %d roads%s, no line more, %d of them under something'):format(strips, #dug.streets, #dug.roads, wear and '' or ' without wear', under))
end

-- ---- settings ----

biome = 'snow'
local snow, dirt, green = 0, 0, 0
for _, l in ipairs(Lay(streets, nil)) do for _, t in ipairs(l[2].props or {}) do if Plant(t) then green = green + 1 end end for _, b in ipairs(l[2].build or {}) do if Worn(b) then if b.material == 'Snow' then snow = snow + 1 elseif b.material == 'Dirt' then dirt = dirt + 1 end end end end
check(snow > 0 and dirt == 0 and green == 0, ('in the snow it is snow that lies along the kerbs: %d strips, %d of dirt, %d rows of plants'):format(snow, dirt, green))
biome = 'pine_forest'
local some = { mended = 0, dirt = 0 }
for _, l in ipairs(Lay(streets, roads, { main = { 0, 0, 0 }, village = { 0, 0, 0 }, residential = { 0, 0, 0 }, round = false, highway = { 0, 0, 0 }, provincial = { 0, 0, 0 }, Mended = { 'Asphalt', '#808080' } })) do
    for _, b in ipairs(l[2].build or {}) do if Worn(b) then some[b.material == 'Asphalt' and 'mended' or 'dirt'] = some[b.material == 'Asphalt' and 'mended' or 'dirt'] + 1 end end
end
check(some.mended == 0 and some.dirt > 0, ('with everything at 0 but the lanes: %d mended places, %d strips of moss'):format(some.mended, some.dirt))
table.remove(SURFACES, 2)          -- a game without that surface
local odd = 0
for _, l in ipairs(Lay(streets, nil)) do for _, b in ipairs(l[2].build or {}) do if b.material == 'Dirt' then odd = odd + 1 end end end
check(odd == 0, 'a surface that is not there is never asked for')

print(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
