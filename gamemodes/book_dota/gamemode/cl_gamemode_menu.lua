BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- THEME (копия из cl_hud.lua для единообразия)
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
    tabActive   = Color(40, 55, 70, 240),
    tabIdle     = Color(20, 24, 28, 220),
    tabHover    = Color(30, 35, 40, 230),
    btn         = Color(60, 100, 60, 240),
    btnHover    = Color(80, 140, 80, 240),
    btnDeny     = Color(80, 50, 50, 240),
    btnNeutral  = Color(40, 45, 55, 240),
    btnNeutHov  = Color(60, 70, 85, 240),
}

surface.CreateFont("BookDota_Pregame_Title", { font = "Segoe UI", size = 26, weight = 900, antialias = true })
surface.CreateFont("BookDota_Pregame_Head",  { font = "Segoe UI", size = 16, weight = 800, antialias = true })
surface.CreateFont("BookDota_Pregame_Body",  { font = "Segoe UI", size = 14, weight = 600, antialias = true })
surface.CreateFont("BookDota_Pregame_Tab",   { font = "Segoe UI", size = 15, weight = 900, antialias = true })
surface.CreateFont("BookDota_Pregame_Small", { font = "Segoe UI", size = 12, weight = 700, antialias = true })

-- =========================================================
-- ТЕКУЩИЙ КОНФИГ (в памяти клиента, пока открыто окно)
-- =========================================================
local LocalCfg = nil

local function EnsureLocalCfg()
    if LocalCfg then return LocalCfg end

    -- 1) стартуем с дефолтов из PREGAME_FIELDS
    LocalCfg = BOOK_DOTA.PregameDefaultCfg()

    -- 2) подмешиваем реальный BOOK_DOTA.CONFIG (клиент видит его из sh_config)
    if BOOK_DOTA.CONFIG then
        for k, v in pairs(BOOK_DOTA.CONFIG) do
            LocalCfg.CONFIG[k] = v
        end
    end
    if BOOK_DOTA.DEFENSE then
        LocalCfg.DEFENSE = LocalCfg.DEFENSE or {}
        for k, v in pairs(BOOK_DOTA.DEFENSE) do
            LocalCfg.DEFENSE[k] = v
        end
    end
    if BOOK_DOTA.CREEP_SCALING then
        LocalCfg.CREEP_SCALING = LocalCfg.CREEP_SCALING or {}
        for k, v in pairs(BOOK_DOTA.CREEP_SCALING) do
            LocalCfg.CREEP_SCALING[k] = v
        end
    end
    LocalCfg.GAME_MODE = BOOK_DOTA.GAME_MODE or LocalCfg.GAME_MODE or 1

    -- 3) поверх — сохранённый JSON (если есть)
    local saved = BOOK_DOTA.PregameLoad()
    if saved then
        for k, v in pairs(saved) do
            if type(v) == "table" and type(LocalCfg[k]) == "table" then
                for kk, vv in pairs(v) do LocalCfg[k][kk] = vv end
            else
                LocalCfg[k] = v
            end
        end
    end

    return LocalCfg
end

-- =========================================================
-- ПАНЕЛЬ НАСТРОЕК (вкладки + контент)
-- =========================================================
local configFrame = nil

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
-- СТРОКИ
-- =========================================================
local function BuildIntRow(parent, field, cfg, onChange)
    local row = vgui.Create("DPanel", parent)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, 6)
    row:SetTall(40)
    row.Paint = function(_, w, h)
        draw.RoundedBox(3, 0, 0, w, h, THEME.panelAlt)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText(field.label, "BookDota_Pregame_Body",
            12, h / 2, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local slider = vgui.Create("DNumSlider", row)
    slider:SetPos(row:GetWide() - 320, 6)
    slider:SetSize(300, 30)
    slider:SetMinMax(field.min or 0, field.max or 100)
    slider:SetDecimals(field.type == "float" and 2 or 0)
    slider:SetValue(tonumber(BOOK_DOTA.PregameGet(cfg, field.key)) or field.default or 0)
    slider:SetText("")
    slider:SetDark(true)
    slider.OnValueChanged = function(_, v)
        local val
        if field.type == "float" then
            val = tonumber(v) or 0
        else
            val = math.floor((tonumber(v) or 0) + 0.5)
        end
        BOOK_DOTA.PregameSet(cfg, field.key, val)
        if onChange then onChange() end
    end

    row.PerformLayout = function(_, w, h)
        slider:SetPos(w - 320, (h - 30) / 2)
    end
end

local function BuildBoolRow(parent, field, cfg, onChange)
    local row = vgui.Create("DPanel", parent)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, 6)
    row:SetTall(40)
    row.Paint = function(_, w, h)
        draw.RoundedBox(3, 0, 0, w, h, THEME.panelAlt)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText(field.label, "BookDota_Pregame_Body",
            12, h / 2, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local cb = vgui.Create("DCheckBox", row)
    cb:SetValue(BOOK_DOTA.PregameGet(cfg, field.key) == true)
    cb.OnChange = function(_, v)
        BOOK_DOTA.PregameSet(cfg, field.key, v and true or false)
        if onChange then onChange() end
    end
    row.PerformLayout = function(_, w, h)
        cb:SetPos(w - 40, (h - 18) / 2)
    end
end

local function BuildComboRow(parent, field, cfg, onChange)
    local row = vgui.Create("DPanel", parent)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, 6)
    row:SetTall(40)
    row.Paint = function(_, w, h)
        draw.RoundedBox(3, 0, 0, w, h, THEME.panelAlt)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText(field.label, "BookDota_Pregame_Body",
            12, h / 2, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local combo = vgui.Create("DComboBox", row)
    combo:SetSize(220, 26)

    local currentValue = BOOK_DOTA.PregameGet(cfg, field.key)
    local currentLabel = nil

    for _, choice in ipairs(field.choices or {}) do
        combo:AddChoice(choice.label, choice.value)
        if tostring(choice.value) == tostring(currentValue) then
            currentLabel = choice.label
        end
    end
    if currentLabel then combo:SetValue(currentLabel) end

    combo.OnSelect = function(_, _, _, data)
        BOOK_DOTA.PregameSet(cfg, field.key, data)
        if onChange then onChange() end
    end

    row.PerformLayout = function(_, w, h)
        combo:SetPos(w - 240, (h - 26) / 2)
    end
end

-- =========================================================
-- ОКНО
-- =========================================================
local function OpenPregameConfig()
    if IsValid(configFrame) then configFrame:Remove() end

    local cfg = EnsureLocalCfg()

    local f = vgui.Create("DFrame")
    configFrame = f
    f:SetSize(math.min(900, ScrW() * 0.85), math.min(640, ScrH() * 0.85))
    f:Center()
    f:SetTitle("")
    f:ShowCloseButton(false)
    f:MakePopup()

    f.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
        draw.SimpleTextOutlined(
            "BOOK DOTA — PREGAME CONFIG",
            "BookDota_Pregame_Title",
            w / 2, 14,
            THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 50, w - 40, 1)
    end

    f.OnRemove = function()
        if configFrame == f then configFrame = nil end
    end

    f.OnKeyCodePressed = function(self, key)
        if key == KEY_ESCAPE then
            self:Remove()
            return true
        end
    end

    -- Кнопка закрытия
    local close = vgui.Create("DButton", f)
    close:SetSize(30, 30)
    close:SetPos(f:GetWide() - 38, 8)
    close:SetText("")
    close.Paint = function(self, w, h)
        local bg = self:IsHovered() and Color(140, 50, 50, 240) or Color(60, 30, 35, 230)
        draw.RoundedBox(2, 0, 0, w, h, bg)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("X", "DermaDefaultBold", w / 2, h / 2, THEME.value,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = function() f:Remove() end

    -- =========================================================
    -- ВКЛАДКИ
    -- =========================================================
    local tabY = 62
    local tabH = 32
    local tabX = 20
    local tabGap = 4

    local content = vgui.Create("DPanel", f)
    content:SetPos(20, tabY + tabH + 8)
    content:SetSize(f:GetWide() - 40, f:GetTall() - tabY - tabH - 80)
    content.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end

    local scroll = vgui.Create("DScrollPanel", content)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 8, 8, 8)

    local currentTab = BOOK_DOTA.PREGAME_TABS[1]

    local function BuildTab(tabName)
        scroll:Clear()
        for _, field in ipairs(BOOK_DOTA.PREGAME_FIELDS) do
            if field.tab ~= tabName then continue end

            if field.type == "int" or field.type == "float" then
                BuildIntRow(scroll, field, cfg)
            elseif field.type == "bool" then
                BuildBoolRow(scroll, field, cfg)
            elseif field.type == "combo" then
                BuildComboRow(scroll, field, cfg)
            end
        end
    end

    local tabButtons = {}
    for _, tabName in ipairs(BOOK_DOTA.PREGAME_TABS) do
        local b = vgui.Create("DButton", f)
        b:SetPos(tabX, tabY)
        b:SetSize(110, tabH)
        b:SetText("")
        b._tab = tabName
        surface.SetFont("BookDota_Pregame_Tab")
        local tw = math.max(surface.GetTextSize(tabName) + 24, 110)
        b:SetSize(tw, tabH)

        b.Paint = function(self, w, h)
            local active = (currentTab == self._tab)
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
            draw.SimpleText(tabName, "BookDota_Pregame_Tab",
                w / 2, h / 2,
                active and THEME.title or THEME.dim,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        b.DoClick = function()
            if currentTab == tabName then return end
            currentTab = tabName
            BuildTab(tabName)
        end

        tabButtons[tabName] = b
        tabX = tabX + tw + tabGap
    end

    BuildTab(currentTab)

    -- =========================================================
    -- НИЖНИЕ КНОПКИ: Save / Reset / Close
    -- =========================================================
    local btnY = f:GetTall() - 56
    local btnH = 36
    local btnW = 160

    local function MakeButton(x, label, bgCol, bgHover, onClick)
        local b = vgui.Create("DButton", f)
        b:SetPos(x, btnY)
        b:SetSize(btnW, btnH)
        b:SetText("")
        b.Paint = function(self, w, h)
            local bg = self:IsHovered() and bgHover or bgCol
            draw.RoundedBox(4, 0, 0, w, h, bg)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(label, "BookDota_Pregame_Head",
                w / 2, h / 2, THEME.value,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        b.DoClick = onClick
        return b
    end

    MakeButton(f:GetWide() - 20 - btnW * 3 - 16, "RESET TO DEFAULTS",
        THEME.btnDeny, Color(120, 60, 60, 240), function()
            LocalCfg = BOOK_DOTA.PregameDefaultCfg()
            if BOOK_DOTA.CONFIG then
                for k, v in pairs(BOOK_DOTA.CONFIG) do
                    if LocalCfg.CONFIG[k] ~= nil then
                        LocalCfg.CONFIG[k] = v
                    end
                end
            end
            LocalCfg.GAME_MODE = BOOK_DOTA.GAME_MODE or 1
            BuildTab(currentTab)
        end)

    MakeButton(f:GetWide() - 20 - btnW * 2 - 8, "SAVE PRESET",
        THEME.btnNeutral, THEME.btnNeutHov, function()
            if BOOK_DOTA.PregameSave(cfg) then
                chat.AddText(THEME.gold, "[BookDota] Pregame preset saved.")
                surface.PlaySound("dota/ui_buy.ogg")
            else
                chat.AddText(THEME.btnDeny, "[BookDota] Failed to save preset.")
            end
        end)

    MakeButton(f:GetWide() - 20 - btnW, "CLOSE",
        THEME.btn, THEME.btnHover, function()
            f:Remove()
        end)
end

-- =========================================================
-- ИНТЕГРАЦИЯ В СТАНДАРТНОЕ МЕНЮ "START NEW GAME"
-- =========================================================
hook.Add("AddGamemodeTooltips", "BookDota_Pregame_Tooltips", function() end)

-- GM:GameDetails вызывается движком, когда выбран наш режим
function GM:GameDetails(panel)
    panel:Help("Book Dota — a MOBA mode for Garry's Mod.")

    local openBtn = vgui.Create("DButton", panel)
    openBtn:Dock(TOP)
    openBtn:DockMargin(0, 8, 0, 8)
    openBtn:SetTall(40)
    openBtn:SetText("")
    openBtn.Paint = function(self, w, h)
        local bg = self:IsHovered() and THEME.btnHover or THEME.btn
        draw.RoundedBox(4, 0, 0, w, h, bg)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("OPEN BOOK DOTA CONFIG", "BookDota_Pregame_Head",
            w / 2, h / 2, THEME.value,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    openBtn.DoClick = function()
        OpenPregameConfig()
    end
end

concommand.Add("bookdota_pregame", function() OpenPregameConfig() end)