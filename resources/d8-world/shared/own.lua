-- What the owner of a server wants otherwise: config.lua. Every part of d8-world has its own numbers at the top of its own file; those of config.lua are laid over them
-- here, field by field. What does not fit is told in one line and left out, so a typing error never costs a world or a road.
Own = {}

-- All there is in config.lua. 'part': a table, or false to switch it off.
local KNOWN = {
    Preset = 'text', Names = 'table', Change = 'table', Settings = 'text', Buildings = 'table', Quarters = 'table', Streets = 'table', City = 'part', Rounds = 'part', Wrecks = 'part',
    Roadworks = 'part', Signs = 'part', Roads = 'yes', Bridges = 'part', Lamps = 'part', Wear = 'part', Roadside = 'part', Beach = 'part', Texts = 'table', Details = 'yes',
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

local function numbers(t) for _, v in ipairs(t) do if type(v) ~= 'number' then return false end end return t[1] ~= nil end
local function has(list, name) for _, n in ipairs(list) do if n == name then return true end end return false end

-- What is wrong with v in the place of d, or nil. how: see Own.Over.
local function wrong(d, v, name, how)
    local least = how.least and how.least[name]
    if type(d) == 'number' then
        if type(v) ~= 'number' then return least and 'a number from ' .. least or 'a number' end
        if v == 0 and how.none and how.none[name] then return nil end
        if v < (least or d < 0 and -1e9 or 0) then return 'a number from ' .. (least or 0) .. (how.none and how.none[name] and ', or 0 for none' or '') end
        if how.most and how.most[name] and v > how.most[name] then return 'a number up to ' .. how.most[name] end
        return nil
    end
    local off = how.off == true or how.off and how.off[name]
    if v == false and (type(d) == 'boolean' or off) then return nil end
    if type(v) ~= type(d) then return WORDS[type(d)] .. (off and type(d) ~= 'boolean' and ', or false for none' or '') end
    if type(d) == 'table' and numbers(d) and not (how.any and how.any[name]) and (not numbers(v) or #v < #d) then return 'a list of ' .. #d .. ' numbers' end
end

-- The table over laid on the table under, as a new table. from: where over comes from, path: its name there, name: the same without the part it is in.
local function lay(under, over, from, path, name, how)
    local t = {}
    for k, v in pairs(under) do t[k] = v end
    local new = how.open and how.open[name]             -- names of the owner's own may come here
    local fields = type(new) == 'table' and new         -- and this is all that one of them can have in it
    for _, k in ipairs(Own.Sorted(over)) do
        local d, v = under[k], over[k]
        local at, own = path .. '.' .. tostring(k), (name ~= '' and name .. '.' or '') .. tostring(k)
        if d == nil and not new then
            Own.Say(from .. 'there is no setting ' .. at .. '. ' .. path .. ' has: ' .. table.concat(Own.Sorted(under), ', '))
        elseif new and v == false or new == 'any' and d == nil then
            t[k] = v
        elseif d == nil then
            if type(v) == 'table' then t[k] = v else Own.Say(from .. at .. ' must be a table, or false for none, not ' .. Own.Show(v)) end
        else
            local why = wrong(d, v, own, how)
            if why then
                Own.Say(from .. at .. ' must be ' .. why .. (type(v) == 'table' and '' or ', not ' .. Own.Show(v)) .. ': it stays ' .. (type(d) == 'table' and 'as it was' or Own.Show(d)))
            elseif type(d) == 'table' and type(v) == 'table' and d[1] == nil and v[1] == nil then
                t[k] = lay(d, v, from, at, own, fields and { open = { [own] = 'any' }, off = true } or how)
            else
                t[k] = v
            end
        end
        for _, f in ipairs(fields and type(v) == 'table' and Own.Sorted(v) or {}) do
            if type(f) == 'string' and not has(fields, f) then Own.Say(from .. 'there is no setting ' .. at .. '.' .. f .. '. It can have: ' .. table.concat(fields, ', ')) end
        end
    end
    return t
end

--- The settings of one part with those of the owner over them, field by field; a list is replaced as a whole. Enabled in it is false when it is switched off: name = false in
-- config.lua, or Enabled = false in the table there. over: from somewhere else than config.lua, for instance from a preset; from: what the messages call that.
--   how.least, how.most   the least and the most a number may be, by its name ('Jam.Every'); what is not in there may not be less than 0
--   how.none              true for a number that may be 0 as well, although it has a least
--   how.any               true for a list of numbers that may have any length
--   how.off               what may be false: true for every setting that is no number, or a table with their names
--   how.open              tables that may get names of the owner's own: true, or the list of what such a one can have in it
function Own.Over(name, C, how, over, from)
    if over == nil and type(Config) == 'table' then over = Config[name] end
    if C.Enabled == nil then C.Enabled = true end
    if type(over) == 'table' then C = lay(C, over, from or 'config.lua: ', name, '', how or {}) end
    if over == false then C.Enabled = false end
    return C
end

--- The towns or stations of a drawn map ({ name, x, z }) with the names the owner gave them: Names in config.lua, { ['the name on the map'] = 'yours' }.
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

--- Tells what is wrong in Names for a map with these towns and stations.
function Own.CheckNames(map, towns, stations)
    local names, there, all = type(Config) == 'table' and Config.Names or {}, {}, {}
    if next(names) == nil then return end
    for _, list in ipairs{ towns or {}, stations or {} } do for _, p in ipairs(list) do if p.name and not there[p.name] then there[p.name] = true all[#all + 1] = p.name end end end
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
        Own.Say('config.lua: ' .. k .. ' must be ' .. WORDS[KIND[kind]] .. (kind == 'part' and ', or false for none' or '') .. ', not ' .. Own.Show(v) .. ': it is as if it was not there')
        Config[k] = nil
    end
end
