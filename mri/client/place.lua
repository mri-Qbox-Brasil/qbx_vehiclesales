-- Marks car positions in the world with a see-through car that follows the aim.
local texts = require 'mri.client.texts'

local GHOST_MODEL <const> = 'kuruma'
local BLOCKED <const> = { 14, 15, 16, 17, 24, 25, 37, 38, 44, 140, 141, 142, 174, 175, 177, 191, 194, 200, 201 }
local ADD <const>, UNDO <const>, FINISH <const>, CANCEL <const>, LEFT <const>, RIGHT <const>, WHEEL_UP <const>, WHEEL_DOWN <const> = 38, 194, 191, 200, 174, 175, 15, 14

local place = { active = false }
local ghosts = {}

local function ghost(coords)
    lib.requestModel(GHOST_MODEL)
    local vehicle = CreateVehicle(joaat(GHOST_MODEL), coords.x, coords.y, coords.z, coords.w or 0.0, false, false)
    SetEntityAlpha(vehicle, 120, false)
    SetEntityCollision(vehicle, false, false)
    SetEntityInvincible(vehicle, true)
    SetVehicleDoorsLocked(vehicle, 2)
    FreezeEntityPosition(vehicle, true)
    ghosts[#ghosts + 1] = vehicle
    return vehicle
end

local function clear()
    for i = 1, #ghosts do
        if DoesEntityExist(ghosts[i]) then DeleteEntity(ghosts[i]) end
    end
    table.wipe(ghosts)
end

---@param title string
---@param multiple boolean
---@param existing table[] positions already saved, shown as reference
---@return table[]? positions nil when cancelled
function place.run(title, multiple, existing)
    if place.active then return end
    place.active = true
    LocalPlayer.state:set('escBusy', true, false)
    for i = 1, #existing do
        local e = existing[i]
        SetEntityAlpha(ghost(e), 60, false)
    end

    local marked, markedGhosts = {}, {}
    local heading = GetEntityHeading(cache.ped)
    local aim
    CreateThread(function()
        while place.active do
            local hit, _, coords = lib.raycast.fromCamera(1 | 16, 4, 30.0)
            aim = hit and coords or nil
        end
    end)
    local cursor = ghost(vec4(GetEntityCoords(cache.ped), heading))

    local function help()
        local keys = multiple and texts.place_keys_many or texts.place_keys_one
        lib.showTextUI(('%s%s  \n%s'):format(title, multiple and (' (%s)'):format(#marked) or '', keys), { position = 'bottom-center' })
    end
    help()

    local result
    while place.active do
        for i = 1, #BLOCKED do DisableControlAction(0, BLOCKED[i], true) end
        if aim then SetEntityCoords(cursor, aim.x, aim.y, aim.z, false, false, false, false) end
        if IsDisabledControlPressed(0, LEFT) then heading += 90.0 * GetFrameTime() end
        if IsDisabledControlPressed(0, RIGHT) then heading -= 90.0 * GetFrameTime() end
        if IsDisabledControlJustPressed(0, WHEEL_UP) then heading += 15.0 end
        if IsDisabledControlJustPressed(0, WHEEL_DOWN) then heading -= 15.0 end
        heading = heading % 360
        SetEntityHeading(cursor, heading)

        if IsDisabledControlJustPressed(0, ADD) and aim then
            PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
            marked[#marked + 1] = { x = aim.x, y = aim.y, z = aim.z + 0.5, w = heading }
            if not multiple then
                result = marked
                break
            end
            markedGhosts[#markedGhosts + 1] = ghost(vec4(aim.x, aim.y, aim.z + 0.5, heading))
            help()
        elseif IsDisabledControlJustPressed(0, UNDO) and #marked > 0 then
            marked[#marked] = nil
            DeleteEntity(table.remove(markedGhosts))
            help()
        elseif IsDisabledControlJustPressed(0, FINISH) and #marked > 0 then
            result = marked
            break
        elseif IsDisabledControlJustPressed(0, CANCEL) then
            PlaySoundFrontend(-1, 'BACK', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
            break
        end
        Wait(0)
    end

    place.active = false
    lib.hideTextUI()
    clear()
    -- the pause menu opens when Esc is released
    while IsDisabledControlPressed(0, CANCEL) do
        DisableControlAction(0, CANCEL, true)
        Wait(0)
    end
    DisableControlAction(0, CANCEL, true)
    LocalPlayer.state:set('escBusy', false, false)
    return result
end

function place.stop()
    if not place.active then return end
    place.active = false
    clear()
    lib.hideTextUI()
    LocalPlayer.state:set('escBusy', false, false)
end

return place
