-- =========================================================
-- LOTB GEM / SOCKET MENU
-- Key: I. Separate from the Q equipment inventory.
-- =========================================================
LOTB_GEMS = LOTB_GEMS or {}

local GemData = { gems = {}, items = {} }
local GemFrame
local SelectedItem
local SelectedSocket = 1

local COLORS = {
    red = Color(235, 65, 65),
    blue = Color(75, 145, 255),
    green = Color(75, 205, 105),
    yellow = Color(245, 205, 65),
}
local RARITIES = {
    common = { name = "Common", color = Color(175, 175, 175) },
    rare = { name = "Rare", color = Color(75, 145, 255) },
    epic = { name = "Epic", color = Color(195, 90, 255) },
}
local STAT_NAMES = {
    red = "Damage",
    blue = "Armor",
    green = "Maximum HP",
    yellow = "Movement speed",
}

local function GemValue(gem)
    local values = {
        red = { common = 2, rare = 5, epic = 10 },
        blue = { common = 5, rare = 12, epic = 25 },
        green = { common = 10, rare = 25, epic = 50 },
        yellow = { common = 2, rare = 5, epic = 10 },
    }
    return values[gem.color] and values[gem.color][gem.rarity] or 0
end

local function PrettyName(record)
    return record.name or record.class or "Unknown item"
end

local function RequestSync()
    net.Start("LOTB_Gems_RequestSync")
    net.SendToServer()
end

local function InsertGem(itemID, socket, gemID)
    net.Start("LOTB_Gems_Insert")
        net.WriteString(itemID)
        net.WriteUInt(socket, 8)
        net.WriteString(gemID)
    net.SendToServer()
end

local function MakeLabel(parent, text, x, y, w, h, font, color)
    local lbl = vgui.Create("DLabel", parent)
    lbl:SetPos(x, y)
    lbl:SetSize(w, h)
    lbl:SetText(text)
    lbl:SetFont(font or "DermaDefault")
    lbl:SetTextColor(color or Color(225, 225, 230))
    lbl:SetContentAlignment(4)
    return lbl
end

local function OpenGemMenu(skipRequest)
    if IsValid(GemFrame) then
        GemFrame:Remove()
        GemFrame = nil
        return
    end
    if IsValid(_G.BookDotaShopFrame) or IsValid(_G._BookDotaInfoFrame) then return end

    local frame = vgui.Create("DFrame")
    GemFrame = frame
    frame:SetSize(math.min(ScrW() - 80, 1040), math.min(ScrH() - 80, 700))
    frame:Center()
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:SetDraggable(true)
    frame:MakePopup()
    frame.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(17, 19, 27, 250))
        draw.RoundedBoxEx(6, 0, 0, w, 52, Color(31, 35, 48, 255), true, true, false, false)
        surface.SetDrawColor(95, 105, 135, 220)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("GEM SOCKETS", "DermaLarge", 22, 26, Color(230, 225, 245), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Insert a gem to replace the current one. Replaced gems are destroyed.", "DermaDefault", 235, 28, Color(155, 160, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local close = vgui.Create("DButton", frame)
    close:SetText("X")
    close:SetFont("DermaDefaultBold")
    close:SetTextColor(Color(245, 225, 225))
    close:SetSize(34, 30)
    close:SetPos(frame:GetWide() - 44, 11)
    close.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(145, 55, 65) or Color(75, 42, 50))
    end
    close.DoClick = function() frame:Close() end

    local left = vgui.Create("DPanel", frame)
    left:SetPos(16, 66)
    left:SetSize(330, frame:GetTall() - 84)
    left.Paint = function(self, w, h)
        draw.RoundedBox(5, 0, 0, w, h, Color(25, 28, 38, 255))
        draw.SimpleText("INVENTORY", "DermaDefaultBold", 14, 14, Color(190, 195, 215))
    end

    local itemList = vgui.Create("DScrollPanel", left)
    itemList:SetPos(8, 40)
    itemList:SetSize(left:GetWide() - 16, left:GetTall() - 48)

    local right = vgui.Create("DPanel", frame)
    right:SetPos(360, 66)
    right:SetSize(frame:GetWide() - 376, frame:GetTall() - 84)
    right.Paint = function(self, w, h)
        draw.RoundedBox(5, 0, 0, w, h, Color(25, 28, 38, 255))
    end

    local function RefreshRight()
        right:Clear()
        if not SelectedItem then
            MakeLabel(right, "Select an item from the inventory.", 20, 20, right:GetWide() - 40, 30, "DermaDefaultBold", Color(180, 185, 205))
            return
        end

        local record
        for _, item in ipairs(GemData.items or {}) do
            if item.id == SelectedItem then record = item break end
        end
        if not record then
            MakeLabel(right, "This item is no longer available.", 20, 20, right:GetWide() - 40, 30)
            return
        end

        MakeLabel(right, PrettyName(record), 20, 16, right:GetWide() - 40, 30, "DermaLarge", Color(235, 230, 245))
        MakeLabel(right, record.kind == "weapon" and "Weapon · active while carried in inventory" or (record.location == "equipped" and "Equipped item · bonuses currently active" or "Inventory item · bonuses inactive"), 22, 50, right:GetWide() - 44, 22, "DermaDefault", Color(155, 165, 185))
        MakeLabel(right, "Sockets: " .. tostring(record.sockets or 0), 22, 82, 200, 22, "DermaDefaultBold", Color(210, 210, 225))

        local total = { red = 0, blue = 0, green = 0, yellow = 0 }
        for _, gem in pairs(record.gems or {}) do
            if total[gem.color] then total[gem.color] = total[gem.color] + GemValue(gem) end
        end
        local bonusText = string.format("Gem bonuses: Damage +%d   Armor +%d   Max HP +%d   Speed +%d%%",
            total.red, total.blue, total.green, total.yellow)
        MakeLabel(right, bonusText, 22, 108, right:GetWide() - 44, 24, "DermaDefault", Color(175, 205, 175))

        MakeLabel(right, "SOCKETS", 22, 150, 200, 22, "DermaDefaultBold", Color(190, 195, 215))
        local socketY = 178
        for i = 1, (record.sockets or 0) do
            local gem = record.gems and record.gems[i]
            local socket = vgui.Create("DButton", right)
            socket:SetPos(22, socketY)
            socket:SetSize(right:GetWide() - 44, 42)
            socket:SetText("")
            socket.Paint = function(self, w, h)
                local active = SelectedSocket == i
                draw.RoundedBox(4, 0, 0, w, h, active and Color(56, 61, 82) or Color(36, 40, 53))
                surface.SetDrawColor(active and Color(130, 145, 195) or Color(75, 80, 100))
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                if gem then
                    draw.RoundedBox(3, 10, 9, 22, 22, COLORS[gem.color] or color_white)
                    draw.SimpleText("Socket " .. i .. "  ·  " .. (gem.name or "Gem"), "DermaDefaultBold", 44, 13, Color(230, 230, 240))
                    draw.SimpleText((STAT_NAMES[gem.color] or "Stat") .. " +" .. GemValue(gem) .. "  ·  " .. ((RARITIES[gem.rarity] or {}).name or "Common"), "DermaDefault", 44, 28, (RARITIES[gem.rarity] or {}).color or color_white)
                else
                    draw.SimpleText("Socket " .. i .. "  ·  Empty", "DermaDefaultBold", 14, 21, Color(160, 165, 185), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
            end
            socket.DoClick = function()
                SelectedSocket = i
                RefreshRight()
            end
            socketY = socketY + 48
        end

        MakeLabel(right, "AVAILABLE GEMS  ·  click one to insert into selected socket", 22, socketY + 10, right:GetWide() - 44, 24, "DermaDefaultBold", Color(190, 195, 215))
        local gemsPanel = vgui.Create("DScrollPanel", right)
        gemsPanel:SetPos(22, socketY + 38)
        gemsPanel:SetSize(right:GetWide() - 44, right:GetTall() - socketY - 52)

        for _, gem in ipairs(GemData.gems or {}) do
            local button = vgui.Create("DButton", gemsPanel)
            button:Dock(TOP)
            button:DockMargin(0, 0, 0, 5)
            button:SetTall(42)
            button:SetText("")
            button.Paint = function(self, w, h)
                draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(54, 59, 76) or Color(36, 40, 53))
                draw.RoundedBox(3, 9, 9, 22, 22, COLORS[gem.color] or color_white)
                draw.SimpleText(gem.name or "Gem", "DermaDefaultBold", 42, 12, Color(230, 230, 240))
                draw.SimpleText((STAT_NAMES[gem.color] or "Stat") .. " +" .. GemValue(gem), "DermaDefault", 42, 27, (RARITIES[gem.rarity] or {}).color or color_white)
            end
            button.DoClick = function()
                if not SelectedSocket or SelectedSocket < 1 or SelectedSocket > (record.sockets or 0) then
                    chat.AddText(Color(240, 190, 90), "[Gems] Select a socket first.")
                    return
                end
                InsertGem(record.id, SelectedSocket, gem.id)
            end
        end
        if table.IsEmpty(GemData.gems or {}) then
            MakeLabel(gemsPanel, "No gems available.", 4, 4, 250, 22)
        end
    end

    local records = GemData.items or {}
    table.sort(records, function(a, b)
        if a.kind ~= b.kind then return a.kind == "equipment" end
        return PrettyName(a) < PrettyName(b)
    end)

    for _, record in ipairs(records) do
        local btn = vgui.Create("DButton", itemList)
        btn:Dock(TOP)
        btn:DockMargin(0, 0, 0, 5)
        btn:SetTall(48)
        btn:SetText("")
        btn.Paint = function(self, w, h)
            local active = SelectedItem == record.id
            draw.RoundedBox(4, 0, 0, w, h, active and Color(65, 68, 91) or (self:IsHovered() and Color(48, 52, 68) or Color(34, 37, 49)))
            draw.SimpleText(PrettyName(record), "DermaDefaultBold", 10, 9, Color(230, 230, 240))
            local location = record.kind == "weapon" and "Weapon" or (record.location == "equipped" and "Equipped" or "Inventory")
            draw.SimpleText(location .. "  ·  " .. tostring(record.sockets or 0) .. " sockets", "DermaDefault", 10, 28, Color(155, 165, 185))
        end
        btn.DoClick = function()
            SelectedItem = record.id
            SelectedSocket = 1
            RefreshRight()
        end
    end

    if #records == 0 then
        MakeLabel(itemList, "No eligible items found.", 8, 8, 260, 24)
    end

    RefreshRight()
    if not skipRequest then RequestSync() end
end

net.Receive("LOTB_Gems_Sync", function()
    local data = net.ReadTable() or {}
    GemData.gems = data.gems or {}
    GemData.items = data.items or {}
    if IsValid(GemFrame) then
        local oldSelection = SelectedItem
        GemFrame:Remove()
        GemFrame = nil
        SelectedItem = oldSelection
        OpenGemMenu(true)
    end
end)

hook.Add("PlayerButtonDown", "LOTB_Gems_OpenMenu", function(ply, key)
    if ply ~= LocalPlayer() or key ~= KEY_I then return end
    if vgui.GetKeyboardFocus() and vgui.CursorVisible() then return end
    if CurTime() < (LOTB_GEMS.NextToggle or 0) then return end
    LOTB_GEMS.NextToggle = CurTime() + 0.25
    OpenGemMenu()
end)

concommand.Add("lotb_gems", OpenGemMenu)

hook.Add("ShutDown", "LOTB_Gems_Cleanup", function()
    if IsValid(GemFrame) then GemFrame:Remove() end
end)
