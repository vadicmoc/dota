BOOK_DOTA = BOOK_DOTA or {}

local shopFrame = nil
_G.BookDotaShopFrame = nil
local LAST_CATEGORY = nil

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
    gold        = Color(255, 220, 120, 255),
    panel       = Color(18, 22, 26, 240),
    panelAlt    = Color(28, 32, 38, 240),
    catSel      = Color(70, 90, 110, 245),
    catHover    = Color(45, 55, 70, 235),
    catIdle     = Color(22, 28, 35, 220),
    ok          = Color(100, 200, 100),
    bad         = Color(220, 100, 100),
    btn         = Color(60, 100, 60, 240),
    btnHover    = Color(80, 140, 80, 240),
    btnDeny     = Color(80, 50, 50, 240),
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

local EQUIP_SLOT_ORDER = {
    { id = "",          name = "All" },
    { id = "helmet",    name = "Helmet" },
    { id = "amulet",    name = "Amulet" },
    { id = "chest",     name = "Chest" },
    { id = "gloves",    name = "Gloves" },
    { id = "accessory", name = "Accessory" },
    { id = "boots",     name = "Boots" },
    { id = "weapon",    name = "Weapon" },
    { id = "offhand",   name = "Off-hand" },
    { id = "ring",      name = "Ring" },
}

local LAST_EQUIP_SLOT = ""

local ICON_CACHE = {}
local function GetWeaponIcon(class)
    if ICON_CACHE[class] ~= nil then return ICON_CACHE[class] or nil end
    local path = "entities/" .. class .. ".png"
    if not file.Exists("materials/" .. path, "GAME") then
        ICON_CACHE[class] = false
        return nil
    end
    local mat = Material(path, "noclamp smooth mips")
    if not mat or mat:IsError() then
        ICON_CACHE[class] = false
        return nil
    end
    ICON_CACHE[class] = mat
    return mat
end

local EQUIP_ICON_CACHE = {}
local function GetEquipmentIcon(class)
    if EQUIP_ICON_CACHE[class] ~= nil then return EQUIP_ICON_CACHE[class] or nil end
    local path = "dota/" .. class .. ".png"
    if not file.Exists("materials/" .. path, "GAME") then
        EQUIP_ICON_CACHE[class] = false
        return nil
    end
    local mat = Material(path, "noclamp smooth mips")
    if not mat or mat:IsError() then
        EQUIP_ICON_CACHE[class] = false
        return nil
    end
    EQUIP_ICON_CACHE[class] = mat
    return mat
end

function BOOK_DOTA:CloseShopClient()
    if IsValid(shopFrame) then shopFrame:Remove() end
    shopFrame = nil
    _G.BookDotaShopFrame = nil
end

net.Receive("BookDota_OpenShop", function()
    local data = net.ReadTable()
    if not data then return end

    local currentGold = math.max(0, math.floor(tonumber(data.gold) or 0))

    if IsValid(shopFrame) then shopFrame:Remove() end

    local frame = vgui.Create("DFrame")
    shopFrame = frame
    _G.BookDotaShopFrame = frame

    frame:SetSize(math.min(1000, ScrW() * 0.85), math.min(700, ScrH() * 0.85))
    frame:Center()
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:MakePopup()

    local goldRefreshTimer = "BookDota_ShopGoldRefresh_" .. tostring(frame:GetName() or "shop")
    local backpackTimer = "BookDota_ShopBackpack_" .. tostring(frame:GetName() or "shop")

    timer.Create(goldRefreshTimer, 0.5, 0, function()
        if not IsValid(frame) then
            timer.Remove(goldRefreshTimer)
            return
        end
        net.Start("Equip_RequestGold")
        net.SendToServer()
    end)

    frame.OnRemove = function()
        timer.Remove(goldRefreshTimer)
        timer.Remove(backpackTimer)
    end

    frame.OnKeyCodePressed = function(self, key)
        local shopKey = tonumber(GetConVar("bookdota_bind_shop"):GetString()) or KEY_B
        if key == shopKey then
            if CurTime() < (BOOK_DOTA._nextShopToggle or 0) then return true end
            BOOK_DOTA._nextShopToggle = CurTime() + 0.2
            BOOK_DOTA:CloseShopClient()
            return true
        end
        if key == KEY_ESCAPE then
            BOOK_DOTA:CloseShopClient()
            return true
        end
    end

    local shopName = (data.phase == "battle") and "BATTLE SHOP" or "START SHOP"

    frame.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        draw.SimpleTextOutlined(
            shopName, "Equip_Title",
            w / 2, 12,
            THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )

        if data.role and data.role ~= "" then
            draw.SimpleText(
                "ROLE: " .. string.upper(data.role),
                "Equip_Small",
                w / 2, 40,
                THEME.dim,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP
            )
        end

        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 62, w - 40, 1)
    end

    -- Кнопка закрытия
    local close = vgui.Create("DButton", frame)
    close:SetSize(30, 30)
    close:SetPos(frame:GetWide() - 38, 8)
    close:SetText("X")
    close:SetFont("DermaDefaultBold")
    close.DoClick = function()
        surface.PlaySound("dota/Ui_buttonclick.ogg")
        BOOK_DOTA:CloseShopClient()
    end
    close.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(140, 50, 50, 240) or Color(60, 30, 35, 230))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("X", "DermaDefaultBold", w / 2, h / 2, THEME.value,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    -- Золото
    local goldIcon = vgui.Create("DImage", frame)
    goldIcon:SetPos(20, 76)
    goldIcon:SetSize(24, 24)
    goldIcon:SetImage("dota/gold.png")

    local goldLabel = vgui.Create("DLabel", frame)
    goldLabel:SetPos(48, 76)
    goldLabel:SetSize(300, 24)
    goldLabel:SetText("Gold: " .. currentGold)
    goldLabel:SetFont("Equip_Label")
    goldLabel:SetTextColor(THEME.gold)
    frame._BookDotaGoldLabel = goldLabel
    frame._BookDotaCurrentGold = currentGold

    -- Рюкзак
local function GetBackpackCount(ply)
    if not IsValid(ply) then return 0 end
    local count = 0
    for _, w in ipairs(ply:GetWeapons()) do
        if IsValid(w) then
            local cls = w:GetClass()
            if cls ~= "weapon_book_throwing_kniver"
                and cls ~= "weapon_book_arcane_sword" then
                count = count + 1
            end
        end
    end
    return count
end

    local maxWeapons = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.MAX_WEAPONS) or 6

    local backpackLabel = vgui.Create("DLabel", frame)
    backpackLabel:SetPos(frame:GetWide() - 320, 76)
    backpackLabel:SetSize(300, 24)
    backpackLabel:SetFont("Equip_Label")
    backpackLabel:SetContentAlignment(6)

    local function UpdateBackpackLabel()
        if not IsValid(backpackLabel) then return end
        local count = GetBackpackCount(LocalPlayer())
        local col
        if count >= maxWeapons then
            col = THEME.bad
        elseif count >= maxWeapons - 1 then
            col = Color(255, 200, 120)
        else
            col = THEME.dim
        end
        backpackLabel:SetText("WEAPONS: " .. count .. " / " .. maxWeapons)
        backpackLabel:SetTextColor(col)
    end

    UpdateBackpackLabel()
    timer.Create(backpackTimer, 0.25, 0, function()
        if not IsValid(frame) then
            timer.Remove(backpackTimer)
            return
        end
        UpdateBackpackLabel()
    end)

    local function CanBuySub(sub)
        local phase = data.phase or "waiting"
        local subLower = string.lower(sub)
        local allowedLower = {}
        if data.allowed then
            for k, v in pairs(data.allowed) do
                if v then allowedLower[string.lower(k)] = true end
            end
        end
        if sub == "Equipment" then
            if not data.equipment or #data.equipment == 0 then return false end
            if phase == "battle" and not data.nearFountain then return false end
            return true
        end
        if sub == "Gems" then
            return data.gemShopAvailable == true
        end
        if phase == "battle" then
            if subLower == "special" then return true end
            if not allowedLower[subLower] then return false end
            if not data.nearFountain then return false end
            return true
        end
        return allowedLower[subLower] == true
    end

    local groups = {}
    local order = {}
    for _, wep in ipairs(data.weapons or {}) do
        if not CanBuySub(wep.subcategory) then continue end
        local sub = wep.subcategory
        if not groups[sub] then
            groups[sub] = {}
            order[#order + 1] = sub
        end
        groups[sub][#groups[sub] + 1] = wep
    end

    if data.equipment and #data.equipment > 0 and CanBuySub("Equipment") then
        groups["Equipment"] = {}
        for _, item in ipairs(data.equipment) do
            groups["Equipment"][#groups["Equipment"] + 1] = item
        end
        order[#order + 1] = "Equipment"
    end

    if data.gemShopAvailable and data.gemTools and #data.gemTools > 0 then
        groups["Gems"] = {}
        for _, item in ipairs(data.gemTools) do
            local copy = table.Copy(item)
            copy._isGemTool = true
            groups["Gems"][#groups["Gems"] + 1] = copy
        end
        order[#order + 1] = "Gems"
    end

    table.sort(order)

    -- =========================================================
    -- ЛЕВАЯ ПАНЕЛЬ — КАТЕГОРИИ
    -- =========================================================
    local leftWidth = 220

    local leftPanel = vgui.Create("DPanel", frame)
    leftPanel:SetPos(15, 108)
    leftPanel:SetSize(leftWidth, frame:GetTall() - 123)
    leftPanel.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end

    local leftScroll = vgui.Create("DScrollPanel", leftPanel)
    leftScroll:Dock(FILL)
    leftScroll:DockMargin(8, 8, 8, 8)
    leftScroll.Paint = function() end

    -- =========================================================
    -- ПРАВАЯ ПАНЕЛЬ — ПРЕДМЕТЫ
    -- =========================================================
    local rightPanel = vgui.Create("DPanel", frame)
    rightPanel:SetPos(15 + leftWidth + 10, 108)
    rightPanel:SetSize(frame:GetWide() - (leftWidth + 40), frame:GetTall() - 123)
    rightPanel.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end

    local searchPanel = vgui.Create("DPanel", rightPanel)
    searchPanel:Dock(TOP)
    searchPanel:SetTall(36)
    searchPanel:DockMargin(10, 10, 10, 0)
    searchPanel.Paint = function() end

    local searchEntry = vgui.Create("DTextEntry", searchPanel)
    searchEntry:Dock(FILL)
    searchEntry:SetPlaceholderText("Search items...")
    searchEntry:SetFont("Equip_Item")

    local rightScroll = vgui.Create("DScrollPanel", rightPanel)
    rightScroll:Dock(FILL)
    rightScroll:DockMargin(8, 8, 8, 8)
    rightScroll.Paint = function() end

    local categoryButtons = {}

    local function ShowCategory(sub)
        LAST_CATEGORY = sub
        rightScroll:Clear()

        for s, btn in pairs(categoryButtons) do
            btn._selected = (s == sub)
        end

        local query = string.lower(searchEntry:GetValue() or "")
        local list = {}

        if query ~= "" then
            -- Хелпер: ищет подстроку в name + desc (или purpose для оружия)
            local function matchItem(item, kind)
                local nameStr = string.lower(item.name or "")
                if string.find(nameStr, query, 1, true) then return true end

                local descStr
                if kind == "equip" then
                    descStr = string.lower(item.desc or "")
                else
                    -- у оружия поле "описание" называется purpose
                    descStr = string.lower(item.purpose or "")
                end
                if descStr ~= "" and string.find(descStr, query, 1, true) then return true end

                return false
            end

            for _, item in ipairs(data.equipment or {}) do
                if matchItem(item, "equip") then
                    local copy = table.Copy(item)
                    copy._isEquip = true
                    list[#list + 1] = copy
                end
            end
            for _, item in ipairs(data.gemTools or {}) do
                if data.gemShopAvailable and matchItem(item, "equip") then
                    local copy = table.Copy(item)
                    copy._isEquip = false
                    copy._isGemTool = true
                    list[#list + 1] = copy
                end
            end
            for _, wep in ipairs(data.weapons or {}) do
                if CanBuySub(wep.subcategory) and matchItem(wep, "weapon") then
                    local copy = table.Copy(wep)
                    copy._isEquip = false
                    list[#list + 1] = copy
                end
            end
        else
            list = groups[sub] or {}
            for _, item in ipairs(list) do
                item._isEquip = (sub == "Equipment")
                item._isGemTool = (sub == "Gems")
            end
        end

        if sub == "Equipment" and LAST_EQUIP_SLOT ~= "" then
            local filtered = {}
            for _, item in ipairs(list) do
                if item.slot == LAST_EQUIP_SLOT then
                    filtered[#filtered + 1] = item
                end
            end
            list = filtered
        end

        if #list == 0 then
            local empty = vgui.Create("DLabel", rightScroll)
            local msg = "No items found."
            if sub == "Equipment" and LAST_EQUIP_SLOT ~= "" then
                msg = "No items in this slot."
            end
            empty:SetText(msg)
            empty:SetFont("Equip_Label")
            empty:SetTextColor(THEME.dim)
            empty:SetPos(20, 20)
            empty:SetSize(400, 30)
            return
        end

        local ROW_HEIGHT = 84
        local ROW_MARGIN = 8

        for _, item in ipairs(list) do
            local isEquip = item._isEquip
            local rarityCol = THEME.frameOuter

            if isEquip then
                local RARITY = (EQUIPMENT and EQUIPMENT.RARITY_COLORS) or {
                    common    = Color(200, 200, 200),
                    uncommon  = Color(80, 200, 80),
                    rare      = Color(80, 150, 255),
                    epic      = Color(200, 100, 255),
                    legendary = Color(255, 180, 50),
                }
                rarityCol = RARITY[item.rarity or "common"] or Color(200, 200, 200)
            end

            local row = vgui.Create("DPanel", rightScroll)
            row:Dock(TOP)
            row:DockMargin(0, 0, 0, ROW_MARGIN)
            row:SetTall(ROW_HEIGHT)
            row.Paint = function(_, w, h)
                draw.RoundedBox(4, 0, 0, w, h, THEME.panelAlt)
                surface.SetDrawColor(rarityCol.r, rarityCol.g, rarityCol.b, 160)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                surface.SetDrawColor(THEME.cornerTop)
                surface.DrawRect(2, 2, w - 4, 1)
                surface.SetDrawColor(THEME.cornerBot)
                surface.DrawRect(2, h - 3, w - 4, 1)
            end

            local iconPanel = vgui.Create("DPanel", row)
            iconPanel:SetPos(8, 8)
            iconPanel:SetSize(68, 68)
            iconPanel.Paint = function(_, w, h)
                draw.RoundedBox(3, 0, 0, w, h, Color(10, 12, 14, 255))
                surface.SetDrawColor(rarityCol.r, rarityCol.g, rarityCol.b, 200)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                local mat = isEquip and GetEquipmentIcon(item.class) or GetWeaponIcon(item.class)
                if mat then
                    surface.SetMaterial(mat)
                    surface.SetDrawColor(255, 255, 255, 255)
                    surface.DrawTexturedRect(4, 4, w - 8, h - 8)
                else
                    draw.SimpleText(
                        isEquip and string.sub(item.slot or "?", 1, 1):upper() or "?",
                        "BookDota_HUD_Value",
                        w / 2, h / 2,
                        rarityCol,
                        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
                    )
                end
            end

            local nameLabel = vgui.Create("DLabel", row)
            nameLabel:SetPos(88, 8)
            nameLabel:SetSize(row:GetWide() - 320, 24)
            nameLabel:SetText(item.name or item.class)
            nameLabel:SetFont("Equip_Item")
            nameLabel:SetTextColor(isEquip and rarityCol or THEME.value)

            local descLabel = vgui.Create("DLabel", row)
            descLabel:SetPos(88, 34)
            descLabel:SetSize(row:GetWide() - 320, 42)
            if isEquip then
                descLabel:SetText(string.upper(item.slot or "?") .. "  —  " .. (item.desc or ""))
            elseif item._isGemTool then
                descLabel:SetText(item.desc or "")
            else
                descLabel:SetText(item.purpose or "")
            end
            descLabel:SetFont("Equip_Small")
            descLabel:SetTextColor(THEME.dim)
            descLabel:SetWrap(true)

            local priceLabel = vgui.Create("DLabel", row)
            priceLabel:SetSize(100, 24)
            priceLabel:SetText(tostring(item.price or 0))
            priceLabel:SetFont("BookDota_HUD_Value")
            priceLabel:SetTextColor(THEME.gold)
            priceLabel:SetContentAlignment(6)

            local priceIcon = vgui.Create("DImage", row)
            priceIcon:SetSize(16, 16)
            priceIcon:SetImage("dota/gold.png")

            local buyBtn = vgui.Create("DButton", row)
            buyBtn:SetPos(row:GetWide() - 220, 42)
            buyBtn:SetSize(200, 32)
            buyBtn:SetText("")
            buyBtn.Paint = function(self2, w, h)
                local liveGold = IsValid(frame) and (frame._BookDotaCurrentGold or currentGold) or currentGold
                local canAfford = liveGold >= (item.price or 0)
                local bg = canAfford
                    and (self2:IsHovered() and THEME.btnHover or THEME.btn)
                    or THEME.btnDeny
                draw.RoundedBox(4, 0, 0, w, h, bg)
                surface.SetDrawColor(THEME.frameOuter)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                draw.SimpleText(
                    canAfford and "BUY" or "NOT ENOUGH GOLD",
                    "Equip_Item",
                    w / 2, h / 2,
                    THEME.value,
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
                )
            end
            buyBtn.DoClick = function()
                if item._isGemTool then
                    net.Start("BookDota_BuyGemTool")
                        net.WriteString(item.id)
                    net.SendToServer()
                else
                    net.Start(isEquip and "BookDota_BuyEquipment" or "BookDota_BuyWeapon")
                        net.WriteString(item.class)
                    net.SendToServer()
                end
            end

            row.PerformLayout = function(_, w, h)
                nameLabel:SetWide(w - 320)
                descLabel:SetWide(w - 320)
                priceLabel:SetPos(w - 215, 10)
                priceIcon:SetPos(w - 50, 14)
                priceLabel:SetWide(160)
                buyBtn:SetPos(w - 220, 42)
            end
        end
    end

    searchEntry.OnChange = function()
        if LAST_CATEGORY then ShowCategory(LAST_CATEGORY) end
    end

    -- =========================================================
    -- КНОПКИ КАТЕГОРИЙ
    -- =========================================================
    for _, sub in ipairs(order) do
        local btn = vgui.Create("DButton", leftScroll)
        btn:Dock(TOP)
        btn:DockMargin(0, 0, 0, 4)
        btn:SetTall(38)
        btn:SetText("")
        btn._selected = false
        btn._category = sub

        btn.Paint = function(self2, w, h)
            local bg
            if self2._selected then
                bg = THEME.catSel
            elseif self2:IsHovered() then
                bg = THEME.catHover
            else
                bg = THEME.catIdle
            end
            draw.RoundedBox(3, 0, 0, w, h, bg)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            if self2._selected then
                surface.SetDrawColor(THEME.cornerTop)
                surface.DrawRect(2, 2, w - 4, 1)
                surface.DrawRect(2, h - 3, w - 4, 1)
            end
            draw.SimpleText(
                sub,
                "Equip_Item",
                12, h / 2,
                self2._selected and THEME.value or THEME.dim,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER
            )
            draw.SimpleText(
                tostring(#groups[sub]),
                "Equip_Small",
                w - 12, h / 2,
                THEME.dim,
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER
            )
        end

        btn.DoClick = function()
            surface.PlaySound("dota/Ui_buttonrollover.ogg")
            searchEntry:SetText("")
            ShowCategory(sub)
        end

        categoryButtons[sub] = btn
    end

    -- =========================================================
    -- ФИЛЬТР ПО СЛОТАМ ЭКИПИРОВКИ
    -- =========================================================
    local slotFilterPanel = vgui.Create("DPanel", leftPanel)
    slotFilterPanel:Dock(BOTTOM)
    slotFilterPanel:SetTall(0)
    slotFilterPanel.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
        draw.SimpleText("SLOT FILTER", "Equip_Small", 8, 6, THEME.dim,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local slotFilterScroll = vgui.Create("DScrollPanel", slotFilterPanel)
    slotFilterScroll:Dock(FILL)
    slotFilterScroll:DockMargin(4, 22, 4, 4)
    slotFilterScroll.Paint = function() end

    local function UpdateSlotFilterVisibility()
        if not IsValid(slotFilterPanel) then return end
        if LAST_CATEGORY == "Equipment" then
            slotFilterPanel:SetTall(math.min(200, 26 + #EQUIP_SLOT_ORDER * 24))
        else
            slotFilterPanel:SetTall(0)
        end
    end

    for _, slotDef in ipairs(EQUIP_SLOT_ORDER) do
        local b = vgui.Create("DButton", slotFilterScroll)
        b:Dock(TOP)
        b:DockMargin(0, 0, 0, 3)
        b:SetTall(22)
        b:SetText("")
        b._slot = slotDef.id
        b.Paint = function(self2, w2, h2)
            local selected = (LAST_EQUIP_SLOT == self2._slot)
            local bg
            if selected then
                bg = THEME.catSel
            elseif self2:IsHovered() then
                bg = THEME.catHover
            else
                bg = THEME.catIdle
            end
            draw.RoundedBox(3, 0, 0, w2, h2, bg)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w2, h2, 1)
            draw.SimpleText(
                slotDef.name, "Equip_Small",
                8, h2 / 2,
                selected and THEME.value or THEME.dim,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER
            )
        end
        b.DoClick = function()
            LAST_EQUIP_SLOT = slotDef.id
            surface.PlaySound("dota/Ui_buttonrollover.ogg")
            if LAST_CATEGORY then ShowCategory(LAST_CATEGORY) end
        end
    end

    -- Оборачиваем ShowCategory для обновления панели фильтра
    local OldShowCategory = ShowCategory
    ShowCategory = function(sub, ...)
        OldShowCategory(sub, ...)
        UpdateSlotFilterVisibility()
    end

    -- Стартовая категория
    if #order > 0 then
        local chosen = (LAST_CATEGORY and groups[LAST_CATEGORY]) and LAST_CATEGORY or order[1]
        ShowCategory(chosen)
    else
        local empty = vgui.Create("DLabel", rightScroll)
        empty:SetText("No items available.")
        empty:SetFont("Equip_Label")
        empty:SetTextColor(THEME.dim)
        empty:SetPos(20, 20)
        empty:SetSize(400, 30)
    end
end)

net.Receive("Equip_SyncGold", function()
    local gold = net.ReadUInt(16)
    if not IsValid(shopFrame) then return end
    local value = math.max(0, math.floor(tonumber(gold) or 0))
    local label = shopFrame._BookDotaGoldLabel
    if IsValid(label) then label:SetText("Gold: " .. value) end
    shopFrame._BookDotaCurrentGold = value
end)

net.Receive("BookDota_ShopGold_Sync", function()
    local gold = net.ReadUInt(16)
    if not IsValid(shopFrame) then return end

    -- Обновляем только сумму и доступность покупки, не пересоздавая магазин.
    local value = math.max(0, math.floor(tonumber(gold) or 0))
    local label = shopFrame._BookDotaGoldLabel
    if IsValid(label) then
        label:SetText("Gold: " .. value)
    end
    shopFrame._BookDotaCurrentGold = value
end)

net.Receive("BookDota_ShopSync", function()
    local open = net.ReadBool()
    if not open then BOOK_DOTA:CloseShopClient() end
end)