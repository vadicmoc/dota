BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ШРИФТЫ
-- =========================================================
surface.CreateFont("BookDota_GS_Title", { font = "Segoe UI", size = 26, weight = 900, antialias = true })
surface.CreateFont("BookDota_GS_Head",  { font = "Segoe UI", size = 16, weight = 800, antialias = true })
surface.CreateFont("BookDota_GS_Body",  { font = "Segoe UI", size = 16, weight = 600, antialias = true })
surface.CreateFont("BookDota_GS_Small", { font = "Segoe UI", size = 14, weight = 700, antialias = true })
surface.CreateFont("BookDota_GS_Value", { font = "Segoe UI", size = 24, weight = 900, antialias = true })
surface.CreateFont("BookDota_GS_Tab",   { font = "Segoe UI", size = 16, weight = 900, antialias = true })
surface.CreateFont("BookDota_GS_Cat",   { font = "Segoe UI", size = 14, weight = 800, antialias = true })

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
    tabActive   = Color(40, 55, 70, 240),
    tabIdle     = Color(20, 24, 28, 220),
    tabHover    = Color(30, 35, 40, 230),
    catSel      = Color(70, 90, 110, 245),
    red         = Color(255, 100, 100),
    purple      = Color(200, 100, 255),
    green       = Color(100, 220, 100),
    blue        = Color(100, 180, 255),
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
-- ДАННЫЕ
-- =========================================================
local StatsData = { personal = {}, leaderboard = {} }
local statsPanel = nil
local currentTab = "personal"
local currentLeaderboardCat = "totalKills"

local ACHIEVEMENTS = {
    { 
        id = "first_blood",        
        name = "First Blood",        
        desc = "Kill your first hero.", 
        icon = "ach/fb.png" 
    },
    { 
        id = "soulseeker",         
        name = "Soulseeker",         
        desc = "Get a Rampage.", 
        icon = "ach/rampage.png" 
    },
    { 
        id = "overpowered",        
        name = "Overpowered",        
        desc = "Deal 250+ damage in a single hit with an Artifact weapon.", 
        icon = "ach/op.png" 
    },
    { 
        id = "warriors_endurance", 
        name = "Warrior's Endurance", 
        desc = "Win a round by timeout. Requires at least 1 enemy player.", 
        icon = "ach/time.png" 
    },
	    {
        id = "untouchable",
        name = "Untouchable",
        desc = "Win a round by timeout without losing a single tower. Requires at least 1 enemy player.",
        icon = "ach/untouchable.png"
    },
    { 
        id = "hoarder",            
        name = "Hoarder",            
        desc = "Have 5000 gold in your wallet at once.", 
        icon = "ach/gol.png" 
    },
	    {
        id = "kill_steal",
        name = "It's mine actually!",
        desc = "Deal the finishing blow to an enemy hero while having dealt less than 10% of their maximum health as damage before that.",
        icon = "ach/rat.png" -- Можешь взять иконку с могилами или любую другую
    },
    { 
        id = "immortal",           
        name = "Immortal",           
        desc = "Win a round without dying. Requires at least 1 enemy player.", 
        icon = "ach/und.png" 
    },
    { 
        id = "overlord",           
        name = "Overlord",           
        desc = "Win with more kills than your team combined(excluding you) AND the enemy team combined. Requires at least 2 allies (including you) and at least 2 enemy players.", 
        icon = "ach/ovl.png" 
    },
    {
        id = "tycoon",
        name = "Tycoon",
        desc = "Win with more networth than your team combined (excluding you) AND the enemy team combined. Requires at least 2 allies (including you) and at least 2 enemy players.",
        icon = "ach/tycoon.png"
    },
	    {
        id = "last_stand",
        name = "Last Stand",
        desc = "Kill an enemy hero while having 10% or less of your maximum health.",
        icon = "ach/last_stand.png" 
    },
    {
        id = "six_feet_under",
        name = "Six Feet Under",
        desc = "Kill an enemy hero while they are stunned or rooted.",
        icon = "ach/gravedigger.png" 
    },
    {
        id = "pacifist",
        name = "Pacifist",
        desc = "Win a round with 0 kills and at least 10 assists.",
        icon = "ach/pac.png" 
},   
    {
        id = "defense_10",
        name = "First Stand",
        desc = "Survive 10 waves in Defense mode.",
        icon = "ach/def_10.png"
    },
 {
        id = "defense_25",
        name = "Hold the Line",
        desc = "Survive 25 waves in Defense mode.",
        icon = "ach/def_25.png"
    },
    {
        id = "defense_50",
        name = "Defence of the Ancient",
        desc = "Survive 50 waves in Defense mode.",
        icon = "ach/def_50.png"
    },
    {
        id = "defense_100",
        name = "Hero of the Legend",
        desc = "Survive 100 waves in Defense mode.",
        icon = "ach/def_100.png"
    },
    {
        id = "gem_collector",
        name = "Gem Collector",
        desc = "Socket three Legendary gems into a single item.",
        icon = "ach/gem_collector.png"
    },
}

local LB_CATEGORIES = {
    { id = "totalKills",       name = "Kills",        color = Color(255, 100, 100) },
    { id = "totalDamageDealt", name = "Damage",       color = Color(255, 150, 50) },
    { id = "totalCreepKills",  name = "Creep Kills",  color = Color(100, 255, 100) },
    { id = "totalBuildingDmg", name = "Buildings",    color = Color(200, 100, 255) },
    { id = "maxKillsInRound",  name = "Best Round",   color = Color(255, 220, 100) },
    { id = "maxDefenseWave",   name = "Defense",      color = Color(100, 200, 255) },
    { id = "matchesPlayed",    name = "Matches",      color = Color(180, 180, 180) },
    { id = "totalDeaths",      name = "Deaths",       color = Color(200, 80, 80) },
    { id = "totalAssists",     name = "Assists",      color = Color(180, 140, 255) },
    { id = "wins",             name = "Wins",         color = Color(100, 255, 150) },
}

net.Receive("BookDota_GlobalStats_Data", function()
    StatsData.personal = net.ReadTable() or {}
    StatsData.leaderboard = net.ReadTable() or {}

    if IsValid(statsPanel) and IsValid(statsPanel._content) then
        local c = statsPanel._content
        c:Clear()
        if currentTab == "personal" then
            statsPanel._buildPersonal(c)
        elseif currentTab == "leaderboard" then
            statsPanel._buildLeaderboard(c)
        else
            statsPanel._buildAchievements(c)
        end
    end
end)

-- =========================================================
-- ВКЛАДКА 1: ЛИЧНАЯ СТАТИСТИКА
-- =========================================================
local function BuildPersonalStats(panel)
    local scroll = vgui.Create("DScrollPanel", panel)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 8, 8, 8)

    local p = StatsData.personal

    local function AddStatRow(label, value, col)
        local row = vgui.Create("DPanel", scroll)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 4)
        row:SetTall(44)
        row.Paint = function(_, w, h)
            draw.RoundedBox(3, 0, 0, w, h, THEME.panelAlt)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(label, "BookDota_GS_Small", 14, h / 2, THEME.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(tostring(value), "BookDota_GS_Value", w - 14, h / 2, col or THEME.gold, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    local resetBtn = vgui.Create("DButton", scroll)
    resetBtn:Dock(TOP)
    resetBtn:SetTall(36)
    resetBtn:DockMargin(0, 0, 0, 10)
    resetBtn:SetText("RESET MY STATS & ACHIEVEMENTS")
    resetBtn:SetFont("BookDota_GS_Head")
    resetBtn:SetTextColor(Color(255, 100, 100))
    resetBtn.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(100, 30, 30, 240) or Color(50, 20, 20, 240))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText(self:GetText(), "BookDota_GS_Head", w / 2, h / 2, self:GetTextColor(), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    resetBtn.DoClick = function()
        Derma_Query("Are you sure you want to reset ALL your stats and achievements? This cannot be undone.", "Reset Stats",
            "Yes", function() net.Start("BookDota_ResetStats") net.SendToServer() end,
            "No", function() end)
    end

    local h1 = vgui.Create("DLabel", scroll)
    h1:Dock(TOP)
    h1:SetTall(30)
    h1:SetText("General")
    h1:SetFont("BookDota_GS_Head")
    h1:SetTextColor(THEME.title)

    AddStatRow("Matches Played", p.matchesPlayed or 0)
    AddStatRow("Playtime", math.floor((p.totalPlaytime or 0) / 60) .. "h " .. ((p.totalPlaytime or 0) % 60) .. "m")

    local hW = vgui.Create("DLabel", scroll)
    hW:Dock(TOP)
    hW:SetTall(30)
    hW:DockMargin(0, 10, 0, 0)
    hW:SetText("Win / Lose / Draw")
    hW:SetFont("BookDota_GS_Head")
    hW:SetTextColor(THEME.title)

    AddStatRow("Wins",   p.wins   or 0, THEME.green)
    AddStatRow("Losses", p.losses or 0, THEME.red)
    AddStatRow("Draws",  p.draws  or 0, Color(200, 200, 100))

    local h2 = vgui.Create("DLabel", scroll)
    h2:Dock(TOP)
    h2:SetTall(30)
    h2:DockMargin(0, 10, 0, 0)
    h2:SetText("Combat")
    h2:SetFont("BookDota_GS_Head")
    h2:SetTextColor(THEME.title)

    AddStatRow("Total Kills", p.totalKills or 0)
    AddStatRow("Total Deaths", p.totalDeaths or 0)
    AddStatRow("Total Assists", p.totalAssists or 0)
    AddStatRow("Creep Kills", p.totalCreepKills or 0)
    AddStatRow("Building Damage", p.totalBuildingDmg or 0)
    AddStatRow("Damage Dealt", p.totalDamageDealt or 0)

    local h3 = vgui.Create("DLabel", scroll)
    h3:Dock(TOP)
    h3:SetTall(30)
    h3:DockMargin(0, 10, 0, 0)
    h3:SetText("Records")
    h3:SetFont("BookDota_GS_Head")
    h3:SetTextColor(THEME.title)

    AddStatRow("Max Kills in Round", p.maxKillsInRound or 0, THEME.red)
    AddStatRow("Max Defense Wave", p.maxDefenseWave or 0, THEME.purple)
end

-- =========================================================
-- ВКЛАДКА 2: ЛИДЕРБОРД
-- =========================================================
local function BuildLeaderboardList(panel)
    if IsValid(panel._lbScroll) then panel._lbScroll:Remove() end

    local scroll = vgui.Create("DScrollPanel", panel)
    panel._lbScroll = scroll
    scroll:Dock(FILL)
    scroll:DockMargin(8, 8, 8, 8)

    local list = StatsData.leaderboard[currentLeaderboardCat] or {}

    if #list == 0 then
        local lbl = vgui.Create("DLabel", scroll)
        lbl:Dock(TOP)
        lbl:SetTall(30)
        lbl:SetText("No data yet.")
        lbl:SetFont("BookDota_GS_Body")
        lbl:SetTextColor(THEME.dim)
        return
    end

    local catColor = THEME.gold
    for _, c in ipairs(LB_CATEGORIES) do
        if c.id == currentLeaderboardCat then catColor = c.color break end
    end

    for i, entry in ipairs(list) do
        local row = vgui.Create("DPanel", scroll)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 4)
        row:SetTall(50)
        row.Paint = function(_, w, h)
            local bgCol = THEME.panelAlt
            if i == 1 then bgCol = Color(80, 60, 20, 240)
            elseif i == 2 then bgCol = Color(60, 65, 70, 240)
            elseif i == 3 then bgCol = Color(60, 40, 30, 240)
            end

            draw.RoundedBox(3, 0, 0, w, h, bgCol)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)

            local rankText = "#" .. i
            local rankCol = THEME.dim
            if i == 1 then rankCol = Color(255, 215, 0)
            elseif i == 2 then rankCol = Color(192, 192, 192)
            elseif i == 3 then rankCol = Color(205, 127, 50)
            end

            draw.SimpleText(rankText, "BookDota_GS_Head", 20, h / 2, rankCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(entry.nick, "BookDota_GS_Body", 80, h / 2, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            draw.SimpleText(tostring(entry.value), "BookDota_GS_Value", w - 20, h / 2, catColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
end

local function BuildLeaderboard(panel)
    local catPanel = vgui.Create("DPanel", panel)
    catPanel:Dock(TOP)
    catPanel:SetTall(40)
    catPanel:DockMargin(8, 8, 8, 0)
    catPanel.Paint = function() end

    local catScroll = vgui.Create("DScrollPanel", catPanel)
    catScroll:Dock(FILL)
    catScroll.Paint = function() end

    local catRow = vgui.Create("DPanel", catScroll)
    catRow:Dock(TOP)
    catRow:SetTall(30)
    catRow.Paint = function() end

    local prevX = 0
    for _, cat in ipairs(LB_CATEGORIES) do
        local b = vgui.Create("DButton", catRow)
        b:SetTall(30)
        b:SetText("")
        b.Paint = function(self, w, h)
            local selected = (currentLeaderboardCat == cat.id)
            local bg = selected and THEME.catSel or (self:IsHovered() and THEME.tabHover or THEME.tabIdle)
            draw.RoundedBox(3, 0, 0, w, h, bg)
            surface.SetDrawColor(selected and cat.color or THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(cat.name, "BookDota_GS_Cat", w / 2, h / 2,
                selected and color_white or THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        surface.SetFont("BookDota_GS_Cat")
        local tw = surface.GetTextSize(cat.name) + 24
        b:SetSize(tw, 30)
        b:SetPos(prevX, 0)
        prevX = prevX + tw + 4

        b.DoClick = function()
            currentLeaderboardCat = cat.id
            if IsValid(panel._lbScroll) then panel._lbScroll:Remove() end
            BuildLeaderboardList(panel)
        end
    end
    catRow:SetWide(math.max(prevX, 100))
    BuildLeaderboardList(panel)
end

-- =========================================================
-- ВКЛАДКА 3: ДОСТИЖЕНИЯ
-- =========================================================
local function WrapText(text, font, maxWidth)
    surface.SetFont(font)
    local words = {}
    for word in string.gmatch(text, "%S+") do
        table.insert(words, word)
    end

    local lines = {}
    local currentLine = ""

    for _, word in ipairs(words) do
        local testLine = currentLine == "" and word or (currentLine .. " " .. word)
        local w, _ = surface.GetTextSize(testLine)
        if w > maxWidth and currentLine ~= "" then
            table.insert(lines, currentLine)
            currentLine = word
        else
            currentLine = testLine
        end
    end
    if currentLine ~= "" then
        table.insert(lines, currentLine)
    end
    return lines
end

local function BuildAchievements(panel)
    local scroll = vgui.Create("DScrollPanel", panel)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 8, 8, 8)

    local unlockedList = StatsData.personal.achievements or {}
    local currentChatTag = StatsData.personal.chatTag

    for _, ach in ipairs(ACHIEVEMENTS) do
        local isUnlocked = unlockedList[ach.id] == true
        local isSelected = (currentChatTag == ach.id)

        local row = vgui.Create("DButton", scroll)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 8)
        row:SetTall(90)
        row:SetText("")
        row:SetMouseInputEnabled(true)

        row.Paint = function(_, w, h)
            local bgCol = isUnlocked and THEME.panelAlt or Color(15, 18, 20, 240)
            draw.RoundedBox(4, 0, 0, w, h, bgCol)

            local borderCol = isSelected and THEME.gold or (isUnlocked and THEME.frameOuter or THEME.frameOuter)
            surface.SetDrawColor(borderCol)
            surface.DrawOutlinedRect(0, 0, w, h, isSelected and 2 or 1)

            if isSelected then
                surface.SetDrawColor(THEME.gold.r, THEME.gold.g, THEME.gold.b, 60)
                surface.DrawRect(0, 0, w, h)
            end

            local iconSize = 84
            local iconX = 14
            local iconY = (h - iconSize) / 2

            draw.RoundedBox(3, iconX, iconY, iconSize, iconSize, isUnlocked and Color(40,50,60,255) or Color(20,20,20,255))
            surface.SetDrawColor(isUnlocked and THEME.gold or THEME.frameOuter)
            surface.DrawOutlinedRect(iconX, iconY, iconSize, iconSize, 1)

            local mat = Material(ach.icon)
            if mat and not mat:IsError() then
                surface.SetMaterial(mat)
                if isUnlocked then
                    surface.SetDrawColor(255, 255, 255, 255)
                else
                    surface.SetDrawColor(50, 50, 50, 150)
                end
                surface.DrawTexturedRect(iconX + 10, iconY + 10, iconSize - 20, iconSize - 20)
            end

            local textX = iconX + iconSize + 16
            local textW = w - textX - 120

            local titleCol = isUnlocked and THEME.title or THEME.dim
            local descCol = isUnlocked and THEME.value or Color(100,100,100,200)

            draw.SimpleText(ach.name, "BookDota_GS_Head", textX, 12, titleCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            local lines = WrapText(ach.desc, "BookDota_GS_Small", textW)
            for i, line in ipairs(lines) do
                draw.SimpleText(line, "BookDota_GS_Small", textX, 38 + (i - 1) * 18, descCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end

            local statusText = isUnlocked and (isSelected and "CLICK TO UNSELECT" or "CLICK TO SELECT") or "LOCKED"
            local statusCol = isUnlocked and (isSelected and THEME.gold or Color(100, 255, 100)) or Color(200, 100, 100)
            draw.SimpleText(statusText, "BookDota_GS_Head", w - 16, h/2, statusCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        if isUnlocked then
            row.DoClick = function()
                local newTag = ach.id
                if isSelected then
                    newTag = ""
                end

                net.Start("BookDota_SetChatTag")
                    net.WriteString(newTag)
                net.SendToServer()

                surface.PlaySound("dota/ui_buttonclick.ogg")

                StatsData.personal.chatTag = newTag == "" and nil or newTag
                panel:Clear()
                BuildAchievements(panel)
            end
        end
    end
end

-- =========================================================
-- ОКНО
-- =========================================================
local function OpenGlobalStats()
    if IsValid(statsPanel) then return end

    net.Start("BookDota_RequestGlobalStats")
    net.SendToServer()

    local p = vgui.Create("DPanel")
    statsPanel = p
    p:SetSize(ScrW(), ScrH())
    p:SetPos(0, 0)
    p:SetPaintBackground(false)
    p:SetMouseInputEnabled(true)
    p:SetKeyboardInputEnabled(true)
    
    -- ВАЖНО: Выводим панель на самый верхний слой и даем фокус клавиатуры
    p:MakePopup() 
    p:SetZPos(100)

    gui.EnableScreenClicker(true)

    local f = vgui.Create("DPanel", p)
    f:SetSize(math.min(800, ScrW() * 0.8), math.min(650, ScrH() * 0.85))
    f:Center()
    f:SetPaintBackground(false)
    f.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        draw.SimpleTextOutlined("GLOBAL STATISTICS", "BookDota_GS_Title", w / 2, 14, THEME.title, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0, 0, 0, 255))
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 50, w - 40, 1)
    end

    local close = vgui.Create("DButton", f)
    close:SetSize(30, 30)
    close:SetPos(f:GetWide() - 38, 8)
    close:SetText("X")
    close.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(140, 50, 50, 240) or Color(60, 30, 35, 230))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("X", "DermaDefaultBold", w / 2, h / 2, THEME.value, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = function() p:Remove() end

    local tabY = 62
    local tabH = 36
    local tabW = (f:GetWide() - 40 - 16) / 3

    local content = vgui.Create("DPanel", f)
    content:SetPos(20, tabY + tabH + 10)
    content:SetSize(f:GetWide() - 40, f:GetTall() - tabY - tabH - 30)
    content:SetPaintBackground(false)
    content.Paint = function(_, w, h) DrawPanelFrame(2, 2, w - 4, h - 4) end

    p._content = content
    p._buildPersonal = BuildPersonalStats
    p._buildLeaderboard = BuildLeaderboard
    p._buildAchievements = BuildAchievements

    local function Redraw()
        content:Clear()
        if currentTab == "personal" then
            BuildPersonalStats(content)
        elseif currentTab == "leaderboard" then
            BuildLeaderboard(content)
        else
            BuildAchievements(content)
        end
    end

    local function MakeTab(x, label, tabId)
        local b = vgui.Create("DButton", f)
        b:SetPos(x, tabY)
        b:SetSize(tabW, tabH)
        b:SetText("")
        b.Paint = function(self, w, h)
            local active = currentTab == tabId
            draw.RoundedBox(3, 0, 0, w, h, active and THEME.tabActive or (self:IsHovered() and THEME.tabHover or THEME.tabIdle))
            surface.SetDrawColor(active and THEME.cornerTop or THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(label, "BookDota_GS_Tab", w / 2, h / 2, active and THEME.title or THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        b.DoClick = function()
            if currentTab == tabId then return end
            currentTab = tabId
            Redraw()
        end
    end

    MakeTab(20, "YOUR STATS", "personal")
    MakeTab(20 + tabW + 8, "LEADERBOARD", "leaderboard")
    MakeTab(20 + (tabW + 8)*2, "ACHIEVEMENTS", "achievements")

    Redraw()

    -- Закрытие по Esc
    p.OnKeyCodePressed = function(self, key)
        if key == KEY_ESCAPE then
            self:Remove()
            return true
        end
    end

    p.OnRemove = function()
        if statsPanel == p then statsPanel = nil end
        gui.EnableScreenClicker(false)
    end
end
-- =========================================================
-- ВСПЛЫВАЮЩЕЕ УВЕДОМЛЕНИЕ ОБ АЧИВКЕ
-- =========================================================
local popupQueue = {}
local activePopup = nil
local popupEndTime = 0
local popupStartTime = 0
local POPUP_DURATION = 4.5

local function GetAchInfo(achId)
    for _, a in ipairs(ACHIEVEMENTS) do
        if a.id == achId then return a end
    end
    return { name = "Unknown Achievement", desc = "", icon = "icon16/star.png" }
end

net.Receive("BookDota_Achievement_Popup", function()
    local achId = net.ReadString()
    local info = GetAchInfo(achId)
    table.insert(popupQueue, info)
    surface.PlaySound("dota/Music_stingers_dota2_music_stinger_004.ogg")
end)

hook.Add("HUDPaint", "BookDota_Achievement_PopupPaint", function()
    local now = CurTime()

    if not activePopup and #popupQueue > 0 then
        activePopup = table.remove(popupQueue, 1)
        popupStartTime = now
        popupEndTime = now + POPUP_DURATION
    end

    if not activePopup then return end

    local elapsed = now - popupStartTime
    local remaining = popupEndTime - now

    if remaining <= 0 then
        activePopup = nil
        return
    end

    local animIn = math.min(1, elapsed / 0.5)
    local animOut = math.min(1, remaining / 0.5)
    local anim = math.min(animIn, animOut)
    anim = 1 - (1 - anim)^3

    local w, h = 480, 100
    local cx = ScrW() / 2
    local startY = ScrH() * 0.85
    local endY = ScrH() * 0.75
    local cy = startY + (endY - startY) * anim
    local x = cx - w / 2
    local y = cy - h / 2
    local alpha = 255 * anim

    draw.RoundedBox(6, x - 5, y - 5, w + 10, h + 10, Color(0, 0, 0, 150 * anim))
    draw.RoundedBox(4, x, y, w, h, Color(25, 20, 10, 240 * anim))

    surface.SetDrawColor(255, 200, 50, alpha)
    surface.DrawOutlinedRect(x, y, w, h, 2)
    surface.DrawOutlinedRect(x + 4, y + 4, w - 8, h - 8, 1)

    surface.SetDrawColor(255, 200, 50, alpha)
    surface.DrawRect(x, y, w, 2)
    surface.DrawRect(x, y + h - 2, w, 2)

    local iconSize = 84
    local iconX = x + 20
    local iconY = y + (h - iconSize) / 2

    draw.RoundedBox(4, iconX, iconY, iconSize, iconSize, Color(0, 0, 0, 200 * anim))

    local mat = Material(activePopup.icon)
    if mat and not mat:IsError() then
        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, alpha)
        surface.DrawTexturedRect(iconX + 10, iconY + 10, iconSize - 20, iconSize - 20)
    end

    local textX = iconX + iconSize + 24

    draw.SimpleText("ACHIEVEMENT UNLOCKED", "BookDota_GS_Small", textX, y + 22,
        Color(255, 200, 50, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    draw.SimpleText(activePopup.name, "BookDota_GS_Value", textX, y + 44,
        Color(255, 255, 255, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    if activePopup.desc and activePopup.desc ~= "" then
        local maxDescWidth = w - (textX - x) - 20

        surface.SetFont("BookDota_GS_Body")
        local textW = surface.GetTextSize(activePopup.desc)

        local finalDesc = activePopup.desc

        if textW > maxDescWidth then
            local ellipsis = "..."
            local ellipsisW = surface.GetTextSize(ellipsis)
            local allowedW = maxDescWidth - ellipsisW

            local len = #finalDesc
            while len > 0 do
                local testStr = string.sub(finalDesc, 1, len)
                local tw = surface.GetTextSize(testStr)
                if tw <= allowedW then
                    break
                end
                len = len - 1
            end

            finalDesc = string.sub(finalDesc, 1, len) .. ellipsis
        end

        draw.SimpleText(finalDesc, "BookDota_GS_Body", textX, y + 74,
            Color(200, 200, 200, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
end)

-- =========================================================
-- БИНД F3
-- =========================================================
local f3WasDown = false

hook.Add("Think", "BookDota_GlobalStatsF3Toggle", function()
    local down = input.IsKeyDown(KEY_F3)

    if down and not f3WasDown then
        if IsValid(statsPanel) then
            statsPanel:Remove()
            statsPanel = nil
        else
            local focus = vgui.GetKeyboardFocus()
            local otherModal = IsValid(focus)
                and not (IsValid(_G.BookDotaShopFrame) and (focus == _G.BookDotaShopFrame or focus:HasParent(_G.BookDotaShopFrame)))
                and not (IsValid(_G._BookDotaInfoFrame) and (focus == _G._BookDotaInfoFrame or focus:HasParent(_G._BookDotaInfoFrame)))

            if not otherModal and not (vgui.CursorVisible() and IsValid(focus)) then
                OpenGlobalStats()
            end
        end
    end

    f3WasDown = down
end)

concommand.Add("bookdota_stats_open", function()
    if IsValid(statsPanel) then
        statsPanel:Remove()
        statsPanel = nil
    else
        OpenGlobalStats()
    end
end)