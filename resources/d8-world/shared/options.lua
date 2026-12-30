-- Every setting there is: what it may be and what it does. Checks what an owner writes, and the list for the launcher
-- is made from it. kind: 'number' (low, high, whole), 'choice' (choices), 'yes' (true or false), 'names' (a list out of
-- choices), 'list' (of tables with fields)
local BIOMES = { 'forest', 'burnt_forest', 'desert', 'snow', 'wasteland' }
local TOWNS = { 'forest_countrytown', 'bforest_countrytown', 'bforest_town', 'countrytown', 'town', 'city', 'wasteland_city',
    'citybig', 'oldwest' }

Options = {}
local function add(path, kind, low, high, text, whole)
    local o = { path = path, kind = kind, text = text }
    if kind == 'number' then o.low, o.high, o.whole = low, high, whole ~= false else o.choices = low end
    Options[#Options + 1] = o
    return o
end

for _, b in ipairs(BIOMES) do add('biomes.' .. b, 'number', 0, 1000, 'How often this biome is chosen. 0 = never') end
for _, l in ipairs{ 'plains', 'hills', 'mountains' } do add('land.' .. l, 'number', 0, 1000, 'How often this kind of land is chosen. 0 = never') end
for _, l in ipairs{ 'rivers', 'lakes', 'craters', 'canyons' } do add('water.' .. l, 'number', 0, 100, 'How many of them') end
add('water.height', 'number', 10, 33, 'Height of the sea and the lakes in metres. The land begins at 35')
for _, s in ipairs{ 'north', 'east', 'south', 'west' } do add('borders.' .. s, 'choice', { 'sea', 'land', 'any' }, nil,
        'What is at this side of the world. any = the seed decides. An island makes its own') end
add('island.on', 'yes', nil, nil, 'The world is one island')
add('island.margin', 'number', 100, 1500, 'Metres of sea there is at least at the edge of the world')
add('island.rough', 'number', 0, 1, 'How ragged the coast is: 0 = round, 1 = very ragged', false)
add('island.bays', 'number', 0, 12, 'Large bays')
add('island.capes', 'number', 0, 12, 'Points of land that stick out into the sea')
add('island.islets', 'number', 0, 12, 'Smaller islands in the sea around it, near enough for a boat or a long swim. Not with the edge beyond the water')
add('island.relief', 'number', 0, 20, 'Metres the plains go gently up and down. Also in a world with large lakes in place of an island')
add('lakes.count', 'number', 0, 6, 'Large lakes in a world without an island. Rivers end in them')
add('lakes.least', 'number', 100, 800, 'Metres from the middle of the smallest of them to its shore')
add('lakes.most', 'number', 100, 800, 'The same for the largest')
add('lakes.rough', 'number', 0, 1, 'How ragged their shores are: 0 = an oval', false)
add('coast.beach', 'yes', nil, nil, 'Sand at the sea, at lakes and at the mouths of rivers')
add('coast.least', 'number', 0, 150, 'Metres of sand at capes')
add('coast.most', 'number', 0, 150, 'Metres of sand in bays')
add('coast.cliffs', 'number', 0, 1, 'How much of the coast is steep, without a beach', false)
add('island.least', 'number', 100, 800, 'Metres from the middle of the smallest of them to its coast')
add('island.most', 'number', 100, 800, 'The same for the largest. One that finds no room gets smaller')
add('island.green', 'number', 0, 12, 'How many of them are green. The others are wasteland, with oil shale')
add('island.buildings', 'number', 0, 12, 'On how many of them a building is tried')
local m = add('mountains', 'list', nil, nil, 'Real mountains on top of the hills, 10 at most. The place is looked for')
m.most = 10
m.fields = {
    { path = 'height', kind = 'number', low = 20, high = 190, whole = true, text = 'Metres above the land around it' },
    { path = 'radius', kind = 'number', low = 100, high = 1500, whole = true, text = 'Metres from the ridge to the foot' },
    { path = 'length', kind = 'number', low = 0, high = 4000, whole = true, text = 'Metres of ridge' },
    { path = 'across', kind = 'yes',
        text = 'The ridge runs from the coast inland, so a railway round the island needs a tunnel. Needs an island' },
}
add('rivers.count', 'number', 0, 10,
    'Rivers from the foot of a mountain to the sea or to a large lake. Needs an island or lakes. (water.rivers are the loose pieces of river the game has)')
add('rivers.width', 'number', 6, 60, 'Metres from bank to bank near the end')
add('rivers.mouth', 'number', 6, 200, 'The same where it reaches the sea')
add('rivers.bends', 'number', 0, 1, 'How much they wind on flat land', false)
add('rivers.brooks', 'number', 0, 12, 'Brooks that join each river, if there is room')
add('rivers.lakes', 'number', 0, 5, 'Lakes on the way of each river, if there is room')
add('edge.on', 'yes', nil, nil, 'A strip of wasteland around the green. It does no harm by itself. Needs an island, but for border')
add('edge.place', 'choice', { 'map', 'coast', 'beyond', 'border' }, nil,
    'border = no sea: a strip along the four edges of the map, an island is not needed. '
        .. 'map = green to the sea, wasteland only on some of the small islands. coast = the coast itself is the strip. '
        .. 'beyond = green to the beach, dead land across the water')
add('edge.width', 'number', 50, 1500, 'Metres of strip. border: on a world of 8192 m, on a smaller one less in proportion')
add('edge.deadly', 'number', 0, 1, 'border: this part of the strip, the outer one, is deadly, in place of rim.chunks. 0 = rim.chunks counts', false)
add('edge.rough', 'number', 0, 200, 'coast, border: how many metres the border of the strip goes to and fro')
add('edge.water', 'number', 100, 1000, 'beyond: metres of water between the island and the dead land')
add('edge.roads', 'yes', nil, nil, 'Highways and towns may lie in the strip too. false = only single buildings and gravel tracks')
add('edge.buildings', 'number', 0, 300,
    'How many single buildings are tried in the strip (and in all other wasteland). Not given: as the game has it at the coast, 8 beyond the water')
add('edge.oil', 'yes', nil, nil, 'Oil shale in the ground of the strip (and of all other wasteland there is)')
add('rim.on', 'yes', nil, nil, 'The outermost chunks of the world are deadly, all the way round')
add('rim.anywhere', 'yes', nil, nil, 'Also in a world that was not made by d8-world. Left out: only in its own worlds')
add('rim.chunks', 'number', 5, 60,
    'How many chunks of 16 m are deadly. The game itself stops vehicles 66 m and walkers about 54 m from the edge, so less than 5 would never be reached')
add('rim.warning', 'number', 1, 60, 'How many chunks before that the warning comes. No building or small island lies in these or in the deadly ones')
add('rim.warn', 'yes', nil, nil, 'Players get the warning and see the seconds that are left')
add('rim.seconds', 'number', 0, 3600, 'Seconds a player can stay in the deadly chunks before it does harm')
add('rim.recover', 'number', 0.1, 20, 'Outside them that time comes back this many times as fast', false)
add('rim.harm', 'number', 0, 100, 'Health a player loses each second when the time is up. 0 = only the warning')
add('rim.rise', 'number', 0, 10,
    'How much more harm it does further out and the longer it takes: 0 = the same everywhere, '
        .. '2 = three times as much at the end, and as much again after 20 seconds', false)
add('towns.allow.forest', 'names', TOWNS, nil, 'Kinds of town the forest may have. The game itself only allows forest_countrytown')
add('towns.allow.burnt_forest', 'names', TOWNS, nil, 'Kinds of town the burnt forest may have')
add('towns.allow.desert', 'names', TOWNS, nil, 'Kinds of town the desert may have')
add('towns.allow.snow', 'names', TOWNS, nil, 'Kinds of town the snow may have')
add('towns.allow.wasteland', 'names', TOWNS, nil, 'Kinds of town the wasteland may have')
for _, t in ipairs(TOWNS) do
    add('towns.count.' .. t, 'number', 0, 100, 'How many of this kind of town are tried')
    add('towns.tiles.' .. t .. '.least', 'number', 1, 100, 'Its smallest size, in street tiles of 150 by 150 m, without the farms around it')
    add('towns.tiles.' .. t .. '.most', 'number', 1, 100,
        'Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets')
end
add('towns.count.roadside', 'number', 0, 100, 'Single street tiles along a highway')
add('towns.coastal', 'number', 0, 20, 'How many of the villages (forest_countrytown) are looked a place for near the coast. Needs an island')
add('repeats', 'choice', { 'last', 'game' }, nil,
    'last = a building comes back only when all others that fit the plot were used, and then far away. On street tiles '
        .. 'of the game that counts for traders too: most worlds then have one of each. '
        .. 'game = the way of the game itself, which only keeps two of the same 1 km apart')
add('buildings', 'choice', { 'by place', 'game' }, nil,
    'by place = farms in the fields, cabins in the woods, petrol stations along the highway, '
        .. 'towns with quarters and landmarks: the lists in shared/buildings.lua, or your own in Config.Buildings. game = as the game has it')
add('streets', 'choice', { 'own', 'game' }, nil,
    'own = streets of ours: they bend, with cycle paths, pavements, greens and roundabouts, laid as models; '
        .. 'what they look like is in shared/streets.lua, or your own in Config.Streets. game = the street tiles of the game')
add('traders', 'choice', { 'everywhere', 'own biome' }, nil,
    'everywhere = all five traders in every biome. own biome = as the game has it, one kind of trader for each biome. '
        .. 'With streets of ours every town and village has one and a city two: traders in shared/streets.lua')

local sorted, show = Own.Sorted, Own.Show

-- nil when the value fits, else what it should have been
local function wrong(o, v)
    if o.kind == 'number' then
        if type(v) == 'number' and v >= o.low and v <= o.high and (not o.whole or v == math.floor(v)) then return nil end
        return (o.whole and 'a whole number' or 'a number') .. ' from ' .. o.low .. ' to ' .. o.high
    elseif o.kind == 'yes' then
        return type(v) ~= 'boolean' and 'true or false' or nil
    elseif o.kind == 'choice' then
        for _, c in ipairs(o.choices) do if c == v then return nil end end
        return "'" .. table.concat(o.choices, "' or '") .. "'"
    elseif o.kind == 'names' then
        local fits = type(v) == 'table'
        if fits then
            for k, name in pairs(v) do
                local known = false
                for _, c in ipairs(o.choices) do if c == name then known = true end end
                if type(k) ~= 'number' or not known then fits = false end
            end
        end
        return not fits and 'a list out of ' .. table.concat(o.choices, ', ') or nil
    end
    local many = type(v) == 'table' and #v or -1
    if many < 0 or many > o.most then return 'a list of ' .. o.most .. ' at most' end
    for k, item in pairs(v) do
        if type(k) ~= 'number' or type(item) ~= 'table' then return 'a list of tables' end
        for name, value in pairs(item) do
            local field
            for _, f in ipairs(o.fields) do if f.path == name then field = f end end
            if not field then return "a list of tables without '" .. tostring(name) .. "'" end
            local why = wrong(field, value)
            if why then return 'a list with for ' .. name .. ' ' .. why end
        end
    end
    return nil
end

local known, groups = {}, {}
for _, o in ipairs(Options) do
    known[o.path] = o
    local at = o.path:find('.', 1, true)
    while at do groups[o.path:sub(1, at - 1)] = true; at = o.path:find('.', at + 1, true) end
end

-- Lays changes over a preset. What does not fit is told and left out: the value that was there stays. from: where they
-- come from, at: what comes before their names there.
function LayOver(under, over, from, say, at, path)
    at = at or ''
    if type(over) ~= 'table' then say(from .. (path and at .. path or at ~= '' and at:gsub('%.$', '')
                or 'it') .. ' must be a table, not ' .. show(over) .. ': left as it was') return under end
    local t = {}
    for k, v in pairs(under or {}) do t[k] = v end
    for _, k in ipairs(sorted(over)) do
        local v, p = over[k], (path and path .. '.' or '') .. tostring(k)
        if known[p] then
            local why = wrong(known[p], v)
            if why then say(from .. at .. p .. ' must be ' .. why .. ', not ' .. show(v) .. ': it stays '
                    .. (type(t[k]) == 'table' and 'as it was' or show(t[k]))) else t[k] = v end
        elseif groups[p] then
            t[k] = LayOver(t[k], v, from, say, at, p)
        else
            say(from .. 'there is no setting ' .. at .. p .. ' (all there are: SETTINGS.md)')
        end
    end
    return t
end

local LETTERS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local function base64(text)
    local out, bits, have = {}, 0, 0
    text = text:gsub('%s', ''):gsub('-', '+'):gsub('_', '/'):gsub('=+$', '')
    for i = 1, #text do
        local at = LETTERS:find(text:sub(i, i), 1, true)
        if not at then return nil end
        bits, have = bits * 64 + at - 1, have + 6
        if have >= 8 then
            have = have - 8
            local byte = math.floor(bits / 2 ^ have)
            out[#out + 1] = string.char(byte); bits = bits - byte * 2 ^ have
        end
    end
    return table.concat(out)
end

-- Metres of strip along the edges of a map ('border'), and metres of deadly ground, both from the edge of the world.
function StripWidth(P, size)
    if not (P.edge and P.edge.on and P.edge.place == 'border') then return 0 end
    return math.floor(P.edge.width * math.min(1, size / 8192) / 32 + 0.5) * 32
end
function DeadlyWidth(P, size)
    local strip = StripWidth(P, size)
    if strip > 0 and (P.edge.deadly or 0) > 0 then return math.max(80, math.floor(strip * P.edge.deadly / 32 + 0.5) * 32) end
    return P.rim.chunks * 16
end

-- Maps that are resources of their own: world_map 'map.lua' in their resource.lua (docs/MAKE_A_MAP.md). A file that
-- returns a table is one map, with the name of its resource; one that fills Presets, as those in presets/ do, brings
-- each of them by its own name.
local brought           -- the names of those maps, in the order their resources start
local function bring(say)
    if brought then return brought end
    brought = {}
    for _, m in ipairs(GetProvided and GetProvided('world_map') or {}) do
        local maps = m.data.Presets or { [m.resource] = m.data }
        for _, name in ipairs(sorted(maps)) do
            local map = maps[name]
            if type(map) ~= 'table' then
                say(m.resource .. ', ' .. m.file .. ': the map ' .. show(name) .. ' must be a table, not ' .. show(map) .. ': left out')
            else
                if Presets[name] then say('the map ' .. show(name) .. ' of ' .. m.resource .. ' is used in place of the one that was there') end
                local d = map.drawing
                for _, k in ipairs{ 'height', 'water', 'trees' } do      -- its pictures lie in that resource
                    if type(d) == 'table' and type(d[k]) == 'string' and d[k]:sub(1, 1) ~= '@' then d[k] = '@' .. m.resource .. '/' .. d[k] end
                end
                Presets[name] = map
                brought[#brought + 1] = name
            end
        end
    end
    return brought
end

-- A preset may say base = 'another preset': what it does not say itself is as that one has it, setting by setting. Only
-- a drawing is never mixed with another: it is one map.
local function whole(name, say, seen)
    local p = Presets[name]
    if p.base == nil then return p end
    seen = seen or {}
    seen[name] = true
    if not Presets[p.base] or seen[p.base] then
        say("preset '" .. name .. "': base " .. show(p.base) .. (Presets[p.base] and ' comes back to itself' or ' is no preset') .. ': left out')
        return p
    end
    local under, own = {}, {}
    for k, v in pairs(whole(p.base, say, seen)) do under[k] = v end
    for k, v in pairs(p) do if known[k] or groups[k] then own[k] = v elseif k ~= 'base' then under[k] = v end end
    return LayOver(under, own, "preset '" .. name .. "': ", say)
end

-- Names from before 0.15.0, as launcher 0.6.36 still sends them: the time and the harm in the deadly chunks are rim.*
-- now. They count under their new name without a word; edge.swim is gone (the rim is the outer chunks, not the coast).
local MOVED = { harm = true, recover = true, seconds = true, warn = true, swim = false }
local function moved(t)
    if type(t) ~= 'table' or type(t.edge) ~= 'table' or (t.rim ~= nil and type(t.rim) ~= 'table') then return t end
    local out, edge, rim = {}, {}, {}
    for k, v in pairs(t) do out[k] = v end
    for k, v in pairs(t.rim or {}) do rim[k] = v end
    for k, v in pairs(t.edge) do
        if MOVED[k] == nil then edge[k] = v elseif MOVED[k] and rim[k] == nil then rim[k] = v end
    end
    out.edge, out.rim = edge, (t.rim or next(rim)) and rim or nil
    return out
end

-- The settings that count: the preset, then Config.Change, then the line from day8.cfg.
function WorldSettings(say)
    local name, over, chosen = Config.Preset, nil, false
    local own = bring(say)
    local text = Config.Settings or ''
    if text ~= '' then
        local from = 'day8.cfg, d8-world.Settings'
        if text:sub(1, 1) ~= '{' then text = base64(text) end
        local good, got = pcall(function() return json.decode(text) end)
        if not text or not good or type(got) ~= 'table' then
            say(from .. ' cannot be read (it is JSON in base64): the preset ' .. show(name) .. ' is used as it is')
        else
            for _, k in ipairs(sorted(got)) do if k ~= 'preset' and k ~= 'change' then
                    say(from .. ': there is no ' .. tostring(k) .. ' (only preset and change): left out') end end
            if got.preset ~= nil then
                -- Launcher 0.6.36 says vanilla for every start that is not one of its own, also for that of a map
                -- resource: a map that was started goes before it.
                if type(got.preset) == 'string' and Presets[got.preset] then
                    if got.preset ~= 'vanilla' or not own[1] then name, chosen = got.preset, true end
                else say(from .. ': there is no preset ' .. show(got.preset) .. ': ' .. show(name) .. ' is used') end
            end
            over = got.change
        end
    end
    -- A world that is there keeps the map it was made with, whatever Preset or the launcher says now: Preset is for a new
    -- world, and the launcher writes no Settings line when it plays a world. So its rim goes by that map.
    local ok, made = pcall(function() return type(GetWorldFile) == 'function' and MadeHere() end)
    local there = ok and made ~= false           -- a script of the server: the world is there already
    if ok and type(made) == 'table' and type(made.preset) == 'string' then
        if Presets[made.preset] then name, chosen = made.preset, true
        else say('this world was made with the map ' .. show(made.preset) .. ', which is not there now (is its resource started?): '
                .. 'its rim goes by the map a new world would get') end
    end
    -- Who starts the resource of a map wants that map. With more than one of them Preset says which, else it is the first.
    -- While a world is made, one line says which map is made when another one could have been. Not at Play: then launcher
    -- 0.6.36 starts every resource in its folder, and the world note says which map it is.
    local mine = false
    for _, n in ipairs(own) do if n == name then chosen, mine = true, true end end
    local started = {}
    for i, n in ipairs(own) do started[i] = show(n) end
    started = table.concat(started, ', ')
    if own[1] and not chosen then
        name = own[1]
        if own[2] and not there then say(#own .. ' maps are started (' .. started .. '): ' .. show(name) .. ' is used, the one that started first. '
                .. 'For another one switch the others off (in the launcher: their cards), or name it in day8.cfg: d8-world.Preset') end
    elseif own[1] and not mine and not there then
        say((own[2] and 'the maps ' .. started .. ' are' or 'the map ' .. started .. ' is') .. ' started as well, but '
            .. show(name) .. ' is made: the launcher chose it')
    end
    if not Presets[name] then say('config.lua: there is no Preset ' .. show(name) .. ": 'heartland' is used. There are: "
            .. table.concat(sorted(Presets), ', ')); name = 'heartland' end
    local preset = whole(name, say)
    local settings = LayOver(preset, moved(Config.Change or {}), 'config.lua: ', say, 'Change.')
    if over ~= nil then settings = LayOver(settings, moved(over), 'day8.cfg, d8-world.Settings: ', say) end
    for _, group in ipairs{ 'biomes', 'land' } do
        local any, all = false, settings[group]
        for _, o in ipairs(Options) do
            local key = o.path:match('^' .. group .. '%.(.+)$')
            if key and (not all or all[key] ~= 0) then any = true end     -- what is not said is the game's own, and more than 0
        end
        if not any then say(group .. ': at least one must be more than 0: left as the preset has it') settings[group] = preset[group] end
    end
    for kind, t in pairs(settings.towns and settings.towns.tiles or {}) do
        if (t.least or 1) > (t.most or 100) then say('towns.tiles.' .. kind .. ': least is more than most: both are ' .. t.most) t.least = t.most end
    end
    if settings.edge and settings.edge.on and settings.edge.place ~= 'border'
        and not (settings.island and settings.island.on) then
            say('edge: it needs an island (island.on): there is no edge') settings.edge = LayOver(settings.edge, { on = false }, '', say, '', 'edge') end
    return settings, name
end

--- What d8-world noted in a world it made: { version, preset, size, towns = { { name, x, z } }, done }. Without done the
-- making of it was cut off. A world from before 0.15.0 has no such note: then a table with nothing in it. nil in a world
-- that was made without d8-world. Only for scripts of the server.
local made
function MadeHere()
    if made == nil then
        made = GetWorldFile('d8world')
        local asked = not made and GetWorldFile('world')
        made = made or asked and type(asked.settings) == 'table' and asked.settings.rim and {} or false
    end
    return made or nil
end
