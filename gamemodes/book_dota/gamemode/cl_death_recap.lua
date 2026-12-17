BOOK_DOTA = BOOK_DOTA or {}

surface.CreateFont("BookDota_Death_Title",  { font = "Segoe UI", size = 32, weight = 900, antialias = true })
surface.CreateFont("BookDota_Death_Header", { font = "Segoe UI", size = 20, weight = 800, antialias = true })
surface.CreateFont("BookDota_Death_Body",   { font = "Segoe UI", size = 16, weight = 600, antialias = true })
surface.CreateFont("BookDota_Death_Small",  { font = "Segoe UI", size = 13, weight = 500, antialias = true })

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
    panel       = Color(18, 22, 26, 240),
    panelAlt    = Color(28, 32, 38, 240),
    rowHover    = Color(45, 55, 70, 235),
    fatal       = Color(255, 80, 80),
    dmg         = Color(255, 200, 120),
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

local DeathData = nil
local DeathTime = 0

net.Receive("BookDota_DeathSound", function()
    surface.PlaySound("dota/death.ogg")
end)

net.Receive("BookDota_DeathRecap", function()
    local totalDamage = net.ReadUInt(16)
    local count = net.ReadUInt(8)

    local recap = {}
    for i = 1, count do
        local attacker = net.ReadString()
        local total = net.ReadUInt(16)
        local isLethal = net.ReadBool()

        local sourcesCount = net.ReadUInt(8)
        local sources = {}
        for j = 1, sourcesCount do
            local name = net.ReadString()
            local amount = net.ReadUInt(16)
            table.insert(sources, { name = name, amount = amount })
        end

        table.insert(recap, {
            attacker = attacker,
            total    = total,
            isLethal = isLethal,
            sources  = sources,
        })
    end

    DeathData = { total = totalDamage, recap = recap }
    DeathTime = CurTime() + 10
end)

-- =========================================================
-- Отрисовка
-- =========================================================
hook.Add("HUDPaint", "BookDota_DeathRecap_HUD", function()
    if not DeathData then return end
    if CurTime() > DeathTime then
        DeathData = nil
        return
    end

    local w, h = ScrW(), ScrH()
    local panelW = 620
    local panelH = 470
    local panelX = w / 2 - panelW / 2
    local panelY = h / 2 - panelH / 2

    -- Затемнение фона
    draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 180))

    -- =========================================================
    -- ПАНЕЛЬ
    -- =========================================================
    draw.RoundedBox(0, panelX, panelY, panelW, panelH, Color(10, 12, 14, 245))
    surface.SetDrawColor(THEME.frameOuter)
    surface.DrawOutlinedRect(panelX, panelY, panelW, panelH, 2)

    -- =========================================================
    -- ЗАГОЛОВОК
    -- =========================================================
    draw.SimpleTextOutlined(
        "YOU DIED",
        "BookDota_Death_Title",
        w / 2, panelY + 18,
        THEME.fatal,
        TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
        1, Color(0, 0, 0, 255)
    )

    -- Декоративная линия под заголовком
    surface.SetDrawColor(THEME.cornerTop)
    surface.DrawRect(panelX + 20, panelY + 62, panelW - 40, 1)

    -- =========================================================
    -- TOTAL DAMAGE — как HUD-bar
    -- =========================================================
    local totalBarX = panelX + 20
    local totalBarY = panelY + 78
    local totalBarW = panelW - 40
    local totalBarH = 26

    -- frame
    draw.RoundedBox(3, totalBarX - 3, totalBarY - 3, totalBarW + 6, totalBarH + 6, THEME.shadow)
    draw.RoundedBox(2, totalBarX - 1, totalBarY - 1, totalBarW + 2, totalBarH + 2, THEME.frameOuter)
    draw.RoundedBox(1, totalBarX + 2, totalBarY + 2, totalBarW - 4, totalBarH - 4, THEME.frameInner)

    -- label слева
    draw.SimpleTextOutlined(
        "TOTAL DAMAGE TAKEN",
        "BookDota_HUD_Label",
        totalBarX + 9, totalBarY - 9,
        THEME.dmg,
        TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 255)
    )

    -- value по центру
    draw.SimpleText(
        tostring(DeathData.total),
        "BookDota_HUD_Value",
        totalBarX + totalBarW / 2,
        totalBarY + totalBarH / 2 + 1,
        THEME.value,
        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
    )

    -- corner accents
    surface.SetDrawColor(THEME.cornerTop)
    surface.DrawRect(totalBarX, totalBarY, totalBarW, 1)
    surface.SetDrawColor(THEME.cornerBot)
    surface.DrawRect(totalBarX, totalBarY + totalBarH - 1, totalBarW, 1)
    surface.SetDrawColor(THEME.cornerSide)
    surface.DrawRect(totalBarX - 5, totalBarY + 4, 3, totalBarH - 8)
    surface.DrawRect(totalBarX + totalBarW + 2, totalBarY + 4, 3, totalBarH - 8)

    -- =========================================================
    -- СПИСОК АТАКУЮЩИХ
    -- =========================================================
    local listX = panelX + 20
    local listW = panelW - 40
    local y = panelY + 130
    local listBottom = panelY + panelH - 20

    for _, entry in ipairs(DeathData.recap) do
        if y + 40 > listBottom then break end

        local headerCol = entry.isLethal and THEME.fatal or THEME.value
        local rowH = 30

        -- Фон строки
        draw.RoundedBox(3, listX, y, listW, rowH, THEME.panelAlt)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(listX, y, listW, rowH, 1)

        if entry.isLethal then
            -- Красная полоска слева для фатального
            surface.SetDrawColor(THEME.fatal.r, THEME.fatal.g, THEME.fatal.b, 220)
            surface.DrawRect(listX + 1, y + 1, 3, rowH - 2)
        end

        -- Заголовок
        draw.SimpleText(
            entry.attacker,
            "BookDota_Death_Header",
            listX + 12, y + rowH / 2,
            headerCol,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER
        )

        -- Урон
        draw.SimpleText(
            tostring(entry.total) .. " dmg",
            "BookDota_Death_Body",
            listX + listW - 12, y + rowH / 2,
            headerCol,
            TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER
        )

        if entry.isLethal then
            draw.SimpleText(
                "FATAL",
                "BookDota_Death_Small",
                listX + listW - 12 - 100, y + rowH / 2,
                THEME.fatal,
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER
            )
        end

        y = y + rowH + 4

        -- Источники урона — мелким списком
        for _, src in ipairs(entry.sources) do
            if y + 16 > listBottom then break end

            draw.SimpleText(
                "• " .. src.name,
                "BookDota_Death_Small",
                listX + 22, y,
                THEME.dim,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP
            )
            draw.SimpleText(
                tostring(src.amount),
                "BookDota_Death_Small",
                listX + listW - 12, y,
                THEME.dim,
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP
            )
            y = y + 16
        end

        y = y + 6
    end
end)