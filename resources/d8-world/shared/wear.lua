-- Wear of the streets and the drawn roads: mended places, closed trenches and cracks in the asphalt where many cars came, dirt and moss along the kerb, old leaves and paper
-- in the gutter. A main street was mended again and again; in an alley the moss grows as far as its middle. All of it follows from where a street lies: the same for everybody,
-- at every start. Settings: Config.Wear. And what was dug up where people were at work on the road; the blocks of the game that stand there: world/roadworks.lua.
Wear = {}

local C = {
    -- Of each kind of street or road, from 0 (nowhere) to 1 (everywhere): { mended and cracked, dirt and moss at its edges, leaves and paper along the kerb }
    main = { 1, 0.7, 1 }, village = { 0.8, 0.7, 0.7 }, residential = { 0, 0.7, 0.5 }, lane = { 0, 1, 0 }, round = { 0.6, 0.6, 0 },
    highway = { 0.3, 0.3, 0 }, provincial = { 0.35, 0.35, 0 },
    Stretch = { 120, 320 },         -- a road through the land is worn in stretches: metres of one, at least and at most
    Litter = 15,                    -- metres from one piece of paper to the next at each side, where the number above is 1
    -- A surface of the game, and the colour over it (from Day8Core 0.7.257; an older one leaves the colour out). Edge: for every biome its own.
    Mended = { 'Asphalt', '#c4c4c4' },
    Edge = { pine_forest = { 'Dirt', '#b4d89a' }, desert = { 'Sand' }, snow = { 'Snow' }, burnt_forest = { 'Burnt_ground' }, wasteland = { 'Rubble' } },
    Away = 90,                      -- from how many metres players see the leaves and the paper
    -- Little plants between the stones, in streets with dirt along their kerb and most of all in alleys: metres from one to the next (0: none), seen from Near metres; which, for
    -- every biome its own (none: no plants there).
    Weeds = 9, Near = 45,
    Plants = { pine_forest = { 'plantCottonSprout', 'blueberry_plant_sprout', 'plantCottonSprout' } },
}
Wear.Config = C
if type(Config) == 'table' and type(Config.Wear) == 'table' then
    for k, v in pairs(Config.Wear) do
        if type(v) == 'table' and type(C[k]) == 'table' and v[1] == nil then for n, x in pairs(v) do C[k][n] = x end else C[k] = v end
    end
end
Wear.On = not (type(Config) == 'table' and Config.Wear == false)

local floor, abs, max, min, sqrt = math.floor, math.abs, math.max, math.min, math.sqrt
-- Metres: how thick it is (so thin that only its upper side is made), and how far over the asphalt mended places and dirt lie: under the white lines, and 1.5 mm apart, for
-- at one height two of them would flicker. Narrow things that come back are left out from 60 m on by the game itself: so dirt is laid in rows narrower than 0.2.
-- What is dug up lies over all of that, and over the white lines and the red of a cycle path.
local THIN, MENDED, EDGE, ROW, DUG = 0.004, 0.002, 0.0035, 0.19, 0.0135

local LEAVES = {}
for _, n in ipairs{ 'groundDecalRubbish13', 'groundDecalRubbish09', '', 'groundDecalNewspaperTorn', 'groundDecalRubbish01', '', 'groundDecalRubbish12', 'trashGround01', '', 'groundDecalNewspaper03' } do
    LEAVES[#LEAVES + 1] = n ~= '' and 'game:Entities/Debris/' .. n .. 'Prefab.prefab' or ''
end

local plants = {}       -- of a biome: its little plants as models, with gaps
local function Plants(x, z)
    local biome = GetBiomeAt and GetBiomeAt(x, z) or 'pine_forest'
    if plants[biome] == nil then
        local list = {}
        for _, n in ipairs((C.Weeds or 0) > 0 and C.Plants[biome] or {}) do list[#list + 1] = 'game:Entities/Plants/' .. n .. 'Prefab.prefab' if #list % 3 == 2 then list[#list + 1] = '' end end
        plants[biome] = list[1] and list or false
    end
    return plants[biome]
end

--- Numbers by chance that are always the same at a place: r() from 0 to 1, r(a, b) from a to b.
local function Random(x, z)
    local n = floor(abs(x * 7.31 + z * 13.73) * 10) % 2147483646 + 1
    for _ = 1, 3 do n = n * 48271 % 2147483647 end
    return function(a, b) n = n * 48271 % 2147483647 local r = n / 2147483647 return a and a + (b - a) * r or r end
end
Wear.Random = Random

--- What grows and lies along the edges at a place: { surface, colour }.
local function Ground(x, z)
    local biome = GetBiomeAt and GetBiomeAt(x, z)
    return C.Edge[biome or 'pine_forest'] or C.Edge.pine_forest or { 'Dirt' }
end

local names         -- the surfaces this game has: one that is not there would stop the whole line
local function Add(b, look, with, x, width, top, from, to, every, long)
    if not names then
        names = {}
        for _, s in ipairs(GetGameSurfaces and GetGameSurfaces() or {}) do names[s.name] = true end
    end
    if not names[look[1]] then return end
    b[#b + 1] = { what = 'wear', with = with, material = look[1], color = look[2], x = x, width = width, top = top, height = THIN, from = from, to = to, every = every, long = long }
end
--- The same thing every so many metres between m1 and m2, the first of them anywhere.
local function Row(b, r, look, with, x, width, top, m1, m2, every, long)
    local first, last = m1 + long / 2, m2 - long / 2
    if last < first then return end
    first = first + r() * min(every, last - first)
    Add(b, look, with, x, width, top, first, last, every, long)
end

--- Asphalt between x1 and x2 from m1 to m2 that was mended: { one of two ways }, by chance: a trench for cables along the street, with one across to a house now and then, or
--- cracks that were filled, along and across. And over that two sizes of patches.
local function Asphalt(b, r, with, x1, x2, top, m1, m2, wild)
    local long, wide, middle = m2 - m1, x2 - x1, (x1 + x2) / 2
    if long < 14 then return end
    local lanes = wide > 5 and 2 or 1
    local lane, look = wide / lanes, C.Mended
    local function Lane() return lanes == 1 and middle or middle + (r() < 0.5 and -0.5 or 0.5) * lane end
    if r() < (wild and 0.3 or 0.55) then
        local w, side = r(0.45, 0.8), r() < 0.5 and -1 or 1
        local from = m1 + r(0, 0.35) * long
        Add(b, look, with, middle + side * (wide / 2 - w / 2 - r(0.35, 0.9)), w, top + MENDED, from, min(m2, from + r(0.4, 0.8) * long))
        Row(b, r, look, with, middle, wide - 0.04, top + MENDED, m1, m2, r(37, 71), w)
    else
        local x = middle + (lanes == 1 and 0 or r() < 0.5 and -0.2 or 0.2)
        Row(b, r, look, with, x, 0.05, top + MENDED, m1, m2, r(16, 21), r(8, 13))
        Row(b, r, look, with, x + (r() < 0.5 and -0.09 or 0.09), 0.05, top + MENDED, m1, m2, r(17, 23), r(6, 11))
        Row(b, r, look, with, Lane(), lane - 0.1, top + MENDED, m1, m2, r(11, 24), 0.06)
    end
    Row(b, r, look, with, Lane(), lane * r(0.45, 0.93), top + MENDED, m1, m2, r(43, 79), r(2.4, 7))
    Row(b, r, look, with, Lane(), lane * r(0.3, 0.6), top + MENDED, m1, m2, r(31, 57), r(0.9, 2.4))
end

--- Dirt along an edge at x from m1 to m2, at the side `way` of it (-1 left, 1 right): a row that is hardly ever broken, and where there is room for it a second one beside it.
local function Edge(b, r, look, with, x, way, top, m1, m2)
    if m2 - m1 < 12 then return end
    local long = min(r(4, 10), m2 - m1 - 1)
    Row(b, r, look, with, x + way * ROW / 2, ROW, top + EDGE, m1, m2, long + r(0.5, 3.5), long)
    if m2 - m1 > 40 then Row(b, r, look, with, x + way * ROW * 1.45, ROW, top + EDGE, m1, m2, r(5, 13), r(1.2, 3)) end
end

--- The wear of a street in a town (shared/strips.lua, Own): boxes into b, and rows of leaves and paper into b.things. p: lanes = { from, to } metres to the right of its line,
--- m1 and m2 where those begin and end along it, top how high they lie; brick; flat = a lane without kerbs; edges = { { side, x, m1, m2 }, ... }, every piece of its kerbs.
function Wear.Street(st, b, p)
    local share, l = C[st.kind], st.line
    if not share then return end
    local r, half = Random(l.x[1], l.z[1]), floor(l.n / 2 + 1)
    local mended, dirty = r() < share[1], r() < share[2]
    if mended and not p.brick then Asphalt(b, r, 'kerb', p.lanes[1], p.lanes[2], p.top, p.m1 + 1, p.m2 - 1) end
    if dirty then
        local look = Ground(l.x[half], l.z[half])
        if p.flat then
            -- moss from both sides, and in the middle, where no wheel comes. In the line of the lane itself: it has no other
            local w, m1, m2 = r(0.4, 0.75), p.m1 + 0.6, p.m2 - 0.6
            for q = -1, 1, 2 do Row(b, r, look, 'brick', q * (p.lanes[2] - w / 2), w, p.top + EDGE, m1, m2, r(8, 14), min(r(6, 9), m2 - m1)) end
            Row(b, r, look, 'brick', r(-0.12, 0.12), r(0.35, 0.6), p.top + EDGE, m1, m2, r(6, 11), min(r(3, 6), m2 - m1))
        else
            for _, e in ipairs(p.edges) do Edge(b, r, look, 'kerb', e[1] * (e[2] - 0.05), -e[1], p.top, e[3] + 0.3, e[4] - 0.3) end
        end
        -- and a plant now and then at one side of it: in an alley twice as many
        local list, q = Plants(l.x[half], l.z[half]), r() < 0.5 and -1 or 1
        local x = p.flat and p.lanes[2] - 0.15
        for _, e in ipairs(p.edges) do if e[1] == q and not x then x = e[2] - 0.12 end end
        if list and x and p.m2 - p.m1 > 16 then
            local every = C.Weeds * (p.flat and 0.5 or 1)
            b.things = b.things or {}
            b.things[#b.things + 1] = { models = list, x = q * x, up = p.top - 0.02, every = every, from = p.m1 + r(2, every), to = p.m2 - 2, away = C.Near, scatter = { along = every * 0.45, aside = 0.08, turn = 180 } }
        end
    end
    if (share[3] or 0) > 0 and p.edges[1] and p.m2 - p.m1 > 20 then
        local one = share[3] < 0.6 and (r() < 0.5 and -1 or 1)          -- a quiet street has it at one side
        for q = -1, 1, 2 do if not one or q == one then
            local x = q < 0 and -p.lanes[1] or p.lanes[2]
            for _, e in ipairs(p.edges) do if e[1] == q then x = e[2] break end end
            local every = C.Litter / share[3]
            b.things = b.things or {}
            b.things[#b.things + 1] = { models = LEAVES, x = q * (x - 0.6), up = p.top + 0.0065, every = every, from = p.m1 + r(2, every), to = p.m2 - 2, away = C.Away,
                scatter = { along = every * 0.45, aside = 0.15, turn = 180 } }
        end end
    end
end

--- The strips dug up at roadworks (day8_roadworks.json, world/roadworks.lua): boxes into b. M turns metres along that street or road into metres of its line.
function Wear.Dug(works, M, b, top, with)
    for _, o in ipairs(works or {}) do for i, s in ipairs(o.strips or {}) do
        Add(b, { s[1], s[6] }, with, (s[4] + s[5]) / 2, s[5] - s[4], top + DUG + (i - 1) * 0.0015, M(s[2]), M(s[3]))
    end end
end

-- ---- drawn roads ----

-- Where a drawn road can be worn, metres to the right of its line: its lanes, one table for every carriageway, and its edges { x, the side of it where the road is }
local ROADS = {
    highway = { lanes = { { -10, -6 }, { 6, 10 } }, edges = { { -13.1, 1 }, { 13.1, -1 } } },
    provincial = { lanes = { { -0.5, 5.5 } }, edges = { { -0.86, 1 }, { 5.86, -1 }, { -8.45, 1, 0.004 }, { -4.55, -1, 0.004 } } },         -- the last two: along the cycle path, that lies 4 mm higher
    village = { lanes = { { -2, 2 } }, edges = { { -3.95, 1 }, { 3.95, -1 } } },
}
local stretches = setmetatable({}, { __mode = 'k' })

--- The worn stretches of a road of `total` metres: { from, to, r }.
local function Worn(r, total)
    local list = stretches[r]
    if list then return list end
    list = {}
    stretches[r] = list
    local share = C[r.kind]
    share = share and max(share[1], share[2]) or 0
    if share <= 0 or not ROADS[r.kind] then return list end
    local function Free(what) return what == 'town' and 80 or (what == 'round' or what == 'lights') and 45 or 14 end      -- where it narrows, and the zebras
    local from, to, by = Free(r.first), total - Free(r.last), Random(r.line[1] + r.line[#r.line], r.line[3])
    local a, b = C.Stretch[1], C.Stretch[2]
    local m = from + by() * (a + b) / 2 * (1 / share - 1)
    while m < to do
        local e = min(to, m + by(a, b))
        if e - m > 40 then list[#list + 1] = { m, e, Random(m + r.line[1], e + r.line[3]) } end
        m = e + max(20, (e - m) * (1 / share - 1) * by(0.6, 1.4))
    end
    return list
end
function Wear.Worn(r, total) return Worn(r, total) end          -- for a test

--- What is worn of road r between its metres from and to, into the boxes b of that stretch: M turns metres of the road into metres of the stretch. top: how high its asphalt lies;
--- lane: metres of the extra lane at an exit.
function Wear.Stretch(r, from, to, M, b, total, top, lane)
    if not Wear.On or not ROADS[r.kind] then return 0 end
    local n, share, how = #b, C[r.kind], ROADS[r.kind]
    for _, s in ipairs(Worn(r, total)) do
        local m1, m2 = max(s[1], from + 6), min(s[2], to - 6)
        if m2 - m1 > 30 then
            local a, c, by = M(m1), M(m2), s[3]
            if (share[1] or 0) > 0 then for _, x in ipairs(how.lanes) do Asphalt(b, by, nil, x[1], x[2], top, a, c, true) end end
            if (share[2] or 0) > 0 then
                local at = min(#r.line - 2, floor((m1 + m2) / 2 / max(1, total) * (#r.line / 3)) * 3 + 1)
                local look = Ground(r.line[at], r.line[at + 2])
                for _, e in ipairs(how.edges) do
                    local free = true          -- at an exit the asphalt goes on beside it
                    for _, x in ipairs(r.exits or {}) do
                        local x1, x2 = min(x.at, x.at + x.way * lane) - 25, max(x.at, x.at + x.way * lane) + 25
                        if x.side * e[1] > 0 and x1 < m2 and x2 > m1 then free = false end
                    end
                    if free then Edge(b, by, look, nil, e[1], e[2], top + (e[3] or 0), a, c) end
                end
            end
        end
    end
    return #b - n
end
