-- Wear of the streets and the drawn roads: dirt and moss along the kerb, old leaves and paper in the gutter. In an alley
-- the moss grows thickest. The asphalt itself stays as it is: its surface has cracks of its own, and a crack or a spot
-- laid over it looks painted. All of it follows from where a street lies: the same for everybody, at every start.
-- Settings: Config.Wear. And what was dug up where people were at work on the road; the blocks of the game that stand
-- there: world/roadworks.lua.
Wear = {}

local C = {
    -- Of each kind of street or road, from 0 (nowhere) to 1 (everywhere): { dirt and moss at its edges, leaves and paper
    -- along the kerb }
    main = { 0.7, 1 }, village = { 0.7, 0.7 }, residential = { 0.7, 0.5 }, lane = { 1, 0 }, round = { 0.6, 0 },
    highway = { 0.3, 0 }, provincial = { 0.35, 0 },
    Stretch = { 120, 320 },         -- a road through the land has it in stretches: metres of one, at least and at most
    Litter = 15,                    -- metres from one piece of paper to the next at each side, where the number above is 1
    -- A surface of the game, and the colour over it. Edge: for every biome its own, and with a second colour that of
    -- the bare dirt beside what grows.
    Edge = { pine_forest = { 'Dirt', '#7f995e', '#897b67' }, desert = { 'Sand' }, snow = { 'Snow' },
        burnt_forest = { 'Burnt_ground' }, wasteland = { 'Rubble' } },
    -- What grows along an edge, strips on each other: { metres wide at most, how much of its length has something, true
    -- for the bare dirt }. Of each a player's game makes tufts of all lengths with a ragged edge and ends that run to a
    -- point. from: it is not against the edge but in a joint so many metres from it,
    -- only between bricks and at a side in the shade. In an alley without kerbs all of it is Alley times as wide.
    Moss = { { 0.14, 0.6, true }, { 0.09, 0.5 }, { 0.035, 0.3, from = 0.19 } },
    Alley = 1.7,
    Away = 90,                      -- from how many metres players see the leaves and the paper
    -- Little plants between the stones, in streets with dirt along their kerb and most of all in alleys: metres from
    -- one to the next (0: none), seen from Near metres; which, for every biome its own (none: no plants there).
    Weeds = 9, Near = 45,
    Plants = { pine_forest = { 'blueberry_plant_sprout' } },
}
C = Own.Over('Wear', C, { off = { main = true, village = true, residential = true, lane = true, round = true, highway = true,
            provincial = true }, none = { Weeds = true }, least = { Weeds = 1, Litter = 1, Near = 10, Away = 20 },
        open = { Edge = true, Plants = true } })
Wear.Config, Wear.On = C, C.Enabled

local floor, abs, max, min, sqrt = math.floor, math.abs, math.max, math.min, math.sqrt
-- Metres: how thick it is (so thin that only its upper side is made), and how far over the asphalt bare dirt and what
-- grows lie: under the white lines, and 1.5 mm apart, for at one height two of them would flicker. What is dug up lies
-- over all of that, and over the white lines and the red of a cycle path.
local THIN, BARE, EDGE, DUG = 0.004, 0.002, 0.0035, 0.0135

local LEAVES = {}
for _, n in ipairs{ 'groundDecalRubbish13', 'groundDecalRubbish09', '', 'groundDecalNewspaperTorn', 'groundDecalRubbish01', '',
    'groundDecalRubbish12', 'trashGround01', '', 'groundDecalNewspaper03' } do
    LEAVES[#LEAVES + 1] = n ~= '' and 'game:Entities/Debris/' .. n .. 'Prefab.prefab' or ''
end

local plants = {}       -- of a biome: its little plants as models, with gaps
local function Plants(x, z)
    local biome = GetBiomeAt and GetBiomeAt(x, z) or 'pine_forest'
    if plants[biome] == nil then
        local list, names = {}, (C.Weeds or 0) > 0 and C.Plants[biome] or {}
        for i = 1, names[1] and max(2, #names) or 0 do
            list[#list + 1] = 'game:Entities/Plants/' .. names[(i - 1) % #names + 1] .. 'Prefab.prefab'
            if #list % 3 == 2 then list[#list + 1] = '' end
        end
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

--- Does the side q (-1 left, 1 right) of a line that goes dx metres east have what stands along it to the south, and so
-- lie in the shade?
local function Shady(q, dx) return q * dx > 0 end

--- What grows and lies along the edges at a place: { surface, colour, colour of the bare dirt }.
local function Ground(x, z)
    local biome = GetBiomeAt and GetBiomeAt(x, z)
    return C.Edge[biome or 'pine_forest'] or C.Edge.pine_forest or { 'Dirt' }
end

local names         -- the surfaces this game has: one that is not there would stop the whole line
local function Add(b, look, with, x, width, top, from, to, x2, width2)
    if not names then
        names = {}
        for _, s in ipairs(GetGameSurfaces and GetGameSurfaces() or {}) do names[s.name] = true end
    end
    if not names[look[1]] then return end
    local box = { what = 'wear', with = with, material = look[1], color = look[2], x = x, x2 = x2, width = width,
        width2 = width2, top = top, height = THIN, from = from, to = to }
    b[#b + 1] = box
    return box
end
-- round numbers, and the same ones often, take less to send
local function Round(v, of) return floor(v * of + 0.5) / of end

--- What grows and lies along an edge at x from m1 to m2, at the side `way` of it (-1 left, 1 right): the strips of
-- C.Moss, `as` times as wide. In parts of about `part` metres, for here there is
--- more of it than there; few: half of it, for a side in the sun and for a short piece of kerb. brick: it has joints.
local function Edge(b, r, look, with, x, way, top, m1, m2, as, part, few, brick)
    if m2 - m1 < 2 then return end
    local parts = max(1, floor((m2 - m1) / part + 0.5))
    local long, bare, against = (m2 - m1) / parts, look[3] and { look[1], look[3] } or look, way > 0 and 'left' or 'right'
    few = few or long < 14
    for _, o in ipairs(C.Moss) do if not o.from or brick and not few then
        local function Wide() return Round(o[1] * as * r(0.6, 1), 200) end
        local function Middle(w) return Round(x + way * ((o.from or 0) * as + w / 2), 1000) end
        local w = Wide()
        for n = 0, parts - 1 do
            local w2 = Wide()
            local box = Add(b, o[3] and bare or look, with, Middle(w), w, top + (o[3] and BARE or EDGE),
                Round(m1 + n * long, 10), Round(m1 + (n + 1) * long, 10), Middle(w2), w2)
            if box then box.grown = { max(0.1, min(0.9, Round(o[2] * r(0.5, 1.4) * (few and 0.5 or 1), 20))),
                    not o.from and against or nil } end
            w = w2
        end
    end end
end

--- The wear of a street in a town (shared/strips.lua, Own): boxes into b, and rows of leaves and paper into b.things.
-- p: lanes = { from, to } metres to the right of its line,
--- m1 and m2 where those begin and end along it, top how high they lie; brick; flat = a lane without kerbs; edges = { {
-- side, x, m1, m2 }, ... }, every piece of its kerbs.
function Wear.Street(st, b, p)
    local share, l = C[st.kind], st.line
    if not share then return end
    local r, half = Random(l.x[1], l.z[1]), floor(l.n / 2 + 1)
    if r() < share[1] then
        local look, dx = Ground(l.x[half], l.z[half]), l.x[l.n] - l.x[1]
        if p.flat then
            -- from both sides, more than along a kerb; where people walk nothing grows. In the line of the lane itself:
            -- it has no other
            for q = -1, 1, 2 do Edge(b, r, look, 'brick', q * p.lanes[2], -q, p.top, p.m1 + 0.6, p.m2 - 0.6, C.Alley, 60, not Shady(q, dx), true) end
        else
            for _, e in ipairs(p.edges) do Edge(b, r, look, 'kerb', e[1] * (e[2] - 0.05), -e[1], p.top, e[3] + 0.3, e[4] - 0.3, 1, 70, not Shady(e[1], dx), p.brick) end
        end
        -- and a plant now and then at one side of it: in an alley twice as many
        local list, q = Plants(l.x[half], l.z[half]), r() < 0.5 and -1 or 1
        local x = p.flat and p.lanes[2] - 0.15
        for _, e in ipairs(p.edges) do if e[1] == q and not x then x = e[2] - 0.12 end end
        if list and x and p.m2 - p.m1 > 16 then
            local every = C.Weeds * (p.flat and 0.5 or 1)
            b.things = b.things or {}
            b.things[#b.things + 1] = { models = list, x = q * x, up = p.top - 0.02, every = every, from = p.m1 + r(2, every),
                to = p.m2 - 2, away = C.Near, scatter = { along = every * 0.45, aside = 0.08, turn = 180 } }
        end
    end
    if (share[2] or 0) > 0 and p.edges[1] and p.m2 - p.m1 > 20 then
        local one = share[2] < 0.6 and (r() < 0.5 and -1 or 1)          -- a quiet street has it at one side
        for q = -1, 1, 2 do if not one or q == one then
            local x = q < 0 and -p.lanes[1] or p.lanes[2]
            for _, e in ipairs(p.edges) do if e[1] == q then x = e[2] break end end
            local every = C.Litter / share[2]
            b.things = b.things or {}
            b.things[#b.things + 1] = { models = LEAVES, x = q * (x - 0.6), up = p.top + 0.0065, every = every,
                from = p.m1 + r(2, every), to = p.m2 - 2, away = C.Away,
                scatter = { along = every * 0.45, aside = 0.15, turn = 180 } }
        end end
    end
end

--- The strips dug up at roadworks (day8_roadworks.json, world/roadworks.lua): boxes into b. M turns metres along that
-- street or road into metres of its line.
function Wear.Dug(works, M, b, top, with)
    for _, o in ipairs(works or {}) do for i, s in ipairs(o.strips or {}) do
        Add(b, { s[1], s[6] }, with, (s[4] + s[5]) / 2, s[5] - s[4], top + DUG + (i - 1) * 0.0015, M(s[2]), M(s[3]))
    end end
end

-- ---- drawn roads ----

-- Where dirt and moss lie along a drawn road: { metres to the right of its line, the side of it where the road is, metres
-- it lies higher than the asphalt }
local EDGES = {
    highway = { { -13.1, 1 }, { 13.1, -1 } },
    provincial = { { -0.86, 1 }, { 5.86, -1 }, { -8.45, 1, 0.004 }, { -4.55, -1, 0.004 } },    -- the last two: its cycle path
    village = { { -3.95, 1 }, { 3.95, -1 } },
}
local stretches = setmetatable({}, { __mode = 'k' })

--- The stretches of a road of `total` metres with dirt and moss: { from, to, r }.
local function Worn(r, total)
    local list = stretches[r]
    if list then return list end
    list = {}
    stretches[r] = list
    local share = C[r.kind] and C[r.kind][1] or 0
    if share <= 0 or not EDGES[r.kind] then return list end
    -- not where it narrows, nor at the zebras
    local function Free(what) return what == 'town' and 80 or (what == 'round' or what == 'lights') and 45 or 40 end
    local from, to, by = Free(r.first), total - Free(r.last), Random(r.line[1] + r.line[#r.line], r.line[3])
    local a, b = C.Stretch[1], C.Stretch[2]
    local m = from + by() * (a + b) / 2 * (1 / share - 1)
    while m < to do
        local e = min(to, m + max(0, by(a, b)))
        if e - m > 40 then list[#list + 1] = { m, e, Random(m + r.line[1], e + r.line[3]) } end
        m = e + max(20, (e - m) * (1 / share - 1) * by(0.6, 1.4))
    end
    return list
end
function Wear.Worn(r, total) return Worn(r, total) end          -- for a test

--- The dirt and moss of road r between its metres from and to, into the boxes b of that stretch: M turns metres of the
-- road into metres of the stretch. top: how high its asphalt lies; lane: metres of the extra lane at an exit; rest: what
-- to call after about so many thousand instructions.
function Wear.Stretch(r, from, to, M, b, total, top, lane, rest)
    local n, edges = #b, EDGES[r.kind]
    if not Wear.On or not edges then return 0 end
    for _, s in ipairs(Worn(r, total)) do
        local m1, m2 = max(s[1], from + 6), min(s[2], to - 6)
        if m2 - m1 > 30 then
            if rest then rest(4) end
            local at = min(#r.line - 2, floor((m1 + m2) / 2 / max(1, total) * (#r.line / 3)) * 3 + 1)
            local look = Ground(r.line[at], r.line[at + 2])
            for _, e in ipairs(edges) do
                local free = true          -- at an exit the asphalt goes on beside it
                for _, x in ipairs(r.exits or {}) do
                    local x1, x2 = min(x.at, x.at + x.way * lane) - 25, max(x.at, x.at + x.way * lane) + 25
                    if x.side * e[1] > 0 and x1 < m2 and x2 > m1 then free = false end
                end
                if free then Edge(b, s[3], look, nil, e[1], e[2], top + (e[3] or 0), M(m1), M(m2), 1, 160,
                        not Shady(e[1], (r.line[at + 3] or r.line[at]) - (r.line[at - 3] or r.line[at]))) end
            end
        end
    end
    return #b - n
end
