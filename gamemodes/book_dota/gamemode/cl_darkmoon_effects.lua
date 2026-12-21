BOOK_DOTA = BOOK_DOTA or {}

local nextTextAt = 0
local textStartedAt = 0
local textDuration = 1.45
local textVisible = false

local nextCameraShakeAt = 0
local cameraShake = {
    pitch = 0,
    yaw = 0,
    roll = 0,
    x = 0,
    y = 0
}

surface.CreateFont("BookDota_DarkMoon_FearText", {
    font = "Arial",
    size = 48,
    weight = 1000,
    antialias = true,
    extended = true
})

local function IsDarkMoonActive()
    return GetGlobalBool("BookDota_DarkMoon", false)
end

hook.Add("Think", "BookDota_DarkMoon_FearTextSchedule", function()
    if not IsDarkMoonActive() then
        textVisible = false
        nextTextAt = 0
        nextCameraShakeAt = 0
        return
    end

    local now = CurTime()
    if nextTextAt == 0 then
        nextTextAt = now + math.Rand(3, 7)
    end

    if not textVisible and now >= nextTextAt then
        textVisible = true
        textStartedAt = now
    elseif textVisible and now >= textStartedAt + textDuration then
        textVisible = false
        nextTextAt = now + math.Rand(5, 11)
    end

    -- Random camera impulses sampled at a fixed interval create a sharp,
    -- irregular tremor instead of a smooth oscillation.
    if now >= nextCameraShakeAt then
        nextCameraShakeAt = now + 0.035
        cameraShake.pitch = math.Rand(-1.75, 1.75)
        cameraShake.yaw = math.Rand(-1.85, 1.85)
        cameraShake.roll = math.Rand(-1.55, 1.55)
        cameraShake.x = math.Rand(-1.65, 1.65)
        cameraShake.y = math.Rand(-1.55, 1.55)
    end
end)

-- Subtle blood-red screen tint while Dark Moon is active.
hook.Add("RenderScreenspaceEffects", "BookDota_DarkMoon_BloodTint", function()
    if not IsDarkMoonActive() then return end

    DrawColorModify({
        ["$pp_colour_addr"] = 0.235,
        ["$pp_colour_addg"] = 0,
        ["$pp_colour_addb"] = 0,
        ["$pp_colour_brightness"] = -0.015,
        ["$pp_colour_contrast"] = 1.04,
        ["$pp_colour_colour"] = 0.88,
        ["$pp_colour_mulr"] = 0.04,
        ["$pp_colour_mulg"] = 0,
        ["$pp_colour_mulb"] = 0
    })
end)

hook.Add("HUDPaint", "BookDota_DarkMoon_FearText", function()
    if not IsDarkMoonActive() or not textVisible then return end

    -- No fade-in or fade-out: the warning appears and disappears instantly.
    -- Small random alpha changes make it flicker in hard steps.
    local alpha = math.random(185, 255)
    local x = ScrW() * 0.5 + math.Rand(-18, 18)
    local y = ScrH() * 0.5 + math.Rand(-13, 13)

    draw.SimpleTextOutlined(
        "THIS SERVES NO PURPOSE",
        "BookDota_DarkMoon_FearText",
        x, y,
        Color(math.random(190, 255), 0, 0, alpha),
        TEXT_ALIGN_CENTER,
        TEXT_ALIGN_CENTER,
        2,
        Color(12, 0, 0, alpha)
    )
end)

-- Abrupt, irregular camera impulses. The shake becomes stronger while
-- the warning text is visible.
hook.Add("CalcView", "BookDota_DarkMoon_FearShake", function(ply, origin, angles, fov, znear, zfar)
    if not IsDarkMoonActive() or not IsValid(ply) or ply ~= LocalPlayer() then return end

    local intensity = textVisible and 1.8 or 0.65
    local viewAngles = Angle(
        angles.p + cameraShake.pitch * intensity,
        angles.y + cameraShake.yaw * intensity,
        angles.r + cameraShake.roll * intensity
    )
    local viewOrigin = origin
        + angles:Right() * (cameraShake.x * intensity)
        + angles:Up() * (cameraShake.y * intensity)

    return {
        origin = viewOrigin,
        angles = viewAngles,
        fov = fov,
        znear = znear,
        zfar = zfar,
        drawviewer = false
    }
end)
