BOOK_DOTA = BOOK_DOTA or {}

local merchantFrame
local merchantData = {}

local THEME = {
    shadow = Color(0, 0, 0, 190),
    outer = Color(45, 50, 55, 255),
    inner = Color(12, 14, 16, 248),
    edge = Color(105, 115, 125, 220),
    text = Color(235, 235, 235),
    title = Color(255, 220, 120),
    dim = Color(150, 155, 165),
    gold = Color(255, 220, 120),
    panel = Color(20, 24, 28, 245),
    panelHover = Color(38, 44, 48, 250),
    green = Color(100, 200, 115),
    red = Color(215, 90, 90),
}

local GEM_COLORS = {
    red = Color(235, 65, 65),
    blue = Color(75, 145, 255),
    green = Color(75, 205, 105),
    yellow = Color(245, 205, 65),
}

local RARITY_COLORS = {
    common = Color(170, 170, 170),
    uncommon = Color(105, 190, 125),
    rare = Color(70, 145, 255),
    epic = Color(190, 80, 255),
    legendary = Color(255, 190, 65),
}

local RARITY_NAMES = {
    common = "COMMON",
    uncommon = "UNCOMMON",
    rare = "RARE",
    epic = "EPIC",
    legendary = "LEGENDARY",
}

local COLOR_NAMES = {
    red = "RUBY",
    blue = "SAPPHIRE",
    green = "EMERALD",
    yellow = "TOPAZ",
}

local STAT_VALUES = {
    red = { common = 2, uncommon = 3, rare = 5, epic = 10, legendary = 20 },
    blue = { common = 5, uncommon = 8, rare = 12, epic = 25, legendary = 50 },
    green = { common = 10, uncommon = 15, rare = 25, epic = 50, legendary = 100 },
    yellow = { common = 2, uncommon = 3, rare = 5, epic = 10, legendary = 20 },
}

local STAT_NAMES = {
    red = "Damage",
    blue = "Armor",
    green = "Max HP",
    yellow = "Move speed",
}

surface.CreateFont("GemMerchant_Title", {
    font = "Segoe UI",
    size = 25,
    weight = 900,
    antialias = true,
})

surface.CreateFont("GemMerchant_Head", {
    font = "Segoe UI",
    size = 17,
    weight = 800,
    antialias = true,
})

surface.CreateFont("GemMerchant_Item", {
    font = "Segoe UI",
    size = 15,
    weight = 800,
    antialias = true,
})

surface.CreateFont("GemMerchant_Small", {
    font = "Segoe UI",
    size = 13,
    weight = 500,
    antialias = true,
})

surface.CreateFont("GemMerchant_Gold", {
    font = "Segoe UI",
    size = 18,
    weight = 900,
    antialias = true,
})

local function DrawFrame(x, y, w, h)
    draw.RoundedBox(3, x - 4, y - 4, w + 8, h + 8, THEME.shadow)
    draw.RoundedBox(2, x - 1, y - 1, w + 2, h + 2, THEME.outer)
    draw.RoundedBox(1, x + 2, y + 2, w - 4, h - 4, THEME.inner)
    surface.SetDrawColor(THEME.edge)
    surface.DrawRect(x, y, w, 1)
    surface.SetDrawColor(Color(30, 35, 40))
    surface.DrawRect(x, y + h - 1, w, 1)
end

local function FormatTime(seconds)
    seconds = math.max(0, math.ceil(tonumber(seconds) or 0))
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function CloseMerchant()
    if IsValid(merchantFrame) then merchantFrame:Remove() end
    merchantFrame = nil
    net.Start("LOTB_GemMerchant_Close")
    net.SendToServer()
end

local function BuildItems()
    if not IsValid(merchantFrame) then return end

    local list = merchantFrame.ItemList
    if not IsValid(list) then return end
    list:Clear()

    local shown = 0
    for i = 1, 9 do
        local gem = merchantData.stock and merchantData.stock[i]
        local col = (i - 1) % 3
        local row = math.floor((i - 1) / 3)

        local card = vgui.Create("DButton", list)
        card:SetPos(14 + col * 226, 10 + row * 145)
        card:SetSize(214, 132)
        card:SetText("")
        card:SetEnabled(gem ~= nil and (merchantData.gold or 0) >= (gem and gem.price or 0))

        card.Paint = function(self, w, h)
            local rarityColor = gem and (RARITY_COLORS[gem.rarity] or THEME.dim) or THEME.dim
            draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and THEME.panelHover or THEME.panel)
            surface.SetDrawColor(rarityColor)
            surface.DrawOutlinedRect(0, 0, w, h, 1)

            if not gem then
                draw.SimpleText("SOLD", "GemMerchant_Head", w / 2, 42, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText("Already purchased", "GemMerchant_Small", w / 2, 67, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                return
            end

            draw.RoundedBox(4, 13, 14, 30, 30, GEM_COLORS[gem.color] or color_white)
            surface.SetDrawColor(Color(0, 0, 0, 180))
            surface.DrawOutlinedRect(13, 14, 30, 30, 1)

            draw.SimpleText(RARITY_NAMES[gem.rarity] or "GEM", "GemMerchant_Small", 53, 14, rarityColor)
            draw.SimpleText(COLOR_NAMES[gem.color] or "GEM", "GemMerchant_Item", 53, 29, THEME.text)
            draw.SimpleText((STAT_NAMES[gem.color] or "Stat") .. "  +" .. tostring((STAT_VALUES[gem.color] or {})[gem.rarity] or "?"), "GemMerchant_Small", 13, 56, THEME.dim)

            local affordable = (merchantData.gold or 0) >= (gem.price or 0)
            draw.SimpleText(tostring(gem.price) .. " G", "GemMerchant_Gold", 13, 88, affordable and THEME.gold or THEME.red)
            draw.RoundedBox(2, w - 88, 88, 74, 28, affordable and Color(55, 95, 60) or Color(65, 45, 45))
            draw.SimpleText(affordable and "BUY" or "NO GOLD", "GemMerchant_Small", w - 51, 102, THEME.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        if gem then
            shown = shown + 1
            card.DoClick = function()
                surface.PlaySound("dota/Ui_buttonclick.ogg")
                net.Start("LOTB_GemMerchant_Buy")
                    net.WriteUInt(i, 4)
                net.SendToServer()
            end
        end
    end

    if IsValid(merchantFrame.StatusLabel) then
        if shown == 0 then
            merchantFrame.StatusLabel:SetText("THE ENTIRE ASSORTMENT HAS BEEN SOLD")
            merchantFrame.StatusLabel:SetTextColor(THEME.red)
        else
            merchantFrame.StatusLabel:SetText(merchantData.message or "Choose a gem to purchase. The stock is shared by all players.")
            merchantFrame.StatusLabel:SetTextColor(THEME.dim)
        end
    end
end

local function UpdateFrame()
    if not IsValid(merchantFrame) then return end

    if IsValid(merchantFrame.GoldLabel) then
        merchantFrame.GoldLabel:SetText("GOLD: " .. tostring(merchantData.gold or 0))
    end

    if IsValid(merchantFrame.TimerLabel) then
        merchantFrame.TimerLabel:SetText(
            "MERCHANT MOVES IN " .. FormatTime(merchantData.merchantRemaining)
            .. "     |     STOCK REFRESH IN " .. FormatTime(merchantData.stockRemaining)
        )
    end

    BuildItems()
end

local function OpenMerchant(data)
    merchantData = data or {}

    if IsValid(merchantFrame) then merchantFrame:Remove() end

    local frame = vgui.Create("DFrame")
    merchantFrame = frame
    frame:SetSize(720, 640)
    frame:Center()
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:MakePopup()
    frame:SetKeyboardInputEnabled(true)
    frame:SetMouseInputEnabled(true)

    frame.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(8, 10, 12, 248))
        DrawFrame(3, 3, w - 6, h - 6)
        draw.SimpleTextOutlined("GEM MERCHANT", "GemMerchant_Title", w / 2, 13, THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0, 0, 0, 255))
        surface.SetDrawColor(THEME.edge)
        surface.DrawRect(18, 49, w - 36, 1)
    end

    frame.OnKeyCodePressed = function(_, key)
        if key == KEY_ESCAPE then
            CloseMerchant()
            return true
        end
    end

    frame.OnRemove = function()
        if merchantFrame == frame then
            merchantFrame = nil
            net.Start("LOTB_GemMerchant_Close")
            net.SendToServer()
        end
    end

    local close = vgui.Create("DButton", frame)
    close:SetPos(678, 8)
    close:SetSize(28, 28)
    close:SetText("")
    close.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(145, 55, 55) or Color(65, 35, 38))
        draw.SimpleText("X", "GemMerchant_Head", w / 2, h / 2, THEME.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = CloseMerchant

    local gold = vgui.Create("DLabel", frame)
    frame.GoldLabel = gold
    gold:SetPos(22, 58)
    gold:SetSize(220, 28)
    gold:SetFont("GemMerchant_Gold")
    gold:SetTextColor(THEME.gold)

    local timerLabel = vgui.Create("DLabel", frame)
    frame.TimerLabel = timerLabel
    timerLabel:SetPos(245, 60)
    timerLabel:SetSize(450, 24)
    timerLabel:SetFont("GemMerchant_Small")
    timerLabel:SetTextColor(THEME.dim)
    timerLabel:SetContentAlignment(6)

    local list = vgui.Create("DPanel", frame)
    frame.ItemList = list
    list:SetPos(12, 94)
    list:SetSize(696, 425)
    list.Paint = function() end

    local status = vgui.Create("DLabel", frame)
    frame.StatusLabel = status
    status:SetPos(20, 528)
    status:SetSize(680, 24)
    status:SetFont("GemMerchant_Small")
    status:SetContentAlignment(5)

    local footer = vgui.Create("DLabel", frame)
    footer:SetPos(20, 562)
    footer:SetSize(680, 48)
    footer:SetFont("GemMerchant_Small")
    footer:SetTextColor(THEME.dim)
    footer:SetWrap(true)
    footer:SetText("The assortment is identical for everyone. Purchased gems disappear from the shared stock. Prices: Common 25 | Uncommon 50 | Rare 100 | Epic 200 | Legendary 400 gold.")

    UpdateFrame()

    timer.Create("LOTB_GemMerchant_ClientTimer", 1, 0, function()
        if not IsValid(frame) then
            timer.Remove("LOTB_GemMerchant_ClientTimer")
            return
        end
        merchantData.merchantRemaining = math.max(0, (merchantData.merchantRemaining or 0) - 1)
        merchantData.stockRemaining = math.max(0, (merchantData.stockRemaining or 0) - 1)
        if IsValid(frame.TimerLabel) then
            frame.TimerLabel:SetText(
                "MERCHANT MOVES IN " .. FormatTime(merchantData.merchantRemaining)
                .. "     |     STOCK REFRESH IN " .. FormatTime(merchantData.stockRemaining)
            )
        end
    end)
end

net.Receive("LOTB_GemMerchant_Open", function()
    OpenMerchant(net.ReadTable() or {})
end)

net.Receive("LOTB_GemMerchant_Update", function()
    merchantData = net.ReadTable() or {}
    if IsValid(merchantFrame) then
        UpdateFrame()
    end
end)

hook.Add("ShutDown", "LOTB_GemMerchant_ClientCleanup", function()
    timer.Remove("LOTB_GemMerchant_ClientTimer")
    if IsValid(merchantFrame) then merchantFrame:Remove() end
end)
