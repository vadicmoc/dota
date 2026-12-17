BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ШРИФТЫ
-- =========================================================
surface.CreateFont("BookDota_Sum_Title", { font = "Segoe UI", size = 26, weight = 900, antialias = true })
surface.CreateFont("BookDota_Sum_Head",  { font = "Segoe UI", size = 16, weight = 800, antialias = true })
surface.CreateFont("BookDota_Sum_Body",  { font = "Segoe UI", size = 15, weight = 600, antialias = true })
surface.CreateFont("BookDota_Sum_Small", { font = "Segoe UI", size = 13, weight = 700, antialias = true })
surface.CreateFont("BookDota_Sum_Value", { font = "Segoe UI", size = 20, weight = 900, antialias = true })
surface.CreateFont("BookDota_Sum_Tab",   { font = "Segoe UI", size = 15, weight = 900, antialias = true })

-- =========================================================
-- ТЕМА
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
    rowHover    = Color(45, 55, 70, 235),
    tabActive   = Color(40, 55, 70, 240),
    tabIdle     = Color(20, 24, 28, 220),
    tabHover    = Color(30, 35, 40, 230),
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
-- АВАТАРКИ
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

local function GetAvatar(sid, isBot)
    if isBot or not sid or sid == "" then return AVATAR_DEFAULT end
    if AVATAR_CACHE[sid] then return AVATAR_CACHE[sid] end
    if AVATAR_REQUESTED[sid] or not getAvatarMaterial then return AVATAR_DEFAULT end

    AVATAR_REQUESTED[sid] = true
    getAvatarMaterial(sid, function(mat)
        AVATAR_CACHE[sid] = (mat and not mat:IsError()) and mat or AVATAR_DEFAULT
    end)
    return AVATAR_DEFAULT
end

-- =========================================================
-- ДАННЫЕ
-- =========================================================
local DATA        = { top = {}, personal = nil }
local summaryFrame = nil
local currentTab   = "top"

local PERSONAL_CATS = {
    { field = "kills",       label = "KILLS" },
    { field = "deaths",      label = "DEATHS" },
    { field = "assists",     label = "ASSISTS" },
    { field = "damageDealt", label = "DAMAGE DEALT" },
    { field = "damageTaken", label = "DAMAGE TAKEN" },
    { field = "creepKills",  label = "CREEP KILLS" },
    { field = "buildingDmg", label = "BUILDING DAMAGE" }, -- ← NEW
    { field = "gold",        label = "GOLD" },
}

net.Receive("BookDota_RoundSummary", function()
    local topCount = net.ReadUInt(8)
    DATA.top = {}
    for i = 1, topCount do
        DATA.top[i] = {
            id    = net.ReadString(),
            label = net.ReadString(),
            sid   = net.ReadString(),
            nick  = net.ReadString(),
            isBot = net.ReadBool(),
            value = net.ReadUInt(20),
        }
    end

    if net.ReadBool() then
        DATA.personal = {
            kills       = net.ReadUInt(20),
            deaths      = net.ReadUInt(20),
            assists     = net.ReadUInt(20),
            damageDealt = net.ReadUInt(20),
            damageTaken = net.ReadUInt(20),
            creepKills  = net.ReadUInt(20),
            buildingDmg = net.ReadUInt(20), -- ← NEW
            gold        = net.ReadUInt(20),
        }
    else
        DATA.personal = nil
    end

    OpenRoundSummary()
end)

-- =========================================================
-- ВКЛАДКА: STANDOUTS
-- =========================================================
local function BuildStandouts(panel)
    local scroll = vgui.Create("DScrollPanel", panel)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 8, 8, 8)

    for _, entry in ipairs(DATA.top) do
        local row = vgui.Create("DButton", scroll)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 6)
        row:SetTall(64)
        row:SetText("")

        row.Paint = function(self, w, h)
            local bg = self:IsHovered() and THEME.rowHover or THEME.panelAlt
            draw.RoundedBox(3, 0, 0, w, h, bg)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            surface.SetDrawColor(THEME.cornerTop)
            surface.DrawRect(2, 2, w - 4, 1)
            surface.SetDrawColor(THEME.cornerBot)
            surface.DrawRect(2, h - 3, w - 4, 1)

            -- Аватарка победителя
            local avSize = 48
            local avX = 10
            local avY = (h - avSize) / 2

            draw.RoundedBox(3, avX - 1, avY - 1, avSize + 2, avSize + 2, Color(0, 0, 0, 200))

            if entry.nick ~= "" then
                local mat = GetAvatar(entry.sid, entry.isBot)
                if mat and not mat:IsError() then
                    surface.SetMaterial(mat)
                    surface.SetDrawColor(255, 255, 255, 255)
                    surface.DrawTexturedRect(avX, avY, avSize, avSize)
                else
                    draw.RoundedBox(3, avX, avY, avSize, avSize, THEME.panel)
                    draw.SimpleText(
                        string.sub(entry.nick, 1, 2):upper(),
                        "DermaLarge",
                        avX + avSize / 2, avY + avSize / 2,
                        THEME.value,
                        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
                    )
                end
            else
                draw.RoundedBox(3, avX, avY, avSize, avSize, THEME.panel)
                draw.SimpleText(
                    "—", "DermaLarge",
                    avX + avSize / 2, avY + avSize / 2,
                    THEME.dim,
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
                )
            end

            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(avX - 1, avY - 1, avSize + 2, avSize + 2, 1)

            -- Категория + ник
            local textX = avX + avSize + 12
            draw.SimpleText(entry.label, "BookDota_Sum_Small",
                textX, h / 2 - 12, THEME.dim,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local nickText = (entry.nick ~= "") and entry.nick or "—"
            local nickCol  = (entry.nick ~= "") and THEME.value or THEME.dim
            draw.SimpleText(nickText, "BookDota_Sum_Head",
                textX, h / 2 + 12, nickCol,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            -- Значение
            local valText = (entry.value > 0) and tostring(entry.value) or "—"
            draw.SimpleText(valText, "BookDota_Sum_Value",
                w - 16, h / 2, THEME.gold,
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
end

-- =========================================================
-- ВКЛАДКА: PERSONAL
-- =========================================================
local function BuildPersonal(panel)
    if not DATA.personal then
        local lbl = vgui.Create("DLabel", panel)
        lbl:SetPos(20, 20)
        lbl:SetSize(400, 30)
        lbl:SetText("You did not participate in this round.")
        lbl:SetFont("BookDota_Sum_Body")
        lbl:SetTextColor(THEME.dim)
        return
    end

    local scroll = vgui.Create("DScrollPanel", panel)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 8, 8, 8)

    for _, cat in ipairs(PERSONAL_CATS) do
        local val = DATA.personal[cat.field] or 0

        local row = vgui.Create("DPanel", scroll)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 4)
        row:SetTall(44)
        row.Paint = function(_, w, h)
            draw.RoundedBox(3, 0, 0, w, h, THEME.panelAlt)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            surface.SetDrawColor(THEME.cornerTop)
            surface.DrawRect(2, 2, w - 4, 1)
            surface.SetDrawColor(THEME.cornerBot)
            surface.DrawRect(2, h - 3, w - 4, 1)

            draw.SimpleText(cat.label, "BookDota_Sum_Small",
                14, h / 2, THEME.dim,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            draw.SimpleText(tostring(val), "BookDota_Sum_Value",
                w - 14, h / 2, THEME.gold,
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
end

-- =========================================================
-- ОТКРЫТИЕ
-- =========================================================
function OpenRoundSummary()
    if IsValid(summaryFrame) then summaryFrame:Remove() end

    local f = vgui.Create("DFrame")
    summaryFrame = f
    f:SetSize(math.min(900, ScrW() * 0.85), math.min(720, ScrH() * 0.9))
    f:Center()
    f:SetTitle("")
    f:ShowCloseButton(false)
    f:MakePopup()

    f.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        draw.SimpleTextOutlined(
            "ROUND SUMMARY",
            "BookDota_Sum_Title",
            w / 2, 14,
            THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )

        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 50, w - 40, 1)
    end

    f.OnRemove = function()
        if summaryFrame == f then summaryFrame = nil end
    end

    f.OnKeyCodePressed = function(self, key)
        if key == KEY_ESCAPE then
            self:Remove()
            return true
        end
    end

    -- Закрыть
    local close = vgui.Create("DButton", f)
    close:SetSize(30, 30)
    close:SetPos(f:GetWide() - 38, 8)
    close:SetText("")
    close.Paint = function(self, w, h)
        local bg = self:IsHovered()
            and Color(140, 50, 50, 240) or Color(60, 30, 35, 230)
        draw.RoundedBox(2, 0, 0, w, h, bg)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("X", "DermaDefaultBold",
            w / 2, h / 2, THEME.value,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = function() f:Remove() end

    -- Панель контента
    local tabY = 62
    local tabH = 36
    local tabW = (f:GetWide() - 40 - 8) / 2

    local content = vgui.Create("DPanel", f)
    content:SetPos(20, tabY + tabH + 10)
    content:SetSize(f:GetWide() - 40, f:GetTall() - tabY - tabH - 30)
    content.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end

    local function Redraw()
        if not IsValid(content) then return end
        content:Clear()
        if currentTab == "top" then
            BuildStandouts(content)
        else
            BuildPersonal(content)
        end
    end

    -- Кнопка вкладки
    local function MakeTab(x, label, tabId)
        local b = vgui.Create("DButton", f)
        b:SetPos(x, tabY)
        b:SetSize(tabW, tabH)
        b:SetText("")
        b.Paint = function(self, w, h)
            local active = currentTab == tabId
            local bg = active and THEME.tabActive
                or (self:IsHovered() and THEME.tabHover or THEME.tabIdle)
            draw.RoundedBox(3, 0, 0, w, h, bg)
            surface.SetDrawColor(active and THEME.cornerTop or THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            if active then
                surface.SetDrawColor(THEME.cornerTop)
                surface.DrawRect(2, 2, w - 4, 1)
                surface.DrawRect(2, h - 3, w - 4, 1)
            end
            draw.SimpleText(label, "BookDota_Sum_Tab",
                w / 2, h / 2,
                active and THEME.title or THEME.dim,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        b.DoClick = function()
            if currentTab == tabId then return end
            currentTab = tabId
            Redraw()
        end
    end

    MakeTab(20,         "ROUND STANDOUTS", "top")
    MakeTab(20 + tabW + 8, "YOUR STATS",   "personal")

    Redraw()
end

-- =========================================================
-- Авто-закрытие при смене фазы (раунд стартовал заново)
-- =========================================================
hook.Add("Think", "BookDota_RoundSummary_AutoClose", function()
    if not IsValid(summaryFrame) then return end
    local phase = BOOK_DOTA.State and BOOK_DOTA.State.phase
    if phase and phase ~= "ended" then
        summaryFrame:Remove()
        summaryFrame = nil
    end
end)

surface.CreateFont("BookDota_MatchEnd_Big", {
    font = "Segoe UI",
    size = 96,
    weight = 900,
    antialias = true,
    shadow = false,
})

surface.CreateFont("BookDota_MatchEnd_Sub", {
    font = "Segoe UI",
    size = 24,
    weight = 800,
    antialias = true,
})

local overlay = {
    active      = false,
    team        = 0,
    startTime   = 0,
    duration    = 6,
}

net.Receive("BookDota_MatchEndOverlay", function()
    overlay.active    = true
    overlay.team      = net.ReadUInt(8)
    overlay.startTime = CurTime()
end)

-- =========================================================
-- УСИЛЕННОЕ СВЕЧЕНИЕ
--   • Несколько колец слоёв с разным радиусом и альфой
--   • Пульсация альфы (медленная волна)
--   • Обводка текста (SimpleTextOutlined)
--   • Хроматическая аберрация (сдвиг цвета по краям)
-- =========================================================
local GLOW_LAYERS_FAR = {
    -- Радиус больше → «пушистее» край
    { r = 11,  a = 0.06 },
    { r = 9,  a = 0.10 },
    { r = 7,  a = 0.16 },
    { r = 6,  a = 0.24 },
}
local GLOW_LAYERS_NEAR = {
    -- Компактное «ядро» свечения вокруг букв
    { dx = -2, dy =  0, a = 0.55 },
    { dx =  2, dy =  0, a = 0.55 },
    { dx =  0, dy = -2, a = 0.55 },
    { dx =  0, dy =  2, a = 0.55 },
}

local function DrawGlowText(text, font, cx, cy, textCol, glowCol, alpha, pulse)
    local glowA = glowCol.a * pulse

    -- 1) Дальние «кольца» (мягкий ореол)
    for _, layer in ipairs(GLOW_LAYERS_FAR) do
        local r = layer.r
        local aa = glowA * layer.a
        -- 8 направлений по кругу + центр
        for i = 0, 7 do
            local ang = (i / 8) * math.pi * 2
            local dx = math.cos(ang) * r
            local dy = math.sin(ang) * r
            draw.SimpleText(
                text, font,
                cx + dx, cy + dy,
                Color(glowCol.r, glowCol.g, glowCol.b, aa),
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
            )
        end
        -- и «крест» для плотности
        for _, off in ipairs({
            { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r },
        }) do
            draw.SimpleText(
                text, font,
                cx + off[1], cy + off[2],
                Color(glowCol.r, glowCol.g, glowCol.b, aa),
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
            )
        end
    end

    -- 2) Ближние слои (яркое «ядро»)
    for _, layer in ipairs(GLOW_LAYERS_NEAR) do
        draw.SimpleText(
            text, font,
            cx + layer.dx, cy + layer.dy,
            Color(glowCol.r, glowCol.g, glowCol.b, glowA * layer.a),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
        )
    end

    -- 3) Хроматическая аберрация (сдвиг красного/синего по краям)
    --    Лёгкий сдвиг — не «мыло», а глиф
    local shift = 3
    draw.SimpleText(
        text, font,
        cx - shift, cy,
        Color(glowCol.r, glowCol.g, glowCol.b, glowA * 0.35),
        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
    )
    draw.SimpleText(
        text, font,
        cx + shift, cy,
        Color(glowCol.r, glowCol.g, glowCol.b, glowA * 0.35),
        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
    )

    -- 4) Сам текст + обводка
    draw.SimpleTextOutlined(
        text, font,
        cx, cy,
        textCol,
        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        2,
        Color(0, 0, 0, math.min(alpha, 200))
    )
end

hook.Add("HUDPaint", "BookDota_MatchEnd_Overlay", function()
    if not overlay.active then return end

    local elapsed = CurTime() - overlay.startTime
    if elapsed > overlay.duration then
        overlay.active = false
        return
    end

    -- Fade in / fade out
    local alpha = 255
    if elapsed < 0.4 then
        alpha = math.floor(255 * (elapsed / 0.4))
    elseif elapsed > overlay.duration - 0.8 then
        alpha = math.floor(255 * ((overlay.duration - elapsed) / 0.8))
    end
    alpha = math.Clamp(alpha, 0, 255)

    -- «Выезд» сверху
    local dropOffset = 0
    if elapsed < 0.5 then
        local t = elapsed / 0.5
        t = 1 - (1 - t) ^ 3
        dropOffset = -80 * (1 - t)
    end

    local scrW, scrH = ScrW(), ScrH()
    local cx = scrW / 2
    local cy = scrH * 0.30 + dropOffset

    -- Пульсация: лёгкая волна яркости (не сильно, чтобы не мигало)
    local pulse = 0.85 + math.sin(elapsed * 3.5) * 0.15

    local text = "DRAW"
    local textCol = Color(200, 200, 200, alpha)
    local glowCol = Color(120, 120, 120, alpha)

    if overlay.team == 2 then
        -- DIRE: чёрный текст, красное свечение
        text = "DIRE VICTORY"
        textCol = Color(10, 10, 10, alpha)
        glowCol = Color(230, 30, 30, alpha)
    elseif overlay.team == 3 then
        -- RADIANT: белый текст, зелёное свечение
        text = "RADIANT VICTORY"
        textCol = Color(255, 255, 255, alpha)
        glowCol = Color(60, 240, 60, alpha)
    end

    DrawGlowText(text, "BookDota_MatchEnd_Big", cx, cy, textCol, glowCol, alpha, pulse)

    -- Подзаголовок: тоже со свечением, но меньше
    local subGlow = Color(glowCol.r, glowCol.g, glowCol.b, alpha * 0.6)
    for _, off in ipairs({
        { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 },
    }) do
        draw.SimpleText(
            "MATCH ENDED", "BookDota_MatchEnd_Sub",
            cx + off[1], cy + 80 + off[2],
            subGlow,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
        )
    end
    draw.SimpleText(
        "MATCH ENDED", "BookDota_MatchEnd_Sub",
        cx, cy + 80,
        Color(220, 220, 220, alpha * 0.9),
        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
    )
end)