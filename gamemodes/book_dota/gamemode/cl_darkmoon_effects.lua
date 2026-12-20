BOOK_DOTA = BOOK_DOTA or {}

local nextTextAt = 0
local textStartedAt = 0
local textDuration = 1.45
local textVisible = false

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
end)

-- Subtle blood-red screen tint while Dark Moon is active.
hook.Add("RenderScreenspaceEffects", "BookDota_DarkMoon_BloodTint", function()
    if not IsDarkMoonActive() then return end

    DrawColorModify({
        ["$pp_colour_addr"] = 0.035,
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

    local elapsed = CurTime() - textStartedAt
    local fadeIn = math.Clamp(elapsed / 0.12, 0, 1)
    local fadeOut = math.Clamp((textDuration - elapsed) / 0.28, 0, 1)
    local flicker = math.Rand(0.72, 1)
    local alpha = math.floor(255 * math.min(fadeIn, fadeOut) * flicker)

    local shakeX = math.sin(CurTime() * 47) * 7 + math.Rand(-3, 3)
    local shakeY = math.cos(CurTime() * 59) * 5 + math.Rand(-2, 2)
    local x = ScrW() * 0.5 + shakeX
    local y = ScrH() * 0.5 + shakeY

    draw.SimpleTextOutlined(
        "THIS SERVES NO PURPOSE",
        "BookDota_DarkMoon_FearText",
        x, y,
        Color(190 + math.random(0, 65), 0, 0, alpha),
        TEXT_ALIGN_CENTER,
        TEXT_ALIGN_CENTER,
        2,
        Color(12, 0, 0, alpha)
    )
end)

-- A restrained, continuous fear-like camera tremor. It becomes stronger
-- for the short moments when the red warning appears.
hook.Add("CalcView", "BookDota_DarkMoon_FearShake", function(ply, origin, angles, fov, znear, zfar)
    if not IsDarkMoonActive() or not IsValid(ply) or ply ~= LocalPlayer() then return end

    local now = CurTime()
    local intensity = textVisible and 1 or 0.22

    local pitch = (
        math.sin(now * 8.7) * 0.22
        + math.sin(now * 17.3) * 0.10
        + math.sin(now * 31.1) * 0.045
    ) * intensity

    local yaw = (
        math.cos(now * 7.9) * 0.18
        + math.sin(now * 14.6) * 0.09
        + math.cos(now * 27.4) * 0.04
    ) * intensity

    local roll = (
        math.sin(now * 6.3) * 0.12
        + math.cos(now * 19.2) * 0.055
    ) * intensity

    local viewAngles = Angle(angles.p + pitch, angles.y + yaw, angles.r + roll)
    local viewOrigin = origin
        + angles:Right() * (math.sin(now * 11.7) * 0.12 * intensity)
        + angles:Up() * (math.cos(now * 9.4) * 0.10 * intensity)

    return {
        origin = viewOrigin,
        angles = viewAngles,
        fov = fov,
        znear = znear,
        zfar = zfar,
        drawviewer = false
    }
end)
