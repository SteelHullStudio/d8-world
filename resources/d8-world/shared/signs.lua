-- Road signs along the drawn roads: the game's own signs where it has them (speed, zebra), boards of our own where it
-- has none (place names, exits of the highway, bends, a crossing or roundabout ahead, the cycle path). Our boards are
-- boxes on the line, like the road itself: letters and pictures are cells of a few centimetres, so nothing is loaded
-- and they wear the game's own paints.
--
-- server/roads.lua calls Signs.Stretch for every stretch of a drawn road; every number is in Signs.Config (Config.Signs
-- changes it).
Signs = {}

local C = {
    Enabled = true,
    Away = 260,                         -- metres from which a player's game puts the game's own signs there
    Apart = 30,                         -- metres at least between two signs for the same direction
    Speed = { highway = 65, provincial = 55, village = 35 },     -- the game's signs: 25, 35, 45, 55, 65
    SpeedAfterTown = 130,               -- metres from where a road leaves a town
    SpeedEvery = 3000,                  -- and again after so many metres of open road
    -- metres before the end in a town: the place name (the road narrows over the 70 m after it)
    PlaceBefore = 85,
    -- the same where the road goes on as it is in the town's own streets: at the way in, where the houses begin
    PlaceAtGate = 16,
    -- a town has the name of the drawing (drawing.towns in the preset), as the stations of a railway do. false: every
    -- town gets one of Names below
    Drawn = true,
    Bend = 32, BendOver = 70,           -- degrees of turn within so many metres is a bend with a sign
    BendBefore = 110,                   -- metres before it
    AheadBefore = 160,                  -- a crossing with lights or a roundabout: metres before the end
    ExitBefore = { 700, 300 },          -- the highway: boards with the place and the distance, metres before the slip road leaves
    NamesWithin = 3500,                 -- an exit names the nearest town within so many metres of the junction
    -- metres to the right of the line where a sign stands, for who goes along it (way 1) and back (way -1)
    Sides = {
        highway = { 15.2, -15.2 }, provincial = { 7.2, -2.7 }, village = { 6.45, -6.45 },
    },
    -- metres from the line to where the road with its pavement and guard rail ends: a wide board stands beyond it
    Edge = { highway = 13.6, village = 6.1 },
    Cycle = -9.0,                       -- provincial: beside the cycle path, outside it
    Front = 180,                        -- the yaw at which a game's sign looks at who comes along the line
    Names = {                           -- for towns without a name of their own: each gets one of these, the same at every start
        'Hogerveld', 'Westermond', 'Oudewaard', 'Ravensloot', 'Noordermond', 'Zandrade', 'Beekdal', 'Lindenhorst', 'Steenwerf',
        'Grasholt', 'Holtenrade', 'Vosseveld', 'Duinhof', 'Kranswoude', 'Ellerveld', 'Brakkenburg', 'Wilgenoord', 'Haverbeek',
        'Rietmond', 'Eikenrode', 'Valkenhoeve', 'Mosterdam', 'Heidekamp', 'Klaverwijk', 'Bergenstal', 'Ossenveld', 'Wolvenkuil',
        'Lagerveld', 'Dijkrade', 'Esschendal',
    },
    Paint = {                           -- game paints by name (GetGameSurfaces), the first that is there
        blue = { 'Concrete_blue', 'metal' }, green = { 'Concrete_green', 'Green_rusty_metal', 'metal' },
        white = { 'Concrete_white', 'white' },
        red = { 'Concrete_red', 'red' }, black = { 'Rust_black', 'GraniteBlack', 'asphalt' },
        yellow = { 'Concrete_yellow', 'yellow' },
        back = { 'metal' }, pole = { 'metal' },
    },
}
C = Own.Over('Signs', C, { none = { SpeedEvery = true }, least = { SpeedEvery = 200, Bend = 5, BendOver = 10, Away = 50 },
        any = { ExitBefore = true }, open = { Paint = true } })
Signs.Config = C

local sqrt, atan2, deg, abs, floor, min, max = math.sqrt, math.atan2 or math.atan, math.deg, math.abs, math.floor, math.min, math.max
local MODEL = 'game:Entities/StreetSigns/%s.prefab'

-- ---- cells: letters and pictures ----

-- 5 by 7 cells a letter, top row first
local GLYPHS = {
    A = '01110100011000111111100011000110001', B = '11110100011000111110100011000111110',
    C = '01110100011000010000100001000101110',
    D = '11110100011000110001100011000111110', E = '11111100001000011110100001000011111',
    F = '11111100001000011110100001000010000',
    G = '01110100011000010111100011000101111', H = '10001100011000111111100011000110001',
    I = '01110001000010000100001000010001110',
    J = '00111000100001000010000101001001100', K = '10001100101010011000101001001010001',
    L = '10000100001000010000100001000011111',
    M = '10001110111010110101100011000110001', N = '10001100011100110101100111000110001',
    O = '01110100011000110001100011000101110',
    P = '11110100011000111110100001000010000', Q = '01110100011000110001101011001001101',
    R = '11110100011000111110101001001010001',
    S = '01111100001000001110000010000111110', T = '11111001000010000100001000010000100',
    U = '10001100011000110001100011000101110',
    V = '10001100011000110001100010101000100', W = '10001100011000110101101011010101010',
    X = '10001100010101000100010101000110001',
    Y = '10001100010101000100001000010000100', Z = '11111000010001000100010001000011111',
    ['0'] = '01110100011001110101110011000101110', ['1'] = '00100011000010000100001000010001110',
    ['2'] = '01110100010000100010001000100011111',
    ['3'] = '11111000100010000010000011000101110', ['4'] = '00010001100101010010111110001000010',
    ['5'] = '11111100001111000001000011000101110',
    ['6'] = '00110010001000011110100011000101110', ['7'] = '11111000010001000100010000100001000',
    ['8'] = '01110100011000101110100011000101110',
    ['9'] = '01110100011000101111000010001001100', ['-'] = '00000000000000011111000000000000000',
    [' '] = '00000000000000000000000000000000000',
    ["'"] = '00100001000100000000000000000000000', ['.'] = '00000000000000000000000000110001100',
    ['&'] = '01100100101010001000101011001001101',
}
-- letters with something on them: the plain one stands there
local PLAIN = { A = 'ÀÁÂÃÄÅĀĂĄàáâãäåāăą', AE = 'Ææ', C = 'ÇĆČçćč', D = 'ĎĐďđ', E = 'ÈÉÊËĒĖĘĚèéêëēėęě', G = 'Ğğ',
    I = 'ÌÍÎÏĪĮİìíîïīįı', L = 'Łł', N = 'ÑŃŇñńň', O = 'ÒÓÔÕÖØŌŐòóôõöøōő', OE = 'Œœ',
    R = 'Řř', S = 'ŚŠŞȘśšşș', SS = 'ß', T = 'ŤŢȚťţț', U = 'ÙÚÛÜŪŮŰùúûüūůű', Y = 'ÝŸýÿ', Z = 'ŹŻŽźżž' }
local fold
--- A name in the letters the boards have. The second value is false when some of it cannot be shown.
function Signs.Letters(name)
    if not fold then
        fold = {}
        for plain, list in pairs(PLAIN) do for c in list:gmatch(#'é' == 1 and '.' or '[\194-\244][\128-\191]*') do fold[#fold + 1] = { c, plain } end end
    end
    name = tostring(name)
    if name:find("[^A-Za-z0-9 %-%.'&]") then for _, f in ipairs(fold) do name = name:gsub(f[1], f[2]) end end
    name = name:upper()
    return name, not name:find("[^A-Z0-9 %-%.'&]")
end

--- A text as rows of cells: k = the paint of the letters, . = none. Small letters are written as capitals.
local letters = {}          -- each letter in a paint is worked out once
local function text(t, k)
    local rows, known = {}, letters[k] or {}
    letters[k] = known
    t = Signs.Letters(t)
    for i = 1, #t do
        local c = t:sub(i, i)
        if not known[c] then
            local g = (GLYPHS[c] or GLYPHS[' ']):gsub('1', k):gsub('0', '.')
            known[c] = {}
            for y = 1, 7 do known[c][y] = g:sub(y * 5 - 4, y * 5) end
        end
    end
    for y = 1, 7 do
        local row = {}
        for i = 1, #t do row[i] = known[t:sub(i, i)][y] end
        rows[y] = table.concat(row, '.')
    end
    return rows
end

-- pictures, a letter a paint: r red, w white, k black, y yellow, g green, b blue
local PICTURES = {
    right = { '.....k.', '..kkkkk', '.k...k.', '.k.....', '.k.....', '.k.....', '.k.....' },
    left = { '.k.....', 'kkkkk..', '.k...k.', '.....k.', '.....k.', '.....k.', '.....k.' },
    lights = { '.kkk.', '.krk.', '.kkk.', '.kyk.', '.kkk.', '.kgk.', '.kkk.' },
    round = { '..kkk..', '.k...k.', 'k.....k', 'k.....k', 'k.....k', '.k...k.', '..kkk..' },
    cycle = { '........w..', '...ww..ww..', '....w.w.w..', '.www.w.www.', 'w...ww.w..w', 'w...w..w..w', '.www....www' },
}

--- A warning triangle of 21 by 18 cells: a red rim, white inside, the picture low in the middle where it is wide.
local triangles = {}
local function triangle(picture)
    if triangles[picture] then return triangles[picture] end
    local W, H, rows = 21, 18, {}
    for y = 0, H - 1 do
        local half = (y + 1) * (W / 2) / H
        local row = {}
        for x = 0, W - 1 do
            local d = abs(x + 0.5 - W / 2)
            if d > half then row[#row + 1] = '.'
            elseif d > half - 1.6 or y >= H - 2 then row[#row + 1] = 'r'
            else row[#row + 1] = 'w' end
        end
        rows[y + 1] = row
    end
    local p = PICTURES[picture]
    local top, left = H - 2 - #p - 1, floor((W - #p[1]) / 2)
    for y, line in ipairs(p) do
        for x = 1, #line do
            local c = line:sub(x, x)
            if c ~= '.' and rows[top + y] then rows[top + y][left + x] = c end
        end
    end
    for y = 1, H do rows[y] = table.concat(rows[y]) end
    triangles[picture] = rows
    return rows
end

-- ---- paints ----

local have
local function paint(what)
    if not have then
        have = { concrete = true, metal = true, wood = true, asphalt = true, white = true, red = true, yellow = true }
        if GetGameSurfaces then for _, s in ipairs(GetGameSurfaces()) do have[s.name] = true end end
    end
    for _, name in ipairs(C.Paint[what] or { what }) do if have[name] then return name end end
    return 'metal'
end
local LETTER = { r = 'red', w = 'white', k = 'black', y = 'yellow', g = 'green', b = 'blue' }

-- ---- boxes ----

--- Cells as boxes on a board that looks at who comes along the line `way` (1 or -1), at metre m, x metres to the right,
-- its lower edge `bottom` over the road: a row of the same paint is one box, and the same box in the rows under it
-- grows down.
local function cells(b, rows, m, way, x0, bottom, size, thick)
    local W, H = #rows[1], #rows
    local face = m - way * (thick / 2 + 0.006)
    local open = {}
    local function flush(key)
        local o = open[key]
        local c1, c2, k = o[1], o[2], o[3]
        local mid = ((c1 + c2 - 1) / 2 - W / 2) * size
        b[#b + 1] = { material = paint(LETTER[k] or k), x = x0 + way * mid, width = (c2 - c1 + 1) * size,
            top = bottom + (H - o[4] + 1) * size,
            height = (o[5] - o[4] + 1) * size, from = face, to = face, every = 1, long = 0.012 }
        open[key] = nil
    end
    for y = 1, H do
        local seen, row = {}, rows[y]
        local x = row:find('[^.]')
        while x do
            local k = row:sub(x, x)
            local _, e = row:find(k .. '+', x)
            local key = x .. ':' .. e .. ':' .. k
            if open[key] and open[key][5] == y - 1 then open[key][5] = y else if open[key] then flush(key) end open[key] = { x,
                    e, k, y, y } end
            seen[key] = true
            x = row:find('[^.]', e + 1)
        end
        for key in pairs(open) do if not seen[key] then flush(key) end end
    end
    for key in pairs(open) do flush(key) end
end

--- A board of our own: a plate, a pole, and cells on its face. lines: rows of cells, each line is one row block.
local function board(b, m, way, x, plate, rows, size, bottom, margin)
    local W, H = #rows[1], #rows
    local wide, high, thick = W * size + 2 * margin, H * size + 2 * margin, 0.04
    local poles = wide > 1.6 and { x - (wide / 2 - 0.25), x + (wide / 2 - 0.25) } or { x }
    for _, px in ipairs(poles) do      -- behind the plate, from the ground to just under its top
        b[#b + 1] = { material = paint('pole'), x = px, width = 0.08, top = bottom + high - 0.05, height = bottom + high - 0.05,
            from = m + way * 0.06, to = m + way * 0.06, every = 1, long = 0.08 }
    end
    b[#b + 1] = { material = paint(plate), x = x, width = wide, top = bottom + high, height = high, from = m, to = m, every = 1,
        long = thick }
    cells(b, rows, m, way, x, bottom + margin, size, thick)
end

--- Where a board of so many metres wide stands: at x, or further out when it would reach over the road, its pavement or
-- the guard rail.
local function outside(r, x, wide)
    local edge = C.Edge and C.Edge[r.kind]
    if not edge or abs(x) - wide / 2 >= edge + 0.15 then return x end
    return (x < 0 and -1 or 1) * (edge + 0.15 + wide / 2)
end

--- A sign of the game's own.
local function model(b, name, m, way, x)
    b.things = b.things or {}
    b.things[#b.things + 1] = { model = MODEL:format(name), x = x, yaw = way > 0 and C.Front or C.Front - 180, every = 1,
        from = m, to = m + 0.01, away = C.Away }
end

-- ---- what a road is ----

local function metres(line)
    local at, n = { 0 }, floor(#line / 3)
    for i = 2, n do at[i] = at[i - 1] + sqrt((line[i * 3 - 2] - line[i * 3 - 5]) ^ 2 + (line[i * 3] - line[i * 3 - 3]) ^ 2) end
    return at
end
local function place(line, at, m)
    local a, b = 1, #at
    if b < 2 or m > at[b] then return line[#line - 2], line[#line] end
    -- halve it: a long road has a thousand points and is asked for hundreds of places
    while b - a > 1 do
        local c = floor((a + b) / 2)
        if at[c] >= m then b = c else a = c end
    end
    local t = at[b] > at[a] and (m - at[a]) / (at[b] - at[a]) or 0
    return line[b * 3 - 5] + (line[b * 3 - 2] - line[b * 3 - 5]) * t, line[b * 3 - 3] + (line[b * 3] - line[b * 3 - 3]) * t
end
local function heading(line, at, m)
    local x1, z1 = place(line, at, max(0, m - 4))
    local x2, z2 = place(line, at, min(at[#at], m + 4))
    return deg(atan2(x2 - x1, z2 - z1))
end
local function turn(a, b) local d = (b - a) % 360 if d > 180 then d = d - 360 end return d end

--- What a road comes to at its first (1) or last end (2): 'town', 'lights', 'round' or nothing. A road that goes on as
-- it is in a town's own streets has no first or last there, but begins or ends says so (atgate).
local function comes(r, e)
    local town = r.begins
    if e == 2 then town = r.ends end
    if town == 'town' then return 'town' end
    if e == 1 then return r.first end
    return r.last
end

--- How far before that end in a town its name stands.
local function atgate(r, e)
    local narrows = r.first
    if e == 2 then narrows = r.last end
    return narrows == 'town' and C.PlaceBefore or C.PlaceAtGate
end

--- Where roads come into our own streets: { x, z, town }, for the file GetWorldFile('streets'). Streets that touch are
-- one town, however large it is.
local function gates(streets, rest)
    local up, at, out = {}, {}, {}
    local function root(i) while up[i] ~= i do up[i] = up[up[i]] i = up[i] end return i end
    for i = 1, #streets do up[i] = i end
    for i, s in ipairs(streets) do
        if rest and i % 50 == 0 then rest(45) end
        for _, m in ipairs(s.mouths or {}) do if up[m.street] then up[root(m.street)] = root(i) end end
        local c = s.curve or {}
        for e = 1, s.closed and 0 or 2 do
            local x, z, q = c[e == 1 and 1 or #c - 1], c[e == 1 and 2 or #c], s.first
            if e == 2 then q = s.last end
            -- where it stops at the side of a square the next one begins
            for dx = -0.3, 0.3, 0.6 do for dz = -0.3, 0.3, 0.6 do
                local key = floor(x + dx) * 65536 + floor(z + dz)
                if at[key] then up[root(at[key])] = root(i) else at[key] = i end
            end end
            if q and q.gate then out[#out + 1] = { x, z, i } end
        end
    end
    for _, g in ipairs(out) do g[3] = root(g[3]) end
    return out
end

-- the towns of a world: the ends of roads in the same streets, or near together where the streets are those of the
-- game; every one gets a name
local plan
local function towns(file, rest)
    if plan then return plan end
    local ends = {}
    for _, r in ipairs(file.roads or {}) do
        local l = r.line
        if comes(r, 1) == 'town' then ends[#ends + 1] = { l[1], l[3] } end
        if comes(r, 2) == 'town' then ends[#ends + 1] = { l[#l - 2], l[#l] } end
    end
    local streets = GetWorldFile and GetWorldFile('streets')
    local list, own = {}, streets and streets.streets and gates(streets.streets, rest) or {}
    for _, e in ipairs(ends) do
        if rest then rest((#own + #list) / 40) end
        local found
        for _, g in ipairs(own) do if (g[1] - e[1]) ^ 2 + (g[2] - e[2]) ^ 2 < 20 * 20 then e.town = g[3] break end end
        for _, t in ipairs(list) do
            if e.town and t.town == e.town or not e.town and not t.town and (t.x - e[1]) ^ 2 + (t.z - e[2]) ^ 2 < 700 * 700 then found = t break end
        end
        if found then found.n = found.n + 1 found.x, found.z = found.x + (e[1] - found.x) / found.n, found.z + (e[2] - found.z) / found.n
        else list[#list + 1] = { x = e[1], z = e[2], n = 1, town = e.town } end
    end
    table.sort(list, function(p, q) if p.x ~= q.x then return p.x < q.x end return p.z < q.z end)
    -- the names of the map: as the world was drawn, or as the preset has it for a world from before it kept them
    local used, taken, names = {}, {}, C.Names
    local map = C.Drawn and (MadeHere and (MadeHere() or {}).towns or WorldSettings and ((WorldSettings(function() end) or {}).drawing or {}).towns)
    for _, t in ipairs(Own.Named(map or {})) do
        local best, d = nil, 900 * 900
        for _, o in ipairs(t.name and list or {}) do local e = (o.x - t.x) ^ 2 + (o.z - t.z) ^ 2 if e < d then best, d = o, e end end
        if best then best.name = t.name taken[t.name] = true end
    end
    for _, t in ipairs(list) do
        if not t.name and names[1] then
            local k = floor(abs(t.x * 7.31 + t.z * 3.17)) % #names
            for _ = 1, #names do if not used[k] and not taken[names[k + 1]] then break end k = (k + 1) % #names end
            used[k] = true
            t.name = names[k + 1]
        end
    end
    plan = { towns = list, gates = own }
    return plan
end
local function nearest(file, x, z, within)
    local best, d = nil, (within or 1e9) ^ 2
    for _, t in ipairs(towns(file).towns) do
        local e = (t.x - x) ^ 2 + (t.z - z) ^ 2
        if e < d then best, d = t, e end
    end
    return best
end

--- The town that a road comes into at x, z: that of the streets there, else the nearest.
local function townat(file, x, z)
    local p = towns(file)
    for _, g in ipairs(p.gates) do if (g[1] - x) ^ 2 + (g[2] - z) ^ 2 < 20 * 20 then
        for _, t in ipairs(p.towns) do if t.town == g[3] then return t end end
    end end
    return nearest(file, x, z, 900)
end

--- Every sign of a road, in road metres: { m, way, kind, ... }. Made once a road.
local function wanted(file, r, rest)
    local line, at = r.line, metres(r.line)
    local total = at[#at]
    local side = C.Sides[r.kind]
    local out = {}
    local function add(s) out[#out + 1] = s end
    if side then
        -- coming into a town: its name; leaving it: the speed outside
        for e = 1, 2 do
            if comes(r, e) == 'town' then
                local x, z = e == 1 and line[1] or line[#line - 2], e == 1 and line[3] or line[#line]
                local t = townat(file, x, z)
                local into = e == 1 and -1 or 1
                local before = atgate(r, e)
                if t and total > 2 * before + 60 then add({ m = e == 1 and before or total - before, way = into, kind = 'place', name = t.name, rank = 1 }) end
                local out_ = e == 1 and C.SpeedAfterTown or total - C.SpeedAfterTown
                if total > 2 * C.SpeedAfterTown then add({ m = out_, way = -into, kind = 'speed', rank = 4 }) end
            end
        end
        -- speed again on long open roads
        if C.SpeedEvery > 0 then
            local m = C.SpeedEvery
            while m < total - C.SpeedEvery / 2 do add({ m = m, way = 1, kind = 'speed', rank = 5 }) add({ m = m + 40, way = -1,
                        kind = 'speed', rank = 5 }) m = m + C.SpeedEvery end
        end
        -- a crossing with lights or a roundabout ahead, and the zebra there
        for e = 1, 2 do
            local what = comes(r, e)
            if what == 'lights' or what == 'round' then
                local into = e == 1 and -1 or 1
                local stop = e == 1 and 0 or total
                if total > C.AheadBefore + 40 then add({ m = stop - into * C.AheadBefore, way = into, kind = 'ahead', picture = what, rank = 2 }) end
                add({ m = stop - into * (what == 'round' and 12 or 8), way = into, kind = 'zebra', rank = 3 })
            end
        end
        -- bends
        if r.kind ~= 'highway' then
            local m, last, known = 150, -1e9, {}
            local function way(m) if not known[m] then known[m] = heading(line, at, m) end return known[m] end
            while m < total - 150 do
                if rest and m % 200 == 150 then rest(20) end
                local d = turn(way(m), way(m + C.BendOver))
                if abs(d) >= C.Bend and m - last > 200 then
                    add({ m = m - C.BendBefore, way = 1, kind = 'ahead', picture = d > 0 and 'right' or 'left', rank = 2 })
                    add({ m = m + C.BendOver + C.BendBefore, way = -1, kind = 'ahead', picture = d > 0 and 'left' or 'right', rank = 2 })
                    last = m
                end
                m = m + 10
            end
        end
    end
    -- the cycle path beside a provincial road: a sign where it begins, for both ways
    if r.kind == 'provincial' and total > 200 then
        local a = (r.first == 'town' and C.PlaceBefore + 70 or r.first == 'round' and 10 or r.first == 'lights' and 8 or 0) + 4
        local c = total - (r.last == 'town' and C.PlaceBefore + 70 or r.last == 'round' and 10 or r.last == 'lights' and 8 or 0) - 4
        add({ m = a, way = 1, kind = 'cycle', rank = 6 }) add({ m = c, way = -1, kind = 'cycle', rank = 6 })
    end
    -- the exits of a highway: the place and how far, and EXIT where the slip road leaves
    if r.kind == 'highway' then
        for _, e in ipairs(r.exits or {}) do
            if e.off then
                local way = -e.way                                          -- the way the traffic goes that takes it
                local jx, jz = place(line, at, e.at + way * 290)            -- the junction, at the bridge
                local t = nearest(file, jx, jz, C.NamesWithin)
                for _, d in ipairs(C.ExitBefore) do add({ m = e.at - way * d, way = way, kind = 'exit', name = t and t.name, far = d, x = e.side * 15.2, rank = 1 }) end
                -- in the nose, where the slip road is far enough from the highway
                add({ m = e.at + way * ((e.clear or 42) + 8), way = way, kind = 'gore', x = e.side * 16, rank = 1 })
            end
        end
    end
    -- keep them apart: the most important first
    table.sort(out, function(p, q) if p.rank ~= q.rank then return p.rank < q.rank end return p.m < q.m end)
    local kept = {}
    for _, s in ipairs(out) do
        local ok = s.m > 2 and s.m < total - 2
        for _, k in ipairs(kept) do      -- the cycle path's own sign stands beside the path, not at the road
            if ok and k.way == s.way and (k.kind == 'cycle') == (s.kind == 'cycle') and abs(k.m - s.m) < C.Apart then ok = false end
        end
        if ok then kept[#kept + 1] = s end
    end
    return kept
end

-- ---- what server/roads.lua calls ----

local made = setmetatable({}, { __mode = 'k' })

--- Puts the signs of road r that lie in this stretch (road metres from to to) into b, the boxes and things of that
-- stretch: M turns road metres into metres along the stretch. rest: called after every sign, for a pause (the letters
-- of a board are many cells). Returns how many signs.
function Signs.Stretch(file, r, from, to, M, b, rest)
    if not C.Enabled then return 0 end
    local list = made[r]
    if not list then
        towns(file, rest)
        list = wanted(file, r, rest)
        made[r] = list
    end
    local side, count = C.Sides[r.kind], 0
    for _, s in ipairs(list) do
        if s.m > from + 3 and s.m < to - 3 then
            local m, way = M(s.m), s.way
            local x = s.x or (side and (way > 0 and side[1] or side[2])) or 0
            local before = #b
            if s.kind == 'speed' then
                local v = C.Speed[r.kind]
                if v then model(b, 'sign_speed' .. v .. 'Prefab', m, way, x) count = count + 1 end
            elseif s.kind == 'zebra' then model(b, 'signCrosswalkPrefab', m, way, x) count = count + 1
            elseif s.kind == 'place' then
                local rows = text(s.name, 'w')
                board(b, m, way, outside(r, x, #rows[1] * 0.042 + 0.16), 'blue', rows, 0.042, 1.35, 0.08) count = count + 1
            elseif s.kind == 'ahead' then board(b, m, way, x, 'back', triangle(s.picture), 0.05, 1.6, 0) count = count + 1
            elseif s.kind == 'cycle' then board(b, m, way, C.Cycle, 'blue', PICTURES.cycle, 0.05, 1.5, 0.07) count = count + 1
            elseif s.kind == 'exit' then
                local top = text(s.name or 'EXIT', 'w')
                local low = text(s.name and ('EXIT ' .. s.far .. ' M') or (s.far .. ' M'), 'w')
                local W = max(#top[1], #low[1])
                local rows = {}
                local function centred(t) local pad = W - #t[1] local l = floor(pad / 2)
                    for y = 1, 7 do rows[#rows + 1] = ('.'):rep(l) .. t[y] .. ('.'):rep(pad - l) end end
                centred(top) for _ = 1, 4 do rows[#rows + 1] = ('.'):rep(W) end centred(low)
                board(b, m, way, outside(r, x, W * 0.07 + 0.32), 'green', rows, 0.07, 2.2, 0.16) count = count + 1
            elseif s.kind == 'gore' then board(b, m, way, x, 'green', text('EXIT', 'w'), 0.07, 1.4, 0.14) count = count + 1 end
            if rest then rest(3 + (#b - before) / 3) end
        end
    end
    return count
end

--- For a test or a look at the plan: the towns with their names, and the signs of one road.
function Signs.Towns(file) return towns(file).towns end
function Signs.Of(file, r) return wanted(file, r) end
Signs.Text, Signs.Triangle = text, triangle
