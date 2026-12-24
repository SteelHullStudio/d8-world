-- How far players can go. The server keeps the time and does the harm; a player's game only shows it.
--   the strip (danger above 0): time runs. When it is up, every second does harm.
--   too far   (danger 1):       harm at once.
--   the green:                  the time comes back.
local edge = WorldSettings(print).edge
if not (edge and edge.on) then return end

local used = {}         -- seconds in the strip, by Steam id: leaving the server does not give them back
local shown = {}        -- what a player was told last, by source
local page = {}         -- players whose game shows it itself

local function tell(source, state, left)
    if shown[source] == state then return end
    local before = shown[source]
    shown[source] = state
    if not edge.warn or (state == 'safe' and not before) then return end
    if page[source] then TriggerClientEvent('d8-world:edge', source, state, left, edge.seconds) return end
    if state ~= 'safe' then Notify(source, (Config.Texts[state]:gsub('{seconds}', tostring(math.ceil(left)))), { type = 'error', seconds = 8 }) end
end

local function look(source)
    local ped = GetPlayerPed(source)
    local at = ped and GetEntityCoords(ped)
    local id = at and GetPlayerSteamId(source)
    if not id then return end
    local danger, time = GetWorldDanger(at.x, at.z), used[id] or 0
    if danger <= 0 then
        time = time - edge.recover
        used[id] = time > 0 and time or nil
        tell(source, 'safe', 0)
        return
    end
    if danger < 1 and time < edge.seconds then
        used[id] = time + 1
        tell(source, 'strip', edge.seconds - time)
        return
    end
    used[id] = edge.seconds
    tell(source, danger < 1 and 'late' or 'far', 0)
    if edge.harm > 0 and not IsPlayerDowned(source) then DamagePlayer(source, edge.harm) end
end

CreateThread(function()
    while true do
        Wait(1000)
        for _, source in ipairs(GetPlayers()) do look(source) end
    end
end)

RegisterNetEvent('d8-world:ready', function()
    page[source] = true
    shown[source] = nil         -- so it is told again, now to the page
end)

local function again(player)    -- a new life starts with all the time
    used[GetPlayerSteamId(player.source) or ''] = nil
    shown[player.source] = shown[player.source] and 'died'
end
AddEventHandler('playerRespawned', again)
AddEventHandler('playerDropped', function(player) shown[player.source], page[player.source] = nil, nil end)
