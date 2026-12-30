-- Bridge between the panel (mri_Qadmin iframe) and the server, plus the tools that run in the world.
local place = require 'mri.client.place'
local texts = require 'mri.client.texts'

local PLUGIN_ID <const> = 'vehiclesales'

local function ask(name, ...)
    return lib.callback.await('mri_vehiclesales:server:' .. name, false, ...) or { ok = false, error = 'timeout' }
end

RegisterNUICallback('panelData', function(_, cb)
    local result = ask('panel')
    local locale = GetConvar('ox:locale', 'pt-br'):lower()
    result.texts = lib.loadJson(('mri.locales.%s'):format(locale == 'pt-br' and 'pt-br' or 'en')).ui
    cb(result)
end)

for nui, name in pairs({ panelSave = 'saveSettings', panelSaveLot = 'saveLot', panelDeleteLot = 'deleteLot', panelReturn = 'returnListing' }) do
    RegisterNUICallback(nui, function(data, cb) cb(ask(name, data)) end)
end

local STEPS <const> = { sell = false, delivery = false, spots = true }

-- Closes the panel, marks each requested part in order and opens the panel again with the result.
RegisterNUICallback('panelPlace', function(data, cb)
    if place.active or not ask('allowed').ok then return cb({ ok = false }) end
    pcall(function() exports.mri_Qadmin:ClosePlugin() end)
    CreateThread(function()
        local result = { ok = true }
        for i = 1, #data.parts do
            local part = data.parts[i]
            if STEPS[part] ~= nil then
                result[part] = place.run(texts['place_' .. part], STEPS[part], data.existing or {})
                if not result[part] then
                    result = { ok = false, cancelled = true }
                    break
                end
                if not STEPS[part] then result[part] = result[part][1] end
                Wait(300)
            end
        end
        pcall(function() exports.mri_Qadmin:OpenPlugin(PLUGIN_ID) end)
        cb(result)
    end)
end)

RegisterNUICallback('panelGoTo', function(data, cb)
    local x, y, z = tonumber(data.x), tonumber(data.y), tonumber(data.z)
    if not x or not y or not z or not ask('allowed').ok then return cb({ ok = false }) end
    cb({ ok = true })
    pcall(function() exports.mri_Qadmin:ClosePlugin() end)
    DoScreenFadeOut(300)
    while not IsScreenFadedOut() do Wait(0) end
    local entity = cache.vehicle and cache.seat == -1 and cache.vehicle or cache.ped
    FreezeEntityPosition(entity, true)
    SetEntityCoords(entity, x + 0.0, y + 0.0, z + 0.0, false, false, false, false)
    NewLoadSceneStartSphere(x + 0.0, y + 0.0, z + 0.0, 80.0, 0)
    local deadline = GetGameTimer() + 8000
    repeat
        RequestCollisionAtCoord(x + 0.0, y + 0.0, z + 0.0)
        Wait(0)
    until (IsNewLoadSceneLoaded() and HasCollisionLoadedAroundEntity(entity)) or GetGameTimer() > deadline
    NewLoadSceneStop()
    FreezeEntityPosition(entity, false)
    DoScreenFadeIn(300)
end)

AddEventHandler('onResourceStop', function(name)
    if name == cache.resource then place.stop() end
end)
