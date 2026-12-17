BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ШРИФТЫ (в стиле cl_hud)
-- =========================================================
surface.CreateFont("BookDota_SB_Title", { font = "Segoe UI", size = 26, weight = 900 })
surface.CreateFont("BookDota_SB_Head",  { font = "Segoe UI", size = 14, weight = 800 })
surface.CreateFont("BookDota_SB_Cell",  { font = "Segoe UI", size = 15, weight = 600 })
surface.CreateFont("BookDota_SB_Name",  { font = "Segoe UI", size = 16, weight = 700 })
surface.CreateFont("BookDota_SB_Score", { font = "Segoe UI", size = 32, weight = 900 })
surface.CreateFont("BookDota_SB_Small", { font = "Segoe UI", size = 13, weight = 600 })
surface.CreateFont("BookDota_SB_Label", { font = "Segoe UI", size = 12, weight = 800 })

-- =========================================================
-- ТЕМА (в стиле cl_hud)
-- =========================================================
local THEME = {
    shadow      = Color(0, 0, 0, 180),
    frameOuter  = Color(45, 50, 55, 255),
    frameInner  = Color(12, 14, 16, 245),
    cornerTop   = Color(110, 120, 130, 220),
    cornerBot   = Color(30, 35, 40, 255),
    cornerSide  = Color(70, 78, 86, 230),
    value       = Color(235, 235, 235, 255),
    title       = Color(255, 220, 120, 255),
    dim         = Color(150, 150, 160, 220),
    gold        = Color(255, 220, 120, 255),
    panel       = Color(18, 22, 26, 240),
    panelAlt    = Color(28, 32, 38, 240),
    rowStripe   = Color(255, 255, 255, 6),
    dead        = Color(110, 110, 118, 180),
    teamRed     = Color(200, 40, 40),
    teamGreen   = Color(60, 200, 80),
    rowRedBg    = Color(40, 18, 22, 230),
    rowGreenBg  = Color(16, 36, 22, 230),
    phasePrep   = Color(120, 200, 255),
    phaseBattle = Color(255, 150, 150),
    phaseEnded  = Color(200, 160, 255),
    phaseWait   = Color(180, 180, 180),
}

local function DrawPanelFrame(x, y, w, h)
    draw.RoundedBox(3, x - 3, y - 3, w + 6, h + 6, THEME.shadow)
    draw.RoundedBox(2, x - 1, y - 1, w + 2, h + 2, THEME.frameOuter)
    draw.RoundedBox(1, x + 2, y + 2, w - 4, h - 4, THEME.frameInner)
    surface.SetDrawColor(THEME.cornerTop)
    surface.DrawRect(x, y, w, 1)
    surface.SetDrawColor(THEME.cornerBot)
    surface.DrawRect(x, y + h - 1, w, 1)
    surface.SetDrawColor(THEME.cornerSide)
    surface.DrawRect(x - 5, y + 4, 3, h - 8)
    surface.DrawRect(x + w + 2, y + 4, 3, h - 8)
end

-- =========================================================
-- АВАТАРКИ (тот же механизм, что в phasehud)
-- =========================================================
local getAvatarMaterial = nil
do
    local ok, fn = pcall(include, "material_avatar.lua")
    if ok and type(fn) == "function" then
        getAvatarMaterial = fn
    end
end

local AVATAR_CACHE     = {}
local AVATAR_REQUESTED = {}
local AVATAR_DEFAULT   = Material("vgui/avatar_default")

local function GetAvatarMat(sid64, isBot)
    if isBot or not sid64 or sid64 == "" then return AVATAR_DEFAULT end

    if AVATAR_CACHE[sid64] then return AVATAR_CACHE[sid64] end
    if AVATAR_REQUESTED[sid64] or not getAvatarMaterial then return AVATAR_DEFAULT end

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
-- СЕТЬ
-- =========================================================
local SCORE_DATA = {}

net.Receive("BookDota_Scoreboard", function()
    SCORE_DATA = net.ReadTable() or {}
end)

-- =========================================================
-- Отрисовка
-- =========================================================
local function DrawScoreboard()
    local S = BOOK_DOTA.State or {}
    local cfg = BOOK_DOTA.CONFIG or {}
    local phase = S.phase or "waiting"

    local scrW, scrH = ScrW(), ScrH()

    -- Фон как у остальных окон
    draw.RoundedBox(0, 0, 0, scrW, scrH, Color(10, 12, 14, 245))

    -- =========================================================
    -- ВЕРХНЯЯ ПАНЕЛЬ: СЧЁТ + ФАЗА
    -- =========================================================
    local topH = 100
    local topBoxX = 20
    local topBoxY = 14
    local topBoxW = scrW - 40
    local topBoxH = topH - 20

    DrawPanelFrame(topBoxX, topBoxY, topBoxW, topBoxH)

    -- Центральный счёт
    local a = (S.teamKills and S.teamKills[cfg.TEAM_ATTACKER]) or 0
    local d = (S.teamKills and S.teamKills[cfg.TEAM_DEFENDER]) or 0

    local cx = scrW / 2
    local cy = topBoxY + 28

    -- Подпись "SCORE"
    draw.SimpleTextOutlined("SCORE", "BookDota_SB_Label",
        cx, topBoxY + 6,
        THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
        1, Color(0, 0, 0, 255))

    -- DIRE (красный) — цифра — ":" — цифра — RADIANT (зелёный)
    draw.SimpleTextOutlined("DIRE", "BookDota_SB_Head",
        cx - 180, cy,
        THEME.teamRed, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 255))

    draw.SimpleTextOutlined(tostring(a), "BookDota_SB_Score",
        cx - 110, cy,
        THEME.teamRed, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 255))

    draw.SimpleTextOutlined(":", "BookDota_SB_Score",
        cx, cy,
        THEME.value, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 255))

    draw.SimpleTextOutlined(tostring(d), "BookDota_SB_Score",
        cx + 110, cy,
        THEME.teamGreen, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 255))

    draw.SimpleTextOutlined("RADIANT", "BookDota_SB_Head",
        cx + 180, cy,
        THEME.teamGreen, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 255))

    -- Фаза / таймер
    local phaseText, phaseCol = "", THEME.dim
    if phase == "waiting" then
        phaseText = "WAITING FOR PLAYERS"
        phaseCol  = THEME.phaseWait
    elseif phase == "prep" then
        local left = math.max(0, (S.phaseEnd or 0) - CurTime())
        phaseText = "PREPARATION  •  " .. math.ceil(left) .. "s"
        phaseCol  = THEME.phasePrep
    elseif phase == "battle" then
        local left = math.max(0, (S.phaseEnd or 0) - CurTime())
        local m = math.floor(left / 60)
        local s = math.floor(left % 60)
        phaseText = "BATTLE  •  " .. string.format("%02d:%02d", m, s)
        phaseCol  = THEME.phaseBattle
    elseif phase == "ended" then
        phaseText = "MATCH ENDED  •  round " .. (S.roundNumber or 1) ..
                    " / " .. (cfg.ROUNDS_PER_MAP or 3)
        phaseCol  = THEME.phaseEnded
    end

    draw.SimpleTextOutlined(phaseText, "BookDota_SB_Title",
        cx, topBoxY + topBoxH - 22,
        THEME.title, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 255))

    -- =========================================================
    -- ДВЕ ТАБЛИЦЫ: DIRE / RADIANT
    -- =========================================================
    local margin = 20
    local gap    = 20
    local panelW = (scrW - margin * 2 - gap) / 2
    local panelTop = topH + 20
    local panelH = scrH - panelTop - margin

    local function DrawTeamPanel(teamId, x, colorMain, rowBg)
        DrawPanelFrame(x, panelTop, panelW, panelH)

        -- Заголовок команды
        local headerH = 44
        draw.RoundedBox(2, x + 2, panelTop + 2, panelW - 4, headerH, rowBg)

        local teamName = (teamId == cfg.TEAM_ATTACKER) and "DIRE" or "RADIANT"
        draw.SimpleTextOutlined(
            teamName, "BookDota_SB_Title",
            x + panelW / 2, panelTop + headerH / 2 + 2,
            colorMain,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )
        -- Полоски в стиле HUD под заголовком
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(x + 6, panelTop + headerH + 2, panelW - 12, 1)

        -- Строки
        local y = panelTop + headerH + 8
        local rowH = 40
        local padX = 12

        local colX = {
            avatar = x + padX,
            nick   = x + padX + 48,
            role   = x + padX + 48 + 230,
            k      = x + padX + 48 + 320,
            d      = x + padX + 48 + 360,
            a      = x + padX + 48 + 400,
            gold   = x + panelW - 90,
        }

        draw.SimpleText("PLAYER", "BookDota_SB_Head",
            colX.nick, y + 8, THEME.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("ROLE", "BookDota_SB_Head",
            colX.role, y + 8, THEME.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("K", "BookDota_SB_Head",
            colX.k + 15, y + 8, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        draw.SimpleText("D", "BookDota_SB_Head",
            colX.d + 15, y + 8, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        draw.SimpleText("A", "BookDota_SB_Head",
            colX.a + 15, y + 8, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        draw.SimpleText("GOLD", "BookDota_SB_Head",
            colX.gold + 30, y + 8, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawRect(x + padX, y + 30, panelW - padX * 2, 1)

        y = y + 36

        -- Сортировка
        local teamRows = {}
        for _, row in ipairs(SCORE_DATA or {}) do
            if row.team == teamId then
                teamRows[#teamRows + 1] = row
            end
        end

        table.sort(teamRows, function(A, B)
            if A.kills ~= B.kills then return A.kills > B.kills end
            if A.deaths ~= B.deaths then return A.deaths < B.deaths end
            return A.nick < B.nick
        end)

        if #teamRows == 0 then
            draw.SimpleText("No players", "BookDota_SB_Cell",
                x + panelW / 2, y + rowH,
                THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        for i, row in ipairs(teamRows) do
            local ry = y + (i - 1) * rowH
-- Подсветка при наведении
local mx, my = gui.MousePos()
if mx >= x and mx <= x + panelW and my >= ry and my <= ry + rowH then
    draw.RoundedBox(0, x + 4, ry, panelW - 8, rowH, Color(255, 255, 255, 15))
end
            -- Альтернативные полосы (тонкие, как в HUD)
            if i % 2 == 0 then
                draw.RoundedBox(0, x + 4, ry, panelW - 8, rowH, THEME.rowStripe)
            end

            local alive  = row.alive == 1
            local textCol = alive and THEME.value or THEME.dead

            -- Аватарка
            local avSize = 32
            local avX = colX.avatar
            local avY = ry + (rowH - avSize) / 2

            draw.RoundedBox(3, avX - 1, avY - 1, avSize + 2, avSize + 2, Color(0, 0, 0, 200))

            local sid = row.sid
            local isBot = row.isBot == 1
            local mat = GetAvatarMat(sid, isBot)

            if mat and not mat:IsError() then
                surface.SetMaterial(mat)
                if alive then
                    surface.SetDrawColor(255, 255, 255, 255)
                else
                    surface.SetDrawColor(110, 110, 110, 255)
                end
                surface.DrawTexturedRect(avX, avY, avSize, avSize)
            else
                draw.RoundedBox(3, avX, avY, avSize, avSize,
                    alive and colorMain or Color(60, 60, 60))
                draw.SimpleText(
                    string.sub(row.nick or "?", 1, 2),
                    "BookDota_SB_Cell",
                    avX + avSize / 2, avY + avSize / 2,
                    color_white,
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
                )
            end

            surface.SetDrawColor(alive and colorMain or THEME.dead)
            surface.DrawOutlinedRect(avX - 1, avY - 1, avSize + 2, avSize + 2, 1)

            -- Ник
            draw.SimpleText(
                row.nick or "",
                "BookDota_SB_Name",
                colX.nick, ry + rowH / 2,
                textCol,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER
            )

            -- Роль
            local roleData = BOOK_DOTA.ROLES and BOOK_DOTA.ROLES[row.role or ""]
            local roleName = roleData and roleData.name or ""
            local roleCol  = roleData and roleData.color or THEME.dim
            if not alive then roleCol = THEME.dead end

            draw.SimpleText(
                roleName,
                "BookDota_SB_Cell",
                colX.role, ry + rowH / 2,
                roleCol,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER
            )

            -- K / D / A
            draw.SimpleText(tostring(row.kills or 0), "BookDota_SB_Cell",
                colX.k + 15, ry + rowH / 2, textCol,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(tostring(row.deaths or 0), "BookDota_SB_Cell",
                colX.d + 15, ry + rowH / 2, textCol,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(tostring(row.assists or 0), "BookDota_SB_Cell",
                colX.a + 15, ry + rowH / 2, textCol,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            -- Золото
            draw.SimpleText(
                tostring(row.gold or 0) .. "g",
                "BookDota_SB_Cell",
                colX.gold + 30, ry + rowH / 2,
                alive and THEME.gold or THEME.dead,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
            )
        end
    end

    DrawTeamPanel(cfg.TEAM_ATTACKER or 2, margin, THEME.teamRed, THEME.rowRedBg)
    DrawTeamPanel(cfg.TEAM_DEFENDER or 3, margin + panelW + gap, THEME.teamGreen, THEME.rowGreenBg)

    -- =========================================================
    -- СПЕКТАТОРЫ / ЛОББИ
    -- =========================================================
    local specPlayers = {}
    for _, row in ipairs(SCORE_DATA or {}) do
        if row.team ~= (cfg.TEAM_ATTACKER or 2) and row.team ~= (cfg.TEAM_DEFENDER or 3) then
            specPlayers[#specPlayers + 1] = row
        end
    end

    if #specPlayers > 0 then
        local specH = 26
        local specY = scrH - margin - specH
        local specW = scrW - margin * 2

        draw.RoundedBox(3, margin, specY, specW, specH, THEME.panel)
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(margin, specY, specW, 1)
        surface.SetDrawColor(THEME.cornerBot)
        surface.DrawRect(margin, specY + specH - 1, specW, 1)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(margin, specY, specW, specH, 1)

        local names = {}
        for _, row in ipairs(specPlayers) do
            names[#names + 1] = row.nick or "?"
        end

        draw.SimpleText(
            "SPECTATORS: " .. table.concat(names, ", "),
            "BookDota_SB_Small",
            margin + 12, specY + specH / 2,
            THEME.dim,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER
        )
    end
end

-- =========================================================
-- TAB
-- =========================================================
-- =========================================================
-- TAB
-- =========================================================
local scoreboardOpen = false

hook.Add("Think", "BookDota_ScoreboardTrack", function()
    local isDown = input.IsKeyDown(KEY_TAB)

    if BOOK_DOTA.IsChatOpen and BOOK_DOTA.IsChatOpen() then
        isDown = false
    end

    BOOK_DOTA.ScoreboardOpen = isDown  -- ← добавляем

    if isDown and not scoreboardOpen then
        if BOOK_DOTA.SetPortraitVisible then
            BOOK_DOTA.SetPortraitVisible(false)
        end
        gui.EnableScreenClicker(true)
    elseif not isDown and scoreboardOpen then
        if BOOK_DOTA.SetPortraitVisible then
            BOOK_DOTA.SetPortraitVisible(true)
        end
        gui.EnableScreenClicker(false)
    end

    scoreboardOpen = isDown
end)

-- Используем HUDPaint с высоким приоритетом (по умолчанию 0).
-- Чем выше приоритет, тем позже отрисовывается.
hook.Add("HUDPaint", "BookDota_ScoreboardPaint", function()
    if not scoreboardOpen then return end
    DrawScoreboard()
end, 99999) -- <-- 99999 гарантирует, что счётчик нарисуется поверх других HUDPaint

-- =========================================================
-- Скрываем стандартный HUD при открытом scoreboard
-- =========================================================
hook.Add("HUDShouldDraw", "BookDota_HideHUDOnScoreboard", function(name)
    if not scoreboardOpen then return end

    local hide = {
        CHudHealth        = true,
        CHudBattery       = true,
        CHudAmmo          = true,
        CHudSecondaryAmmo = true,
        CHudWeaponSelection = true,
        CHudCrosshair     = true,
        CHudDamageIndicator = true,
        CHudZoom          = true,
        CHudPoisonDamageIndicator = true,
        CHudSuitPower     = true,
        CHudTrain         = true,
        CHudGeiger        = true,
        CHudScoreboard    = true,
    }

    if hide[name] then return false end
    return true
end)

-- =========================================================
-- Блокировка встроенной таблицы GMod
-- =========================================================
hook.Add("ScoreboardShow", "BookDota_BlockDefaultScoreboard", function()
    return true
end)

function GM:HUDDrawScoreBoard()
end

concommand.Add("dota_listanim", function()
    local e = LocalPlayer():GetEyeTrace().Entity
    if not IsValid(e) then
        print("[dota_listanim] No entity under crosshair")
        return
    end
    print("[dota_listanim] Model:", e:GetModel())
    for i = 0, e:GetSequenceCount() - 1 do
        print(i, e:GetSequenceName(i))
    end
end)

-- =========================================================
-- ЛИЧНЫЙ МУТ
-- =========================================================
local function OpenPlayerMenu(plySid, plyNick)
    if not plySid or plySid == "" then return end
    
    gui.EnableScreenClicker(true)
    
    local menu = DermaMenu()
    
    -- Steam профиль
    menu:AddOption("Open Steam Profile", function()
        if plySid and plySid ~= "" then
            gui.OpenURL("https://steamcommunity.com/profiles/" .. plySid)
        end
    end)
    
    -- Скопировать SteamID
    menu:AddOption("Copy SteamID", function()
        if plySid and plySid ~= "" then
            SetClipboardText(plySid)
            surface.PlaySound("dota/Ui_buttonclick.ogg")
            chat.AddText(Color(100, 255, 100), "[Chat] SteamID copied: " .. plySid)
        end
    end)
    
    menu:AddSpacer()
    
    -- ЛИЧНЫЙ МУТ (кнопка есть всегда, если не сам себя)
    local lp = LocalPlayer()
    local isSelf = IsValid(lp) and lp:SteamID64() == plySid
    
    if not isSelf then
        local isMuted = false
        if BOOK_DOTA and BOOK_DOTA.IsMuted then
            isMuted = BOOK_DOTA.IsMuted(plySid)
        end
        
        menu:AddOption(
            isMuted and "Unmute (only for you)" or "Mute (only for you)",
            function()
                if BOOK_DOTA and BOOK_DOTA.ToggleMute then
                    BOOK_DOTA.ToggleMute(plySid, plyNick)
                end
            end
        )
    end
    
    menu:Open()
end

-- =========================================================
-- ПЕРЕХВАТ КЛИКОВ НА SCOREBOARD
-- =========================================================
-- =========================================================
-- ПЕРЕХВАТ КЛИКОВ НА SCOREBOARD
-- =========================================================
local scoreboardClickState = 0
local scoreboardClickX, scoreboardClickY = 0, 0

hook.Add("Think", "BookDota_ScoreboardClick", function()
    if not scoreboardOpen then
        scoreboardClickState = 0
        return
    end
    
    -- ЛКМ зажата — запоминаем позицию
    if input.IsMouseDown(MOUSE_LEFT) then
        if scoreboardClickState == 0 then
            scoreboardClickState = 1
            scoreboardClickX, scoreboardClickY = gui.MousePos()
        end
        return
    end
    
    -- ЛКМ отпущена — обрабатываем
    if scoreboardClickState == 1 then
        scoreboardClickState = 2
        
        local mx, my = gui.MousePos()
        if math.abs(mx - scoreboardClickX) > 10 or math.abs(my - scoreboardClickY) > 10 then
            timer.Simple(0.1, function() scoreboardClickState = 0 end)
            return
        end
        
        local S = BOOK_DOTA.State or {}
        local cfg = BOOK_DOTA.CONFIG or {}
        local scrW, scrH = ScrW(), ScrH()
        
        local topH = 100
        local margin = 20
        local gap = 20
        local panelW = (scrW - margin * 2 - gap) / 2
        local panelTop = topH + 20
        local panelH = scrH - panelTop - margin
        
        local function CheckClickInTeam(teamId, x)
            if mx < x or mx > x + panelW then return nil end
            if my < panelTop or my > panelTop + panelH then return nil end
            
            local headerH = 44
            local y = panelTop + headerH + 8 + 36
            local rowH = 40
            
            local teamRows = {}
            for _, row in ipairs(SCORE_DATA or {}) do
                if row.team == teamId then
                    teamRows[#teamRows + 1] = row
                end
            end
            
            table.sort(teamRows, function(A, B)
                if A.kills ~= B.kills then return A.kills > B.kills end
                if A.deaths ~= B.deaths then return A.deaths < B.deaths end
                return A.nick < B.nick
            end)
            
            for i, row in ipairs(teamRows) do
                local ry = y + (i - 1) * rowH
                if my >= ry and my <= ry + rowH then
                    return row
                end
            end
            
            return nil
        end
        
        local clickedRow = CheckClickInTeam(cfg.TEAM_ATTACKER or 2, margin)
        if not clickedRow then
            clickedRow = CheckClickInTeam(cfg.TEAM_DEFENDER or 3, margin + panelW + gap)
        end
        
        if clickedRow then
            OpenPlayerMenu(clickedRow.sid, clickedRow.nick)
        end
        
        timer.Simple(0.2, function()
            if scoreboardOpen then
                scoreboardClickState = 0
            end
        end)
    end
end)