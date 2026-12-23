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

    -- A wider/taller shop gives item cards room for real descriptions and stat lines.
    frame:SetSize(math.min(1360, ScrW() * 0.94), math.min(860, ScrH() * 0.94))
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
        net.Start("BookDota_ShopGold_Request")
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

    local maxWeapons = tonumber(data.weaponInventoryMax)
        or ((BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.MAX_WEAPONS) or 6)
    frame._BookDotaWeaponBackpackMax = maxWeapons
    frame._BookDotaWeaponBackpackCount = math.max(0, math.floor(tonumber(data.weaponInventoryCount) or 0))

    local backpackLabel = vgui.Create("DLabel", frame)
    backpackLabel:SetPos(frame:GetWide() - 470, 76)
    backpackLabel:SetSize(220, 24)
    backpackLabel:SetFont("Equip_Label")
    backpackLabel:SetContentAlignment(6)
    frame._BookDotaWeaponBackpackLabel = backpackLabel

    local equipmentBackpackLabel = vgui.Create("DLabel", frame)
    equipmentBackpackLabel:SetPos(frame:GetWide() - 235, 76)
    equipmentBackpackLabel:SetSize(215, 24)
    equipmentBackpackLabel:SetFont("Equip_Label")
    equipmentBackpackLabel:SetContentAlignment(6)

    local maxEquipment = tonumber(data.equipmentInventoryMax) or 10
    frame._BookDotaEquipmentBackpackLabel = equipmentBackpackLabel
    frame._BookDotaEquipmentBackpackMax = maxEquipment
    frame._BookDotaEquipmentBackpackCount = math.max(0, math.floor(tonumber(data.equipmentInventoryCount) or 0))

    local function UpdateBackpackLabels()
        local ply = LocalPlayer()

        if IsValid(backpackLabel) then
            local count = frame._BookDotaWeaponBackpackCount
            if count == nil then count = GetBackpackCount(ply) end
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

        if IsValid(equipmentBackpackLabel) then
            local count = frame._BookDotaEquipmentBackpackCount or 0
            local col
            if count >= maxEquipment then
                col = THEME.bad
            elseif count >= maxEquipment - 1 then
                col = Color(255, 200, 120)
            else
                col = THEME.dim
            end
            equipmentBackpackLabel:SetText("EQUIPMENT: " .. count .. " / " .. maxEquipment)
            equipmentBackpackLabel:SetTextColor(col)
        end
    end

    UpdateBackpackLabels()
    timer.Create(backpackTimer, 0.25, 0, function()
        if not IsValid(frame) then
            timer.Remove(backpackTimer)
            return
        end
        UpdateBackpackLabels()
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

    local tagFilterPanel = vgui.Create("DPanel", rightPanel)
    tagFilterPanel:Dock(TOP)
    tagFilterPanel:SetTall(0)
    tagFilterPanel:DockMargin(10, 4, 10, 0)
    tagFilterPanel.Paint = function() end

    local rightScroll = vgui.Create("DScrollPanel", rightPanel)
    rightScroll:Dock(FILL)
    rightScroll:DockMargin(8, 8, 8, 8)
    rightScroll.Paint = function() end

    local categoryButtons = {}
    local LAST_WEAPON_TAG = nil
    local ShowCategory

    local function RebuildTagFilters(sub, sourceList)
        if not IsValid(tagFilterPanel) then return end
        tagFilterPanel:Clear()
        if sub == "Equipment" or sub == "Gems" then
            tagFilterPanel:SetTall(0)
            return
        end

        local tags, seen = {}, {}
        for _, entry in ipairs(sourceList or {}) do
            for _, tag in ipairs(entry.tags or {}) do
                local key = string.lower(tostring(tag))
                if not seen[key] then
                    seen[key] = true
                    tags[#tags + 1] = tag
                end
            end
        end
        table.sort(tags)
        if #tags == 0 then
            tagFilterPanel:SetTall(0)
            LAST_WEAPON_TAG = nil
            return
        end

        tagFilterPanel:SetTall(30)
        local all = vgui.Create("DButton", tagFilterPanel)
        all:Dock(LEFT)
        all:DockMargin(0, 0, 5, 0)
        all:SetWide(58)
        all:SetText("")
        all.Paint = function(self2, w, h)
            local selected = LAST_WEAPON_TAG == nil
            draw.RoundedBox(3, 0, 0, w, h, selected and THEME.catSel or (self2:IsHovered() and THEME.catHover or THEME.catIdle))
            draw.SimpleText("ALL", "Equip_Small", w / 2, h / 2, THEME.value, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        all.DoClick = function()
            LAST_WEAPON_TAG = nil
            ShowCategory(sub)
        end

        for _, tag in ipairs(tags) do
            local btn = vgui.Create("DButton", tagFilterPanel)
            btn:Dock(LEFT)
            btn:DockMargin(0, 0, 5, 0)
            surface.SetFont("Equip_Small")
            local tw = surface.GetTextSize(tag)
            btn:SetWide(math.Clamp(tw + 18, 82, 170))
            btn:SetText("")
            btn.Paint = function(self2, w, h)
                local selected = LAST_WEAPON_TAG == tag
                draw.RoundedBox(3, 0, 0, w, h, selected and THEME.catSel or (self2:IsHovered() and THEME.catHover or THEME.catIdle))
                draw.SimpleText(tag, "Equip_Small", w / 2, h / 2, selected and THEME.value or THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            btn.DoClick = function()
                LAST_WEAPON_TAG = (LAST_WEAPON_TAG == tag) and nil or tag
                ShowCategory(sub)
            end
        end
    end

    ShowCategory = function(sub)
        if LAST_CATEGORY ~= sub then LAST_WEAPON_TAG = nil end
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
                    descStr = string.lower(table.concat({
                        tostring(item.purpose or ""),
                        tostring(item.instruction or ""),
                        table.concat(item.tags or {}, " "),
                        tostring(item.subcategory or ""),
                    }, " "))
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

        local ROW_MARGIN = 8
        local sourceForTags = (query == "" and (groups[sub] or {}) or {})
        RebuildTagFilters(sub, sourceForTags)

        if LAST_WEAPON_TAG and sub ~= "Equipment" and sub ~= "Gems" then
            local filtered = {}
            for _, entry in ipairs(list) do
                for _, tag in ipairs(entry.tags or {}) do
                    if tag == LAST_WEAPON_TAG then
                        filtered[#filtered + 1] = entry
                        break
                    end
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

        local STAT_ORDER = {
            { key = "health", label = "Health", suffix = "" },
            { key = "armor", label = "Armor", suffix = "" },
            { key = "damage", label = "Damage", suffix = "" },
            { key = "speed", label = "Movement speed", suffix = "%" },
            { key = "mana", label = "Mana", suffix = "" },
            { key = "evasion", label = "Evasion", suffix = "%" },
            { key = "regen", label = "Health regeneration", suffix = "% max HP/s" },
            { key = "regen_flat", label = "Health regeneration", suffix = " HP/s" },
            { key = "conditional_regen_hp_per_sec", label = "Health regeneration (after 6s without damage)", suffix = " HP/s" },
            { key = "regen_armor_flat", label = "Armor regeneration", suffix = " armor/s" },
            { key = "regen_armor_threshold", label = "Armor regeneration cap", suffix = " armor" },
            { key = "aura_armor_regen", label = "Ally armor regeneration aura", suffix = " armor/s" },
            { key = "aura_armor_regen_threshold", label = "Ally armor regeneration cap", suffix = " armor" },
            { key = "lifesteal_percent", label = "Lifesteal", suffix = "%", scale = 100 },
            { key = "spell_lifesteal_percent", label = "Spell lifesteal", suffix = "%", scale = 100 },
            { key = "aura_damage", label = "Aura physical damage", suffix = "" },
            { key = "aura_lifesteal_percent", label = "Aura physical lifesteal", suffix = "%", scale = 100 },
            { key = "aura_spell_lifesteal_percent", label = "Aura spell lifesteal", suffix = "%", scale = 100 },
            { key = "aura_mana_regen_per_sec", label = "Aura mana regeneration", suffix = " mana/s" },
            { key = "aura_armor_regen", label = "Aura armor regeneration", suffix = " armor/s" },
            { key = "aura_armor_cap", label = "Aura armor regeneration cap", suffix = " armor" },
            { key = "mana_regen_per_sec", label = "Mana regeneration", suffix = "/s" },
            { key = "cooldown_reduction", label = "Cooldown reduction", suffix = "%", scale = 100 },
            { key = "teleport_cooldown_reduction_percent", label = "Teleport cooldown reduction", suffix = "%", scale = 100 },
        }

        local function WrapShopText(font, text, maxWidth)
            local lines = {}
            text = tostring(text or "")
            if text == "" then return lines end
            surface.SetFont(font)
            for paragraph in string.gmatch(text .. "\n", "(.-)\n") do
                if paragraph == "" then
                    lines[#lines + 1] = ""
                else
                    local current = ""
                    for word in string.gmatch(paragraph, "%S+") do
                        local candidate = current == "" and word or (current .. " " .. word)
                        local width = surface.GetTextSize(candidate)
                        if current ~= "" and width > maxWidth then
                            lines[#lines + 1] = current
                            current = word
                        else
                            current = candidate
                        end
                    end
                    if current ~= "" then lines[#lines + 1] = current end
                end
            end
            return lines
        end

        for _, item in ipairs(list) do
            local isEquip = item._isEquip
            local isGemTool = item._isGemTool
            local rarityCol = THEME.frameOuter

            if isEquip then
                local RARITY = (EQUIPMENT and EQUIPMENT.RARITY_COLORS) or {
                    common = Color(200, 200, 200), uncommon = Color(80, 200, 80),
                    rare = Color(80, 150, 255), epic = Color(200, 100, 255),
                    legendary = Color(255, 180, 50),
                }
                rarityCol = RARITY[item.rarity or "common"] or Color(200, 200, 200)
            end

            local row = vgui.Create("DPanel", rightScroll)
            row:Dock(TOP)
            row:DockMargin(0, 0, 0, ROW_MARGIN)

            local iconPanel = vgui.Create("DPanel", row)
            iconPanel:SetPos(10, 10)
            iconPanel:SetSize(76, 76)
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
                    draw.SimpleText(isEquip and string.sub(item.slot or "?", 1, 1):upper() or "?", "BookDota_HUD_Value",
                        w / 2, h / 2, rarityCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

            local nameLabel = vgui.Create("DLabel", row)
            nameLabel:SetFont("Equip_Item")
            nameLabel:SetText(item.name or item.class)
            nameLabel:SetTextColor(isEquip and rarityCol or THEME.value)
            nameLabel:SetPos(98, 10)
            nameLabel:SetSize(300, 24)

            local priceLabel = vgui.Create("DLabel", row)
            priceLabel:SetSize(140, 24)
            priceLabel:SetText("PRICE: " .. tostring(item.price or 0))
            priceLabel:SetFont("BookDota_HUD_Value")
            priceLabel:SetTextColor(THEME.gold)
            priceLabel:SetContentAlignment(6)

            local priceIcon = vgui.Create("DImage", row)
            priceIcon:SetSize(18, 18)
            priceIcon:SetImage("dota/gold.png")

            local buyBtn = vgui.Create("DButton", row)
            buyBtn:SetSize(190, 34)
            buyBtn:SetText("")
            buyBtn.Paint = function(self2, w, h)
                local liveGold = IsValid(frame) and (frame._BookDotaCurrentGold or currentGold) or currentGold
                local canAfford = liveGold >= (item.price or 0)
                local bg = canAfford and (self2:IsHovered() and THEME.btnHover or THEME.btn) or THEME.btnDeny
                draw.RoundedBox(4, 0, 0, w, h, bg)
                surface.SetDrawColor(THEME.frameOuter)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                draw.SimpleText(canAfford and "BUY" or "NOT ENOUGH GOLD", "Equip_Item",
                    w / 2, h / 2, THEME.value, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            buyBtn.DoClick = function()
                if isGemTool then
                    net.Start("BookDota_BuyGemTool")
                        net.WriteString(item.id)
                    net.SendToServer()
                else
                    net.Start(isEquip and "BookDota_BuyEquipment" or "BookDota_BuyWeapon")
                        net.WriteString(item.class)
                    net.SendToServer()
                end
            end

            local detailRows = {}
            if isEquip then
                detailRows[#detailRows + 1] = { text = "Slot: " .. string.upper(item.slot or "?"), color = THEME.gold, font = "Equip_Small" }
                local equipmentDescription = string.Trim(tostring(item.desc or ""))
                if equipmentDescription ~= "" then
                    detailRows[#detailRows + 1] = { text = "Description: " .. equipmentDescription, color = THEME.value, font = "Equip_Small" }
                end
                for _, stat in ipairs(STAT_ORDER) do
                    local value = item.stats and tonumber(item.stats[stat.key])
                    if value and value ~= 0 then
                        if stat.scale then value = value * stat.scale end
                        local sign = value > 0 and "+" or ""
                        local displayValue = (value % 1 == 0) and tostring(value) or string.format("%.1f", value)
                        detailRows[#detailRows + 1] = {
                            text = stat.label .. ": " .. sign .. displayValue .. stat.suffix,
                            color = THEME.value, font = "Equip_Small"
                        }
                    end
                end
            elseif isGemTool then
                detailRows[#detailRows + 1] = { text = item.desc or "", color = THEME.value, font = "Equip_Small" }
            else
                detailRows[#detailRows + 1] = { text = "Category: " .. tostring(item.subcategory or "Misc"), color = THEME.gold, font = "Equip_Small" }
                if item.purpose and item.purpose ~= "" then
                    detailRows[#detailRows + 1] = { text = "Purpose: " .. tostring(item.purpose), color = THEME.value, font = "Equip_Small" }
                end
                -- У обычных книг инструкция общая и не отображается.
                -- Показываем её только у Special, Artifacts и Ranged.
                local instructionCategory = string.lower(tostring(item.subcategory or ""))
                local showInstruction = instructionCategory == "special"
                    or instructionCategory == "artifacts"
                    or instructionCategory == "ranged"

                if showInstruction and item.instruction and item.instruction ~= "" then
                    detailRows[#detailRows + 1] = { text = "Instruction: " .. tostring(item.instruction), color = THEME.value, font = "Equip_Small" }
                end
                if item.tags and #item.tags > 0 then
                    detailRows[#detailRows + 1] = { text = "Tags: " .. table.concat(item.tags, "  •  "), color = Color(160, 190, 220), font = "Equip_Small" }
                end
            end

            local function ReflowCard(w)
                local textWidth = math.max(180, w - 340)
                local y = 39
                local linesForPaint = {}
                for _, detail in ipairs(detailRows) do
                    local wrapped = WrapShopText(detail.font, detail.text, textWidth)
                    for _, line in ipairs(wrapped) do
                        linesForPaint[#linesForPaint + 1] = { text = line, color = detail.color, font = detail.font }
                    end
                end
                row._BookDotaDetailLines = linesForPaint
                row._BookDotaTextX = 98
                row._BookDotaTextY = y
                row._BookDotaTextWidth = textWidth
                local height = math.max(96, y + #linesForPaint * 17 + 12)
                row:SetTall(height)
                nameLabel:SetWide(textWidth)
                priceLabel:SetPos(w - 215, 12)
                priceIcon:SetPos(w - 55, 16)
                buyBtn:SetPos(w - 225, 48)
            end

            row.Paint = function(_, w, h)
                draw.RoundedBox(4, 0, 0, w, h, THEME.panelAlt)
                surface.SetDrawColor(rarityCol.r, rarityCol.g, rarityCol.b, 160)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                surface.SetDrawColor(THEME.cornerTop)
                surface.DrawRect(2, 2, w - 4, 1)
                surface.SetDrawColor(THEME.cornerBot)
                surface.DrawRect(2, h - 3, w - 4, 1)
                for i, line in ipairs(row._BookDotaDetailLines or {}) do
                    draw.SimpleText(line.text, line.font, row._BookDotaTextX or 98,
                        (row._BookDotaTextY or 39) + (i - 1) * 17, line.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                end
            end

            row.PerformLayout = function(_, w)
                ReflowCard(w)
            end
            ReflowCard(math.max(500, rightScroll:GetWide() - 20))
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

net.Receive("BookDota_ShopGold_Sync", function()
    local gold = net.ReadUInt(16)
    local equipmentCount = net.ReadUInt(8)
    local weaponCount = net.ReadUInt(8)
    if not IsValid(shopFrame) then return end

    -- Обновляем золото и заполненность обоих инвентарей без пересоздания магазина.
    local value = math.max(0, math.floor(tonumber(gold) or 0))
    local label = shopFrame._BookDotaGoldLabel
    if IsValid(label) then
        label:SetText("Gold: " .. value)
    end
    shopFrame._BookDotaCurrentGold = value

    local weaponLabel = shopFrame._BookDotaWeaponBackpackLabel
    local weaponMax = shopFrame._BookDotaWeaponBackpackMax or 6
    local currentWeaponCount = math.max(0, math.floor(tonumber(weaponCount) or 0))
    shopFrame._BookDotaWeaponBackpackCount = currentWeaponCount
    if IsValid(weaponLabel) then
        local col = currentWeaponCount >= weaponMax and THEME.bad
            or (currentWeaponCount >= weaponMax - 1 and Color(255, 200, 120) or THEME.dim)
        weaponLabel:SetText("WEAPONS: " .. currentWeaponCount .. " / " .. weaponMax)
        weaponLabel:SetTextColor(col)
    end

    local equipmentLabel = shopFrame._BookDotaEquipmentBackpackLabel
    local equipmentMax = shopFrame._BookDotaEquipmentBackpackMax or 10
    local count = math.max(0, math.floor(tonumber(equipmentCount) or 0))
    shopFrame._BookDotaEquipmentBackpackCount = count
    if IsValid(equipmentLabel) then
        local col = count >= equipmentMax and THEME.bad
            or (count >= equipmentMax - 1 and Color(255, 200, 120) or THEME.dim)
        equipmentLabel:SetText("EQUIPMENT: " .. count .. " / " .. equipmentMax)
        equipmentLabel:SetTextColor(col)
    end
end)

net.Receive("BookDota_ShopSync", function()
    local open = net.ReadBool()
    if not open then BOOK_DOTA:CloseShopClient() end
end)