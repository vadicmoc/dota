BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ЦВЕТА И ШРИФТЫ
-- =========================================================
local TEAM_HALO_COLORS = {
    [2] = Color(255, 90, 90),    -- Dire
    [3] = Color(90, 255, 120),   -- Radiant
}

local ALLY_NAME_FONT = "DermaDefaultBold"
local ALLY_HP_FONT   = "DermaDefault"

-- =========================================================
-- ХЕЛПЕР: собрать союзников (без себя, только живых)
-- =========================================================
local function GetAllies()
    local lp = LocalPlayer()
    if not IsValid(lp) then return {} end

    local myTeam = lp:Team()
    if myTeam ~= 2 and myTeam ~= 3 then return {} end

    local list = {}
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply)
            and ply ~= lp
            and ply:Alive()
            and ply:Team() == myTeam
            and not ply:GetNoDraw()
        then
            list[#list + 1] = ply
        end
    end
    return list
end

-- =========================================================
-- ВХ: ОБВОДКА СОЮЗНИКОВ СКВОЗЬ СТЕНЫ
-- =========================================================
hook.Add("PreDrawHalos", "BookDota_AllyVision", function()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local myTeam = lp:Team()
    if myTeam ~= 2 and myTeam ~= 3 then return end

    local allies = GetAllies()
    if #allies == 0 then return end

    local col = TEAM_HALO_COLORS[myTeam] or Color(100, 255, 100)

    -- halo.Add(players, color, size, outlineSize, blurAmount, ignoreZ, ignoreWorld)
    halo.Add(allies, col, 3, 3, 1, true, true)
end)

-- =========================================================
-- ВХ: НИК + HP BAR НАД СОЮЗНИКАМИ
-- =========================================================
hook.Add("HUDPaint", "BookDota_AllyOverlay", function()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local myTeam = lp:Team()
    if myTeam ~= 2 and myTeam ~= 3 then return end

    for _, ply in ipairs(GetAllies()) do
        -- Точка над головой
        local headPos = ply:GetPos() + Vector(0, 0, 88)
        local scr = headPos:ToScreen()
        if not scr.visible then continue end

        local hp    = ply:Health()
        local maxHp = math.max(ply:GetMaxHealth(), 1)
        local hpFrac = math.Clamp(hp / maxHp, 0, 1)

        -- Ник
        draw.SimpleTextOutlined(
            ply:Nick(),
            ALLY_NAME_FONT,
            scr.x, scr.y - 16,
            Color(255, 255, 255, 240),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )

        -- HP bar
        local barW = 70
        local barH = 5
        local barX = scr.x - barW / 2
        local barY = scr.y

        -- рамка
        draw.RoundedBox(2, barX - 1, barY - 1, barW + 2, barH + 2, Color(0, 0, 0, 220))
        -- фон
        draw.RoundedBox(2, barX, barY, barW, barH, Color(35, 35, 35, 220))

        -- заполнение (цвет от зелёного к красному по проценту)
        local r = math.floor(255 * (1 - hpFrac))
        local g = math.floor(220 * hpFrac) + 20
        draw.RoundedBox(2, barX, barY, barW * hpFrac, barH, Color(r, g, 60))

        -- HP текст
        draw.SimpleTextOutlined(
            hp .. " / " .. maxHp,
            ALLY_HP_FONT,
            scr.x, barY + 10,
            Color(220, 255, 220, 220),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )
    end
end)

-- =========================================================
-- ОЧИСТКА: если игрок в лобби (team 1), ничего не рисуем
-- (уже отсекается проверкой myTeam ~= 2 and ~= 3)
-- =========================================================