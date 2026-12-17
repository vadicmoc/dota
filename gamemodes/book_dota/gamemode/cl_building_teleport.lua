BOOK_DOTA = BOOK_DOTA or {}

local frame = nil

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
    teamRed     = Color(200, 40, 40),
    teamGreen   = Color(60, 200, 80),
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

local function GetBuildingLabel(class)
    if class == "thaum_tower" then return "Tower" end
    if class == "thaum_fountain" then return "Ancient" end
    if class == "thaum_avanpost" then return "Outpost" end
    return class
end

local function GetBuildingIcon(class)
    if class == "thaum_tower" then return "icon16/bricks.png" end
    if class == "thaum_fountain" then return "icon16/heart.png" end
    if class == "thaum_avanpost" then return "icon16/flag_red.png" end
    return "icon16/building.png"
end

-- =========================================================
-- ПРИЁМ СПИСКА
-- =========================================================
net.Receive("BookDota_BuildingTP_OpenMenu", function()
    local rows = net.ReadTable()
    if not rows then rows = {} end

    if IsValid(frame) then frame:Remove() end

    local f = vgui.Create("DFrame")
    frame = f
    f:SetSize(math.min(560, ScrW() * 0.6), math.min(640, ScrH() * 0.85))
    f:Center()
    f:SetTitle("")
    f:ShowCloseButton(false)
    f:MakePopup()

    f.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        draw.SimpleTextOutlined(
            "BUILDING INTERFACE",
            "Equip_Title",
            w / 2, 12,
            THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )

        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 46, w - 40, 1)
    end

    local close = vgui.Create("DButton", f)
    close:SetSize(30, 30)
    close:SetPos(f:GetWide() - 38, 8)
    close:SetText("")
    close.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(140, 50, 50, 240) or Color(60, 30, 35, 230))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("X", "DermaDefaultBold", w / 2, h / 2, THEME.value,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = function() f:Remove(); frame = nil end

    -- =========================================================
    -- СПИСОК ПОСТРОЕК
    -- =========================================================
    local scroll = vgui.Create("DScrollPanel", f)
    scroll:SetPos(15, 62)
    scroll:SetSize(f:GetWide() - 30, f:GetTall() - 78)
    scroll.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end
    scroll:DockPadding(10, 10, 10, 10)

    if #rows == 0 then
        local lbl = vgui.Create("DLabel", scroll)
        lbl:Dock(TOP)
        lbl:SetTall(32)
        lbl:SetText("No other friendly buildings to teleport to.")
        lbl:SetFont("Equip_Item")
        lbl:SetTextColor(THEME.dim)
        return
    end

    for _, row in ipairs(rows) do
        local btn = vgui.Create("DButton", scroll)
        btn:Dock(TOP)
        btn:DockMargin(0, 0, 0, 6)
        btn:SetTall(56)
        btn:SetText("")

        btn.Paint = function(self, w, h)
            local bg = self:IsHovered() and THEME.rowHover or THEME.panelAlt
            draw.RoundedBox(3, 0, 0, w, h, bg)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)

            -- Угл. полоски как у слотов/категорий
            if self:IsHovered() then
                surface.SetDrawColor(THEME.cornerTop)
                surface.DrawRect(2, 2, w - 4, 1)
                surface.SetDrawColor(THEME.cornerBot)
                surface.DrawRect(2, h - 3, w - 4, 1)
            end

            -- Иконка
            local iconMat = Material(GetBuildingIcon(row.class))
            if iconMat and not iconMat:IsError() then
                draw.RoundedBox(3, 6, 11, 34, 34, Color(10, 12, 14, 220))
                surface.SetDrawColor(THEME.frameOuter)
                surface.DrawOutlinedRect(6, 11, 34, 34, 1)
                surface.SetMaterial(iconMat)
                surface.SetDrawColor(255, 255, 255, 255)
                surface.DrawTexturedRect(10, 15, 26, 26)
            end

            -- Название
            local mainLabel = row.label or GetBuildingLabel(row.class)
            draw.SimpleText(mainLabel, "Equip_Item", 50, 8, THEME.value,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            -- Координаты
            draw.SimpleText(
                string.format("Pos: %.0f %.0f %.0f", row.pos[1], row.pos[2], row.pos[3]),
                "Equip_Small",
                50, 32,
                THEME.dim,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP
            )

            -- Класс в правом углу
            draw.SimpleText(row.class or "?", "Equip_Small",
                w - 10, h / 2,
                THEME.dim,
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        btn.DoClick = function()
            net.Start("BookDota_BuildingTP_Request")
                net.WriteUInt(row.idx, 16)
            net.SendToServer()

            surface.PlaySound("dota/Ui_buttonclick.ogg")
            f:Remove()
            frame = nil
        end
    end
end)

-- =========================================================
-- Прочие сообщения (не тронуты)
-- =========================================================
net.Receive("BookDota_FountainArmorInfo", function()
    local text  = net.ReadString()
    local color = net.ReadColor()
    if text and text ~= "" then
        chat.AddText(color or Color(220, 220, 220), text)
    end
end)

hook.Add("InitPostEntity", "BookDota_BuildingTP_Cleanup", function()
    if IsValid(frame) then frame:Remove() end
    frame = nil
end)