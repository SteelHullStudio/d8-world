-- Litter along the drawn roads: newspapers, rubbish, broken glass and bags of the game, on the verge and the shoulder, more near
-- towns, little in the wild, never on a cycle path or a pavement. Props, not blocks: every player's game puts them there itself, near
-- that player, with gaps ('') and scatter so nothing lies in line, the same for everybody. The wrecks are blocks: world/wrecks.lua.
--
-- server/roads.lua calls Roadside.Stretch for every stretch of a drawn road. Settings: Config.Roadside.
Roadside = {}

local G = 'game:Entities/%s.prefab'
local LITTER = { 'Debris/trashGround01Prefab', 'Debris/trashGround02Prefab', 'Debris/trashGround03Prefab', 'Debris/groundDecalNewspaperPrefab',
    'Debris/groundDecalNewspaperTornPrefab', 'Debris/groundDecalRubbish01Prefab', 'Debris/groundDecalRubbish03Prefab', 'Debris/groundDecalRubbish05Prefab',
    'Debris/glassBroken_01Prefab', 'LootContainers/trashPileGarbageBagLrg' }

local C = {
    Enabled = true,
    -- metres to the right of the line (and the same to the left), with how far a piece may lie from it: the shoulder or the verge
    Where = { highway = { 11.5, 1.2 }, provincial = { 7.0, 1.1, -2.5, 1.1 }, village = { 7.0, 0.6 } },
    Town = { Near = 700, Every = 13, Gaps = 5 },    -- near a town end: a piece every so many metres, with so many gaps among the 10 kinds
    Wild = { Every = 60, Gaps = 6 },
    Ends = 40,                                      -- metres before a junction or roundabout without litter (the zebras, the corners)
    Away = 110,
}
Roadside.Config = C
if type(Config) == 'table' and type(Config.Roadside) == 'table' then for k, v in pairs(Config.Roadside) do C[k] = v end end
if type(Config) == 'table' and Config.Roadside == false then C.Enabled = false end

local max, min, sqrt = math.max, math.min, math.sqrt

local function models(gaps)
    local t = {}
    for _ = 1, gaps do t[#t + 1] = '' end
    for _, n in ipairs(LITTER) do if #t < 16 then t[#t + 1] = G:format(n) end end
    return t
end

--- The rows of a road in road metres, made once a road: { models, x, every, from, to, scatter, away }.
local function rows(r)
    local where = C.Where[r.kind]
    if not where then return {} end
    local total = 0
    for i = 4, #r.line - 2, 3 do total = total + sqrt((r.line[i] - r.line[i - 3]) ^ 2 + (r.line[i + 2] - r.line[i - 1]) ^ 2) end
    local a = (r.first == 'round' or r.first == 'lights') and C.Ends or 5
    local c = total - ((r.last == 'round' or r.last == 'lights') and C.Ends or 5)
    local spans = {}
    local n1 = r.first == 'town' and min(C.Town.Near, total / 2) or 0
    local n2 = r.last == 'town' and max(total - C.Town.Near, total / 2) or total
    if n1 > a then spans[#spans + 1] = { a, n1, C.Town } end
    if n2 > max(a, n1) then spans[#spans + 1] = { max(a, n1), min(c, n2), C.Wild } end
    if n2 < c then spans[#spans + 1] = { n2, c, C.Town } end
    local out = {}
    local sides = #where == 2 and { { where[1], where[2] }, { -where[1], where[2] } } or { { where[1], where[2] }, { where[3], where[4] } }
    for _, s in ipairs(spans) do
        for k, side in ipairs(sides) do
            if s[2] - s[1] > s[3].Every then
                out[#out + 1] = { models = models(s[3].Gaps), x = side[1], every = s[3].Every, from = s[1] + k * s[3].Every / 3, to = s[2],
                    scatter = { along = s[3].Every * 0.45, aside = side[2], turn = 180 }, away = C.Away }
            end
        end
    end
    return out
end

local made = setmetatable({}, { __mode = 'k' })

--- Puts the rows of road r that lie in this stretch (road metres from to to) into b.things; M turns road metres into metres along
-- the stretch. Returns how many rows.
function Roadside.Stretch(file, r, from, to, M, b)
    if not C.Enabled then return 0 end
    local all = made[r]
    if not all then all = rows(r) made[r] = all end
    local n = 0
    b.things = b.things or {}
    for _, t in ipairs(all) do
        local a, c = max(t.from, from + 3), min(t.to, to - 3)
        if c - a > t.every then
            b.things[#b.things + 1] = { models = t.models, x = t.x, every = t.every, from = M(a), to = M(c), scatter = t.scatter, away = t.away }
            n = n + 1
        end
    end
    return n
end

--- For a test: the rows of a road.
function Roadside.Of(r) return rows(r) end
