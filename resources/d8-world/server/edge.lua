-- What the deadly rim does to players. The server keeps the time and does the harm; a player's game only shows it. Where the rim
-- is, rim.lua knows.
--   near:   the last chunks before the rim: a warning, nothing else.
--   deadly: the time runs. late: it is up, and every second does harm.
--   safe:   the time comes back, near the rim as well.
local P, name = WorldSettings(print)
local rim, made = P.rim, MadeHere()
if made and made.version and not made.done then
    print('this world is not finished: making it was cut off, so roads, streets and signs of ours are missing. The log of the '
        .. "start that made it says why ('takes no further part'). Did it take too long? Put  day8_worldStepSeconds 600  in "
        .. 'day8.cfg and make the world again')
end
if made then Own.CheckNames(made.preset or name, made.towns or P.drawing and P.drawing.towns, P.drawing and P.drawing.stations)
elseif P.biomes or P.drawing then print('this world was made without d8-world' .. (rim and rim.on and rim.anywhere
        and ': only the deadly rim is added to it (rim.anywhere)' or ' and stays as it is. For a new one: README.md')) end
if not (rim and rim.on and (made or rim.anywhere)) then return end

local TEXTS = Own.Over('Texts', { title = 'TURN BACK', near = 'The air gets deadly just ahead.',
        deadly = 'Deadly air. You have {seconds} seconds to get out.', late = 'This air is killing you. Get out now.' })

local used = {}         -- seconds in the rim, by Steam id: leaving the server does not give them back
local over = {}         -- seconds since the time was up
local shown = {}        -- what a player was told last, by source
local page = {}         -- players whose game shows it itself

local function tell(source, state, left)
    if shown[source] == state then return end
    local before = shown[source]
    shown[source] = state
    if not rim.warn or (state == 'safe' and not before) then return end
    if page[source] then TriggerClientEvent('d8-world:edge', source, state, left, rim.seconds, TEXTS[state], TEXTS.title) return end
    if state ~= 'safe' then Notify(source, (TEXTS[state]:gsub('{seconds}', tostring(math.ceil(left)))), { type = 'error', seconds = 8 }) end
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
