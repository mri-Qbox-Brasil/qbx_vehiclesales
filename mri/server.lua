-- Lots, contract style and listings edited from the mri_Qadmin panel, and the spot each listing stands on.
local defaults = require 'config.client'

local ACE <const> = 'command.adminvehiclesales'
local KVP <const> = 'mri:settings'
local DESIGNS <const> = { paper = true, parchment = true, tablet = true }
local LISTED_STATE <const>, GARAGED_STATE <const> = 100, 1
local MAX_SPOTS <const>, MAX_LOTS <const>, MAX_NAME <const> = 80, 20, 40
local HOLD_SECONDS <const> = 45

---@param value any
---@return { x: number, y: number, z: number, w: number }?
local function position(value)
    local kind = type(value)
    if kind ~= 'table' and kind ~= 'vector4' then return end
    local out = {}
    for _, axis in ipairs({ 'x', 'y', 'z', 'w' }) do
        local n = tonumber(value[axis])
        if not n or n ~= n or math.abs(n) > 20000 then return end
        out[axis] = math.floor(n * 100 + 0.5) / 100
    end
    return out
end

---@param input any
---@return table?
local function sanitizeLot(input)
    if type(input) ~= 'table' or type(input.name) ~= 'string' or type(input.spots) ~= 'table' then return end
    local name = input.name:gsub('%c', ''):match('^%s*(.-)%s*$')
    local length = utf8.len(name)
    local sell, delivery = position(input.sell), position(input.delivery)
    if not length or length == 0 or length > MAX_NAME or not sell or not delivery then return end
    local spots = {}
    for i = 1, math.min(#input.spots, MAX_SPOTS) do
        local spot = position(input.spots[i])
        if not spot then return end
        spots[i] = spot
    end
    if #spots == 0 then return end
    return { name = name, sell = sell, delivery = delivery, spots = spots }
end

local function defaultSettings()
    local lots, keys = {}, {}
    for key in pairs(defaults.zones) do keys[#keys + 1] = key end
    table.sort(keys)
    for i = 1, #keys do
        local zone = defaults.zones[keys[i]]
        lots[i] = sanitizeLot({ name = zone.businessName, sell = zone.sellVehicle, delivery = zone.buyVehicle, spots = zone.vehicleSpots })
        lots[i].id = i
    end
    return { design = defaults.uiDesign, useTarget = defaults.useTarget, scene = true, blip = true, lots = lots }
end

local saved = GetResourceKvpString(KVP)
local settings = defaultSettings()
for key, value in pairs(saved and json.decode(saved) or {}) do settings[key] = value end

local function store()
    SetResourceKvp(KVP, json.encode(settings))
    TriggerClientEvent('mri_vehiclesales:client:settings', -1, settings)
end

local function findLot(id)
    for i = 1, #settings.lots do
        if settings.lots[i].id == id then return settings.lots[i], i end
    end
end

-- Every player sees a listing on the same spot, and a spot just freed stays empty while the car leaves.
local slots, held = {}, {}

local function assignSlots(rows)
    local now, present, used, limit = os.time(), {}, {}, 0
    for i = 1, #settings.lots do limit = math.max(limit, #settings.lots[i].spots) end
    for i = 1, #rows do present[rows[i].id] = true end
    for id, slot in pairs(slots) do
        if not present[id] then
            slots[id] = nil
            held[slot] = now + HOLD_SECONDS
            SetTimeout((HOLD_SECONDS + 1) * 1000, function() TriggerClientEvent('qb-occasion:client:refreshVehicles', -1) end)
        elseif slot > limit then
            slots[id] = nil
        else
            used[slot] = true
        end
    end
    for i = 1, #rows do
        local row = rows[i]
        if not slots[row.id] then
            for slot = 1, limit do
                if not used[slot] and (held[slot] or 0) <= now then
                    slots[row.id], used[slot] = slot, true
                    break
                end
            end
        end
        row.slot = slots[row.id]
    end
    return rows
end

lib.callback.register('mri_vehiclesales:server:settings', function() return settings end)

lib.callback.register('mri_vehiclesales:server:listings', function()
    return assignSlots(MySQL.query.await('SELECT id, seller, price, description, plate, model, mods, occasionid FROM occasion_vehicles ORDER BY id'))
end)

lib.callback.register('mri_vehiclesales:server:hasRoom', function(_, id)
    local lot = findLot(id)
    return lot ~= nil and MySQL.scalar.await('SELECT COUNT(*) FROM occasion_vehicles') < #lot.spots
end)

-- Same vehicle lookup and same half of the list price as sellVehicleBack in server/main.lua.
lib.callback.register('mri_vehiclesales:server:buybackOffer', function(src)
    local player = exports.qbx_core:GetPlayer(src)
    local vehicle = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if not player or vehicle == 0 then return end
    local id = math.tointeger(Entity(vehicle).state.vehicleid) or exports.qbx_vehicles:GetVehicleIdByPlate(qbx.getVehiclePlate(vehicle))
    local model = id and MySQL.scalar.await('SELECT vehicle FROM player_vehicles WHERE id = ? AND citizenid = ?', { id, player.PlayerData.citizenid })
    local info = model and exports.qbx_core:GetVehiclesByName()[model]
    return model and math.floor((tonumber(info and info.price) or 0) * 0.5)
end)

local function allowed(src)
    return IsPlayerAceAllowed(src, ACE)
end

local function answer()
    -- Two queries: joining fails when the tables have different collations.
    local rows = MySQL.query.await('SELECT id, seller, price, plate, model, description FROM occasion_vehicles ORDER BY id DESC')
    local sellers, names = {}, {}
    for i = 1, #rows do sellers[i] = rows[i].seller end
    if #sellers > 0 then
        local players = MySQL.query.await('SELECT citizenid, charinfo FROM players WHERE citizenid IN (?)', { sellers })
        for i = 1, #players do
            local info = json.decode(players[i].charinfo) or {}
            names[players[i].citizenid] = ('%s %s'):format(info.firstname or '', info.lastname or '')
        end
    end
    local vehicles = exports.qbx_core:GetVehiclesByName()
    local listings = {}
    for i = 1, #rows do
        local row = rows[i]
        local info = vehicles[row.model]
        listings[i] = {
            id = row.id,
            price = row.price,
            plate = row.plate,
            model = row.model,
            description = row.description or '',
            label = info and (('%s %s'):format(info.brand or '', info.name or row.model)):match('^%s*(.-)%s*$') or row.model,
            seller = names[row.seller] or '',
        }
    end
    return { ok = true, settings = settings, listings = listings }
end

---@param name string
---@param fn fun(src: integer, data: any): string? error key
local function admin(name, fn)
    lib.callback.register('mri_vehiclesales:server:' .. name, function(src, data)
        if not allowed(src) then return { ok = false, error = 'no_permission' } end
        local problem = fn(src, data)
        if problem then return { ok = false, error = problem } end
        return answer()
    end)
end

admin('panel', function() end)

lib.callback.register('mri_vehiclesales:server:allowed', function(src) return { ok = allowed(src) } end)

admin('saveSettings', function(_, data)
    if type(data) ~= 'table' then return 'invalid' end
    if DESIGNS[data.design] then settings.design = data.design end
    for _, key in ipairs({ 'useTarget', 'scene', 'blip' }) do
        if type(data[key]) == 'boolean' then settings[key] = data[key] end
    end
    store()
end)

admin('saveLot', function(_, data)
    local lot = sanitizeLot(data)
    if not lot then return 'invalid' end
    local _, index = findLot(data.id)
    if index then
        lot.id = data.id
        settings.lots[index] = lot
    else
        if #settings.lots >= MAX_LOTS then return 'too_many' end
        lot.id = 0
        for i = 1, #settings.lots do lot.id = math.max(lot.id, settings.lots[i].id) end
        lot.id += 1
        settings.lots[#settings.lots + 1] = lot
    end
    store()
end)

admin('deleteLot', function(_, data)
    local _, index = findLot(type(data) == 'table' and data.id)
    if not index then return 'invalid' end
    if #settings.lots == 1 then return 'last_lot' end
    table.remove(settings.lots, index)
    store()
end)

-- The car goes back to the seller, in its last garage, or in the impound if it never had one.
admin('returnListing', function(src, data)
    local id = type(data) == 'table' and math.tointeger(data.id)
    local row = id and MySQL.single.await('SELECT id, seller, vehicleId, plate FROM occasion_vehicles WHERE id = ?', { id })
    if not row then return 'gone' end
    if not row.vehicleId then return 'old_listing' end
    local license = MySQL.scalar.await('SELECT license FROM players WHERE citizenid = ?', { row.seller })
    if not license then return 'no_seller' end
    local changed = MySQL.update.await('UPDATE player_vehicles SET citizenid = ?, license = ?, state = IF(garage IS NULL, 0, ?) WHERE id = ? AND citizenid IS NULL AND state = ?',
        { row.seller, license, GARAGED_STATE, row.vehicleId, LISTED_STATE })
    if changed == 0 then return 'gone' end
    MySQL.update.await('DELETE FROM occasion_vehicles WHERE id = ?', { id })
    TriggerClientEvent('qb-occasion:client:refreshVehicles', -1)
    lib.print.info(('%s returned the listing of %s to %s'):format(GetPlayerName(src), row.plate, row.seller))
end)

local function registerPlugin()
    if GetResourceState('mri_Qadmin') ~= 'started' then return end
    local texts = lib.loadJson(('mri.locales.%s'):format(GetConvar('ox:locale', 'pt-br'):lower() == 'pt-br' and 'pt-br' or 'en')).plugin
    local ok, err = pcall(function()
        return exports.mri_Qadmin:RegisterPlugin({
            id = 'vehiclesales',
            label = texts.label,
            icon = 'car',
            resource = cache.resource,
            htmlPath = 'mri/html/index.html',
            requiredPerms = { ACE },
            description = texts.description,
        })
    end)
    if not ok then lib.print.warn(('could not register the mri_Qadmin plugin: %s'):format(err)) end
end

AddEventHandler('mri_Qadmin:server:pluginsReady', registerPlugin)
AddEventHandler('onResourceStart', function(name)
    if name == cache.resource or name == 'mri_Qadmin' then SetTimeout(500, registerPlugin) end
end)
