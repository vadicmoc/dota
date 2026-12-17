BOOK_DOTA = BOOK_DOTA or {}

local PING_LIFETIME = 5
local PING_COOLDOWN = 3

local lastPingTime = 0
-- [sid] = { pos = Vector, timeEnd = CurTime + 5, nick, isSelf }
local activePings = {}

surface.CreateFont("BookDota_PingName", {
    font = "Roboto",
    size = 18,
    weight = 800,
})

local COL_SELF = Color(255, 220, 100)
local COL_ALLY = Color(100, 200, 255)


-- =========================================================
-- ПРИЁМ ПИНГА
-- =========================================================
net.Receive("BookDota_Ping", function()
    local pos  = net.ReadVector()
    local sid  = net.ReadString()
    local nick = net.ReadString()

    if not isvector(pos) then return end

    local lp = LocalPlayer()
    local isSelf = IsValid(lp) and (lp:SteamID64() == sid)

    -- Автоматически затирает старый пинг этого же игрока
    activePings[sid] = {
        pos     = pos,
        timeEnd = CurTime() + PING_LIFETIME,
        nick    = nick,
        isSelf  = isSelf,
    }
end)

-- =========================================================
-- РИСОВАНИЕ (сквозь стены — HUDPaint поверх 3D)
-- =========================================================
hook.Add("HUDPaint", "BookDota_PingHUD", function()
    local now = CurTime()

    for sid, ping in pairs(activePings) do
        if now >= ping.timeEnd then
            activePings[sid] = nil
            continue
        end

        local scr = ping.pos:ToScreen()
        if not scr.visible then continue end

        local lifeFrac = math.Clamp((ping.timeEnd - now) / PING_LIFETIME, 0, 1)
        local alpha    = math.floor(255 * lifeFrac)

        local col = ping.isSelf and COL_SELF or COL_ALLY

        -- Пульсирующее кольцо
        local pulse = 1 + math.sin(now * 8) * 0.18
        local size  = 20 * pulse

        surface.SetDrawColor(col.r, col.g, col.b, alpha)
        surface.DrawOutlinedRect(
            scr.x - size, scr.y - size,
            size * 2,     size * 2,
            3
        )

        -- Внутренняя точка
        draw.RoundedBox(4, scr.x - 5, scr.y - 5, 10, 10,
            Color(col.r, col.g, col.b, alpha))

        -- Ник / "You"
        draw.SimpleTextOutlined(
            ping.isSelf and "You" or ping.nick,
            "BookDota_PingName",
            scr.x, scr.y - size - 18,
            Color(255, 255, 255, alpha),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, alpha)
        )
    end
end)

-- =========================================================
-- Очистка при заходе (на случай перезагрузки карты)
-- =========================================================
hook.Add("InitPostEntity", "BookDota_PingInit", function()
    activePings = {}
    lastPingTime = 0
end)