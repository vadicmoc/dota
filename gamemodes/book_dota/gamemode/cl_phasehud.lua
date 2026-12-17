BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ЗАГРУЗКА БИБЛИОТЕКИ АВАТАРОК
-- =========================================================
local getAvatarMaterial = include("material_avatar.lua")

net.Receive("BookDota_StateSync", function()
    local phase = net.ReadString()
    local phaseEnd = net.ReadFloat()
    local a = net.ReadUInt(16)
    local d = net.ReadUInt(16)
    local roundNum = net.ReadUInt(8)

    BOOK_DOTA.State = BOOK_DOTA.State or {}
    BOOK_DOTA.State.phase = phase
    BOOK_DOTA.State.phaseEnd = phaseEnd
    BOOK_DOTA.State.roundNumber = roundNum
    BOOK_DOTA.State.teamKills = BOOK_DOTA.State.teamKills or {}
    BOOK_DOTA.State.teamKills[BOOK_DOTA.CONFIG.TEAM_ATTACKER] = a
    BOOK_DOTA.State.teamKills[BOOK_DOTA.CONFIG.TEAM_DEFENDER] = d
end)

-- =========================================================
-- ПРИЁМ ДАННЫХ ЦИКЛА ДНЯ/НОЧИ
-- =========================================================
BOOK_DOTA.DayNight = BOOK_DOTA.DayNight or {}

-- =========================================================
-- ВАЖНО: обработчики BookDota_DayNightSync / BookDota_DayNightCycle
-- НЕ регистрируем здесь. Они живут в cl_daynight.lua, который
-- включается позже (см. cl_init.lua) и пишет в те же поля
-- BOOK_DOTA.DayNight. Дублирующий net.Receive здесь привёл бы
-- к тому, что эта версия никогда не выполнится (GMod заменяет
-- обработчик с тем же именем).
-- =========================================================

-- =========================================================
-- ПРИЁМ ДАННЫХ DEFENSE-РЕЖИМА
-- =========================================================
BOOK_DOTA.DefenseState = BOOK_DOTA.DefenseState or {
    wave       = 0,
    elapsed    = 0,
    nextWaveIn = 0,
}

net.Receive("BookDota_DefenseSync", function()
    BOOK_DOTA.DefenseState.wave       = net.ReadUInt(16)
    BOOK_DOTA.DefenseState.elapsed    = net.ReadFloat()
    BOOK_DOTA.DefenseState.nextWaveIn = net.ReadFloat()
end)

-- =========================================================
-- ШРИФТЫ
-- =========================================================
surface.CreateFont("BookDota_Phase", {
    font = "Roboto",
    size = 18,
    weight = 800,
})

surface.CreateFont("BookDota_Timer", {
    font = "Roboto",
    size = 22,
    weight = 800,
})

surface.CreateFont("BookDota_ScoreSmall", {
    font = "Roboto",
    size = 20,
    weight = 900,
})

surface.CreateFont("BookDota_CycleSmall", {
    font = "Roboto",
    size = 15,
    weight = 800,
    antialias = true,
})

-- =========================================================
-- ЦВЕТА
-- =========================================================
local COL_ATTACKER  = Color(200, 40, 40)   -- Dire
local COL_DEFENDER  = Color(60, 200, 80)   -- Radiant
local COL_BG        = Color(10, 6, 18, 220)
local COL_BORDER    = Color(110, 70, 140)

local PHASE_COLORS = {
    waiting = Color(180, 180, 180),
    prep    = Color(100, 200, 255),
    battle  = Color(255, 120, 120),
    ended   = Color(200, 160, 255),
}

-- =========================================================
-- АВАТАРКИ
-- =========================================================
local AVATAR_CACHE = {}
local AVATAR_REQUESTED = {}
local AVATAR_DEFAULT = Material("vgui/avatar_default")

local function GetAvatarMat(ply)
    if not IsValid(ply) then return AVATAR_DEFAULT end
    if ply:IsBot() then return AVATAR_DEFAULT end

    local sid64 = ply:SteamID64()
    if not sid64 then return AVATAR_DEFAULT end

    if AVATAR_CACHE[sid64] then
        return AVATAR_CACHE[sid64]
    end

    if AVATAR_REQUESTED[sid64] then
        return AVATAR_DEFAULT
    end

    AVATAR_REQUESTED[sid64] = true

    getAvatarMaterial(sid64, function(mat)
        if not mat then
            AVATAR_CACHE[sid64] = AVATAR_DEFAULT
            return
        end
        AVATAR_CACHE[sid64] = mat
    end)

    return AVATAR_DEFAULT
end

-- =========================================================
-- ИНДИКАТОР ЦИКЛА ДНЯ/НОЧИ
-- =========================================================
local function GetCycleInfo()
    local dn = BOOK_DOTA.DayNight
    local TIM = BOOK_DOTA.DAYNIGHT_TIMINGS
    local C   = BOOK_DOTA.DAYNIGHT_CONSTS
    if not dn or not TIM or not C then return nil end
    if not dn.m_BattleStartedAt then return nil end

    local phase = BOOK_DOTA.State and BOOK_DOTA.State.phase
    if phase ~= "battle" then return nil end

    local t = dn.m_Time or 12
    local isDay = (t >= C.TIME_DAWN_END and t < C.TIME_DUSK_START)

    local elapsedInBattle = CurTime() - (dn.m_BattleStartedAt or 0)
    local cyclePos        = elapsedInBattle % TIM.CYCLE_DURATION
    local secsLeft        = TIM.CYCLE_DURATION - cyclePos

    local blendElapsed = CurTime() - (dn.m_BlendStartTime or 0)
    local inTransition = blendElapsed < TIM.TRANSITION_TIME

    return {
        isDay        = isDay,
        secsLeft     = secsLeft,
        inTransition = inTransition,
        toDay        = (not isDay),
        blendLeft    = math.max(0, TIM.TRANSITION_TIME - blendElapsed),
    }
end

local function DrawCycleIcon(cx, cy, size, isDay, alpha)
    alpha = alpha or 255

    if isDay then
        -- Солнце
        draw.RoundedBox(size / 2, cx - size / 2, cy - size / 2, size, size,
            Color(255, 210, 80, alpha))
        draw.RoundedBox(size / 4, cx - size / 4, cy - size / 4, size / 2, size / 2,
            Color(255, 245, 180, alpha))

        surface.SetDrawColor(255, 220, 120, alpha)
        local outer = size * 0.72
        for i = 0, 3 do
            local a = math.rad(i * 45)
            local dx = math.cos(a) * outer
            local dy = math.sin(a) * outer
            surface.DrawLine(
                cx + dx * 0.65, cy + dy * 0.65,
                cx + dx,         cy + dy
            )
        end
    else
        -- Луна
        draw.RoundedBox(size / 2, cx - size / 2, cy - size / 2, size, size,
            Color(200, 210, 235, alpha))
        draw.RoundedBox(size / 2,
            cx - size / 2 + size * 0.35,
            cy - size / 2,
            size, size,
            Color(10, 6, 18, alpha))
    end
end

local function FormatTime(secs)
    secs = math.max(0, math.floor(secs))
    local m = math.floor(secs / 60)
    local s = secs % 60
    return string.format("%02d:%02d", m, s)
end

-- =========================================================
-- HUD
-- =========================================================
hook.Add("HUDPaint", "BookDota_PhaseHUD", function()
    local S = BOOK_DOTA.State
    if not S then return end

    local phase = S.phase or "waiting"
    local isDefense = (BOOK_DOTA.GAME_MODE == 4)

    if phase == "waiting" then
        local col = PHASE_COLORS.waiting
        draw.SimpleTextOutlined(
            "WAITING FOR PLAYERS",
            "BookDota_Phase",
            ScrW() / 2, 20,
            col,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )
        return
    end

    if phase ~= "battle" and phase ~= "prep" and phase ~= "ended" then
        return
    end

    local phaseCol = PHASE_COLORS[phase] or color_white

    -- =====================================================
    -- СОБИРАЕМ ИГРОКОВ ПО КОМАНДАМ
    -- =====================================================
    local attackers = {}
    local defenders = {}

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        local t = ply:Team()
        if t == BOOK_DOTA.CONFIG.TEAM_ATTACKER then
            attackers[#attackers + 1] = ply
        elseif t == BOOK_DOTA.CONFIG.TEAM_DEFENDER then
            defenders[#defenders + 1] = ply
        end
    end

    local AVATAR_SIZE = 42
    local AVATAR_GAP  = 6
    local AVATAR_Y    = 14

    -- =====================================================
    -- ЛЕВЫЕ АВАТАРКИ (ATTACKERS)
    -- =====================================================
    for i, ply in ipairs(attackers) do
        local x = 20 + (i - 1) * (AVATAR_SIZE + AVATAR_GAP)
        local alive = ply:Alive()

        draw.RoundedBox(4, x - 1, AVATAR_Y - 1, AVATAR_SIZE + 2, AVATAR_SIZE + 2, Color(0, 0, 0, 220))

        local mat = GetAvatarMat(ply)

        if mat and not mat:IsError() then
            surface.SetMaterial(mat)
            surface.SetDrawColor(alive and 255 or 80, alive and 255 or 80, alive and 255 or 80, 255)
            surface.DrawTexturedRect(x, AVATAR_Y, AVATAR_SIZE, AVATAR_SIZE)
        else
            draw.RoundedBox(4, x, AVATAR_Y, AVATAR_SIZE, AVATAR_SIZE, alive and COL_ATTACKER or Color(60, 60, 60))
            draw.SimpleText(
                string.sub(ply:Nick(), 1, 2),
                "DermaLarge",
                x + AVATAR_SIZE / 2, AVATAR_Y + AVATAR_SIZE / 2,
                color_white,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
            )
        end

        surface.SetDrawColor(alive and COL_ATTACKER or Color(80, 80, 80))
        surface.DrawOutlinedRect(x - 1, AVATAR_Y - 1, AVATAR_SIZE + 2, AVATAR_SIZE + 2, 2)
    end

    -- =====================================================
    -- ПРАВЫЕ АВАТАРКИ (DEFENDERS)
    -- =====================================================
    local rightBaseX = ScrW() - 20

    for i, ply in ipairs(defenders) do
        local x = rightBaseX - i * (AVATAR_SIZE + AVATAR_GAP) + AVATAR_GAP
        local alive = ply:Alive()

        draw.RoundedBox(4, x - 1, AVATAR_Y - 1, AVATAR_SIZE + 2, AVATAR_SIZE + 2, Color(0, 0, 0, 220))

        local mat = GetAvatarMat(ply)

        if mat and not mat:IsError() then
            surface.SetMaterial(mat)
            surface.SetDrawColor(alive and 255 or 80, alive and 255 or 80, alive and 255 or 80, 255)
            surface.DrawTexturedRect(x, AVATAR_Y, AVATAR_SIZE, AVATAR_SIZE)
        else
            draw.RoundedBox(4, x, AVATAR_Y, AVATAR_SIZE, AVATAR_SIZE, alive and COL_DEFENDER or Color(60, 60, 60))
            draw.SimpleText(
                string.sub(ply:Nick(), 1, 2),
                "DermaLarge",
                x + AVATAR_SIZE / 2, AVATAR_Y + AVATAR_SIZE / 2,
                color_white,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
            )
        end

        surface.SetDrawColor(alive and COL_DEFENDER or Color(80, 80, 80))
        surface.DrawOutlinedRect(x - 1, AVATAR_Y - 1, AVATAR_SIZE + 2, AVATAR_SIZE + 2, 2)
    end

    -- =====================================================
    -- ЦЕНТР: СЧЁТ И ТАЙМЕР
    -- =====================================================
    local cx = ScrW() / 2
    local panelW = 180
    local panelH = 58
    local panelX = cx - panelW / 2
    local panelY = 12

    draw.RoundedBox(8, panelX, panelY, panelW, panelH, COL_BG)
    surface.SetDrawColor(phaseCol.r, phaseCol.g, phaseCol.b, 200)
    surface.DrawOutlinedRect(panelX, panelY, panelW, panelH, 1)
    surface.DrawRect(panelX, panelY, panelW, 2)

    -- =====================================================
    -- СЧЁТ
    --   В Defense PvP-счёт не имеет смысла — показываем
    --   «DEFENSE» и текущую волну вместо a : d.
    -- =====================================================
    if isDefense then
        local ds = BOOK_DOTA.DefenseState or {}
        draw.SimpleTextOutlined(
            "DEFENSE",
            "BookDota_ScoreSmall",
            cx, panelY + 8,
            Color(255, 200, 120),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )
    else
        local a = (S.teamKills and S.teamKills[BOOK_DOTA.CONFIG.TEAM_ATTACKER]) or 0
        local d = (S.teamKills and S.teamKills[BOOK_DOTA.CONFIG.TEAM_DEFENDER]) or 0

        draw.SimpleTextOutlined(
            tostring(a),
            "BookDota_ScoreSmall",
            cx - 30, panelY + 8,
            COL_ATTACKER,
            TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )

        draw.SimpleTextOutlined(
            " : ",
            "BookDota_ScoreSmall",
            cx, panelY + 8,
            Color(200, 200, 200),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )

        draw.SimpleTextOutlined(
            tostring(d),
            "BookDota_ScoreSmall",
            cx + 30, panelY + 8,
            COL_DEFENDER,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )
    end

    -- =====================================================
    -- ТАЙМЕР
    -- =====================================================
    local timerText = ""
    local timerCol = Color(255, 255, 255, 230)

    if phase == "prep" and S.phaseEnd then
        local left = math.max(0, S.phaseEnd - CurTime())
        timerText = "Starts in " .. math.ceil(left) .. "s"
        timerCol = Color(180, 220, 255)

    elseif phase == "battle" then
        if isDefense then
            -- Defense: таймер выживания идёт ВВЕРХ
            local ds = BOOK_DOTA.DefenseState or {}
            local elapsed = math.floor(ds.elapsed or 0)
            local m = math.floor(elapsed / 60)
            local s = elapsed % 60
            timerText = string.format("SURVIVED %02d:%02d", m, s)
            timerCol = Color(200, 255, 200)
        elseif S.phaseEnd then
            local left = math.max(0, S.phaseEnd - CurTime())
            local m = math.floor(left / 60)
            local s = math.floor(left % 60)
            timerText = string.format("%02d:%02d", m, s)
            timerCol = left < 60 and Color(255, 180, 180) or Color(255, 255, 255)
        end

    elseif phase == "ended" then
        local roundNum = S.roundNumber or 1
        local maxRounds = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.ROUNDS_PER_MAP) or 3
        timerText = "Round " .. roundNum .. " / " .. maxRounds .. " ended"
        timerCol = Color(220, 200, 255)
    end

    if timerText ~= "" then
        draw.SimpleTextOutlined(
            timerText,
            "BookDota_Timer",
            cx, panelY + 32,
            timerCol,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )
    end

    -- =====================================================
    -- ИНДИКАТОР ЦИКЛА ДНЯ/НОЧИ (только battle)
    --   Если cl_target_info.lua сейчас нарисовал панель цели,
    --   сдвигаемся ниже её, чтобы не перекрывать.
    -- =====================================================
    local cycleBottomY = panelY + panelH

    -- ▼▼▼ NEW: учёт панели Target Info ▼▼▼
    local targetDrawn   = BOOK_DOTA._TargetInfoDrawnAt
        and (CurTime() - BOOK_DOTA._TargetInfoDrawnAt) < 0.1
    local targetBottomY = BOOK_DOTA._TargetInfoBottomY
    local baseY         = panelY + panelH
    if targetDrawn and targetBottomY and targetBottomY > baseY then
        baseY = targetBottomY + 4
    end
    -- ▲▲▲

    if phase == "battle" then
        local info = GetCycleInfo()
        if info then
            local CYCLE_Y = baseY + 6
            local cycleW  = 132
            local cycleH  = 22
            local cycleX  = cx - cycleW / 2

            draw.RoundedBox(6, cycleX, CYCLE_Y, cycleW, cycleH, Color(10, 6, 18, 220))
            surface.SetDrawColor(phaseCol.r, phaseCol.g, phaseCol.b, 180)
            surface.DrawOutlinedRect(cycleX, CYCLE_Y, cycleW, cycleH, 1)

            local iconSize = 14
            local iconCx   = cycleX + 14
            local iconCy   = CYCLE_Y + cycleH / 2

            if info.inTransition then
                DrawCycleIcon(iconCx, iconCy, iconSize, info.isDay, 255)

                draw.SimpleTextOutlined("→", "BookDota_CycleSmall",
                    iconCx + 12, iconCy, Color(220, 220, 220),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))

                DrawCycleIcon(iconCx + 24, iconCy, iconSize, info.toDay, 255)

                draw.SimpleTextOutlined(
                    string.format("%.0fs", math.ceil(info.blendLeft)),
                    "BookDota_CycleSmall",
                    cycleX + cycleW - 8, iconCy,
                    Color(255, 220, 140),
                    TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER,
                    1, Color(0, 0, 0, 200)
                )
            else
                DrawCycleIcon(iconCx, iconCy, iconSize, info.isDay, 255)

                local label = info.isDay and "DAY" or "NIGHT"
                local labelCol = info.isDay
                    and Color(255, 210, 120)
                    or Color(160, 190, 255)

                draw.SimpleTextOutlined(
                    label,
                    "BookDota_CycleSmall",
                    cycleX + cycleW / 2 + 6, iconCy,
                    labelCol,
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
                    1, Color(0, 0, 0, 200)
                )

                draw.SimpleTextOutlined(
                    FormatTime(info.secsLeft),
                    "BookDota_CycleSmall",
                    cycleX + cycleW - 8, iconCy,
                    info.isDay and Color(255, 220, 140) or Color(160, 190, 255),
                    TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER,
                    1, Color(0, 0, 0, 200)
                )
            end

            cycleBottomY = CYCLE_Y + cycleH
        end
    end

    -- =====================================================
    -- DEFENSE: номер волны + таймер до следующей
    --   Рисуется ПОД индикатором дня/ночи (если он есть)
    --   или сразу под центральной панелью.
    -- =====================================================
    if isDefense and phase == "battle" then
        local ds = BOOK_DOTA.DefenseState or {}

        local waveY = cycleBottomY + 6
        local waveText = string.format(
            "WAVE %d   •   next in %ds",
            ds.wave or 0,
            math.ceil(ds.nextWaveIn or 0)
        )

        -- Чуть шире индикатора дня/ночи, чтобы текст не обрезался
        local waveW = 200
        local waveH = 22
        local waveX = cx - waveW / 2

        draw.RoundedBox(6, waveX, waveY, waveW, waveH, Color(10, 6, 18, 220))
        surface.SetDrawColor(255, 200, 120, 180)
        surface.DrawOutlinedRect(waveX, waveY, waveW, waveH, 1)

        draw.SimpleTextOutlined(
            waveText,
            "BookDota_CycleSmall",
            cx, waveY + waveH / 2,
            Color(255, 200, 120),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 220)
        )
    end
end)