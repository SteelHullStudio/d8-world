-- What the deadly rim does to players. The server keeps the time and does the harm; a player's game only shows it. Where the rim
-- is, rim.lua knows.
--   near:   the last chunks before the rim: a warning, nothing else.
--   deadly: the time runs. late: it is up, and every second does harm.
--   safe:   the time comes back, near the rim as well.
local rim = WorldSettings(print).rim
if not (rim and rim.on) then return end

local used = {}         -- seconds in the rim, by Steam id: leaving the server does not give them back
local over = {}         -- seconds since the time was up
local shown = {}        -- what a player was told last, by source
local page = {}         -- players whose game shows it itself

local function tell(source, state, left)
    if shown[source] == state then return end
    local before = shown[source]
    shown[source] = state
    if not rim.warn or (state == 'safe' and not before) then return end
    if page[source] then TriggerClientEvent('d8-world:edge', source, state, left, rim.seconds) return end
    if state ~= 'safe' then Notify(source, (Config.Texts[state]:gsub('{seconds}', tostring(math.ceil(left)))), { type = 'error', seconds = 8 }) end
end

local function look(source)
    local player = GetPlayer(source)
    local at = player and player.position       -- nil while somebody is still coming in
    local id = at and GetPlayerSteamId(source)
    if not id then return end
    local time = used[id] or 0
    if HowDeadly(at.x, at.z) <= 0 then
        time = time - rim.recover
        used[id] = time > 0 and time or nil
        over[id] = nil
        local far = ToRim(at.x, at.z)
        tell(source, far and far < rim.warning * 16 and 'near' or 'safe', 0)
        return
    end
    if time < rim.seconds then
        used[id] = time + 1
        tell(source, 'deadly', rim.seconds - time)
        return
    end
    used[id] = rim.seconds
    tell(source, 'late', 0)
    over[id] = (over[id] or 0) + 1
    if rim.harm > 0 and not IsPlayerDowned(source) then
        local rise = rim.rise or 0      -- more harm further out, and more the longer it takes
        DamagePlayer(source, math.floor(rim.harm * (1 + rise * HowDeadly(at.x, at.z)) * (1 + rise * (over[id] - 1) / 40) + 0.5))
    end
end

CreateThread(function()
    local told
    while true do
        Wait(1000)
        for _, source in ipairs(GetPlayers()) do
            local ok, why = pcall(look, source)     -- one player's trouble does not switch the rim off for everybody
            if not ok and not told then told = true print('^1the rim: ' .. tostring(why)) end
        end
    end
end)

RegisterNetEvent('d8-world:ready', function()
    page[source] = true
    shown[source] = nil         -- so it is told again, now to the page
end)

local function again(player)    -- a new life starts with all the time
    used[GetPlayerSteamId(player.source) or ''] = nil
    over[GetPlayerSteamId(player.source) or ''] = nil
    shown[player.source] = shown[player.source] and 'died'
end
AddEventHandler('playerRespawned', again)
AddEventHandler('playerDropped', function(player) shown[player.source], page[player.source] = nil, nil end)
