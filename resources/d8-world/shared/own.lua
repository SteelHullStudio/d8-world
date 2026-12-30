-- What the owner of a server wants otherwise: config.lua. Every part of d8-world has its own numbers at the top of its
-- own file; those of config.lua are laid over them here, field by field. What does not fit is told in one line and left
-- out, so a typing error never costs a world or a road.
Own = {}

-- All there is in config.lua. 'part': a table, or false to switch it off.
local KNOWN = {
    Preset = 'text', Names = 'table', Change = 'table', Settings = 'text', Buildings = 'table', Quarters = 'table',
    Streets = 'table', City = 'part', Rounds = 'part', Wrecks = 'part',
    Roadworks = 'part', Signs = 'part', Roads = 'yes', Bridges = 'part', Lamps = 'part', Wear = 'part', Roadside = 'part',
    Beach = 'part', Sizes = 'table', Texts = 'table', Details = 'yes',
}
local WORDS = { number = 'a number', string = 'a text', boolean = 'true or false', table = 'a table' }

-- The world scripts and those of the server tell what is wrong; the content scripts read the same settings and keep quiet.
local loud = AddWorldStep or CreateThread
function Own.Say(text) if loud then print(text) end end
--- For who makes a map: only in the log with Details = true in config.lua.
function Own.Detail(text) if type(Config) == 'table' and Config.Details == true then Own.Say(text) end end

function Own.Sorted(t)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    return keys
end
function Own.Show(v) return type(v) == 'table' and 'a table' or type(v) == 'string' and "'" .. v .. "'" or tostring(v) end

local function has(list, name) for _, n in ipairs(list) do if n == name then return true end end return false end

-- What the things in a list look like, from the lists that are there: which kinds of value, and in its tables the same
-- for every place or name.
local function looks(lists)
    local s = { kinds = {}, tables = 0, parts = {}, inner = {} }
    for _, list in ipairs(lists) do for _, v in ipairs(list) do
        s.kinds[type(v)] = true
        if type(v) == 'table' then
            s.tables = s.tables + 1
            for k, x in pairs(v) do
                local p = s.parts[k] or { kinds = {}, n = 0, lists = {} }
                s.parts[k], p.n, p.kinds[type(x)] = p, p.n + 1, true
                if type(x) == 'table' then p.lists[#p.lists + 1] = x end
            end
        end
    end end
    return s
end
local function oneof(kinds) local t = {} for _, k in ipairs(Own.Sorted(kinds)) do t[#t + 1] = WORDS[k] or k end return table.concat(t, ' or ') end
-- The first thing in the list v that does not look like those in the lists that are there, or nil. least, most: of the
-- numbers in it. off: names in it that may be false.
local function odd(lists, v, least, most, off, each)
    local s = looks(lists)
    local function number(x, where, name)
        if type(x) ~= 'number' then return end
        local limits = each and each[name]
        local a, b = limits and limits[1] or least or -1e6, limits and limits[2] or most or 1e6
        if x ~= x or x < a or x > b then return where .. ' must be a number from ' .. a .. ' to ' .. b .. ', not ' .. tostring(x) end
    end
    for i, x in ipairs(v) do
        local where = 'number ' .. i .. ' in it'
        if not s.kinds[type(x)] then return where .. ' must be ' .. oneof(s.kinds) .. ', not ' .. Own.Show(x) end
        local no = number(x, where)
        if no then return no end
        for _, k in ipairs(type(x) == 'table' and Own.Sorted(s.parts) or {}) do
            local p, y, at = s.parts[k], x[k], where .. (type(k) == 'number' and ', place ' .. k .. ' of it,' or ', ' .. k .. ' of it,')
            if y == false and off and off[k] then
            elseif y == nil then
                if p.n == s.tables and (type(k) == 'number' or s.tables > 2 and not p.kinds.boolean) then
                    return where .. ' must have ' .. (type(k) == 'number' and oneof(p.kinds) .. ' at place ' .. k or k) end
            elseif not p.kinds[type(y)] then return at .. ' must be ' .. oneof(p.kinds) .. ', not ' .. Own.Show(y)
            else
                no = number(y, at, k)
                    or type(y) == 'table' and p.lists[1] and p.lists[1][1] ~= nil and odd(p.lists, y, least, most, nil, each)
                if no then return no end
            end
        end
    end
end

-- What how says of a setting: by its whole name, or with a * for the second part of it ('kinds.*.corner').
local function said(t, name)
    if not t then return nil end
    local v = t[name]
    if v == nil then v = t[(name:gsub('^([^.]+)%.[^.]+', '%1.*', 1))] end
    return v
end

-- What is wrong with v in the place of d, or nil. gone: false may stand there. others: more of the same kind as d, to
-- compare a list with. how: see Own.Over.
local function wrong(d, v, name, how, gone, others)
    local least, most, none = said(how.least, name), said(how.most, name), said(how.none, name)
    local off = gone or said(how.off, name)
    if v == false and (type(d) == 'boolean' or off) then return nil end
    if type(v) == 'string' and said(how.text, name) then return v == '' and 'a name' or nil end
    if type(d) == 'number' and type(v) == 'number' then
        if v == 0 and none then return nil end
        if v ~= v or v < (least or d < 0 and -1e6 or 0) then return 'a number from ' .. (least or 0) .. (none and ', or 0 for none' or '') end
        if v > (most or 1e6) then return 'a number up to ' .. (most or 1e6) end
        return nil
    end
    if type(v) ~= type(d) then
        return (type(d) == 'number' and least and 'a number from ' .. least or WORDS[type(d)]) .. (none and ', or 0 for none'
            or off and type(d) ~= 'boolean' and ', or false for none' or '')
    end
    if type(d) == 'table' and d[1] ~= nil then
        local all, low = type(d[1]) == 'number', 0
        for _, x in ipairs(d) do if type(x) ~= 'number' then all = false elseif x < low then low = x end end
        if all and low == 0 then least = least or 0 end          -- none less than 0 in it: there may be none in yours either
        if all and not said(how.any, name) and #v < #d then return 'a list of ' .. #d .. ' numbers' end
        if v[1] == nil and not said(how.empty, name) then return 'a list with something in it' .. (off and ', or false for none' or '') end
        -- a list in which every place has its own meaning, such as { 2, 20, 45, 'gravel' }
        local kinds = {}
        for _, x in ipairs(d) do kinds[type(x)] = true end
        for i, x in ipairs(kinds.number and kinds.string and d or {}) do
            if type(v[i]) ~= type(x) then return 'like the list it replaces: it must have ' .. WORDS[type(x)] .. ' at place ' .. i end
        end
        local lists = { d }
        for _, o in ipairs(others or {}) do if type(o) == 'table' then lists[#lists + 1] = o end end
        -- what has a name in it: { 'tree', every = 11 }
        for _, k in ipairs(Own.Sorted(v)) do
            local like, x, limits = nil, v[k], how.each and how.each[k]
            for _, o in ipairs(lists) do if like == nil then like = o[k] end end
            if type(k) == 'string' and like ~= nil then
                if type(x) ~= type(like) then return 'like the list it replaces: ' .. k .. ' in it must be ' .. WORDS[type(like)] end
                if limits and (x ~= x or x < limits[1] or x > limits[2]) then
                    return 'like the list it replaces: ' .. k .. ' in it must be a number from ' .. limits[1] .. ' to ' .. limits[2] end
            end
        end
        local no = odd(lists, v, least, most, said(how.within, name), how.each)
        if no then return 'like the list it replaces: ' .. no end
    end
end

-- A setting as it was before something switched it off, by its whole name.
local function before(how, name)
    local t = how.base
    for k in name:gmatch('[^.]+') do t = type(t) == 'table' and t[k] or nil end
    return t
end

-- The table over laid on the table under, as a new table. from: where over comes from, path: its name there, name: the
-- same without the part it is in. beside: the other tables of the same kind (kinds of street, courts), when this is one
-- of them; fields: all that one of those can have in it.
local function lay(under, over, from, path, name, how, beside, fields)
    local t = {}
    for k, v in pairs(under) do t[k] = v end
    local new, gone = said(how.open, name), said(how.off, name ~= '' and name .. '.?' or '?')
    for _, k in ipairs(Own.Sorted(over)) do
        local d, v, others = under[k], over[k], {}
        local at, own = path .. '.' .. tostring(k), (name ~= '' and name .. '.' or '') .. tostring(k)
        -- a preset has switched it off and config.lua says how it should be: on again
        if d == false and v then d = before(how, own) or d end
        for _, o in ipairs(beside or {}) do if o[k] ~= nil and o[k] ~= d then others[#others + 1] = o[k] end end
        if new then for _, o in ipairs(Own.Sorted(under)) do if o ~= k and under[o] ~= false then others[#others + 1] = under[o] end end end
        local like = d
        if not d then for _, o in ipairs(others) do if like == nil or type(o) == type(v) then like = o if type(o) == type(v) then break end end end end
        if d == nil and not new and not (fields and has(fields, k)) then
            Own.Say(from .. 'there is no setting ' .. at .. '. ' .. path .. (fields and ' can have: ' or ' has: ') .. table.concat(fields or Own.Sorted(under), ', '))
        elseif like == nil then
            t[k] = v
        else
            local why = wrong(like, v, own, how, gone, others)
            -- a new one needs at least what all the others have, unless there is one called default for what it does not say
            if not why and d == nil and type(new) == 'table' and v and under.default == nil then
                for f in pairs(like) do
                    local all = type(like[f]) ~= 'boolean'
                    for _, o in ipairs(others) do if o[f] == nil then all = false end end
                    if all and v[f] == nil then why = 'a table with ' .. f .. ' in it' end
                end
            end
            if why then
                Own.Say(from .. at .. ' must be ' .. why .. (type(v) == 'table' and '' or ', not ' .. Own.Show(v)) .. (d == nil
                        and ': it is left out' or ': it stays ' .. (type(d) == 'table' and 'as it was' or Own.Show(d))))
            elseif type(v) == 'table' and v[1] == nil and like[1] == nil then
                t[k] = lay(d or {}, v, from, at, own, how, type(new) == 'table' and others or nil, type(new) == 'table' and new or nil)
            else
                t[k] = v
            end
        end
    end
    return t
end

--- The settings of one part with those of the owner over them, field by field; a list is replaced as a whole. Enabled
-- in it is false when it is switched off: name = false in config.lua, or Enabled = false in the table there. over: from
-- somewhere else than config.lua, for instance from a preset; from: what the messages call that.
-- Each of these goes by the name of the setting ('Jam.Every'), or with a * for the second part of it ('kinds.*.corner'):
--   how.least, how.most   the least and the most a number may be, also those in a list; what is not in there may not be
--                         less than 0, unless the one it replaces is
--   how.none              true for a number that may be 0 as well, although it has a least
--   how.any               true for a list of numbers that may have any length
--   how.empty             true for a list that may be empty
--   how.off               what may be false: the name of a setting, or 'ends.?' for all there is in that table
--   how.within            for a list of tables: the names in one of them that may be false
--   how.each              for what has a name in a list: { every = { the least, the most } }
--   how.text              true for a table that may be a name as well
--   how.base              the rules themselves, for what a preset has switched off and config.lua wants back
--   how.open              tables that may get names of the owner's own: true, or the list of what such a one can have in it
function Own.Over(name, C, how, over, from)
    if over == nil and type(Config) == 'table' then over = Config[name] end
    if C.Enabled == nil then C.Enabled = true end
    if type(over) == 'table' then C = lay(C, over, from or 'config.lua: ', name, '', how or {}) end
    if over == false then C.Enabled = false end
    return C
end

--- Puts a block of the game down in the step 'ground'. One that cannot stand, such as a name the game does not have, is
-- told once and left out: it never stops a world. at: the setting it comes from.
local told = {}
function Own.Block(w, o, at)
    local good, why = pcall(w.block, w, o)
    if good then return true end
    if not told[o.name] then
        told[o.name], why = true, tostring(why)
        Own.Say(at .. ': ' .. (why:match('block: (.*)$') or why) .. '. It is left out')
    end
    return false
end

--- Is there something of that name in the list? When not, it is told: at is where the name was found ('City.way'), what
-- is what it should be the name of.
function Own.Known(list, name, at, what)
    if name == nil or name == false or type(list) == 'table' and list[name] then return true end
    Own.Say(('config.lua: %s: there is no %s %s. There are: %s'):format(at, what, Own.Show(name), table.concat(Own.Sorted(type(list) == 'table' and list or {}), ', ')))
    return false
end

--- The towns or stations of a drawn map ({ name, x, z }) with the names the owner gave them: Names in config.lua, {
-- ['the name on the map'] = 'yours' }.
function Own.Named(list)
    local names, out = type(Config) == 'table' and Config.Names or {}, {}
    for i, p in ipairs(list or {}) do
        local own = p.name and names[p.name]
        if type(own) == 'string' and own ~= '' then
            local t = {}
            for k, v in pairs(p) do t[k] = v end
            t.name, p = own, t
        end
        out[i] = p
    end
    return out
end

--- Tells what is wrong in Names for a map with these towns and stations, and which names the signs cannot show.
function Own.CheckNames(map, towns, stations)
    local names, there, all = type(Config) == 'table' and Config.Names or {}, {}, {}
    for _, list in ipairs{ towns or {}, stations or {} } do for _, p in ipairs(list) do
            if p.name and not there[p.name] then there[p.name] = true all[#all + 1] = p.name end end end
    for _, k in ipairs(Signs and Signs.Letters and all or {}) do
        local name = type(names[k]) == 'string' and names[k] or k
        if not select(2, Signs.Letters(name)) then
            Own.Say('the signs cannot show all of ' .. Own.Show(name) .. ": they have A to Z, digits, a space and - . ' &") end
    end
    if next(names) == nil then return end
    if not all[1] then return Own.Say("config.lua: Names: the towns of '" .. tostring(map) .. "' have no names. Only a drawn map has them") end
    for _, k in ipairs(Own.Sorted(names)) do
        if not there[k] then Own.Say('config.lua: Names: there is no ' .. Own.Show(k) .. " on the map '" .. tostring(map) .. "'. It has: " .. table.concat(all, ', '))
        elseif type(names[k]) ~= 'string' or names[k] == '' then Own.Say('config.lua: Names.' .. k .. ' must be a text, not ' .. Own.Show(names[k])) end
    end
end

-- Names that config.lua has and nobody asks for, and the wrong kind of thing for one.
local KIND = { text = 'string', table = 'table', part = 'table', yes = 'boolean' }
for _, k in ipairs(type(Config) == 'table' and Own.Sorted(Config) or {}) do
    local kind, v = KNOWN[k], Config[k]
    if not kind then Own.Say('config.lua: there is no setting ' .. tostring(k) .. ': it is left out')
    elseif type(v) ~= KIND[kind] and not (kind == 'part' and v == false) then
        Own.Say('config.lua: ' .. k .. ' must be ' .. WORDS[KIND[kind]] .. (kind == 'part' and ', or false for none'
                or '') .. ', not ' .. Own.Show(v) .. ': it is as if it was not there')
        Config[k] = nil
    end
end
