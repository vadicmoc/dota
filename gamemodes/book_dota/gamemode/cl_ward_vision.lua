BOOK_DOTA = BOOK_DOTA or {}

local WARD_DETECT_RADIUS = 800
local WARD_CLASS = "thaum_ward"

-- Кеш: пересчитываем не чаще, чем раз в 0.2 сек (для PreDrawHalos)
local cachedEnemies = {}
local cacheTime = 0

local function GetLocalTeam()
    local lp = LocalPlayer()
    if not IsValid(lp) then return nil end
    local t = lp:Team()
    if t ~= 2 and t ~= 3 then return nil end
    return t
end

-- =========================================================
-- Обнаружение: какие враги попадают под союзные варды
-- =========================================================
local function RecalculateDetectedEnemies()
    local myTeam = GetLocalTeam()
    if not myTeam then
        cachedEnemies = {}
        return
    end

    -- Собираем союзные варды и обсерверы
    local alliedWards = {}
    
    -- 1. Обычные варды (thaum_ward) — всегда союзные, если TeamId совпадает
    for _, ward in ipairs(ents.FindByClass("thaum_ward")) do
        if IsValid(ward) and ward:GetTeamId() == myTeam then
            alliedWards[#alliedWards + 1] = ward
        end
    end

    -- 2. Обсерверы (thaum_observer) — только если они захвачены и TeamId совпадает
    for _, obs in ipairs(ents.FindByClass("thaum_observer")) do
        if IsValid(obs) and obs:GetTeamId() == myTeam and not obs:GetIsNeutral() then
            alliedWards[#alliedWards + 1] = obs
        end
    end

    if #alliedWards == 0 then
        cachedEnemies = {}
        return
    end

    -- Кэш множества врагов
    local detected = {}
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        if not ply:Alive() then continue end
        if ply:Team() == myTeam then continue end
        if ply:Team() ~= 2 and ply:Team() ~= 3 then continue end
        if ply:GetNoDraw() then continue end

        for _, ward in ipairs(alliedWards) do
            if not IsValid(ward) then continue end
            if ward:GetPos():DistToSqr(ply:GetPos()) <= WARD_DETECT_RADIUS * WARD_DETECT_RADIUS then
                detected[#detected + 1] = ply
                break
            end
        end
    end

    cachedEnemies = detected
end
-- =========================================================
-- Halo на обнаруженных врагов (сквозь стены)
-- =========================================================
hook.Add("PreDrawHalos", "BookDota_WardDetectedEnemies", function()
    -- Пересчитываем не чаще 0.2 сек
    if CurTime() - cacheTime > 0.2 then
        cacheTime = CurTime()
        RecalculateDetectedEnemies()
    end

    if #cachedEnemies == 0 then return end

    -- Красный цвет — «враг, засвечен вардом»
    halo.Add(cachedEnemies, Color(255, 40, 40), 2, 2, 1, true, true)
end)

-- =========================================================
-- Дополнительно: HUD-иконка врага и HP-бар (по желанию)
-- Хочешь только halo — можно убрать этот блок.
-- =========================================================
surface.CreateFont("BookDota_WardEnemy", {
    font = "Roboto",
    size = 16,
    weight = 800,
})

hook.Add("HUDPaint", "BookDota_WardEnemyHUD", function()
    if #cachedEnemies == 0 then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    for _, ply in ipairs(cachedEnemies) do
        if not IsValid(ply) then continue end
        if not ply:Alive() then continue end

        local scr = (ply:GetPos() + Vector(0, 0, 88)):ToScreen()
        if not scr.visible then continue end

        local hp = ply:Health()
        local maxHp = math.max(ply:GetMaxHealth(), 1)
        local frac = math.Clamp(hp / maxHp, 0, 1)

        -- Ник
        draw.SimpleTextOutlined(
            ply:Nick(),
            "BookDota_WardEnemy",
            scr.x, scr.y - 16,
            Color(255, 120, 120, 240),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )

        -- HP bar
        local barW = 70
        local barH = 5
        local barX = scr.x - barW / 2
        local barY = scr.y

        draw.RoundedBox(2, barX - 1, barY - 1, barW + 2, barH + 2, Color(0, 0, 0, 220))
        draw.RoundedBox(2, barX, barY, barW, barH, Color(35, 35, 35, 220))
        draw.RoundedBox(2, barX, barY, barW * frac, barH, Color(255, 60, 60))

        draw.SimpleTextOutlined(
            hp .. " / " .. maxHp,
            "BookDota_WardEnemy",
            scr.x, barY + 10,
            Color(255, 220, 220, 220),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )
    end
end)