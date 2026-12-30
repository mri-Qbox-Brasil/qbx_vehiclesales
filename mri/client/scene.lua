-- Collecting a car from the lot: the camera glides to it, the player gets in and the real car takes its place.
local cam = require 'mri.client.cam'

local BOARD_TIMEOUT <const> = 8000
local DRIVER_DOOR <const>, PASSENGER_DOOR <const> = 0, 1
local ENTER_VEHICLE_TASK <const> = 0x950B6492

local scene = { active = false }

-- the car is the subject here, with no panel around it
cam.CONFIG.SHIFT_X, cam.CONFIG.SHIFT_Y = 0.0, 0.04

local function lockControls()
    CreateThread(function()
        while scene.active do
            DisableAllControlActions(0)
            Wait(0)
        end
    end)
end

local function fade(entity, from, to, ms)
    local start = GetGameTimer()
    while DoesEntityExist(entity) do
        local k = math.min((GetGameTimer() - start) / ms, 1.0)
        SetEntityAlpha(entity, math.floor(from + (to - from) * k), false)
        if k >= 1.0 then break end
        Wait(0)
    end
    if to >= 255 then ResetEntityAlpha(entity) end
end

local function driverDoorClear(vehicle)
    local p = GetEntryPositionOfDoor(vehicle, DRIVER_DOOR)
    if #p < 1.0 then return false end
    local handle = StartShapeTestCapsule(p.x, p.y, p.z + 0.3, p.x, p.y, p.z + 1.4, 0.3, 1 | 2 | 16, vehicle, 7)
    local status, hit = 1, 0
    local deadline = GetGameTimer() + 500
    while status == 1 and GetGameTimer() < deadline do
        status, hit = GetShapeTestResult(handle)
        if status == 1 then Wait(0) end
    end
    return status == 2 and hit ~= 1
end

-- From the passenger side the enter task slides across the seats, so the ped is placed at the driver's door first.
local function board(vehicle)
    local ped = cache.ped
    SetVehicleDoorsLocked(vehicle, 1)
    SetEntityNoCollisionEntity(ped, vehicle, true)

    local pos = GetEntityCoords(ped)
    local door = GetEntryPositionOfDoor(vehicle, DRIVER_DOOR)
    local flag = driverDoorClear(vehicle) and 1 or 16
    if flag == 16 or #(pos - door) > #(pos - GetEntryPositionOfDoor(vehicle, PASSENGER_DOOR)) then
        fade(ped, 255, 0, 150)
        if flag == 1 then
            SetEntityCoordsNoOffset(ped, door.x, door.y, math.abs(door.z - pos.z) < 2.0 and pos.z or door.z, false, false, false)
            SetEntityHeading(ped, GetEntityHeading(vehicle) - 90.0)
        end
    end
    TaskEnterVehicle(ped, vehicle, BOARD_TIMEOUT, -1, 1.0, flag, 0)
    if GetEntityAlpha(ped) < 255 then
        Wait(0)
        fade(ped, 0, 255, 250)
    end

    local deadline = GetGameTimer() + BOARD_TIMEOUT
    while GetGameTimer() < deadline and not IsPedInVehicle(ped, vehicle, false) do
        if GetScriptTaskStatus(ped, ENTER_VEHICLE_TASK) == 7 then break end
        Wait(0)
    end
    if not IsPedInVehicle(ped, vehicle, false) then TaskWarpPedIntoVehicle(ped, vehicle, -1) end
end

local function plateKey(text)
    return tostring(text or ''):gsub('[^%w]', ''):upper()
end

local function waitUntil(ms, check)
    local deadline = GetGameTimer() + ms
    while not check() do
        if GetGameTimer() > deadline then return false end
        Wait(0)
    end
    return true
end

---@param row table listing sent by the server
---@param coords vector4
---@return integer? vehicle
function scene.spawn(row, coords)
    local ok, netId = pcall(lib.callback.await, 'qbx_vehiclesales:server:spawnVehicle', false, row, coords)
    if not ok or not netId then return end
    if not waitUntil(5000, function() return NetworkDoesEntityExistWithNetworkId(netId) end) then return end
    local vehicle = NetToVeh(netId)
    -- the keys resource reads the plate the moment the player sits
    waitUntil(3000, function() return plateKey(GetVehicleNumberPlateText(vehicle)) == plateKey(row.plate) end)
    return DoesEntityExist(vehicle) and vehicle or nil
end

---@param vehicle integer
function scene.ready(vehicle)
    SetVehicleFuelLevel(vehicle, 100.0)
    Entity(vehicle).state:set('fuel', 100, true)
end

---@param display integer local car on the lot, owned by the scene from here on
---@param row table
---@return boolean success
function scene.collect(display, row)
    scene.active = true
    lockControls()
    cam.create(display)
    Wait(600)
    board(display)

    local spot = GetEntityCoords(display)
    SetEntityCollision(display, false, false)
    local vehicle = scene.spawn(row, vec4(spot.x, spot.y, spot.z, GetEntityHeading(display)))
    if vehicle then
        waitUntil(3000, function()
            if GetVehiclePedIsIn(cache.ped, false) == vehicle then return true end
            TaskWarpPedIntoVehicle(cache.ped, vehicle, -1)
            return false
        end)
        scene.ready(vehicle)
        SetVehicleEngineOn(vehicle, true, false, false)
    end

    -- deleting a car with the player inside takes them along
    if GetVehiclePedIsIn(cache.ped, false) == display then
        TaskLeaveVehicle(cache.ped, display, 16)
        waitUntil(1000, function() return GetVehiclePedIsIn(cache.ped, false) ~= display end)
    end
    CreateThread(function()
        fade(display, 255, 0, 600)
        if DoesEntityExist(display) then DeleteEntity(display) end
    end)
    Wait(500)
    cam.destroy(nil, true)
    scene.active = false
    return vehicle ~= nil
end

---Shows a car just put on the lot, starting from a black screen.
---@param display integer
function scene.present(display)
    scene.active = true
    lockControls()
    cam.create(display, { glideIn = 1 })
    Wait(400)
    DoScreenFadeIn(400)
    Wait(2800)
    cam.destroy(1300, true)
    scene.active = false
end

function scene.stop()
    if not scene.active then return end
    scene.active = false
    cam.destroy(0)
    ResetEntityAlpha(cache.ped)
end

return scene
