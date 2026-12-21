BOOK_DOTA = BOOK_DOTA or {}
if not CLIENT then return end
if not BOOK_DOTA.Chat then include("sh_chat_config.lua") end

-- =========================================================
-- СОСТОЯНИЕ
-- =========================================================
local Chat = {
    messages   = {},
    inputMode  = false,
    teamMode   = false,
    scrollPos  = 0,
    tagsCache  = {},
    enabled    = true,
    tagIcons   = {},
    fadeAnim   = 0,
    fadeTarget = 0,
    dragging      = false,
    dragOffsetX   = 0,
    dragOffsetY   = 0,

    hoveredHeaderBtn = nil,
    headerBtnRects   = {},
    _headerBtnDown   = false,

    -- скролл
    scrollOffset    = 0,
    maxScrollOffset = 0,

    -- выделение
    selectedStart   = nil,
    selectedEnd     = nil,
    selectAnchor    = nil,
    selecting       = false,
    _lastVisibleMap = {},
    _lastContentRect = nil,

    -- смайлики
    smileyPanel = nil,
    smileyOpen  = false,
}

local MAX_VISIBLE_MSGS = 10
local INPUT_H = 36
local MSG_LIFETIME = 5
local FADE_SPEED = 1 / 0.35

local LINE_H    = 22
local PAD_X     = 8
local ICON_SIZE = 22
local ICON_GAP  = 4

-- =========================================================
-- Кнопки в шапке
-- =========================================================
local HEADER_BTN_SIZE  = 18
local HEADER_BTN_GAP   = 4
local HEADER_BTN_PAD   = 6

-- =========================================================
-- Скролл и выделение
-- =========================================================
local SCROLL_PIXELS    = 66
local SELECT_COLOR     = Color(80, 130, 200, 120)
local SELECT_BORDER    = Color(120, 180, 255, 200)

-- =========================================================
-- Смайлики
-- =========================================================
local SMILEY_PATTERN = ":([%w_]+):"
local SMILEY_DIR     = "dota/"
local SMILEY_SIZE    = 22
local SMILEY_GAP     = 2

local SMILEY_LIST = {
    "cocky", "cry", "drunk", "dunno", "grave",
    "gross", "happy", "jiggle", "kiss", "money",
    "no", "pog", "poop", "silence", "smirk",
    "smokin", "sus", "think", "toxic", "troll",
    "wave", "wow","ooh"
}

local SMILEY_CACHE = {}  -- [name] = Material | false

local inputEntry = nil

-- =========================================================
-- ПОЗИЦИЯ ОКНА
-- =========================================================
local POS_FILE = "book_dota/chat_pos.txt"
local BOX_W = 600
local BOX_H = MAX_VISIBLE_MSGS * 22 + INPUT_H + 12

local chatPos = nil

local function LoadChatPos()
    if not file.Exists(POS_FILE, "DATA") then return end
    local raw = file.Read(POS_FILE, "DATA")
    if not raw or raw == "" then return end
    local t = util.JSONToTable(raw)
    if type(t) == "table" and tonumber(t.x) and tonumber(t.y) then
        chatPos = { x = tonumber(t.x), y = tonumber(t.y) }
    end
end

local function SaveChatPos()
    if not chatPos then return end
    if not file.IsDir("book_dota", "DATA") then file.CreateDir("book_dota") end
    file.Write(POS_FILE, util.TableToJSON(chatPos, true))
end

LoadChatPos()

local function GetChatXY()
    local w = BOX_W
    local h = BOX_H
    local defX = 20
    local defY = ScrH() - h - 200

    if not chatPos then return defX, defY end

    local x = math.Clamp(chatPos.x, 0, math.max(0, ScrW() - w))
    local y = math.Clamp(chatPos.y, 0, math.max(0, ScrH() - h))
    return x, y
end

-- =========================================================
-- ЛИЧНЫЙ ЧЁРНЫЙ СПИСОК (мут)
-- =========================================================
local MUTE_FILE = "book_dota/chat_muted.txt"
local MUTED = {}

local function LoadMuteList()
    if not file.Exists(MUTE_FILE, "DATA") then return end
    local raw = file.Read(MUTE_FILE, "DATA")
    if not raw or raw == "" then return end
    local tbl = util.JSONToTable(raw)
    if type(tbl) == "table" then MUTED = tbl end
end

local function SaveMuteList()
    if not file.IsDir("book_dota", "DATA") then file.CreateDir("book_dota") end
    file.Write(MUTE_FILE, util.TableToJSON(MUTED, true))
end

LoadMuteList()

function BOOK_DOTA.IsMuted(sid)
    if not sid or sid == "" then return false end
    return MUTED[sid] == true
end

function BOOK_DOTA.ToggleMute(sid, nick)
    if not sid or sid == "" then return end
    if MUTED[sid] then
        MUTED[sid] = nil
        chat.AddText(Color(100, 255, 100), "[Chat] Unmuted: " .. (nick or sid))
    else
        MUTED[sid] = true
        chat.AddText(Color(255, 200, 100), "[Chat] Muted: " .. (nick or sid))
    end
    SaveMuteList()
end

-- =========================================================
-- СЕТЬ
-- =========================================================
net.Receive("BookDota_Chat_Config", function()
    Chat.enabled   = net.ReadBool()
    Chat.tagIcons  = net.ReadTable() or {}
    Chat.tagsCache = {}
end)

net.Receive("BookDota_Chat_Message", function()
    if not Chat.enabled then return end

    local ply      = net.ReadEntity()
    local nick     = net.ReadString()
    local team     = net.ReadUInt(8)
    local teamChat = net.ReadBool()
    local text     = net.ReadString()
    local tagCount = net.ReadUInt(8)
    local tags     = {}

    for i = 1, tagCount do
        tags[i] = { tag = net.ReadString(), icon = net.ReadString() }
    end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    if IsValid(ply) then
        local sid = ply:SteamID64()
        if BOOK_DOTA.IsMuted(sid) then
            return
        end
    end

    local myTeam = lp:Team()
    if teamChat and team ~= myTeam then return end

    local isSystem = (nick == "" and team == 0)

    table.insert(Chat.messages, {
        plyName = nick,
        plyTeam = team,
        isTeam  = teamChat,
        text    = text,
        tags    = tags,
        time    = CurTime(),
        isSystem = isSystem,
        color   = isSystem and BOOK_DOTA.Chat.Colors.system or nil,
    })

    while #Chat.messages > BOOK_DOTA.Chat.HistoryLimit do
        table.remove(Chat.messages, 1)
    end
end)

-- Перехват SayText2
hook.Add("OnReceivedMessage", "BookDota_Chat_CaptureSayText2", function(msgType, msgData)
    if not Chat.enabled then return end
    if msgType ~= 4 then return end

    local text = msgData[2]
    if not text then return end

    text = string.gsub(text, "\n", "")
    if string.Trim(text) == "" then return end

    table.insert(Chat.messages, {
        plyName = "",
        plyTeam = 0,
        isTeam  = false,
        text    = text,
        tags    = {},
        time    = CurTime(),
        isSystem = true,
        color   = BOOK_DOTA.Chat.Colors.system,
    })

    while #Chat.messages > BOOK_DOTA.Chat.HistoryLimit do
        table.remove(Chat.messages, 1)
    end
end)

-- Перехват chat.AddText
local oldChatAddText = chat.AddText
function chat.AddText(...)
    if not Chat.enabled then
        return oldChatAddText(...)
    end

    local segments = {}
    local fullText = ""
    local currentColor = BOOK_DOTA.Chat.Colors.system

    for i = 1, select("#", ...) do
        local arg = select(i, ...)
        if isstring(arg) then
            table.insert(segments, { text = arg, color = currentColor })
            fullText = fullText .. arg
        elseif IsColor(arg) then
            currentColor = arg
        end
    end

    if string.Trim(fullText) == "" then return end

    table.insert(Chat.messages, {
        plyName = "",
        plyTeam = 0,
        isTeam  = false,
        text    = fullText,
        tags    = {},
        time    = CurTime(),
        isSystem = true,
        color   = segments[1] and segments[1].color or BOOK_DOTA.Chat.Colors.system,
        segments = segments,
    })

    while #Chat.messages > BOOK_DOTA.Chat.HistoryLimit do
        table.remove(Chat.messages, 1)
    end
end

-- =========================================================
-- ИКОНКИ ТЭГОВ
-- =========================================================
local function GetTagMaterial(tagKey, iconPath)
    if Chat.tagsCache[tagKey] ~= nil then
        return Chat.tagsCache[tagKey] or nil
    end
    local path = iconPath or Chat.tagIcons[tagKey]
    if not path or not file.Exists("materials/" .. path, "GAME") then
        Chat.tagsCache[tagKey] = false
        return nil
    end
    local mat = Material(path, "noclamp smooth mips")
    if not mat or mat:IsError() then
        Chat.tagsCache[tagKey] = false
        return nil
    end
    Chat.tagsCache[tagKey] = mat
    return mat
end

-- =========================================================
-- ИКОНКИ СМАЙЛИКОВ
--   Поддерживает:
--     • materials/dota/<name>.vmt  (анимированный VTF)
--     • materials/dota/<name>.png  (статичный PNG)
--   Приоритет — VMT (если есть, используется он).
-- =========================================================
local function GetSmileyMaterial(name)
    if SMILEY_CACHE[name] ~= nil then
        return SMILEY_CACHE[name] or nil
    end

    -- 1) Пробуем VMT (анимированный VTF)
    local vmtPath = SMILEY_DIR .. name .. ".vmt"
    if file.Exists("materials/" .. vmtPath, "GAME") then
        local mat = Material(vmtPath, "noclamp smooth mips")
        if mat and not mat:IsError() then
            SMILEY_CACHE[name] = mat
            return mat
        end
    end

    -- 2) Пробуем PNG (статичный)
    local pngPath = SMILEY_DIR .. name .. ".png"
    if file.Exists("materials/" .. pngPath, "GAME") then
        local mat = Material(pngPath, "noclamp smooth mips")
        if mat and not mat:IsError() then
            SMILEY_CACHE[name] = mat
            return mat
        end
    end

    -- 3) Ничего нет
    SMILEY_CACHE[name] = false
    return nil
end

-- =========================================================
-- ТОКЕНИЗАЦИЯ ТЕКСТА (слова + смайлики)
-- =========================================================
local function Tokenize(text, font)
    surface.SetFont(font)
    local tokens = {}
    local pos = 1
    local len = #text

    while pos <= len do
        local s, e, name = string.find(text, SMILEY_PATTERN, pos)
        if s and GetSmileyMaterial(name) then
            if s > pos then
                local chunk = string.sub(text, pos, s - 1)
                for word, space in string.gmatch(chunk, "(%S+)(%s*)") do
                    local w = surface.GetTextSize(word)
                    tokens[#tokens + 1] = { kind = "text", value = word, width = w }
                    if space ~= "" then
                        tokens[#tokens + 1] = { kind = "space", width = surface.GetTextSize(" ") }
                    end
                end
            end
            tokens[#tokens + 1] = { kind = "smiley", value = name, width = SMILEY_SIZE + SMILEY_GAP }
            pos = e + 1
        else
            local chunk = string.sub(text, pos)
            for word, space in string.gmatch(chunk, "(%S+)(%s*)") do
                local w = surface.GetTextSize(word)
                tokens[#tokens + 1] = { kind = "text", value = word, width = w }
                if space ~= "" then
                    tokens[#tokens + 1] = { kind = "space", width = surface.GetTextSize(" ") }
                end
            end
            pos = len + 1
        end
    end

    return tokens
end

-- =========================================================
-- ПЕРЕНОС СТРОК (с учётом смайликов)
-- =========================================================
local function WrapTextTokens(text, font, maxWidth)
    local tokens = Tokenize(text, font)
    local lines = {}
    local current = {}
    local currentW = 0

    for _, t in ipairs(tokens) do
        local addW = t.width
        if t.kind == "space" and #current == 0 then
            addW = 0
        end

        if currentW + addW > maxWidth and #current > 0 then
            lines[#lines + 1] = current
            current = {}
            currentW = 0
            if t.kind ~= "space" then
                current[#current + 1] = t
                currentW = t.width
            end
        else
            current[#current + 1] = t
            currentW = currentW + addW
        end
    end

    if #current > 0 then lines[#lines + 1] = current end
    return lines
end

-- =========================================================
-- ЗАКРЫТИЕ ПАНЕЛИ СМАЙЛИКОВ
-- =========================================================
local function CloseSmileyPanel()
    if IsValid(Chat.smileyPanel) then
        Chat.smileyPanel:Remove()
        Chat.smileyPanel = nil
    end
    Chat.smileyOpen = false
end

-- =========================================================
-- ОТКРЫТИЕ / ЗАКРЫТИЕ ВВОДА
-- =========================================================
local scrollPanel = nil  -- невидимая панель для колеса

local function CloseChat()
    Chat.inputMode = false
    Chat.teamMode  = false
    Chat.fadeTarget = 0

    Chat.scrollOffset  = 0
    Chat.selecting     = false
    Chat.selectAnchor  = nil
    Chat.selectedStart = nil
    Chat.selectedEnd   = nil

    CloseSmileyPanel()

    if IsValid(inputEntry) then
        inputEntry:Remove()
        inputEntry = nil
    end
    if IsValid(scrollPanel) then
        scrollPanel:Remove()
        scrollPanel = nil
    end
    gui.EnableScreenClicker(false)
end

local function OpenChat(teamMode)
    if not Chat.enabled then return end
    if IsValid(inputEntry) then return end

    Chat.inputMode = true
    Chat.teamMode  = teamMode or false
    Chat.fadeTarget = 1

    local x, y = GetChatXY()
    local inputY = y + BOX_H - INPUT_H

    -- Невидимая панель для колеса мыши
    local panel = vgui.Create("DPanel")
    scrollPanel = panel
    panel:SetPos(0, 0)
    panel:SetSize(ScrW(), ScrH())
    panel:SetPaintBackground(false)
    panel:SetMouseInputEnabled(true)
    panel:SetKeyboardInputEnabled(false)
    panel:SetZPos(-100)

    function panel:Paint() end
    function panel:OnMouseWheeled(delta)
        if not Chat.inputMode then return end
        local mx, my = gui.MousePos()
        local cx, cy = GetChatXY()
        local overChat = mx >= cx - 8 and mx <= cx + BOX_W + 8
                     and my >= cy - 8 and my <= cy + BOX_H + 8
        if not overChat then return end
        if Chat.maxScrollOffset <= 0 then return end

        local dir = (delta > 0) and 1 or -1
        Chat.scrollOffset = math.Clamp(
            Chat.scrollOffset + dir * SCROLL_PIXELS,
            0,
            Chat.maxScrollOffset
        )
    end

    -- DTextEntry — создаётся ПОСЛЕ, чтобы получить фокус
    local entry = vgui.Create("DTextEntry")
    inputEntry = entry

    entry:SetPos(x + 50, inputY + 4)
    entry:SetSize(BOX_W - 60, INPUT_H - 8)
    entry:SetFont("BookDota_ChatInput")
    entry:SetTextColor(color_white)
    entry:SetDrawBackground(false)
    entry:SetDrawBorder(false)
    entry:SetUpdateOnType(true)
    entry:SetMultiline(false)

    entry:MakePopup()
    entry:RequestFocus()

    entry.OnEnter = function(self)
        local txt = string.Trim(self:GetValue() or "")
        if txt == "" then CloseChat() return end

        if Chat.teamMode then
            RunConsoleCommand("say_team", txt)
        else
            RunConsoleCommand("say", txt)
        end
        CloseChat()
    end

    entry.OnKeyCodePressed = function(self, key)
        if key == KEY_ESCAPE then
            CloseChat()
            return true
        end
    end
end

-- =========================================================
-- КНОПКИ ШАПКИ
-- =========================================================
local HEADER_BUTTONS = {
    { id = "shop", label = "$", color = Color(255, 220, 120), action = function()
        net.Start("BookDota_RequestShop")
        net.SendToServer()
    end },
    { id = "equip", label = "I", color = Color(120, 200, 255), action = function()
        timer.Simple(0, function()
            if type(OpenEquipment) == "function" then
                OpenEquipment()
            end
        end)
    end },
    { id = "stats", label = "F3", color = Color(200, 160, 255), action = function()
        timer.Simple(0, function()
            RunConsoleCommand("bookdota_stats_open")
        end)
    end },
    { id = "help", label = "F4", color = Color(255, 160, 120), action = function()
        timer.Simple(0, function()
            RunConsoleCommand("bookdota_info")
        end)
    end },
}

-- =========================================================
-- ПАНЕЛЬ СМАЙЛИКОВ
-- =========================================================
local SMILEY_COLUMNS         = 6
local SMILEY_CELL            = 32
local SMILEY_PANEL_W         = SMILEY_COLUMNS * SMILEY_CELL + 16
local SMILEY_PANEL_H_PER_ROW = SMILEY_CELL + 4

local function InsertSmileyIntoInput(name)
    if not IsValid(inputEntry) then return end

    -- Явно возвращаем фокус ДО SetText, иначе DTextEntry может
    -- проигнорировать изменение текста после клика по DButton.
    inputEntry:RequestFocus()

    local cur = inputEntry:GetValue() or ""
    local newText = cur .. ":" .. name .. ":"

    inputEntry:SetText(newText)
    inputEntry:SetCaretPos(#newText)
    inputEntry:RequestFocus()
end

local function ToggleSmileyPanel()
    if Chat.smileyOpen then
        CloseSmileyPanel()
        return
    end

    local x, y = GetChatXY()
    local inputY = y + BOX_H - INPUT_H

    local rows = math.ceil(#SMILEY_LIST / SMILEY_COLUMNS)
    local panelH = rows * SMILEY_PANEL_H_PER_ROW + 26
    local panelX = x + BOX_W - SMILEY_PANEL_W - 4
    local panelY = inputY - panelH - 6

    local panel = vgui.Create("DPanel")
    Chat.smileyPanel = panel
    Chat.smileyOpen = true

    panel:SetPos(panelX, panelY)
    panel:SetSize(SMILEY_PANEL_W, panelH)
    panel:SetMouseInputEnabled(true)
    panel:SetKeyboardInputEnabled(false)
    panel:SetZPos(500)

    panel.Paint = function(_, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(18, 22, 26, 240))
        surface.SetDrawColor(70, 78, 86, 255)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("SMILEYS", "BookDota_ChatSmall",
            w / 2, 6, Color(200, 200, 200, 255),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end

    -- Кнопка закрытия
    local close = vgui.Create("DButton", panel)
    close:SetSize(18, 18)
    close:SetPos(SMILEY_PANEL_W - 22, 4)
    close:SetText("")
    close.Paint = function(self, w, h)
        draw.RoundedBox(3, 0, 0, w, h,
            self:IsHovered() and Color(140, 50, 50) or Color(60, 30, 35))
        surface.SetDrawColor(70, 78, 86, 255)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("X", "BookDota_ChatSmall", w / 2, h / 2,
            Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = function()
        CloseSmileyPanel()
    end

    -- Сетка смайликов
    -- Сетка смайликов (DPanel вместо DButton, чтобы не забирать фокус)
    for i, name in ipairs(SMILEY_LIST) do
        local col = (i - 1) % SMILEY_COLUMNS
        local row = math.floor((i - 1) / SMILEY_COLUMNS)
        local cellX = 8 + col * SMILEY_CELL
        local cellY = 26 + row * SMILEY_PANEL_H_PER_ROW

        local cell = vgui.Create("DPanel", panel)
        cell:SetPos(cellX, cellY)
        cell:SetSize(SMILEY_CELL, SMILEY_CELL)
        cell:SetMouseInputEnabled(true)
        cell:SetKeyboardInputEnabled(false)

        cell.Paint = function(self, w, h)
            local hovered = self:IsHovered()
            draw.RoundedBox(3, 0, 0, w, h,
                hovered and Color(45, 55, 70, 240) or Color(25, 30, 36, 230))
            surface.SetDrawColor(70, 78, 86, 255)
            surface.DrawOutlinedRect(0, 0, w, h, 1)

            local mat = GetSmileyMaterial(name)
            if mat then
                surface.SetMaterial(mat)
                surface.SetDrawColor(255, 255, 255, 255)
                surface.DrawTexturedRect(4, 4, w - 8, h - 8)
            else
                draw.SimpleText(":" .. string.sub(name, 1, 3), "BookDota_ChatSmall",
                    w / 2, h / 2, Color(180, 180, 180),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        cell.OnMousePressed = function(self, code)
            if code ~= MOUSE_LEFT then return end
            InsertSmileyIntoInput(name)
            surface.PlaySound("dota/Ui_buttonclick.ogg")
        end
    end
    panel.OnRemove = function()
        if Chat.smileyPanel == panel then
            Chat.smileyPanel = nil
            Chat.smileyOpen = false
        end
    end
end

-- =========================================================
-- ПЕРЕХВАТ БИНДОВ
-- =========================================================
hook.Add("PlayerBindPress", "BookDota_Chat_OpenBind", function(ply, bind, pressed)
    if not pressed then return end
    if ply ~= LocalPlayer() then return end
    if not Chat.enabled then return end

    if bind == "messagemode" then
        OpenChat(false)
        return true
    elseif bind == "messagemode2" then
        OpenChat(true)
        return true
    end
end, 999999)

-- =========================================================
-- АНИМАЦИЯ
-- =========================================================
hook.Add("Think", "BookDota_Chat_FadeThink", function()
    local target = Chat.fadeTarget
    if Chat.fadeAnim < target then
        Chat.fadeAnim = math.Min(Chat.fadeAnim + FrameTime() * FADE_SPEED, target)
    elseif Chat.fadeAnim > target then
        Chat.fadeAnim = math.Max(Chat.fadeAnim - FrameTime() * FADE_SPEED, target)
    end

    if Chat.inputMode and input.IsKeyDown(KEY_ESCAPE) then
        CloseChat()
    end
end)

-- =========================================================
-- ПЕРЕТАСКИВАНИЕ + КЛИКИ ПО КНОПКАМ ШАПКИ + КНОПКА СМАЙЛИКОВ
-- =========================================================
local DRAG_BAR_H = 22

hook.Add("Think", "BookDota_Chat_DragThink", function()
    if not Chat.inputMode then
        if Chat.dragging then
            Chat.dragging = false
            SaveChatPos()
        end
        Chat.headerBtnRects = {}
        Chat._headerBtnDown = false
        return
    end

    local mx, my = gui.MousePos()
    local x, y = GetChatXY()
    local w, h = BOX_W, BOX_H

    local clickState = input.IsMouseDown(MOUSE_LEFT)

    -- =========================================================
    -- Кнопка смайликов :), справа от поля ввода
    -- =========================================================
    local inputY = y + h - INPUT_H
    local smileyBtnSize = INPUT_H - 4
    local smileyBtnX = x + w - smileyBtnSize - 2
    local smileyBtnY = inputY + 2

    if clickState and not Chat._headerBtnDown then
        if mx >= smileyBtnX and mx <= smileyBtnX + smileyBtnSize
           and my >= smileyBtnY and my <= smileyBtnY + smileyBtnSize then
            Chat._headerBtnDown = true
            surface.PlaySound("dota/Ui_buttonclick.ogg")
            ToggleSmileyPanel()
            return
        end
    end

    -- =========================================================
    -- Кнопки в шапке
    -- =========================================================
    if clickState and not Chat._headerBtnDown then
        Chat._headerBtnDown = true

        for i, r in ipairs(Chat.headerBtnRects or {}) do
            if mx >= r.x and mx <= r.x + r.w and my >= r.y and my <= r.y + r.h then
                if r.def and r.def.action then
                    surface.PlaySound("dota/Ui_buttonclick.ogg")
                    CloseChat()
                    r.def.action()
                end
                Chat._headerBtnDown = false
                return
            end
        end
    elseif not clickState then
        Chat._headerBtnDown = false
    end

    -- =========================================================
    -- Начало перетаскивания
    -- =========================================================
    if clickState and not Chat.dragging then
        local overHeader = mx >= x and mx <= x + w and my >= y and my <= y + DRAG_BAR_H

        if Chat.headerBtnRects and #Chat.headerBtnRects > 0 then
            local firstBtn = Chat.headerBtnRects[1]
            if firstBtn and mx >= firstBtn.x then
                overHeader = false
            end
        end

        -- Перетаскивание разрешено только за верхнюю полосу чата.
        -- Область сообщений и строка ввода остаются доступными для выделения/кликов.
        if overHeader then
            Chat.dragging = true
            Chat.dragOffsetX = mx - x
            Chat.dragOffsetY = my - y
        end
    end

    if Chat.dragging then
        if not clickState then
            Chat.dragging = false
            SaveChatPos()
        else
            local nx = mx - Chat.dragOffsetX
            local ny = my - Chat.dragOffsetY

            nx = math.Clamp(nx, 0, math.max(0, ScrW() - w))
            ny = math.Clamp(ny, 0, math.max(0, ScrH() - h))

            chatPos = { x = nx, y = ny }

            if IsValid(inputEntry) then
                inputEntry:SetPos(nx + 50, ny + h - INPUT_H + 4)
            end
            if IsValid(Chat.smileyPanel) then
                -- при перетаскивании закрываем панель, чтобы не висела
                CloseSmileyPanel()
            end
        end
    end
end)


-- UTF-8 helpers implemented locally instead of utf8.sub/utf8.len.
-- Garry's Mod's utf8.sub can receive an unexpected boolean bound in some
-- selection paths; byte-based slicing here keeps all selection indices numeric.
local function UTF8Len(value)
    value = tostring(value or "")
    local count, i, byteLen = 0, 1, #value

    while i <= byteLen do
        local c = string.byte(value, i)
        local charBytes = 1

        if c >= 240 then
            charBytes = 4
        elseif c >= 224 then
            charBytes = 3
        elseif c >= 192 then
            charBytes = 2
        end

        count = count + 1
        i = i + charBytes
    end

    return count
end

local function UTF8Sub(value, first, last)
    value = tostring(value or "")

    local total = UTF8Len(value)
    first = isnumber(first) and math.floor(first) or 1
    last = isnumber(last) and math.floor(last) or total

    if first < 0 then first = total + first + 1 end
    if last < 0 then last = total + last + 1 end

    first = math.max(1, first)
    last = math.min(total, last)

    if first > last or first > total then return "" end

    local byteStart, byteEnd
    local charIndex, i = 0, 1

    while i <= #value do
        local c = string.byte(value, i)
        local charBytes = 1

        if c >= 240 then
            charBytes = 4
        elseif c >= 224 then
            charBytes = 3
        elseif c >= 192 then
            charBytes = 2
        end

        charIndex = charIndex + 1
        if charIndex == first then byteStart = i end
        if charIndex == last then
            byteEnd = math.min(#value, i + charBytes - 1)
            break
        end

        i = i + charBytes
    end

    if not byteStart or not byteEnd then return "" end
    return string.sub(value, byteStart, byteEnd)
end

local function WrapPlainText(text, font, maxWidth)
    surface.SetFont(font)
    local lines, lineText, lineWidth, lineStart = {}, "", 0, 1
    local charPos, searchPos = 1, 1
    while searchPos <= #text do
        local first, last, token = string.find(text, "(%S+%s*)", searchPos)
        if not first then
            local tail = string.sub(text, searchPos)
            if tail ~= "" then
                local width = surface.GetTextSize(tail)
                if lineText ~= "" and lineWidth + width > maxWidth then
                    lines[#lines + 1] = { text = lineText, startChar = lineStart }
                    lineStart, lineText, lineWidth = charPos, "", 0
                end
                lineText = lineText .. tail
                charPos = charPos + UTF8Len(tail)
            end
            break
        end
        if first > searchPos then
            local spaces = string.sub(text, searchPos, first - 1)
            local sw = surface.GetTextSize(spaces)
            if lineText ~= "" and lineWidth + sw > maxWidth then
                lines[#lines + 1] = { text = lineText, startChar = lineStart }
                lineStart, lineText, lineWidth, spaces = charPos, "", 0, ""
            end
            lineText = lineText .. spaces
            lineWidth = lineWidth + surface.GetTextSize(spaces)
            charPos = charPos + UTF8Len(spaces)
        end
        local tw = surface.GetTextSize(token)
        if lineText ~= "" and lineWidth + tw > maxWidth then
            lines[#lines + 1] = { text = lineText, startChar = lineStart }
            lineStart, lineText, lineWidth = charPos, "", 0
            token = string.gsub(token, "^%s+", "")
            tw = surface.GetTextSize(token)
        end
        lineText, lineWidth = lineText .. token, lineWidth + tw
        charPos, searchPos = charPos + UTF8Len(token), last + 1
    end
    if lineText ~= "" or #lines == 0 then
        lines[#lines + 1] = { text = lineText, startChar = lineStart }
    end
    return lines
end

local function BuildMessageTextMap(msg, msgIdx, x, y, maxWidth)
    local result, iconCount = {}, 0
    for _, tag in ipairs(msg.tags or {}) do
        if GetTagMaterial(tag.tag, tag.icon) then iconCount = iconCount + 1 end
    end
    local iconWidth, text = iconCount * (ICON_SIZE + ICON_GAP), msg.text or ""
    if msg.isSystem then
        local lines = WrapPlainText(text, "BookDota_Chat", math.max(40, maxWidth - iconWidth))
        for i, line in ipairs(lines) do
            result[#result + 1] = { msgIdx = msgIdx, text = line.text,
                startChar = line.startChar, x = i == 1 and x + iconWidth or x,
                y = y + (i - 1) * LINE_H }
        end
        return result
    end
    surface.SetFont("BookDota_ChatSmall")
    local prefixW = surface.GetTextSize(msg.isTeam and "[TEAM] " or "[ALL] ")
    surface.SetFont("BookDota_ChatBold")
    local nickW = surface.GetTextSize((msg.plyName or "") .. ":")
    local firstX = x + iconWidth + prefixW + nickW
    local firstLines = WrapPlainText(text, "BookDota_Chat",
        math.max(40, maxWidth - iconWidth - prefixW - nickW))
    local first = firstLines[1] or { text = "", startChar = 1 }
    result[#result + 1] = { msgIdx = msgIdx, text = first.text,
        startChar = first.startChar, x = firstX, y = y }
    if #firstLines > 1 then
        local rest = ""
        for i = 2, #firstLines do rest = rest .. firstLines[i].text end
        local restOffset = UTF8Len(first.text)
        for i, line in ipairs(WrapPlainText(rest, "BookDota_Chat", maxWidth)) do
            result[#result + 1] = { msgIdx = msgIdx, text = line.text,
                startChar = restOffset + line.startChar, x = x, y = y + i * LINE_H }
        end
    end
    return result
end

local function GetSelectionPositionAt(mx, my)
    local best, bestDistance
    for _, line in ipairs(Chat._lastTextMap or {}) do
        if my >= line.y - 2 and my <= line.y + LINE_H then
            surface.SetFont("BookDota_Chat")
            local count, position = UTF8Len(line.text), UTF8Len(line.text) + 1
            if mx <= line.x then
                position = 1
            else
                for i = 1, count do
                    local left = surface.GetTextSize(UTF8Sub(line.text, 1, i - 1))
                    local right = surface.GetTextSize(UTF8Sub(line.text, 1, i))
                    if mx < line.x + (left + right) * 0.5 then position = i break end
                end
            end
            local candidate = { msgIdx = line.msgIdx, char = line.startChar + position - 1 }
            local distance = math.abs(my - line.y)
            if not bestDistance or distance < bestDistance then best, bestDistance = candidate, distance end
        end
    end
    return best
end

local function IsPositionBefore(a, b)
    return a.msgIdx < b.msgIdx or (a.msgIdx == b.msgIdx and a.char < b.char)
end

local function GetOrderedSelection()
    if not Chat.selectedStart or not Chat.selectedEnd then return nil end
    if IsPositionBefore(Chat.selectedEnd, Chat.selectedStart) then
        return Chat.selectedEnd, Chat.selectedStart
    end
    return Chat.selectedStart, Chat.selectedEnd
end

local function CopySelectedMessages()
    local first, last = GetOrderedSelection()
    if not first or not last then return end
    local output = {}
    for i = first.msgIdx, last.msgIdx do
        local msg = Chat.messages[i]
        if msg then
            local text = msg.text or ""
            local from = i == first.msgIdx and first.char or 1
            local to = i == last.msgIdx and last.char - 1 or UTF8Len(text)
            output[#output + 1] = to >= from and UTF8Sub(text, from, to) or ""
        end
    end
    local copied = table.concat(output, "\n")
    if copied == "" then return end
    SetClipboardText(copied)
    surface.PlaySound("dota/Ui_buttonclick.ogg")
end

function BOOK_DOTA.CopySelectedChat()
    CopySelectedMessages()
end

hook.Add("Think", "BookDota_Chat_SelectThink", function()
    if not Chat.inputMode then
        Chat.selecting = false
        Chat.selectAnchor = nil
        return
    end
    local content = Chat._lastContentRect
    if not content then return end
    local mx, my = gui.MousePos()
    local x, y = GetChatXY()
    local overContent = mx >= content.x and mx <= content.x + content.w
        and my >= content.top and my <= content.bottom
    local overHeader = mx >= x - 8 and mx <= x + BOX_W + 8
        and my >= y - 8 and my <= y - 8 + DRAG_BAR_H
    local lmb = input.IsMouseDown(MOUSE_LEFT)
    if lmb and overContent and not Chat.selecting and not Chat._headerBtnDown and not overHeader then
        local hit = GetSelectionPositionAt(mx, my)
        if hit then
            Chat.selecting, Chat.selectAnchor = true, hit
            Chat.selectedStart, Chat.selectedEnd = hit, hit
        else
            Chat.selectedStart, Chat.selectedEnd = nil, nil
        end
    end
    if Chat.selecting then
        if not lmb then
            Chat.selecting = false
            if Chat.selectedStart and Chat.selectedEnd then CopySelectedMessages() end
        else
            local hit = GetSelectionPositionAt(mx, my)
            if hit then Chat.selectedEnd = hit end
        end
    end
end)

hook.Add("PlayerButtonDown", "BookDota_Chat_CopyShortcut", function(ply, button)
    if not Chat.enabled or not Chat.inputMode or ply ~= LocalPlayer() then return end
    if button ~= KEY_C then return end
    if not input.IsKeyDown(KEY_LCONTROL) and not input.IsKeyDown(KEY_RCONTROL) then return end
    CopySelectedMessages()
end)

-- =========================================================
-- ОТРИСОВКА
-- =========================================================
local function GetPlayerColor(team)
    if team == 2 then return BOOK_DOTA.Chat.Colors.enemy
    elseif team == 3 then return BOOK_DOTA.Chat.Colors.ally
    elseif team == 1 then return BOOK_DOTA.Chat.Colors.spectator
    end
    return BOOK_DOTA.Chat.Colors.default
end

-- Рисует одну строку токенов. Возвращает финальный X.
local function DrawLineTokens(tokens, startX, y, font, defaultCol, alpha)
    local curX = startX
    surface.SetFont(font)

    for _, t in ipairs(tokens) do
        local col = t.color or defaultCol -- <-- вот эта строка

        if t.kind == "text" then
            draw.SimpleText(t.value, font, curX, y, Color(col.r, col.g, col.b, alpha), 0, 0)
            curX = curX + surface.GetTextSize(t.value)
        elseif t.kind == "space" then
            curX = curX + surface.GetTextSize(" ")
        elseif t.kind == "smiley" then
            local mat = GetSmileyMaterial(t.value)
            if mat then
                surface.SetMaterial(mat)
                surface.SetDrawColor(255, 255, 255, alpha)
                surface.DrawTexturedRect(curX, y + 1, SMILEY_SIZE, SMILEY_SIZE)
                curX = curX + SMILEY_SIZE
            else
                local placeholder = ":" .. t.value .. ":"
                draw.SimpleText(placeholder, font, curX, y, col, 0, 0)
                curX = curX + surface.GetTextSize(placeholder)
            end
            curX = curX + SMILEY_GAP
        end
    end

    return curX
end

local function DrawMessage(msg, x, y, alpha, drawPrefix, maxWidth)
    local curX = x
    local curY = y

    -- Иконки ачивок
    for _, t in ipairs(msg.tags or {}) do
        local mat = GetTagMaterial(t.tag, t.icon)
        if mat then
            surface.SetMaterial(mat)
            surface.SetDrawColor(255, 255, 255, alpha)
            surface.DrawTexturedRect(curX, curY + 1, ICON_SIZE, ICON_SIZE)
            curX = curX + ICON_SIZE + ICON_GAP
        end
    end

    -- Системные
    if msg.isSystem then
        if msg.segments and #msg.segments > 0 then
            local curLineY = curY
            local curXPos = curX

            for _, seg in ipairs(msg.segments) do
                local segCol = seg.color or BOOK_DOTA.Chat.Colors.system
                local segColObj = Color(segCol.r, segCol.g, segCol.b, alpha)

                local remainingW = maxWidth - (curXPos - x)
                local lines = WrapTextTokens(seg.text or "", "BookDota_Chat", remainingW)

                for i, line in ipairs(lines) do
                    if i > 1 then
                        curXPos = x
                        curLineY = curLineY + LINE_H
                    end
                    
                    -- Временно подменяем цвет токенов для этого сегмента
                    for _, t in ipairs(line) do t.color = segColObj end
                    
                    local endX = DrawLineTokens(line, curXPos, curLineY, "BookDota_Chat", segColObj, alpha)
                    curXPos = endX
                end
            end
            return math.max(1, math.floor((curLineY - curY) / LINE_H) + 1) * LINE_H
        end

        local col = msg.color or BOOK_DOTA.Chat.Colors.system
        local lines = WrapTextTokens(msg.text or "", "BookDota_Chat", maxWidth - (curX - x))
        local lineY = curY
        for i, line in ipairs(lines) do
            local lx = (i == 1) and curX or x
            DrawLineTokens(line, lx, lineY, "BookDota_Chat",
                Color(col.r, col.g, col.b, alpha), alpha)
            lineY = lineY + LINE_H
        end
        return math.max(1, #lines) * LINE_H
    end

    -- Обычные
    local nickStr = msg.plyName
    local nickCol = GetPlayerColor(msg.plyTeam)
    local prefixW = 0
    local prefixStr = ""

    if drawPrefix then
        prefixStr = msg.isTeam and "[TEAM] " or "[ALL] "
        surface.SetFont("BookDota_ChatSmall")
        prefixW = surface.GetTextSize(prefixStr)
    end

    surface.SetFont("BookDota_ChatBold")
    local nickW = surface.GetTextSize(nickStr .. ":")

    local headWidth = (curX - x) + prefixW + nickW
    local firstLineWidth = math.max(40, maxWidth - headWidth)

    local firstLines = WrapTextTokens(msg.text or "", "BookDota_Chat", firstLineWidth)

    local headX = curX
    if drawPrefix and Chat.fadeAnim > 0.01 then
        local prefixAlpha = alpha * Chat.fadeAnim
        local prefixCol = msg.isTeam
            and Color(180, 255, 180, prefixAlpha)
            or  Color(180, 180, 255, prefixAlpha)
        draw.SimpleText(prefixStr, "BookDota_ChatSmall", headX, curY + 6, prefixCol, 0, 0)
        headX = headX + prefixW
    end

    draw.SimpleText(nickStr .. ":", "BookDota_ChatBold", headX, curY,
        Color(nickCol.r, nickCol.g, nickCol.b, alpha), 0, 0)
    headX = headX + nickW

    local totalLines = 0

    if #firstLines > 0 then
        DrawLineTokens(firstLines[1], headX, curY, "BookDota_Chat",
            Color(255, 255, 255, alpha), alpha)
        totalLines = 1
    end

    if #firstLines > 1 then
        local restTokens = {}
        for i = 2, #firstLines do
            for _, t in ipairs(firstLines[i]) do
                restTokens[#restTokens + 1] = t
            end
        end

        local restLines = {}
        local curLine, curW = {}, 0
        for _, t in ipairs(restTokens) do
            local addW = t.width
            if t.kind == "space" and #curLine == 0 then addW = 0 end
            if curW + addW > maxWidth and #curLine > 0 then
                restLines[#restLines + 1] = curLine
                curLine, curW = {}, 0
                if t.kind ~= "space" then
                    curLine[#curLine + 1] = t
                    curW = t.width
                end
            else
                curLine[#curLine + 1] = t
                curW = curW + addW
            end
        end
        if #curLine > 0 then restLines[#restLines + 1] = curLine end

        for i, line in ipairs(restLines) do
            local ly = curY + (totalLines + i - 1) * LINE_H
            DrawLineTokens(line, x, ly, "BookDota_Chat",
                Color(255, 255, 255, alpha), alpha)
        end
        totalLines = totalLines + #restLines
    end

    return math.max(1, totalLines) * LINE_H
end

local function MeasureMessage(msg, maxWidth)
    local headW = 0
    local iconCount = 0
    for _, t in ipairs(msg.tags or {}) do
        if GetTagMaterial(t.tag, t.icon) then
            iconCount = iconCount + 1
        end
    end
    headW = iconCount * (ICON_SIZE + ICON_GAP)

    if msg.isSystem then
        if msg.segments and #msg.segments > 0 then
            local totalLines = 1
            local curW = headW
            for _, seg in ipairs(msg.segments) do
                local lines = WrapTextTokens(seg.text or "", "BookDota_Chat", maxWidth - curW)
                if #lines > 0 then
                    totalLines = totalLines + (#lines - 1)
                    -- Считаем ширину последней строки сегмента
                    surface.SetFont("BookDota_Chat")
                    local lastLine = lines[#lines]
                    local lastW = 0
                    for _, t in ipairs(lastLine) do lastW = lastW + t.width end
                    curW = lastW
                end
            end
            return totalLines * LINE_H
        end
        local lines = WrapTextTokens(msg.text or "", "BookDota_Chat", maxWidth - headW)
        return math.max(1, #lines) * LINE_H
    end

    local prefixW = 0
    surface.SetFont("BookDota_ChatSmall")
    prefixW = surface.GetTextSize("[TEAM] ")

    surface.SetFont("BookDota_ChatBold")
    local nickW = surface.GetTextSize((msg.plyName or "") .. ":")

    local firstLineW = math.max(40, maxWidth - headW - prefixW - nickW)
    local lines = WrapTextTokens(msg.text or "", "BookDota_Chat", firstLineW)

    if #lines <= 1 then
        return LINE_H
    end

    local restTokens = {}
    for i = 2, #lines do
        for _, t in ipairs(lines[i]) do
            restTokens[#restTokens + 1] = t
        end
    end

    local restLines = {}
    local curLine, curW = {}, 0
    for _, t in ipairs(restTokens) do
        local addW = t.width
        if t.kind == "space" and #curLine == 0 then addW = 0 end
        if curW + addW > maxWidth and #curLine > 0 then
            restLines[#restLines + 1] = curLine
            curLine, curW = {}, 0
            if t.kind ~= "space" then
                curLine[#curLine + 1] = t
                curW = t.width
            end
        else
            curLine[#curLine + 1] = t
            curW = curW + addW
        end
    end
    if #curLine > 0 then restLines[#restLines + 1] = curLine end

    return LINE_H * (1 + #restLines)
end

hook.Add("HUDPaint", "BookDota_ChatBox_Draw", function()
    if not Chat.enabled then return end
    if #Chat.messages == 0 then return end

    local now = CurTime()
    local x, y = GetChatXY()
    local boxW, boxH = BOX_W, BOX_H

    local showBackground = Chat.fadeAnim > 0.01
    local bgAlpha = 200 * Chat.fadeAnim

    -- Шапка + фон
    if showBackground then
        local dragCol = Chat.dragging and Color(90, 120, 160, 255 * Chat.fadeAnim)
                                    or Color(45, 50, 55, 255 * Chat.fadeAnim)
        draw.RoundedBox(6, x - 8, y - 8, boxW + 16, DRAG_BAR_H, dragCol)
        surface.SetDrawColor(70, 78, 86, 255 * Chat.fadeAnim)
        surface.DrawOutlinedRect(x - 8, y - 8, boxW + 16, DRAG_BAR_H, 1)

        local gripY = y - 8 + DRAG_BAR_H / 2
        for i = -1, 1 do
            surface.SetDrawColor(180, 190, 200, 200 * Chat.fadeAnim)
            surface.DrawRect(x + boxW / 2 - 12 + i * 9, gripY - 1, 6, 2)
        end

        Chat.headerBtnRects = {}

        if Chat.inputMode then
            local btnY   = y - 8 + (DRAG_BAR_H - HEADER_BTN_SIZE) / 2
            local totalW = #HEADER_BUTTONS * HEADER_BTN_SIZE
                         + (#HEADER_BUTTONS - 1) * HEADER_BTN_GAP
            local btnX   = x + boxW + 8 - HEADER_BTN_PAD - totalW

            local mx, my = gui.MousePos()
            Chat.hoveredHeaderBtn = nil

            for i, def in ipairs(HEADER_BUTTONS) do
                local bx = btnX + (i - 1) * (HEADER_BTN_SIZE + HEADER_BTN_GAP)
                local by = btnY
                local bw, bh = HEADER_BTN_SIZE, HEADER_BTN_SIZE

                local hovered = (mx >= bx and mx <= bx + bw and my >= by and my <= by + bh)
                if hovered then Chat.hoveredHeaderBtn = i end

                local bg = hovered
                    and Color(70, 90, 110, 255 * Chat.fadeAnim)
                    or  Color(28, 32, 38, 255 * Chat.fadeAnim)
                draw.RoundedBox(3, bx, by, bw, bh, bg)

                surface.SetDrawColor(70, 78, 86, 255 * Chat.fadeAnim)
                surface.DrawOutlinedRect(bx, by, bw, bh, 1)

                surface.SetDrawColor(110, 120, 130, 180 * Chat.fadeAnim)
                surface.DrawRect(bx + 1, by + 1, bw - 2, 1)

                draw.SimpleText(
                    def.label,
                    "BookDota_ChatSmall",
                    bx + bw / 2, by + bh / 2,
                    Color(def.color.r, def.color.g, def.color.b, 255 * Chat.fadeAnim),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
                )

                Chat.headerBtnRects[i] = { x = bx, y = by, w = bw, h = bh, def = def }
            end
        end

        local mx, my = gui.MousePos()
        if not Chat.hoveredHeaderBtn
           and mx >= x - 8 and mx <= x + boxW + 8
           and my >= y - 8 and my <= y - 8 + DRAG_BAR_H then
            draw.SimpleText("DRAG TO MOVE", "BookDota_ChatSmall",
                x + boxW / 2, y - 8 + DRAG_BAR_H / 2,
                Color(255, 255, 255, 220 * Chat.fadeAnim),
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        draw.RoundedBox(6, x - 8, y - 8, boxW + 16, boxH + 16, Color(10, 12, 14, bgAlpha))
        surface.SetDrawColor(45, 50, 55, 255 * Chat.fadeAnim)
        surface.DrawOutlinedRect(x - 8, y - 8, boxW + 16, boxH + 16, 1)
    end

    -- Контент
    local maxWidth = boxW - PAD_X * 2
    local contentTop    = y + PAD_X
    local contentBottom = y + boxH - INPUT_H - PAD_X
    local availableH    = contentBottom - contentTop

    Chat._lastContentRect = {
        x = x + PAD_X, y = contentTop, w = maxWidth,
        h = availableH, top = contentTop, bottom = contentBottom,
    }

    -- Считаем все неистёкшие
    local total = #Chat.messages
    local allItems = {}
    local totalAllH = 0

    for i = 1, total do
        local msg = Chat.messages[i]
        if msg then
            local age = now - msg.time
            local isExpired = (Chat.fadeAnim < 0.01) and (age > MSG_LIFETIME)
            if not isExpired then
                local h = MeasureMessage(msg, maxWidth)
                allItems[#allItems + 1] = {
                    msg = msg, height = h, msgIdx = i,
                }
                totalAllH = totalAllH + h
            end
        end
    end

    Chat.maxScrollOffset = math.max(0, totalAllH - availableH)
    Chat.scrollOffset    = math.Clamp(Chat.scrollOffset or 0, 0, Chat.maxScrollOffset)

    -- scrollOffset растёт при прокрутке вверх (к старым сообщениям).
    -- Поэтому весь список нужно сдвигать ВНИЗ, чтобы старые сообщения
    -- входили в видимую область, а новые уходили ниже неё.
    local baseBottom = contentBottom + Chat.scrollOffset

    local visible = {}
    local cursorY = baseBottom
    for i = #allItems, 1, -1 do
        local item = allItems[i]
        local itemBottom = cursorY
        local itemTop    = cursorY - item.height
        cursorY = itemTop

        if itemBottom <= contentTop then
            break
        end

        if itemTop < contentBottom then
            table.insert(visible, 1, {
                msg = item.msg, height = item.height, msgIdx = item.msgIdx,
                top = itemTop, bottom = itemBottom,
            })
        end
    end

    Chat._lastVisibleMap = {}

    Chat._lastTextMap = {}
    for _, item in ipairs(visible) do
        local lines = BuildMessageTextMap(item.msg, item.msgIdx,
            x + PAD_X, item.top, maxWidth)
        for _, line in ipairs(lines) do
            if line.y + LINE_H > contentTop and line.y < contentBottom then
                Chat._lastTextMap[#Chat._lastTextMap + 1] = line
            end
        end
    end

    local firstSelection, lastSelection = GetOrderedSelection()
    if firstSelection and lastSelection then
        surface.SetFont("BookDota_Chat")
        for _, line in ipairs(Chat._lastTextMap) do
            if line.msgIdx >= firstSelection.msgIdx and line.msgIdx <= lastSelection.msgIdx then
                local lineStart = line.startChar
                local lineEnd = lineStart + UTF8Len(line.text) - 1
                local fromChar = line.msgIdx == firstSelection.msgIdx and math.max(lineStart, firstSelection.char) or lineStart
                local toChar = line.msgIdx == lastSelection.msgIdx and math.min(lineEnd, lastSelection.char - 1) or lineEnd
                if toChar >= fromChar then
                    local before = UTF8Sub(line.text, 1, fromChar - lineStart)
                    local selected = UTF8Sub(line.text, fromChar - lineStart + 1, toChar - lineStart + 1)
                    local startX = line.x + surface.GetTextSize(before)
                    local width = surface.GetTextSize(selected)
                    if width > 0 then
                        draw.RoundedBox(1, startX, line.y, width, LINE_H,
                            Color(SELECT_COLOR.r, SELECT_COLOR.g, SELECT_COLOR.b, SELECT_COLOR.a * Chat.fadeAnim))
                    end
                end
            end
        end
    end

    -- Текст
    for _, item in ipairs(visible) do
        local msg = item.msg
        local age = now - msg.time

        local alpha = 255
        if Chat.fadeAnim < 0.01 then
            if age > MSG_LIFETIME - 1 then
                alpha = math.Clamp(math.floor(255 * (MSG_LIFETIME - age)), 0, 255)
            end
        else
            if age > 20 then
                alpha = math.Clamp(math.floor(255 * (1 - (age - 20) / 10)), 50, 255)
            end
        end

        local finalAlpha = alpha
        if Chat.fadeAnim >= 0.01 then
            finalAlpha = alpha * Chat.fadeAnim
        end

        if finalAlpha > 0.5 then
            render.SetScissorRect(
                x + PAD_X - 6, contentTop - 2,
                x + PAD_X + maxWidth + 6, contentBottom + 2,
                true
            )
            DrawMessage(msg, x + PAD_X, item.top, finalAlpha, true, maxWidth)
            render.SetScissorRect(0, 0, 0, 0, false)
        end
    end

    -- Скроллбар
    if Chat.maxScrollOffset > 0 and totalAllH > 0 then
        local trackX = x + boxW + 2
        local trackW = 4
        local trackY = contentTop
        local trackH = availableH

        draw.RoundedBox(2, trackX, trackY, trackW, trackH,
            Color(0, 0, 0, 150 * Chat.fadeAnim))

        local thumbH = math.max(30, trackH * (availableH / totalAllH))
        local maxThumbY = trackH - thumbH

        local scrollFrac = 0
        if Chat.maxScrollOffset > 0 then
            scrollFrac = 1 - (Chat.scrollOffset / Chat.maxScrollOffset)
        end
        local thumbY = trackY + (maxThumbY * scrollFrac)

        draw.RoundedBox(2, trackX, thumbY, trackW, thumbH,
            Color(120, 140, 160, 220 * Chat.fadeAnim))
    end

    -- Плашка вниз
    if Chat.scrollOffset > 0 then
        local btnW, btnH = 140, 20
        local btnX = x + boxW / 2 - btnW / 2
        local btnY = contentBottom - btnH + 2

        draw.RoundedBox(4, btnX, btnY, btnW, btnH,
            Color(30, 80, 130, 230 * Chat.fadeAnim))
        surface.SetDrawColor(80, 140, 200, 255 * Chat.fadeAnim)
        surface.DrawOutlinedRect(btnX, btnY, btnW, btnH, 1)
        draw.SimpleText("▼  Scroll to bottom", "BookDota_ChatSmall",
            btnX + btnW / 2, btnY + btnH / 2,
            Color(255, 255, 255, 255 * Chat.fadeAnim),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local mx, my = gui.MousePos()
        if mx >= btnX and mx <= btnX + btnW
           and my >= btnY and my <= btnY + btnH
           and input.IsMouseDown(MOUSE_LEFT)
           and not Chat._headerBtnDown then
            Chat.scrollOffset = 0
            Chat._headerBtnDown = true
        end
    end

    -- Строка ввода + кнопка смайликов
    if Chat.inputMode then
        local inputY = y + boxH - INPUT_H
        local inputAlpha = 220 * Chat.fadeAnim
        draw.RoundedBox(4, x - 4, inputY - 4, boxW + 8, INPUT_H + 8, Color(0, 0, 0, inputAlpha))
        surface.SetDrawColor(45, 50, 55, 255 * Chat.fadeAnim)
        surface.DrawOutlinedRect(x - 4, inputY - 4, boxW + 8, INPUT_H + 8, 1)

        if Chat.teamMode then
            draw.SimpleText("[TEAM]", "BookDota_ChatSmall", x + 6, inputY + INPUT_H / 2, Color(180, 220, 180, 255 * Chat.fadeAnim), 0, 1)
        else
            draw.SimpleText("[ALL]", "BookDota_ChatSmall", x + 6, inputY + INPUT_H / 2, Color(180, 180, 255, 255 * Chat.fadeAnim), 0, 1)
        end

        -- Кнопка ":)" справа от поля
        local btnSize = INPUT_H - 4
        local btnX = x + boxW - btnSize - 2
        local btnY = inputY + 2

        local mx, my = gui.MousePos()
        local isHovered = mx >= btnX and mx <= btnX + btnSize
                      and my >= btnY and my <= btnY + btnSize

        draw.RoundedBox(3, btnX, btnY, btnSize, btnSize,
            isHovered and Color(70, 90, 110, 255) or Color(28, 32, 38, 255))
        surface.SetDrawColor(70, 78, 86, 255)
        surface.DrawOutlinedRect(btnX, btnY, btnSize, btnSize, 1)
        draw.SimpleText(":)", "BookDota_ChatSmall",
            btnX + btnSize / 2, btnY + btnSize / 2,
            Color(255, 220, 120, 255),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end)

-- Скрытие стандартного чата
hook.Add("HUDShouldDraw", "BookDota_ChatBox_HideDefault", function(name)
    if not Chat.enabled then return end
    if name == "CHudChat" then return false end
end)

function BOOK_DOTA.IsChatOpen()
    return Chat.inputMode == true
end

-- =========================================================
-- БЛОКИРОВКА СТАНДАРТНОГО ЧАТА
-- =========================================================
local oldGetChatBox = chat.GetChatBox
function chat.GetChatBox()
    if Chat.enabled then
        return nil
    end
    return oldGetChatBox()
end

hook.Add("OnTextEntry", "BookDota_Chat_BlockTextEntry", function(ent)
    if not Chat.enabled then return end
    if IsValid(ent) and ent:GetName() == "ChatEntry" then
        return true
    end
end)

local oldVguiCreate = vgui.Create
function vgui.Create(className, parent, name)
    local pnl = oldVguiCreate(className, parent, name)

    if Chat.enabled and IsValid(pnl) then
        if className == "DTextEntry" then
            local panelName = pnl:GetName() or ""
            if panelName == "ChatEntry" then
                pnl:Remove()
                return nil
            end
        end
    end

    return pnl
end

hook.Add("Think", "BookDota_Chat_KillDefaultChatEntry", function()
    if not Chat.enabled then return end

    for _, pnl in ipairs(vgui.GetWorldPanel():GetChildren()) do
        if IsValid(pnl) then
            local name = pnl:GetName() or ""
            if name == "ChatEntry" then
                pnl:Remove()
            end
        end
    end
end)

hook.Add("PlayerBindPress", "BookDota_Chat_BlockMessagemode", function(ply, bind, pressed)
    if not pressed then return end
    if ply ~= LocalPlayer() then return end
    if not Chat.enabled then return end

    if bind == "messagemode" then
        if not IsValid(inputEntry) then
            OpenChat(false)
        end
        return true
    elseif bind == "messagemode2" then
        if not IsValid(inputEntry) then
            OpenChat(true)
        end
        return true
    end
end, 99999999)

function GM:StartChat(isTeamChat)
    if Chat.enabled then
        return true
    end
    return false
end