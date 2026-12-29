-- Shows the warning at the rim of the world and how long you can stay. The server decides; this only passes it to the page.
RegisterNetEvent('d8-world:edge', function(state, left, seconds, text, title)
    SendNUIMessage({ type = 'edge', state = state, left = left, seconds = seconds, text = text, title = title })
end)

RegisterNUICallback('ready', function(_, cb)
    TriggerServerEvent('d8-world:ready')
    cb({ ok = true })
end)
