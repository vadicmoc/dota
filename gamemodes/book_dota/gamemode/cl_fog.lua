BOOK_DOTA = BOOK_DOTA or {}

if not CLIENT then return end

-- =========================================================
-- BOOK DOTA - DAY/NIGHT DISTANCE FOG
-- Day: 1000 units. Night: 800 units.
-- =========================================================

local DAY_RADIUS = 1800
local NIGHT_RADIUS = 1000

local FOG_UPDATE_INTERVAL = 0.1
local ENTITY_UPDATE_INTERVAL = 0.15

local DAY_FOG_COLOR = Vector(132, 148, 148)
local NIGHT_FOG_COLOR = Vector(12, 17, 28)

local currentRadius = NIGHT_RADIUS
local currentRadiusSqr = NIGHT_RADIUS * NIGHT_RADIUS
local currentRenderRadiusSqr = (NIGHT_RADIUS * 1.1) * (NIGHT_RADIUS * 1.1)
local currentFogColor = Color(12, 17, 28)
local currentFogStart = NIGHT_RADIUS * 0.58

local nextEntityUpdate = 0
local fogOrigin = nil

local function GetNightWeight()
    local dn = BOOK_DOTA.DayNight
    local gameTime = dn and tonumber(dn.m_Time)

    if gameTime == nil then
        gameTime = GetGlobalFloat("daynight_time", 0)
    end

    gameTime = gameTime % 24

    -- Match the existing day/night schedule:
    -- dusk: 19:00-20:30, night: 20:30-04:00,
    -- dawn: 04:00-06:30.
    if gameTime >= 20.5 or gameTime < 4 then
        return 1
    elseif gameTime >= 19 then
        return math.Clamp((gameTime - 19) / 1.5, 0, 1)
    elseif gameTime >= 4 and gameTime < 6.5 then
        return 1 - math.Clamp((gameTime - 4) / 2.5, 0, 1)
    end

    return 0
end

local function UpdateFogProfile()
    if GetGlobalBool("BookDota_DarkMoon", false) then
        currentRadius = 400
        currentRadiusSqr = currentRadius * currentRadius
        local renderRadius = currentRadius * 1.1
        currentRenderRadiusSqr = renderRadius * renderRadius
        BOOK_DOTA.FogVisibilityRadius = currentRadius
        currentFogColor = Color(0, 0, 0)
        currentFogStart = 0
        return
    end

    local nightWeight = GetNightWeight()

    currentRadius = Lerp(nightWeight, DAY_RADIUS, NIGHT_RADIUS)
    currentRadiusSqr = currentRadius * currentRadius
    local renderRadius = currentRadius * 1.1
    currentRenderRadiusSqr = renderRadius * renderRadius
    BOOK_DOTA.FogVisibilityRadius = currentRadius

    local fogColor = LerpVector(nightWeight, DAY_FOG_COLOR, NIGHT_FOG_COLOR)
    currentFogColor = Color(
        math.floor(fogColor.x + 0.5),
        math.floor(fogColor.y + 0.5),
        math.floor(fogColor.z + 0.5)
    )

    -- Fog starts gradually fading in before the visibility limit.
    currentFogStart = currentRadius * 0.58
end

local function ApplyFog()
    render.FogMode(MATERIAL_FOG_LINEAR)
    render.FogStart(currentFogStart)
    render.FogEnd(currentRadius)
    render.FogMaxDensity(1)
    render.FogColor(currentFogColor.r, currentFogColor.g, currentFogColor.b)

    return true
end

hook.Add("SetupWorldFog", "BookDota_DistanceFog_World", ApplyFog)
hook.Add("SetupSkyboxFog", "BookDota_DistanceFog_Skybox", ApplyFog)

-- Hide remote players outside the active visibility radius.
hook.Add("PrePlayerDraw", "BookDota_DistanceFog_Players", function(target)
    local ply = LocalPlayer()
    if not IsValid(ply) or not IsValid(target) or target == ply then return end
    if not fogOrigin then return end

    if target:GetPos():DistToSqr(fogOrigin) > currentRenderRadiusSqr then
        return true
    end
end)

-- Hide distant entities clientside. They remain on the server and keep
-- their gameplay logic; they become visible again when the player returns.
local function UpdateEntityVisibility()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    fogOrigin = ply:GetPos()
    local world = game.GetWorld()
    local viewModel = ply:GetViewModel()

    for _, ent in ipairs(ents.GetAll()) do
        if not IsValid(ent) or ent == world or ent:IsPlayer() then continue end
        if ent == viewModel then continue end

        local wasHiddenByFog = ent._BookDotaFogHidden == true
        local isOutside = ent:GetPos():DistToSqr(fogOrigin) > currentRenderRadiusSqr

        if wasHiddenByFog then
            if not isOutside then
                ent:SetNoDraw(false)
                ent._BookDotaFogHidden = nil
            end
        elseif isOutside and not ent:GetNoDraw() then
            ent:SetNoDraw(true)
            ent._BookDotaFogHidden = true
        end
    end
end

hook.Add("Think", "BookDota_DistanceFog_Update", function()
    local now = CurTime()

    if now >= (BOOK_DOTA._NextFogProfileUpdate or 0) then
        BOOK_DOTA._NextFogProfileUpdate = now + FOG_UPDATE_INTERVAL
        UpdateFogProfile()
    end

    if now >= nextEntityUpdate then
        nextEntityUpdate = now + ENTITY_UPDATE_INTERVAL
        UpdateEntityVisibility()
    end
end)

local moonMaterial = Material("dota/moon.png", "smooth")

-- Draw the moon as a sky overlay while Dark Moon is enabled.
hook.Add("HUDPaint", "BookDota_DarkMoon_Moon", function()
    if not GetGlobalBool("BookDota_DarkMoon", false) then return end
    if not moonMaterial or moonMaterial:IsError() then return end

    local size = math.Clamp(math.min(ScrW(), ScrH()) * 0.12, 72, 150)
    local x = ScrW() * 0.72 - size * 0.5
    local y = ScrH() * 0.16 - size * 0.5

    surface.SetMaterial(moonMaterial)
    surface.SetDrawColor(255, 255, 255, 245)
    surface.DrawTexturedRect(x, y, size, size)
end)

hook.Add("ShutDown", "BookDota_DistanceFog_Restore", function()
    for _, ent in ipairs(ents.GetAll()) do
        if IsValid(ent) and ent._BookDotaFogHidden then
            ent:SetNoDraw(false)
            ent._BookDotaFogHidden = nil
        end
    end
end)

UpdateFogProfile()
