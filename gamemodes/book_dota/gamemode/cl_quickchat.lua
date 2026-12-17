BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- НАСТРОЙКИ
-- =========================================================
-- ConVar для настройки бинда
local cvQuickChat = CreateClientConVar(
    "bookdota_bind_quickchat",
    tostring(KEY_G),
    true,
    false,
    "Quick Chat key"
)
BOOK_DOTA.BindQuickChat = cvQuickChat

-- Функция получения текущей клавиши
local function GetQuickChatKey()
    local code = tonumber(cvQuickChat:GetString())
    return code or KEY_G
end
local RADIUS = 150
local INNER_RADIUS = 50

local isMenuOpen = false
local hoveredOption = nil
local menuCenter = { x = ScrW() / 2, y = ScrH() / 2 }

local OPTIONS = {
    { text = "Push!", color = Color(255, 200, 100) },
    { text = "Defend!", color = Color(100, 200, 255) },
    { text = "Need Ward", color = Color(100, 255, 100) },
    { text = "Roshan", color = Color(200, 100, 255) },
    { text = "Careful!", color = Color(255, 100, 100) },
    { text = "GG WP", color = Color(200, 200, 200) },
}

-- =========================================================
-- ЛОГИКА
-- =========================================================
local function OpenMenu()
    if isMenuOpen then return end
    if not IsValid(LocalPlayer()) or not LocalPlayer():Alive() then return end
    if LocalPlayer():GetNWBool("InLobby", false) then return end

    local t = LocalPlayer():Team()
    if t ~= 2 and t ~= 3 then return end

    isMenuOpen = true
    hoveredOption = nil
    menuCenter.x = ScrW() / 2
    menuCenter.y = ScrH() / 2

    gui.EnableScreenClicker(true)
    
    -- ПРИНУДИТЕЛЬНО ставим мышь в центр (работает только через CreateMove)
    input.SetCursorPos(menuCenter.x, menuCenter.y)
    
    print("[QuickChat] Menu opened at", menuCenter.x, menuCenter.y)
end

local function CloseMenu()
    if not isMenuOpen then return end
    isMenuOpen = false
    hoveredOption = nil
    gui.EnableScreenClicker(false)
    print("[QuickChat] Menu closed")
end

local function SendQuickChat(option)
    if not option then return end
    print("[QuickChat] Sending:", option.text)

    net.Start("BookDota_QuickChat")
        net.WriteString(option.text)
        net.WriteUInt(option.color.r, 8)
        net.WriteUInt(option.color.g, 8)
        net.WriteUInt(option.color.b, 8)
    net.SendToServer()

    surface.PlaySound("dota/Ui_buttonclick.ogg")
    CloseMenu()
end

-- =========================================================
-- ВВОД
-- =========================================================
local lastPress = 0

hook.Add("PlayerButtonDown", "BookDota_QuickChat_Open", function(ply, button)
 if ply ~= LocalPlayer() then return end
    if button ~= GetQuickChatKey() then return end
    
    print("[QuickChat] ButtonDown detected, button =", button, "QUICKCHAT_KEY =", QUICKCHAT_KEY)

    if vgui.CursorVisible() and IsValid(vgui.GetKeyboardFocus()) then return end
    if CurTime() < lastPress + 0.2 then return end
    lastPress = CurTime()

    OpenMenu()
end)

hook.Add("PlayerButtonUp", "BookDota_QuickChat_Release", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if button == GetQuickChatKey() and isMenuOpen then
        if hoveredOption then
            SendQuickChat(hoveredOption)
        else
            CloseMenu()
        end
    end
end)

-- Блокируем движение
hook.Add("CreateMove", "BookDota_QuickChat_BlockMove", function(cmd)
    if not isMenuOpen then return end
    cmd:ClearMovement()
    cmd:RemoveKey(IN_ATTACK)
    cmd:RemoveKey(IN_ATTACK2)
end)

-- =========================================================
-- ОТРИСОВКА
-- =========================================================
local function DrawWedge(cx, cy, r1, r2, a1, a2, col)
    local segs = 8
    local step = (a2 - a1) / segs
    surface.SetDrawColor(col)
    local points = {}
    for i = 0, segs do
        local a = math.rad(a1 + i * step)
        table.insert(points, { x = cx + math.cos(a) * r2, y = cy + math.sin(a) * r2 })
    end
    for i = segs, 0, -1 do
        local a = math.rad(a1 + i * step)
        table.insert(points, { x = cx + math.cos(a) * r1, y = cy + math.sin(a) * r1 })
    end
    draw.NoTexture()
    surface.DrawPoly(points)
end

hook.Add("HUDPaint", "BookDota_QuickChat_Paint", function()
    if not isMenuOpen then return end

    local mx, my = gui.MousePos()
    local dx = mx - menuCenter.x
    local dy = my - menuCenter.y
    local dist = math.sqrt(dx*dx + dy*dy)

    -- DEBUG: выводим позицию мыши
    draw.SimpleText(string.format("Mouse: %d, %d | Dist: %d", mx, my, dist), "DermaDefault", 10, 10, color_white)

    hoveredOption = nil
    if dist > INNER_RADIUS then
        local angle = math.deg(math.atan2(dy, dx)) + 90
        if angle < 0 then angle = angle + 360 end
        local sliceAngle = 360 / #OPTIONS
        local index = math.floor(angle / sliceAngle) + 1
        if index > #OPTIONS then index = 1 end
        hoveredOption = OPTIONS[index]
    end

    draw.RoundedBox(0, 0, 0, ScrW(), ScrH(), Color(0, 0, 0, 150))

    local sliceAngle = 360 / #OPTIONS
    for i, opt in ipairs(OPTIONS) do
        local a1 = (i - 1) * sliceAngle - 90 - (sliceAngle / 2)
        local a2 = a1 + sliceAngle
        local isHovered = (hoveredOption == opt)
        local baseCol = opt.color
        local col = isHovered 
            and Color(baseCol.r, baseCol.g, baseCol.b, 200) 
            or Color(baseCol.r, baseCol.g, baseCol.b, 50)
        DrawWedge(menuCenter.x, menuCenter.y, INNER_RADIUS, RADIUS, a1, a2, col)

        local midAngle = a1 + (sliceAngle / 2)
        local rad = math.rad(midAngle)
        local tx = menuCenter.x + math.cos(rad) * (RADIUS - 30)
        local ty = menuCenter.y + math.sin(rad) * (RADIUS - 30)
        draw.SimpleTextOutlined(opt.text, "DermaLarge", tx, ty, 
            isHovered and color_white or Color(200, 200, 200), 
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 255))
    end

    draw.RoundedBox(RADIUS, menuCenter.x - INNER_RADIUS, menuCenter.y - INNER_RADIUS, INNER_RADIUS * 2, INNER_RADIUS * 2, Color(20, 20, 25, 240))
    
    if not hoveredOption then
        draw.SimpleText("Select...", "DermaLarge", menuCenter.x, menuCenter.y, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText(hoveredOption.text, "DermaLarge", menuCenter.x, menuCenter.y, hoveredOption.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end)

-- =========================================================
-- ЦВЕТНОЙ ЧАТ (приём с сервера)
-- =========================================================
net.Receive("BookDota_QuickChat_Message", function()
    local nick = net.ReadString()
    local team = net.ReadUInt(8)
    local tr = net.ReadUInt(8)
    local tg = net.ReadUInt(8)
    local tb = net.ReadUInt(8)
    local text = net.ReadString()
    local r = net.ReadUInt(8)
    local g = net.ReadUInt(8)
    local b = net.ReadUInt(8)

    local teamName = (team == 2) and "[DIRE] " or "[RADIANT] "

    chat.AddText(
        Color(tr, tg, tb), teamName,
        Color(255, 255, 255), nick .. ": ",
        Color(r, g, b), text
    )
end)