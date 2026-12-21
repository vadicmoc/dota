BOOK_DOTA = BOOK_DOTA or {}

if not CLIENT then return end

-- =========================================================
-- BOOK DOTA - DAY/NIGHT DISTANCE FOG
-- Day: 1800 units. Night: 1000 units.
-- =========================================================

local DAY_RADIUS = 1800
local NIGHT_RADIUS = 1000

local FOG_UPDATE_INTERVAL = 0.1
local ENTITY_UPDATE_INTERVAL = 0.15
local FOG_BLEND_DURATION = 4 -- seconds to smoothly follow day/night changes

local DAY_FOG_COLOR = Vector(132, 148, 148)
local NIGHT_FOG_COLOR = Vector(12, 17, 28)

local currentRadius = NIGHT_RADIUS
local currentRadiusSqr = NIGHT_RADIUS * NIGHT_RADIUS
local currentRenderRadiusSqr = (NIGHT_RADIUS * 1.1) * (NIGHT_RADIUS * 1.1)
local currentFogColor = Color(12, 17, 28)
local currentFogStart = NIGHT_RADIUS * 0.58
local currentNightWeight = nil
local lastFogProfileUpdate = nil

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

    local targetNightWeight = GetNightWeight()
    local now = CurTime()

    if currentNightWeight == nil then
        -- Avoid a visible transition when the client first loads the HUD.
        currentNightWeight = targetNightWeight
    else
        local deltaTime = math.max(0, now - (lastFogProfileUpdate or now))
        local maxChange = deltaTime / FOG_BLEND_DURATION
        currentNightWeight = math.Approach(
            currentNightWeight,
            targetNightWeight,
            maxChange
        )
    end

    lastFogProfileUpdate = now
    local nightWeight = currentNightWeight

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

-- =========================================================
-- Dynamic sky replacement.
-- Covers the map's original 2D sky texture, while the map's 3D
-- skybox geometry is drawn afterward and remains visible.
-- =========================================================

local moonMaterial = Material("dota/moon.png", "smooth")
local skyWhiteMaterial = Material("models/debug/debugwhite")

-- "models/flesh" is a model material (VertexLitGeneric). Map brush surfaces
-- require LightmappedGeneric, so reuse its actual base texture in a compatible
-- world material instead of passing the model material to the world renderer.
local fleshSourceMaterial = Material("models/flesh")
local darkMoonMapMaterial

if not fleshSourceMaterial:IsError() then
    local fleshBaseTexture = fleshSourceMaterial:GetTexture("$basetexture")

    if fleshBaseTexture and not fleshBaseTexture:IsErrorTexture() then
        darkMoonMapMaterial = CreateMaterial(
            "BookDota_DarkMoon_WorldFlesh",
            "LightmappedGeneric",
            {
                ["$basetexture"] = fleshBaseTexture:GetName(),
                ["$surfaceprop"] = "flesh"
            }
        )
    else
        ErrorNoHalt("[BookDota] DarkMoon: models/flesh has no valid $basetexture; map material override is unavailable.\\n")
    end
else
    ErrorNoHalt("[BookDota] DarkMoon: material models/flesh could not be loaded.\\n")
end

-- Apply the compatible material to world brush geometry while Dark Moon is
-- active. The override is frame-scoped; regular map materials return afterward.
hook.Add("PreDrawOpaqueRenderables", "BookDota_DarkMoon_MapMaterial", function(_, isDrawingSkybox)
    if not GetGlobalBool("BookDota_DarkMoon", false) then return end
    if isDrawingSkybox then return end
    if not darkMoonMapMaterial or darkMoonMapMaterial:IsError() then return end

    render.WorldMaterialOverride(darkMoonMapMaterial)
end)

local function GetSkyPalette()
    local presets = BOOK_DOTA.SKYPAINT
    local consts = BOOK_DOTA.DAYNIGHT_CONSTS
    if not presets or not consts then
        return Vector(0.08, 0.12, 0.20), Vector(0.20, 0.35, 0.55)
    end

    local dn = BOOK_DOTA.DayNight
    local gameTime = dn and tonumber(dn.m_Time)
    if gameTime == nil then gameTime = GetGlobalFloat("daynight_time", 0) end
    gameTime = gameTime % 24

    local cur, nxt, frac = 0, 0, 0
    local dawnMid = (consts.TIME_DAWN_START + consts.TIME_DAWN_END) * 0.5
    local duskMid = (consts.TIME_DUSK_START + consts.TIME_DUSK_END) * 0.5
    local ease = 0.3

    if gameTime >= consts.TIME_DAWN_START and gameTime < dawnMid then
        cur, nxt = 0, 1
        frac = math.EaseInOut((gameTime - consts.TIME_DAWN_START) / (dawnMid - consts.TIME_DAWN_START), ease, ease)
    elseif gameTime >= dawnMid and gameTime < consts.TIME_DAWN_END then
        cur, nxt = 1, 2
        frac = math.EaseInOut((gameTime - dawnMid) / (consts.TIME_DAWN_END - dawnMid), ease, ease)
    elseif gameTime >= consts.TIME_DAWN_END and gameTime < consts.TIME_DUSK_START then
        cur, nxt = 2, 2
    elseif gameTime >= consts.TIME_DUSK_START and gameTime < duskMid then
        cur, nxt = 2, 3
        frac = math.EaseInOut((gameTime - consts.TIME_DUSK_START) / (duskMid - consts.TIME_DUSK_START), ease, ease)
    elseif gameTime >= duskMid and gameTime < consts.TIME_DUSK_END then
        cur, nxt = 3, 0
        frac = math.EaseInOut((gameTime - duskMid) / (consts.TIME_DUSK_END - duskMid), ease, ease)
    end

    local a, b = presets[cur], presets[nxt]
    if not a or not b then
        return Vector(0.08, 0.12, 0.20), Vector(0.20, 0.35, 0.55)
    end

    return LerpVector(frac, a.BottomColor, b.BottomColor),
        LerpVector(frac, a.TopColor, b.TopColor)
end

hook.Add("PostDraw2DSkyBox", "BookDota_DynamicSkyReplacement", function()
    local darkMoon = GetGlobalBool("BookDota_DarkMoon", false)
    local bottomColor, topColor

    if darkMoon then
        bottomColor = Vector(0, 0, 0)
        topColor = Vector(0, 0, 0)
    else
        bottomColor, topColor = GetSkyPalette()
    end

    local eyeAngles = EyeAngles()
    local forward = eyeAngles:Forward()
    local right = eyeAngles:Right()
    local up = eyeAngles:Up()
    local skyDistance = 5000
    local bandCount = 48
    local bandHeight = 10000 / bandCount

    cam.Start3D(Vector(0, 0, 0), eyeAngles)
        render.OverrideDepthEnable(true, false)
        render.SetMaterial(skyWhiteMaterial)

        -- Draw horizontal color bands to create a smooth-looking sky gradient.
        for i = 0, bandCount - 1 do
            local t = i / math.max(bandCount - 1, 1)
            local color = LerpVector(t, bottomColor, topColor)
            local drawColor = Color(
                math.Clamp(math.floor(color.x * 255 + 0.5), 0, 255),
                math.Clamp(math.floor(color.y * 255 + 0.5), 0, 255),
                math.Clamp(math.floor(color.z * 255 + 0.5), 0, 255),
                255
            )
            local verticalOffset = -5000 + (i + 0.5) * bandHeight
            render.DrawQuadEasy(
                forward * skyDistance + up * verticalOffset,
                -forward,
                20000,
                bandHeight + 2,
                drawColor
            )
        end

        -- The moon is part of the sky, not a HUD element.
        if darkMoon and not moonMaterial:IsError() then
            -- The moon is a distant sky element: temporarily disable fog
            -- only for this draw call, then immediately restore the active fog.
            render.FogMode(MATERIAL_FOG_NONE)
            render.SetMaterial(moonMaterial)
            local moonPosition = forward * (skyDistance - 5)
                + up * 1450
                + right * 1850
            render.DrawQuadEasy(
                moonPosition,
                -forward,
                620,
                620,
                Color(255, 255, 255, 255)
            )
            ApplyFog()
        end

        render.OverrideDepthEnable(false, false)
    cam.End3D()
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
