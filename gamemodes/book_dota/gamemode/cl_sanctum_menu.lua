BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ШРИФТЫ (в стиле меню конца раунда)
-- =========================================================
surface.CreateFont("Sanctum_Title", { font = "Segoe UI", size = 26, weight = 900, antialias = true })
surface.CreateFont("Sanctum_Head",  { font = "Segoe UI", size = 18, weight = 800, antialias = true })
surface.CreateFont("Sanctum_Body",  { font = "Segoe UI", size = 15, weight = 600, antialias = true })
surface.CreateFont("Sanctum_Value", { font = "Segoe UI", size = 20, weight = 900, antialias = true })

-- =========================================================
-- ТЕМА (идентична cl_round_summary.lua)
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
    btnIdle     = Color(40, 60, 45, 240),
    btnHover    = Color(60, 100, 60, 240),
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
-- СОСТОЯНИЕ
-- =========================================================
local sanctumFrame = nil
local currentSanctum = nil
local _nextSanctumToggle = 0

local function CloseSanctumMenu()
    if IsValid(sanctumFrame) then
        sanctumFrame:Remove()
    end
    sanctumFrame = nil
    currentSanctum = nil
end

-- =========================================================
-- ОКНО
-- =========================================================
net.Receive("BookDota_Sanctum_Update", function()
    local ent = net.ReadEntity()
    if not IsValid(ent) then return end

    if CurTime() < _nextSanctumToggle then return end
    _nextSanctumToggle = CurTime() + 0.2

    CloseSanctumMenu()
    currentSanctum = ent

    local f = vgui.Create("DFrame")
    sanctumFrame = f

    f:SetSize(680, 420)
    f:Center()
    f:SetTitle("")
    f:ShowCloseButton(false)
    f:MakePopup()

    f.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        draw.SimpleTextOutlined(
            "SANCTUM OF FORTUNE",
            "Sanctum_Title",
            w / 2, 14,
            THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )

        draw.SimpleTextOutlined(
            "Offer a donation of 100 gold to receive a blessing.",
            "Sanctum_Body",
            w / 2, 48,
            THEME.dim,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )

        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 75, w - 40, 1)
    end

    f.OnRemove = function()
        if sanctumFrame == f then
            sanctumFrame = nil
            currentSanctum = nil
        end
    end

    f.OnKeyCodePressed = function(self, key)
        if key == KEY_ESCAPE then
            CloseSanctumMenu()
            return true
        end
    end

    -- Кнопка закрытия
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
    close.DoClick = function()
        surface.PlaySound("ui/buttonclickrelease.wav")
        CloseSanctumMenu()
    end

    -- Панель контента (внутри рамки)
    local content = vgui.Create("DPanel", f)
    content:SetPos(20, 90)
    content:SetSize(f:GetWide() - 40, f:GetTall() - 110)
    content.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end

    -- =========================================================
    -- КАРТОЧКИ ВЫБОРА
    -- =========================================================
    local function CreateOption(x, y, w, h, title, desc, color, choiceId)
        local btn = vgui.Create("DButton", content)
        btn:SetPos(x, y)
        btn:SetSize(w, h)
        btn:SetText("")
        
        btn.Paint = function(self, sw, sh)
            local bg = self:IsHovered() and THEME.rowHover or THEME.panelAlt
            draw.RoundedBox(3, 0, 0, sw, sh, bg)
            
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, sw, sh, 1)
            surface.SetDrawColor(THEME.cornerTop)
            surface.DrawRect(2, 2, sw - 4, 1)
            surface.SetDrawColor(THEME.cornerBot)
            surface.DrawRect(2, sh - 3, sw - 4, 1)
            
            -- Цветная полоска сверху (индикатор)
            surface.SetDrawColor(color)
            surface.DrawRect(2, 2, sw - 4, 3)

            -- Иконка (цветной квадрат)
            draw.RoundedBox(4, sw/2 - 25, 20, 50, 50, color)

            -- Заголовок
            draw.SimpleText(title, "Sanctum_Head",
                sw / 2, 80,
                color,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

            -- Описание
            draw.DrawText(desc, "Sanctum_Body",
                sw / 2, 108,
                THEME.dim,
                TEXT_ALIGN_CENTER)
                
            -- Стоимость
            draw.SimpleText("100 GOLD", "Sanctum_Value",
                sw / 2, sh - 20,
                THEME.gold,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        btn.DoClick = function()
            if not IsValid(currentSanctum) then return end
            net.Start("BookDota_Sanctum_Buy")
                net.WriteEntity(currentSanctum)
                net.WriteUInt(choiceId, 8)
            net.SendToServer()
            surface.PlaySound("dota/Ui_buttonclick.ogg")
            CloseSanctumMenu()
        end
    end

    -- Рассчитываем размеры карточек
    local cardW = (content:GetWide() - 40) / 3
    local cardH = content:GetTall() - 20

    CreateOption(10, 10, cardW, cardH, 
        "Vampirism", 
        "Gain 25% Lifesteal from all damage dealt.\n\nDuration: 90 seconds.", 
        Color(255, 60, 60), 1)

    CreateOption(20 + cardW, 10, cardW, cardH, 
        "Divine Shield", 
        "Gain a shield equal to your max HP.\n\nDuration: 60 seconds.", 
        Color(100, 200, 255), 2)

    CreateOption(30 + cardW * 2, 10, cardW, cardH, 
        "Investment", 
        "Invest your gold for future returns.\n\nReturn: 200 gold.\nTime: 120 seconds.", 
        Color(255, 200, 0), 3)
end)

-- =========================================================
-- Хук: закрытие меню при нажатии E
-- =========================================================
hook.Add("PlayerButtonDown", "BookDota_CloseSanctumMenu", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if not IsValid(sanctumFrame) then return end

    if button == KEY_E then
        CloseSanctumMenu()
    end
end)