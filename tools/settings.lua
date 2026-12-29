-- luajit tools/settings.lua resources/d8-world: the list of all settings of a map, for SETTINGS.md (between its two marks).
-- With json behind it: the same list for a program that shows them. Both come from shared/options.lua and presets/.
local root, json = arg[1] or 'resources/d8-world', arg[2] == 'json'
dofile(root .. '/config.default.lua')
for _, f in ipairs{ 'shared/own', 'shared/options', 'presets/heartland', 'presets/green-island', 'presets/greatlake', 'presets/example', 'presets/vanilla' } do dofile(root .. '/' .. f .. '.lua') end

local At
function At(preset, path)
    local v = Presets[preset]
    for k in path:gmatch('[^.]+') do if type(v) ~= 'table' then v = nil break end v = v[k] end
    local base = Presets[preset].base
    if v == nil and base then return At(base, path) end
    return v
end
local function Keys(t) local l = {} for k in pairs(t) do l[#l + 1] = k end table.sort(l, function(a, b) return tostring(a) < tostring(b) end) return l end

if json then
    local function Js(v)
        if v == nil then return 'null' end
        if type(v) == 'string' then return '"' .. v:gsub('[\\"]', '\\%0') .. '"' end
        if type(v) ~= 'table' then return type(v) == 'number' and ('%g'):format(v) or tostring(v) end
        local t = {}
        if v[1] ~= nil or next(v) == nil then for i, x in ipairs(v) do t[i] = Js(x) end return '[' .. table.concat(t, ', ') .. ']' end
        for _, k in ipairs(Keys(v)) do t[#t + 1] = Js(k) .. ': ' .. Js(v[k]) end
        return '{' .. table.concat(t, ', ') .. '}'
    end
    local out = {}
    for _, o in ipairs(Options) do
        local t, d = { '"path": ' .. Js(o.path), '"kind": ' .. Js(o.kind) }, {}
        if o.kind == 'number' then t[#t + 1] = ('"low": %g, "high": %g, "whole": %s'):format(o.low, o.high, tostring(o.whole)) end
        if o.choices then t[#t + 1] = '"choices": ' .. Js(o.choices) end
        if o.fields then t[#t + 1] = '"most": ' .. o.most .. ', "fields": ' .. Js(o.fields) end
        for _, p in ipairs{ 'heartland', 'green-island', 'greatlake', 'example', 'vanilla' } do d[#d + 1] = Js(p) .. ': ' .. Js(At(p, o.path)) end
        t[#t + 1] = '"default": {' .. table.concat(d, ', ') .. '}'
        t[#t + 1] = '"text": ' .. Js(o.text)
        out[#out + 1] = '  {' .. table.concat(t, ', ') .. '}'
    end
    print('[\n' .. table.concat(out, ',\n') .. '\n]')
    return
end

local function Show(v, short)
    if v == nil then return short and '' or 'as the game has it' end
    if type(v) == 'string' then return "'" .. v .. "'" end
    if type(v) ~= 'table' then return type(v) == 'number' and ('%g'):format(v) or tostring(v) end
    local t = {}
    if v[1] ~= nil or next(v) == nil then for i, x in ipairs(v) do t[i] = Show(x) end else
        for _, k in ipairs(Keys(v)) do t[#t + 1] = k .. ' = ' .. Show(v[k]) end end
    return #t == 0 and '{}' or '{ ' .. table.concat(t, ', ') .. ' }'
end
local function Code(v) return v == nil and '' or '`' .. Show(v) .. '`' end
local function May(o)
    if o.kind == 'number' then return ('%g to %g'):format(o.low, o.high) .. (o.whole and '' or ', also a fraction') end
    if o.kind == 'yes' then return '`true`, `false`' end
    if o.kind == 'choice' then local t = {} for i, c in ipairs(o.choices) do t[i] = "`'" .. c .. "'`" end return table.concat(t, ', ') end
    if o.kind == 'names' then return 'a list of kinds of town' end
    local t = {}
    for i, f in ipairs(o.fields) do t[i] = f.path .. (f.kind == 'number' and (' %g to %g'):format(f.low, f.high) or ' true or false') end
    return 'a list, ' .. o.most .. ' at most, of { ' .. table.concat(t, ', ') .. ' }'
end
local GROUPS = {
    { 'Mountains, lakes and rivers', 'mountains', 'lakes', 'rivers', 'coast' },
    { 'An island', 'island' },
    { 'The strip along the edge', 'edge' },
    { 'The deadly rim', 'rim' },
    { 'Which buildings, streets and traders', 'buildings', 'repeats', 'streets', 'traders' },
    { 'What the game makes itself', 'biomes', 'land', 'water', 'borders' },
}
local shown = {}
for _, g in ipairs(GROUPS) do
    print(('\n### %s\n\n| Setting | May be | heartland | green-island | What it does |\n|---|---|---|---|---|'):format(g[1]))
    for n = 2, #g do for _, o in ipairs(Options) do
        if o.path == g[n] or o.path:sub(1, #g[n] + 1) == g[n] .. '.' then
            shown[o.path] = true
            print(('| `%s` | %s | %s | %s | %s |'):format(o.path, May(o), Code(At('heartland', o.path)), Code(At('green-island', o.path)), o.text))
        end
    end end
end
print([[

### Towns

`towns.count.<kind>`, 0 to 100: how many of a kind are tried. What finds no room is left out or gets smaller. `towns.tiles.<kind>.least` and `.most`, 1 to 100: its size in squares of 150 by 150 m, without the farms around it. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets.

| Kind | heartland: how many, size | green-island: how many, size |
|---|---|---|]])
local function Kind(p, k)
    local n, a, b = At(p, 'towns.count.' .. k), At(p, 'towns.tiles.' .. k .. '.least'), At(p, 'towns.tiles.' .. k .. '.most')
    return (n and ('%g'):format(n) or '') .. (a and (', %g to %g'):format(a, b) or '')
end
for _, o in ipairs(Options) do
    local k = o.path:match('^towns%.count%.(.+)$')
    if k then shown[o.path] = true if k ~= 'roadside' then print(('| `%s` | %s | %s |'):format(k, Kind('heartland', k), Kind('green-island', k))) end end
    if o.path:find('^towns%.tiles') then shown[o.path] = true end
end
print('\n| Setting | May be | heartland | green-island | What it does |\n|---|---|---|---|---|')
for _, o in ipairs(Options) do
    if o.path == 'towns.count.roadside' or not shown[o.path] then
        print(('| `%s` | %s | %s | %s | %s |'):format(o.path, May(o), Code(At('heartland', o.path)), Code(At('green-island', o.path)), o.text)) end
end
