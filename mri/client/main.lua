-- Replaces client/main.lua: same server events, with the collect scene and lots edited from the mri_Qadmin panel.
local scene = require 'mri.client.scene'
local texts = require 'mri.client.texts'

local settings ---@type table?
local lot ---@type table? lot the player is at
local rows = {} ---@type table<integer, table> listings by id
local displays = {} ---@type table<integer, { vehicle: integer, slot: integer }>
local current ---@type table? listing on the open contract
local points, zones, blips = {}, {}, {}
local syncing, again = false, false

local function notify(text, kind)
    exports.qbx_core:Notify(text, kind or 'success', 4500)
end

local function openContract(id)
    local row = rows[id]
    if not row or not lot then return notify(locale('error.not_for_sale'), 'error') end
    current = row

    local info = lib.callback.await('qb-occasions:server:getSellerInformation', false, row.seller)
    local seller = info and json.decode(info.charinfo) or {
        firstname = locale('charinfo.firstname'),
        lastname = locale('charinfo.lastname'),
        account = locale('charinfo.account'),
        phone = locale('charinfo.phone'),
    }
    local labels = {}
    for key, name in pairs({
        sellerName = 'seller_name', bankAccount = 'bank_account', phoneNumber = 'phone_number', licensePlate = 'license_plate',
        vehicleModel = 'vehicle_model', descriptionBuy = 'description_buy', vehiclePrice = 'vehicle_price', buy = 'buy', takeBack = 'take_back',
    }) do labels[key] = locale('ui.' .. name) end

    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'buyVehicle',
        design = settings.design,
        labels = labels,
        showTakeBackOption = row.seller == QBX.PlayerData.citizenid,
        bizName = lot.name,
        sellerData = seller,
        vehicleData = { desc = row.description, price = row.price },
        model = row.model,
        plate = row.plate,
    })
end

local function openSellContract()
    local labels = {}
    for key, name in pairs({
        sellerName = 'seller_name', bankAccount = 'bank_account', phoneNumber = 'phone_number', licensePlate = 'license_plate',
        descriptionSell = 'description_sell', descriptionPlaceholder = 'description_placeholder', sellingPrice = 'selling_price',
        pricePlaceholder = 'price_placeholder', tax = 'tax', dealerCut = 'dealer_cut', totalYield = 'total_yield', sell = 'sell',
        priceRequired = 'price_required', priceNotNumber = 'price_not_number',
    }) do labels[key] = locale('ui.' .. name) end
    local charinfo = QBX.PlayerData.charinfo

    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'sellVehicle',
        design = settings.design,
        labels = labels,
        showTakeBackOption = false,
        bizName = lot.name,
        sellerData = { firstname = charinfo.firstname, lastname = charinfo.lastname, account = charinfo.account, phone = charinfo.phone },
        plate = qbx.getVehiclePlate(cache.vehicle),
    })
end

local function removeDisplay(id)
    local display = displays[id]
    displays[id] = nil
    if display and DoesEntityExist(display.vehicle) then
        if settings.useTarget then exports.ox_target:removeLocalEntity(display.vehicle, 'mri_vehiclesales_contract') end
        DeleteEntity(display.vehicle)
    end
end

-- A car somebody left on the spot: the listing waits for it to leave.
local function isSpotTaken(spot)
    local pool = GetGamePool('CVehicle')
    for i = 1, #pool do
        if NetworkGetEntityIsNetworked(pool[i]) and #(GetEntityCoords(pool[i]).xy - vec2(spot.x, spot.y)) < 2.8 then return true end
    end
    return false
end

local function addDisplay(row)
    local spot = lot.spots[row.slot]
    if not spot or isSpotTaken(spot) then return end
    local model = joaat(row.model)
    local loaded, err = pcall(lib.requestModel, model)
    if not loaded then return lib.print.error(err) end
    if not lot or displays[row.id] then return end

    local vehicle = CreateVehicle(model, spot.x, spot.y, spot.z, spot.w, false, false)
    displays[row.id] = { vehicle = vehicle, slot = row.slot }
    SetModelAsNoLongerNeeded(model)
    local ok, propsError = pcall(function() lib.setVehicleProperties(vehicle, json.decode(row.mods)) end)
    if not ok then lib.print.error(propsError) end
    SetVehicleNumberPlateText(vehicle, row.plate)
    SetVehicleOnGroundProperly(vehicle)
    SetEntityInvincible(vehicle, true)
    SetVehicleDoorsLocked(vehicle, 3)
    FreezeEntityPosition(vehicle, true)
    if settings.useTarget then
        exports.ox_target:addLocalEntity(vehicle, {
            {
                name = 'mri_vehiclesales_contract',
                icon = 'fas fa-file-signature',
                label = locale('menu.view_contract'),
                distance = 2.5,
                onSelect = function() openContract(row.id) end,
            },
        })
    end
end

local function fillLot()
    for id, row in pairs(rows) do
        if not lot then return end
        if not displays[id] and row.slot then addDisplay(row) end
    end
end

local function syncOnce()
    local list = lib.callback.await('mri_vehiclesales:server:listings', false) or {}
    if not lot then return end
    table.wipe(rows)
    for i = 1, #list do rows[list[i].id] = list[i] end
    for id, display in pairs(displays) do
        if not rows[id] or rows[id].slot ~= display.slot then removeDisplay(id) end
    end
    fillLot()
end

-- One pass at a time: a change that arrives in the middle runs one more.
local function sync()
    if not lot then return end
    if syncing then
        again = true
        while syncing do Wait(50) end
        return
    end
    syncing = true
    repeat
        again = false
        local ok, err = pcall(syncOnce)
        if not ok then lib.print.error(err) end
    until not again
    syncing = false
end

local function leaveLot()
    lot = nil
    for id in pairs(displays) do removeDisplay(id) end
    table.wipe(rows)
end

local function nearestDisplay()
    local pos = GetEntityCoords(cache.ped)
    local best, bestDistance
    for id, display in pairs(displays) do
        local distance = #(pos - GetEntityCoords(display.vehicle))
        if distance < 3.5 and (not bestDistance or distance < bestDistance) then best, bestDistance = id, distance end
    end
    return best
end

local function watchLot(entered)
    -- spots freed by whoever was parked on them
    CreateThread(function()
        while lot == entered do
            Wait(5000)
            if lot == entered and not syncing then fillLot() end
        end
    end)
    if settings.useTarget then return end
    CreateThread(function()
        local shown = false
        while lot == entered do
            local id = not cache.vehicle and not scene.active and not IsNuiFocused() and nearestDisplay() or nil
            if (id ~= nil) ~= shown then
                shown = id ~= nil
                if shown then lib.showTextUI(locale('menu.view_contract_int')) else lib.hideTextUI() end
            end
            if id and IsControlJustReleased(0, 38) then openContract(id) end
            Wait(id and 0 or 250)
        end
        if shown then lib.hideTextUI() end
    end)
end

local function sellMenu()
    local here = lot
    if not here then return end
    local offer = cache.vehicle and lib.callback.await('mri_vehiclesales:server:buybackOffer', false)
    local price = offer and lib.math.groupdigits(offer, '.')
    local help = texts.sell_back_not_yours
    if offer then help = offer > 0 and texts.sell_back_help:format(price) or texts.sell_back_no_price end
    lib.registerContext({
        id = 'mri_vehiclesales_menu',
        title = here.name,
        options = {
            {
                title = locale('menu.sell_vehicle'),
                description = locale('menu.sell_vehicle_help'),
                icon = 'file-signature',
                onSelect = function()
                    if not cache.vehicle then return notify(locale('error.not_in_veh'), 'error') end
                    local owned, balance = lib.callback.await('qbx_vehiclesales:server:checkVehicleOwner', false, qbx.getVehiclePlate(cache.vehicle))
                    if not owned then return notify(locale('error.not_your_vehicle'), 'error') end
                    if balance and balance > 0 then return notify(locale('error.finish_payments'), 'error') end
                    if not lib.callback.await('mri_vehiclesales:server:hasRoom', false, here.id) then return notify(locale('error.no_space_on_lot'), 'error') end
                    if lot == here and cache.vehicle then openSellContract() end
                end,
            },
            {
                title = locale('menu.sell_back'),
                description = help,
                disabled = not offer or offer <= 0,
                icon = 'hand-holding-dollar',
                onSelect = function()
                    local answer = lib.alertDialog({ header = locale('menu.sell_back'), content = texts.sell_back_confirm:format(price), centered = true, cancel = true })
                    if answer == 'confirm' then TriggerServerEvent('qb-occasions:server:sellVehicleBack') end
                end,
            },
        },
    })
    lib.showContext('mri_vehiclesales_menu')
end

local function clearLots()
    leaveLot()
    for i = 1, #points do points[i]:remove() end
    for i = 1, #zones do zones[i]:remove() end
    for i = 1, #blips do RemoveBlip(blips[i]) end
    table.wipe(points)
    table.wipe(zones)
    table.wipe(blips)
end

local function buildLots()
    for i = 1, #settings.lots do
        local entry = settings.lots[i]
        local center = vec3(0.0, 0.0, 0.0)
        for s = 1, #entry.spots do center += vec3(entry.spots[s].x, entry.spots[s].y, entry.spots[s].z) end
        center /= #entry.spots
        local radius = 0.0
        for s = 1, #entry.spots do radius = math.max(radius, #(center - vec3(entry.spots[s].x, entry.spots[s].y, entry.spots[s].z))) end

        points[#points + 1] = lib.points.new({
            coords = center,
            distance = radius + 80.0,
            onEnter = function()
                lot = entry
                watchLot(entry)
                sync()
            end,
            onExit = function()
                if lot == entry then leaveLot() end
            end,
        })

        zones[#zones + 1] = lib.zones.sphere({
            coords = vec3(entry.sell.x, entry.sell.y, entry.sell.z),
            radius = 3.0,
            onEnter = function()
                if cache.vehicle then lib.showTextUI(locale('menu.interaction')) end
            end,
            onExit = function() lib.hideTextUI() end,
            inside = function()
                if not IsControlJustReleased(0, 38) or IsNuiFocused() then return end
                if cache.vehicle then sellMenu() end
            end,
        })

        if settings.blip then
            local blip = AddBlipForCoord(entry.sell.x, entry.sell.y, entry.sell.z)
            SetBlipSprite(blip, 326)
            SetBlipDisplay(blip, 4)
            SetBlipScale(blip, 0.75)
            SetBlipAsShortRange(blip, true)
            SetBlipColour(blip, 3)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(entry.name)
            EndTextCommandSetBlipName(blip)
            blips[#blips + 1] = blip
        end
    end
end

local function rebuild(new)
    if settings then clearLots() end
    settings = new
    buildLots()
end

-- Without the scene, or with the car out of sight: the delivery point, behind a short fade.
local function deliver(row, home)
    DoScreenFadeOut(250)
    Wait(400)
    local vehicle = scene.spawn(row, vec4(home.delivery.x, home.delivery.y, home.delivery.z, home.delivery.w))
    if vehicle then
        TaskWarpPedIntoVehicle(cache.ped, vehicle, -1)
        scene.ready(vehicle)
        Wait(300)
    end
    DoScreenFadeIn(300)
    return vehicle ~= nil
end

local function collect(row, message)
    local home = lot or settings.lots[1]
    local display = displays[row.id]
    local done
    rows[row.id] = nil
    if settings.scene and display and not scene.active and not cache.vehicle and DoesEntityExist(display.vehicle)
        and #(GetEntityCoords(cache.ped) - GetEntityCoords(display.vehicle)) < 15.0 then
        displays[row.id] = nil
        if settings.useTarget then exports.ox_target:removeLocalEntity(display.vehicle, 'mri_vehiclesales_contract') end
        done = scene.collect(display.vehicle, row)
    else
        done = deliver(row, home)
    end
    notify(done and message or texts.delivery_failed, done and 'success' or 'error')
end

RegisterNetEvent('qb-occasions:client:BuyFinished', function(row) collect(row, locale('success.vehicle_bought')) end)
RegisterNetEvent('qb-occasions:client:ReturnOwnedVehicle', function(row) collect(row, texts.returned) end)
RegisterNetEvent('qb-occasion:client:refreshVehicles', sync)

RegisterNetEvent('qbx_vehiclesales:client:vehicleListed', function(price)
    DoScreenFadeOut(250)
    Wait(600)
    sync()
    local newest
    for id, row in pairs(rows) do
        if row.seller == QBX.PlayerData.citizenid and displays[id] and (not newest or id > newest) then newest = id end
    end
    if newest and settings.scene then
        scene.present(displays[newest].vehicle)
    else
        DoScreenFadeIn(250)
    end
    notify(locale('success.car_up_for_sale'):format(price))
end)

-- Client events other resources may trigger, kept from the original.
AddEventHandler('qb-occasions:client:MainMenu', sellMenu)
AddEventHandler('qb-occasions:client:SellBackCar', function() TriggerServerEvent('qb-occasions:server:sellVehicleBack') end)
AddEventHandler('qb-vehiclesales:client:SellVehicle', function()
    if lot and cache.vehicle then openSellContract() end
end)
AddEventHandler('qb-vehiclesales:client:OpenContract', function(slot)
    for id, display in pairs(displays) do
        if display.slot == slot then return openContract(id) end
    end
end)

RegisterNUICallback('sellVehicle', function(data, cb)
    cb('ok')
    if not cache.vehicle then return end
    TriggerServerEvent('qb-occasions:server:sellVehicle', data.price, { mods = lib.getVehicleProperties(cache.vehicle), desc = data.desc })
end)

RegisterNUICallback('buyVehicle', function(_, cb)
    cb('ok')
    if current then TriggerServerEvent('qb-occasions:server:buyVehicle', { plate = current.plate, oid = current.occasionid }) end
end)

RegisterNUICallback('takeVehicleBack', function(_, cb)
    cb('ok')
    if current then TriggerServerEvent('qb-occasions:server:ReturnVehicle', { plate = current.plate, oid = current.occasionid }) end
end)

RegisterNUICallback('close', function(_, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNetEvent('mri_vehiclesales:client:settings', function(new)
    if settings then rebuild(new) end
end)

local function start()
    if settings then return end
    local loaded = lib.callback.await('mri_vehiclesales:server:settings', false)
    if loaded and not settings then rebuild(loaded) end
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', start)
RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    if not settings then return end
    clearLots()
    settings = nil
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= cache.resource then return end
    scene.stop()
    if settings then clearLots() end
end)

CreateThread(function()
    if LocalPlayer.state.isLoggedIn then start() end
end)
