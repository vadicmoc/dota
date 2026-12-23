EQUIPMENT = EQUIPMENT or {}

local EquipmentData = { inventory = {}, equipped = {}, buffs = {}, activeSlot = "", activeCdEnd = 0, gold = 0 }
local EquipmentFrame = nil
local SellMode = false
local cvEquipKey = CreateClientConVar(
    "bookdota_bind_equip",
    tostring(KEY_Q),
    true,
    false,
    "Inventory Bind"
)

BOOK_DOTA = BOOK_DOTA or {}
BOOK_DOTA.BindEquip = cvEquipKey

local function GetEquipKey()
    local code = tonumber(cvEquipKey:GetString())
    return code or KEY_Q
end

-- =========================================================
-- ШРИФТЫ
-- =========================================================
surface.CreateFont("Equip_Title", { font = "Segoe UI", size = 22, weight = 900, antialias = true })
surface.CreateFont("Equip_Label", { font = "Segoe UI", size = 16, weight = 800, antialias = true })
surface.CreateFont("Equip_Item",  { font = "Segoe UI", size = 16, weight = 700, antialias = true })
surface.CreateFont("Equip_Small", { font = "Segoe UI", size = 14, weight = 700, antialias = true })
surface.CreateFont("Equip_Stat",  { font = "Segoe UI", size = 14, weight = 900, antialias = true })
surface.CreateFont("BookDota_ActiveNum", { font = "Segoe UI", size = 20, weight = 900, antialias = true })
surface.CreateFont("BookDota_ActiveSmall", { font = "Segoe UI", size = 20, weight = 800, antialias = true })
surface.CreateFont("BookDota_ActiveNavKey", {
    font = "Segoe UI", size = 13, weight = 900, antialias = true
})
local THEME = {
    shadow     = Color(0, 0, 0, 180),
    frameOuter = Color(45, 50, 55, 255),
    frameInner = Color(12, 14, 16, 245),
    cornerTop  = Color(110, 120, 130, 220),
    cornerBot  = Color(30, 35, 40, 255),
    cornerSide = Color(70, 78, 86, 230),
    value      = Color(235, 235, 235, 255),
    title      = Color(255, 220, 120, 255),
    dim        = Color(150, 150, 160, 220),
    gold       = Color(255, 220, 120, 255),
    ok         = Color(100, 200, 100),
    bad        = Color(220, 100, 100),
}

local RARITY = EQUIPMENT.RARITY_COLORS or {
    common    = Color(200, 200, 200),
    uncommon  = Color(80, 200, 80),
    rare      = Color(80, 150, 255),
    epic      = Color(200, 100, 255),
    legendary = Color(255, 180, 50),
}

-- =========================================================
-- КЭШИ ИКОНОК
-- =========================================================
local EQUIP_ICON_CACHE_CLIENT = {}
local WEAPON_ICON_CACHE_CLIENT = {}

local function GetEquipIcon(class)
    if not class or class == "" then return nil end
    if EQUIP_ICON_CACHE_CLIENT[class] ~= nil then return EQUIP_ICON_CACHE_CLIENT[class] or nil end
    local path = "dota/" .. class .. ".png"
    if not file.Exists("materials/" .. path, "GAME") then
        EQUIP_ICON_CACHE_CLIENT[class] = false
        return nil
    end
    local mat = Material(path, "noclamp smooth mips")
    if not mat or mat:IsError() then
        EQUIP_ICON_CACHE_CLIENT[class] = false
        return nil
    end
    EQUIP_ICON_CACHE_CLIENT[class] = mat
    return mat
end

local function GetGemTooltip(classname, kind, location, slot, instanceID)
    local data = LOTB_GEMS and LOTB_GEMS.ClientData
    if not data or not data.items then return nil end
    local parts = {}
    local values = {
        red={common=1,uncommon=2,rare=4,epic=6,legendary=8},
        blue={common=4,uncommon=8,rare=12,epic=16,legendary=20},
        green={common=4,uncommon=8,rare=12,epic=16,legendary=20},
        yellow={common=1,uncommon=2,rare=3,epic=4,legendary=5}
    }
    local specialValues = {
        purple = { evasion={common=2,uncommon=4,rare=6,epic=8,legendary=10}, mana={common=2,uncommon=3,rare=4,epic=6,legendary=8} },
        orange = { cooldown={common=6,uncommon=8,rare=10,epic=12,legendary=15} },
        brown = { regen={common=1,uncommon=1.5,rare=2,epic=3,legendary=4} },
        lime = { regen={common=1,uncommon=1.5,rare=2,epic=3,legendary=4} },
        turquoise = { regen={common=1,uncommon=1.5,rare=2,epic=3,legendary=4} },
        cyan = { life={common=1,uncommon=1.5,rare=2,epic=3,legendary=4} }
    }
    for _, record in ipairs(data.items) do
        if record.class == classname and record.kind == kind
            and (not location or record.location == location)
            and (not slot or record.slot == slot)
            and (not instanceID or record.entIndex == instanceID or record.index == instanceID) then
            for _, gem in pairs(record.gems or {}) do
                local rarity = gem.rarity or "common"
                local text = gem.name or "Gem"
                if values[gem.color] then
                    text = text .. " +" .. tostring(values[gem.color][rarity] or 0)
                elseif specialValues[gem.color] then
                    local v = specialValues[gem.color]
                    if gem.color == "purple" then
                        text = text .. string.format(" — Evasion +%d%%, max mana +%d", v.evasion[rarity], v.mana[rarity])
                    elseif gem.color == "orange" then
                        text = text .. string.format(" — Active cooldown -%d%%", v.cooldown[rarity])
                    elseif gem.color == "brown" then
                        text = text .. string.format(" — Armor +%g per 8s", v.regen[rarity])
                    elseif gem.color == "lime" then
                        text = text .. string.format(" — HP +%g per 8s", v.regen[rarity])
                    elseif gem.color == "turquoise" then
                        text = text .. string.format(" — Mana +%g per 8s", v.regen[rarity])
                    elseif gem.color == "cyan" then
                        text = text .. string.format(" — Physical +%g%% / magical +%g%% lifesteal", v.life[rarity], v.life[rarity])
                    end
                end
                parts[#parts+1] = text .. " (" .. string.upper(rarity) .. ")"
            end
            local copierCount = (record.copycat or (tonumber(record.copycatCount) or 0) > 0) and 1 or 0
            if copierCount > 0 then
                parts[#parts+1] = "Echo Prism: +30% of other socketed gem effects"
            end
        end
    end
    if #parts == 0 then return nil end
    return "Socketed gems:\n" .. table.concat(parts, "\n")
end

local GEM_SOCKET_COLORS = {
    red=Color(235,65,65), blue=Color(75,145,255), green=Color(75,205,105),
    yellow=Color(245,205,65), purple=Color(175,95,235), orange=Color(245,145,55),
    brown=Color(135,85,55), lime=Color(175,225,75), turquoise=Color(55,205,185),
    cyan=Color(105,205,245)
}

local function FindGemItem(classname, kind, location, slot, instanceID)
    local data = LOTB_GEMS and LOTB_GEMS.ClientData
    if not data or not data.items then return nil end
    for _, record in ipairs(data.items) do
        if record.class == classname and record.kind == kind
            and (not location or record.location == location)
            and (not slot or record.slot == slot)
            and (not instanceID or record.entIndex == instanceID or record.index == instanceID) then
            return record
        end
    end
end

local function DrawGemSocketSquares(record, x, y, size, gap)
    if not record then return end
    size = size or 8
    gap = gap or 2
    for i = 1, (record.sockets or 0) do
        local gem = record.gems and record.gems[i]
        local sx = x + (i - 1) * (size + gap)
        draw.RoundedBox(1, sx, y, size, size, gem and (GEM_SOCKET_COLORS[gem.color] or color_white) or Color(12,15,18,245))
        surface.SetDrawColor(gem and Color(235,235,235,220) or Color(115,120,130,220))
        surface.DrawOutlinedRect(sx, y, size, size, 1)
    end
end

local function GetWeaponIcon(class)
    if not class or class == "" then return nil end
    if WEAPON_ICON_CACHE_CLIENT[class] ~= nil then return WEAPON_ICON_CACHE_CLIENT[class] or nil end
    local path = "entities/" .. class .. ".png"
    if not file.Exists("materials/" .. path, "GAME") then
        WEAPON_ICON_CACHE_CLIENT[class] = false
        return nil
    end
    local mat = Material(path, "noclamp smooth mips")
    if not mat or mat:IsError() then
        WEAPON_ICON_CACHE_CLIENT[class] = false
        return nil
    end
    WEAPON_ICON_CACHE_CLIENT[class] = mat
    return mat
end

local function DrawEquipVisual(cx, cy, size, class, def, fallbackCol)
    local mat = GetEquipIcon(class)
    if mat then
        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(cx - size / 2, cy - size / 2, size, size)
        return true
    end
    if def then
        draw.SimpleTextOutlined(
            string.sub(def.name or "?", 1, 1):upper(),
            "BookDota_ActiveNum",
            cx, cy,
            fallbackCol or Color(200, 200, 200),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 200)
        )
    end
    return false
end

local function DrawWeaponVisual(cx, cy, size, class, fallbackText, fallbackCol)
    local mat = GetWeaponIcon(class)
    if mat then
        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(cx - size / 2, cy - size / 2, size, size)
        return true
    end
    if fallbackText and fallbackText ~= "" then
        draw.SimpleTextOutlined(
            string.sub(fallbackText, 1, 1):upper(),
            "BookDota_ActiveNum",
            cx, cy,
            fallbackCol or Color(200, 200, 200),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 200)
        )
    end
    return false
end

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
-- ХЕЛПЕРЫ ЦЕН
-- =========================================================
local function GetWeaponSellPrice(classname)
    if not classname or classname == "" then return 0 end
    local sellPct = (EQUIPMENT.SELL_PERCENT or 0.60)
    local base = nil
    if BOOK_DOTA and BOOK_DOTA.CUSTOM_PRICES and BOOK_DOTA.CUSTOM_PRICES[classname] then
        base = BOOK_DOTA.CUSTOM_PRICES[classname]
    end
    if not base then
        local stored = weapons.GetStored(classname)
        if stored and stored.Price and isnumber(stored.Price) and stored.Price > 0 then
            base = stored.Price
        end
    end
    if not base or base <= 0 then base = 100 end
    return math.max(math.floor(base * sellPct), 1)
end

local function GetEquipmentSellPrice(classname)
    if not classname then return 0 end
    local base = (EQUIPMENT.ShopPrices and EQUIPMENT.ShopPrices[classname]) or 0
    if base <= 0 then return 0 end
    local sellPct = (EQUIPMENT.SELL_PERCENT or 0.60)
    return math.max(math.floor(base * sellPct), 1)
end

-- =========================================================
-- ЛИМИТЫ
-- =========================================================
local function GetMaxWeapons()
    return (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.MAX_WEAPONS) or 6
end

local function GetMaxEquipment()
    -- Лимит экипировки = число слотов (надето) + вместимость инвентаря.
    -- Если хотите строгий лимит на "надетое+инвентарь" — верните просто #EQUIPMENT.Slots.
    local slots = 0
    for _ in pairs(EQUIPMENT.Slots or {}) do slots = slots + 1 end
    return slots
end

local function CountWeapons(ply)
    if not IsValid(ply) then return 0 end
    local n = 0
    for _, w in ipairs(ply:GetWeapons()) do
        if IsValid(w) then
            local cls = w:GetClass()
            if cls ~= "weapon_book_throwing_kniver"
                and cls ~= "weapon_book_arcane_sword" then
                n = n + 1
            end
        end
    end
    return n
end

-- =========================================================
-- СЛОТ
-- =========================================================
local function BuildSlotButton(parent, slotId, x, y, w, h)
    local slotInfo = EQUIPMENT.Slots[slotId]
    if not slotInfo then return end

    local btn = vgui.Create("DButton", parent)
    btn:SetPos(x, y)
    btn:SetSize(w, h)
    btn:SetText("")

    local equippedClass = EquipmentData.equipped[slotId]
    local def = equippedClass and EQUIPMENT.Definitions[equippedClass]
    local rarityColor = def and (RARITY[def.rarity or "common"] or RARITY.common) or Color(90, 90, 90)

    btn.Paint = function(self, w2, h2)
        local bg
        if SellMode and equippedClass and self:IsHovered() then
            bg = Color(60, 40, 30, 240)
        else
            bg = self:IsHovered() and Color(40, 45, 50, 240) or Color(18, 22, 26, 240)
        end
        draw.RoundedBox(3, 0, 0, w2, h2, bg)
local borderColor = (SellMode and equippedClass) and Color(200, 140, 60) or rarityColor
surface.SetDrawColor(borderColor.r, borderColor.g, borderColor.b, 220)
        surface.DrawOutlinedRect(0, 0, w2, h2, 2)

        local iconSize = h2 - 8
        local iconX    = 6
        local iconY    = (h2 - iconSize) / 2

        if def then
            draw.RoundedBox(3, iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, Color(0, 0, 0, 200))
            DrawEquipVisual(iconX + iconSize / 2, iconY + iconSize / 2, iconSize - 4, equippedClass, def, rarityColor)
            surface.SetDrawColor(rarityColor.r, rarityColor.g, rarityColor.b, 220)
            surface.DrawOutlinedRect(iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, 1)
        else
            draw.RoundedBox(3, iconX, iconY, iconSize, iconSize, Color(15, 18, 22, 220))
            surface.SetDrawColor(60, 65, 70, 200)
            surface.DrawOutlinedRect(iconX, iconY, iconSize, iconSize, 1)
            draw.SimpleText("—", "Equip_Item",
                iconX + iconSize / 2, iconY + iconSize / 2,
                Color(90, 90, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local textLeft = iconX + iconSize + 6
        local textRight = w2 - 6
        local cx = (textLeft + textRight) / 2

        draw.SimpleText(slotInfo.name, "Equip_Small",
            cx, 6, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

        local text = def and def.name or "—"
        local col  = def and rarityColor or Color(80, 80, 80)
        draw.SimpleText(text, "Equip_Item",
            cx, h2 - 8, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

        local gemRecord = FindGemItem(equippedClass, "equipment", "equipped", slotId)
        if gemRecord then
            local socketCount = gemRecord.sockets or 0
            local socketWidth = socketCount * 8 + math.max(socketCount - 1, 0) * 2
            DrawGemSocketSquares(gemRecord, w2 - socketWidth - 7, 7, 8, 2)
        end

        if SellMode and equippedClass then
            draw.SimpleText("UNEQUIP FIRST", "Equip_Small",
                cx, h2 - 22, Color(220, 140, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
        end
    end

    btn:SetTooltip(GetGemTooltip(equippedClass, "equipment", "equipped", slotId) or slotInfo.name)
    btn.DoClick = function()
        if not equippedClass then return end
        if SellMode then
            chat.AddText(Color(220, 180, 120), "[Dota] Unequip this item before selling it.")
            surface.PlaySound("dota/ui_deny_cooldown.ogg")
            return
        end
        net.Start("Equip_RequestUnequip")
            net.WriteString(slotId)
        net.SendToServer()
    end
end

-- =========================================================
-- КОНТЕНТ
-- =========================================================
local function BuildContent(f)
    local w, h = f:GetWide(), f:GetTall()
    local margin = 20
    local topOffset = 60
    local bottomOffset = 100
    local contentH = h - topOffset - bottomOffset

    local ply = LocalPlayer()

    -- =========================================================
    -- SELL MODE
    -- =========================================================
    local sellBtn = vgui.Create("DButton", f)
    sellBtn:SetPos(margin, topOffset - 44)
    sellBtn:SetSize(160, 32)
    sellBtn:SetText("")
    sellBtn.Paint = function(self, w2, h2)
        local bg
        if SellMode then
            bg = self:IsHovered() and Color(180, 60, 60, 240) or Color(140, 40, 40, 230)
        else
            bg = self:IsHovered() and Color(60, 45, 50, 240) or Color(35, 25, 30, 230)
        end
        draw.RoundedBox(4, 0, 0, w2, h2, bg)
        surface.SetDrawColor(SellMode and Color(220, 80, 80) or Color(120, 80, 100))
        surface.DrawOutlinedRect(0, 0, w2, h2, 2)
        draw.SimpleText(
            SellMode and "● SELL MODE: ON" or "SELL MODE: OFF",
            "Equip_Item",
            w2 / 2, h2 / 2,
            SellMode and Color(255, 200, 200) or THEME.dim,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
        )
    end
    sellBtn.DoClick = function()
        SellMode = not SellMode
        surface.PlaySound("dota/Ui_buttonrollover.ogg")
        if IsValid(EquipmentFrame) then
            EquipmentFrame:Remove()
            EquipmentFrame = nil
            OpenEquipment()
        end
    end

    -- =========================================================
    -- ЛЕВАЯ ПАНЕЛЬ
    -- =========================================================
    local invW = 260
    local invPanel = vgui.Create("DPanel", f)
    invPanel:SetPos(margin, topOffset)
    invPanel:SetSize(invW, contentH)
    invPanel.Paint = function(_, w2, h2)
        DrawPanelFrame(2, 2, w2 - 4, h2 - 4)
    end

    -- =========================================================
    -- ВЕРХНЯЯ ПЛАШКА: GOLD / WEAPONS / EQUIPMENT (не скроллится)
    -- =========================================================
    local statsH = 78
    local statsPanel = vgui.Create("DPanel", invPanel)
    statsPanel:Dock(TOP)
    statsPanel:SetTall(statsH)
    statsPanel:DockMargin(6, 6, 6, 0)
    statsPanel.Paint = function(_, w2, h2)
        -- фон-плашка с рамкой
        draw.RoundedBox(3, 0, 0, w2, h2, Color(20, 24, 28, 230))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w2, h2, 1)
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(2, 2, w2 - 4, 1)

        local y = 4
        local padX = 10

        -- GOLD
        draw.SimpleText("GOLD", "Equip_Small", padX, y, THEME.dim,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(tostring(EquipmentData.gold or 0), "Equip_Stat",
            w2 - padX, y, THEME.gold,
            TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        y = y + 22

        -- WEAPONS
        local wepCount = CountWeapons(ply)
        local wepMax   = GetMaxWeapons()
        local wepCol   = (wepCount >= wepMax) and THEME.bad or THEME.value

        draw.SimpleText("WEAPONS", "Equip_Small", padX, y, THEME.dim,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(wepCount .. " / " .. wepMax, "Equip_Stat",
            w2 - padX, y, wepCol,
            TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        y = y + 22

        -- EQUIPMENT
        local eqCount = #(EquipmentData.inventory or {})
        local eqMax   = GetMaxEquipment()
        local eqCol   = (eqCount >= eqMax) and THEME.bad or THEME.value

        draw.SimpleText("EQUIPMENT", "Equip_Small", padX, y, THEME.dim,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(eqCount .. " / " .. eqMax, "Equip_Stat",
            w2 - padX, y, eqCol,
            TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    -- =========================================================
    -- СКРОЛЛ: список предметов
    -- =========================================================
    local invScroll = vgui.Create("DScrollPanel", invPanel)
    invScroll:Dock(FILL)
    invScroll:DockMargin(8, 8, 8, 8)

    -- Секция WEAPONS
    local wepHeader = invScroll:Add("DLabel")
    wepHeader:Dock(TOP)
    wepHeader:SetTall(24)
    wepHeader:DockMargin(0, 0, 0, 4)
    wepHeader:SetText("WEAPONS")
    wepHeader:SetFont("Equip_Label")
    wepHeader:SetTextColor(THEME.title)

    if IsValid(ply) then
        for _, wep in ipairs(ply:GetWeapons()) do
            if not IsValid(wep) then continue end
            local class = wep:GetClass()
            local isBase = (class == "weapon_book_throwing_kniver")

            local row = invScroll:Add("DButton")
            row:Dock(TOP)
            row:DockMargin(0, 0, 0, 2)
            row:SetTall(38)
            row:SetText("")

            row:SetTooltip(GetGemTooltip(class, "weapon", nil, nil, wep:EntIndex()) or class)
            row.Paint = function(self, w2, h2)
                if not IsValid(wep) then return end

                -- подсветка «сейчас в руках»
                local isActive = (IsValid(ply) and ply:GetActiveWeapon() == wep)

                local bg
                if isActive then
                    bg = Color(40, 55, 70, 240)
                elseif SellMode and self:IsHovered() and not isBase then
                    bg = Color(80, 40, 40, 240)
                elseif self:IsHovered() then
                    bg = Color(40, 45, 50, 240)
                else
                    bg = Color(20, 24, 28, 230)
                end
                draw.RoundedBox(2, 0, 0, w2, h2, bg)

                local borderCol
                if isActive then
                    borderCol = THEME.cornerTop
                elseif SellMode and not isBase then
                    borderCol = Color(180, 60, 60)
                else
                    borderCol = THEME.cornerSide
                end
                surface.SetDrawColor(borderCol)
                surface.DrawOutlinedRect(0, 0, w2, h2, 1)

                local iconSize = h2 - 6
                local iconX = 4
                local iconY = (h2 - iconSize) / 2

                draw.RoundedBox(2, iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, Color(0, 0, 0, 200))
                surface.SetDrawColor(80, 55, 110, 200)
                surface.DrawOutlinedRect(iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, 1)

                DrawWeaponVisual(iconX + iconSize / 2, iconY + iconSize / 2,
                    iconSize - 2, class, class, Color(180, 180, 200))

                local name = class
                if wep.GetPrintName then
                    local ok, n = pcall(wep.GetPrintName, wep)
                    if ok and n and n ~= "" then name = n end
                end

                local textLeft = iconX + iconSize + 6
                draw.SimpleText(name, "Equip_Item",
                    textLeft, 10, isActive and THEME.title or THEME.value,
                    TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                local gemRecord = FindGemItem(class, "weapon", nil, nil, wep:EntIndex())
                DrawGemSocketSquares(gemRecord, textLeft, 25, 8, 2)

                -- пометки справа
                local rightX = w2 - 8
                local rightY = h2 / 2

                if isBase then
                    draw.SimpleText("base", "Equip_Small",
                        rightX, rightY, THEME.dim,
                        TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                elseif isActive then
                    draw.SimpleText("● in hand", "Equip_Small",
                        rightX, rightY, THEME.cornerTop,
                        TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                elseif SellMode then
                    local sellPrice = GetWeaponSellPrice(class)
                    draw.SimpleText("+" .. sellPrice .. "g", "Equip_Small",
                        rightX, rightY, THEME.gold,
                        TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                end
            end

            row.DoClick = function()
                if not IsValid(ply) or not IsValid(wep) then return end

                -- SellMode: продажа (только не базовый)
                if SellMode then
                    if isBase then
                        chat.AddText(THEME.dim, "[Dota] The rusty knife cannot be sold.")
                        surface.PlaySound("dota/ui_deny_cooldown.ogg")
                        return
                    end
                    net.Start("Equip_SellWeapon")
                        net.WriteString(class)
                    net.SendToServer()
                    return
                end

                -- Обычный режим: переключение на оружие
                -- Обычный режим: переключение на оружие
                if isBase or ply:GetActiveWeapon() ~= wep then
                    RunConsoleCommand("use", class)
                end
            end
        end
    end

    -- Секция EQUIPMENT
    local eqHeader = invScroll:Add("DLabel")
    eqHeader:Dock(TOP)
    eqHeader:SetTall(24)
    eqHeader:DockMargin(0, 12, 0, 4)
    eqHeader:SetText("EQUIPMENT")
    eqHeader:SetFont("Equip_Label")
    eqHeader:SetTextColor(THEME.title)

    for inventoryIndex, classname in ipairs(EquipmentData.inventory or {}) do
        local def = EQUIPMENT.Definitions[classname]
        if not def then continue end
        local rarityColor = RARITY[def.rarity or "common"] or RARITY.common
        local isNeutral  = (def.neutral == true)
        -- Продажа разрешена ВСЕМ, но у нейтральных в SellMode показываем «Discard» вместо цены
        local canSell    = true

        local row = invScroll:Add("DButton")
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 2)
        row:SetTall(40)
        row:SetText("")

        row:SetTooltip(GetGemTooltip(classname, "equipment", "inventory", nil, inventoryIndex) or def.name)
        row.Paint = function(self, w2, h2)
            local bg
            if SellMode and canSell and self:IsHovered() then
                bg = Color(80, 40, 40, 240)
            elseif SellMode and not canSell then
                bg = Color(35, 35, 40, 230)
            else
                bg = self:IsHovered() and Color(40, 45, 50, 240) or Color(20, 24, 28, 230)
            end
            draw.RoundedBox(2, 0, 0, w2, h2, bg)
            surface.SetDrawColor(
                SellMode and canSell and Color(180, 60, 60) or
                (SellMode and not canSell and Color(90, 90, 90) or rarityColor.r),
                rarityColor.g, rarityColor.b, 200
            )
            surface.DrawOutlinedRect(0, 0, w2, h2, 1)

            local iconSize = h2 - 6
            local iconX = 4
            local iconY = (h2 - iconSize) / 2

            draw.RoundedBox(2, iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, Color(0, 0, 0, 200))
            surface.SetDrawColor(rarityColor.r, rarityColor.g, rarityColor.b, 220)
            surface.DrawOutlinedRect(iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, 1)

            DrawEquipVisual(iconX + iconSize / 2, iconY + iconSize / 2,
                iconSize - 2, classname, def, rarityColor)

            local textLeft = iconX + iconSize + 6
            draw.SimpleText(def.name, "Equip_Item",
                textLeft, 10, rarityColor,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local gemRecord = FindGemItem(classname, "equipment", "inventory", nil, inventoryIndex)
            DrawGemSocketSquares(gemRecord, textLeft, 25, 8, 2)

            draw.SimpleText(def.slot, "Equip_Small",
                w2 - 8, h2 / 2, THEME.dim,
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            if SellMode then
                if def.no_sell then
                    draw.SimpleText("CANNOT SELL", "Equip_Small",
                        w2 - 8, 6, Color(220, 100, 100),
                        TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
                elseif isNeutral then
                    draw.SimpleText("DISCARD (0g)", "Equip_Small",
                        w2 - 8, 6, Color(180, 180, 100),
                        TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
                else
                    local sellPrice = GetEquipmentSellPrice(classname)
                    draw.SimpleText("+" .. sellPrice .. "g", "Equip_Small",
                        w2 - 8, 6, THEME.gold,
                        TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
                end
            end
        end

        row.DoClick = function()
            if SellMode then
                if def.no_sell then
                    chat.AddText(Color(220, 100, 100), "[Dota] This item cannot be sold.")
                    surface.PlaySound("dota/ui_deny_cooldown.ogg")
                    return
                end
                net.Start("Equip_SellEquipment")
                    net.WriteString(classname)
                net.SendToServer()
            else
                net.Start("Equip_RequestEquip")
                    net.WriteString(classname)
                net.SendToServer()
            end
        end
    end

    -- =========================================================
    -- АКТИВНЫЙ ПРЕДМЕТ
    -- =========================================================
    local actives = EQUIPMENT.GetActiveItems and EQUIPMENT.GetActiveItems(EquipmentData.equipped) or {}
    if #actives > 0 then
        local actHeader = invScroll:Add("DLabel")
        actHeader:Dock(TOP)
        actHeader:SetTall(24)
        actHeader:DockMargin(0, 12, 0, 4)
        actHeader:SetText("ACTIVE ITEM")
        actHeader:SetFont("Equip_Label")
        actHeader:SetTextColor(THEME.title)

        for _, item in ipairs(actives) do
            local def = item.def
            local isSelected = (EquipmentData.activeSlot == item.slot)
            local rarityColor = RARITY[def.rarity or "common"] or RARITY.common

            local row = invScroll:Add("DButton")
            row:Dock(TOP)
            row:DockMargin(0, 0, 0, 2)
            row:SetTall(32)
            row:SetText("")

            row.Paint = function(self, w2, h2)
                local bg = isSelected and Color(60, 100, 60, 240)
                    or (self:IsHovered() and Color(40, 45, 50, 240) or Color(20, 24, 28, 230))
                draw.RoundedBox(2, 0, 0, w2, h2, bg)
                surface.SetDrawColor(rarityColor.r, rarityColor.g, rarityColor.b, 200)
                surface.DrawOutlinedRect(0, 0, w2, h2, 1)

                local iconSize = h2 - 6
                local iconX = 4
                local iconY = (h2 - iconSize) / 2

                draw.RoundedBox(2, iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, Color(0, 0, 0, 200))
                surface.SetDrawColor(rarityColor.r, rarityColor.g, rarityColor.b, 220)
                surface.DrawOutlinedRect(iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, 1)

                DrawEquipVisual(iconX + iconSize / 2, iconY + iconSize / 2,
                    iconSize - 2, item.class, def, rarityColor)

                local textLeft = iconX + iconSize + 6
                draw.SimpleText(def.name, "Equip_Item",
                    textLeft, h2 / 2,
                    isSelected and Color(200, 255, 200) or rarityColor,
                    TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(isSelected and "● selected" or "select",
                    "Equip_Small", w2 - 8, h2 / 2, THEME.dim,
                    TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end

            row.DoClick = function()
                net.Start("Equip_RequestSetActive")
                    net.WriteString(isSelected and "" or item.slot)
                net.SendToServer()
            end
        end
    end

    -- =========================================================
    -- КОЛОНКИ
    -- =========================================================
    local slotW      = 160
    local slotH      = 52
    local slotGap    = 4
    local edgeGap    = 6
    local columnGap  = 16

    local leftSlotsX  = margin + invW + columnGap
    local rightSlotsX = w - margin - slotW

    local centerX = leftSlotsX + slotW + edgeGap
    local centerW = rightSlotsX - edgeGap - centerX
    local centerH = contentH

    local modelPanel = vgui.Create("DModelPanel", f)
    modelPanel:SetPos(centerX/1.75, topOffset-210)
    modelPanel:SetSize(centerW*1.75, centerH*1.75)
    if IsValid(ply) then modelPanel:SetModel(ply:GetModel()) end

    function modelPanel:LayoutEntity(ent)
        local t = CurTime()
        ent:SetAngles(Angle(0, math.sin(t * 0.5) * 30, 0))
        local seq = ent:LookupSequence("Idle_all_01")
        if seq < 0 then seq = ent:LookupSequence("idle_all_01") end
        if seq < 0 then seq = ent:LookupSequence("Idle") end
        if seq < 0 then seq = ent:LookupSequence("idle") end
        if seq >= 0 then ent:SetSequence(seq) end
    end

    modelPanel:SetFOV(40)
    do
        local ent = modelPanel.Entity
        if IsValid(ent) then
            local mn, mx = ent:GetRenderBounds()
            local size = math.max(mn:Distance(mx), 1)
            modelPanel:SetCamPos(Vector(size * 1.6, 0, size * 0.55))
            modelPanel:SetLookAt(Vector(0, 0, size * 0.5))
        end
    end

    local function LayoutColumn(slotIds, colX)
        local totalH = #slotIds * slotH + (#slotIds - 1) * slotGap
        local startY = topOffset + (centerH - totalH) / 2
        for i, slotId in ipairs(slotIds) do
            local y = startY + (i - 1) * (slotH + slotGap)
            BuildSlotButton(f, slotId, colX, y, slotW, slotH)
        end
    end

    LayoutColumn(EQUIPMENT.LeftSlots,  leftSlotsX)
    LayoutColumn(EQUIPMENT.RightSlots, rightSlotsX)

    -- =========================================================
    -- СВОДКА БАФФОВ (без изменений)
    -- =========================================================
    local buffsPanel = vgui.Create("DPanel", f)
    buffsPanel:SetPos(margin, h - bottomOffset + 5)
    buffsPanel:SetSize(w - margin * 2, 64)
    buffsPanel.Paint = function(_, w2, h2)
        DrawPanelFrame(2, 2, w2 - 4, h2 - 4)
        local b = EquipmentData.buffs or {}
        local dmgNet = (b.damage or 0) - (b.damage_pen or 0)

        local parts1 = {}
        if (b.health or 0) ~= 0 then parts1[#parts1+1] = "+" .. b.health .. " HP" end
        if (b.armor  or 0) ~= 0 then parts1[#parts1+1] = "+" .. b.armor  .. " Armor" end
        if (b.mana   or 0) ~= 0 then parts1[#parts1+1] = "+" .. b.mana   .. " Mana" end
        if dmgNet    ~= 0 then
            parts1[#parts1+1] = (dmgNet > 0 and "+" or "") .. dmgNet .. " Damage"
        end
        if (b.speed  or 0) ~= 0 then parts1[#parts1+1] = "+" .. b.speed  .. "% Speed" end

        local line1 = #parts1 > 0 and table.concat(parts1, "   ") or "No bonuses."

        local parts2 = {}
        if (b.regen or 0) > 0 then parts2[#parts2+1] = string.format("Regen +%.1f%%/s", b.regen * 100) end
        if (b.regen_flat or 0) > 0 then parts2[#parts2+1] = string.format("+%d HP/s", b.regen_flat) end
        if (b.armor_regen or 0) > 0 then parts2[#parts2+1] = string.format("+%d Armor/s", b.armor_regen) end
        if (b.mana_regen or 0) > 0 then parts2[#parts2+1] = string.format("Mana +%.1f/s", b.mana_regen) end
		        if (b.evasion or 0) > 0 then
            parts2[#parts2+1] = string.format("Evasion %.0f%%", b.evasion)
        end
        if (b.true_strike or 0) > 0 then
            parts2[#parts2+1] = string.format("True Strike %.0f%%", b.true_strike * 100)
        end
        if (b.block_chance or 0) > 0 and (b.block_flat or 0) > 0 then
            parts2[#parts2+1] = string.format("Block %d%% / -%d dmg",
                math.floor((b.block_chance or 0) * 100 + 0.5), b.block_flat)
        end
        if (b.lifesteal or 0) > 0 then parts2[#parts2+1] = string.format("Lifesteal %.0f%%", b.lifesteal * 100) end
        if (b.spell_lifesteal or 0) > 0 then parts2[#parts2+1] = string.format("Spell Lifesteal %.0f%%", b.spell_lifesteal * 100) end
        if (b.crit_chance or 0) > 0 and (b.crit_multi or 1) > 1 then
            parts2[#parts2+1] = string.format("Crit %.0f%% / x%.2f", b.crit_chance * 100, b.crit_multi)
        end
        if (b.bash_chance or 0) > 0 then parts2[#parts2+1] = string.format("Bash %.0f%%", b.bash_chance * 100) end
        if (b.radiance_dmg or 0) > 0 then parts2[#parts2+1] = string.format("Radiance %d/s", b.radiance_dmg) end
        if (b.mana_burn or 0) > 0 then parts2[#parts2+1] = string.format("Mana Burn %d", b.mana_burn) end
        if (b.gold_per_sec or 0) > 0 then parts2[#parts2+1] = string.format("+%dg/s", b.gold_per_sec) end
        if (b.tp_cd_reduce or 0) > 0 then parts2[#parts2+1] = string.format("TP CD -%ds", b.tp_cd_reduce) end
        if (b.creep_bonus or 0) > 0 then parts2[#parts2+1] = string.format("+%d vs Creeps", b.creep_bonus) end
        if (b.armlet_hp_drain or 0) > 0 then
            parts2[#parts2+1] = string.format("Unholy Rage: -%d HP/s, +%d dmg, +%d%% spd",
                b.armlet_hp_drain, b.armlet_potential_dmg or 0, b.armlet_potential_speed or 0)
        end

        local line2 = #parts2 > 0 and table.concat(parts2, "   ") or ""

        draw.SimpleText(line1, "Equip_Label", w2 / 2, 14, THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if line2 ~= "" then
            draw.SimpleText(line2, "Equip_Small", w2 / 2, 40, THEME.dim,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

-- =========================================================
-- ОТКРЫТИЕ
-- =========================================================
function OpenEquipment()
    if IsValid(EquipmentFrame) then return end

    local f = vgui.Create("DFrame")
    EquipmentFrame = f
    f:SetSize(math.min(1150, ScrW() * 0.94), math.min(780, ScrH() * 0.94))
    f:Center()
    f:SetTitle("")
    f:ShowCloseButton(false)
    f:MakePopup()

    f.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
        draw.SimpleTextOutlined(
            "EQUIPMENT", "Equip_Title",
            w / 2, 12, THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 46, w - 40, 1)
    end

    f.OnRemove = function()
        if EquipmentFrame == f then EquipmentFrame = nil end
    end

    f.OnKeyCodePressed = function(self, key)
        local equipKey = GetEquipKey()
        if key == equipKey then
            if CurTime() < (BOOK_DOTA._nextEquipToggle or 0) then return true end
            BOOK_DOTA._nextEquipToggle = CurTime() + 0.2
            self:Remove()
            return true
        end
        if key == KEY_ESCAPE then
            self:Remove()
            return true
        end
    end

    -- СНАЧАЛА создаем контент (панели, модель, слоты)
    BuildContent(f)

    -- ЗАТЕМ создаем крестик, чтобы он был ПОВЕРХ всех остальных элементов
    local close = vgui.Create("DButton", f)
    close:SetSize(30, 30)
    close:SetPos(f:GetWide() - 38, 8)
    close:SetText("")
    close.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(140, 50, 50, 240) or Color(60, 30, 35, 230))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("X", "DermaDefaultBold", w / 2, h / 2, THEME.value, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = function() 
        f:Remove() 
        surface.PlaySound("dota/Ui_buttonclick.ogg")
    end
    
    -- Выводим крестик на передний план
    close:MoveToFront()
end
-- =========================================================
-- СЕТЬ
-- =========================================================
net.Receive("Equip_SyncFull", function()
    local data = net.ReadTable()
    if not data then return end
    EquipmentData.inventory   = data.inventory  or {}
    EquipmentData.equipped    = data.equipped   or {}
    EquipmentData.buffs       = data.buffs      or {}
	-- Экспортируем для HUD (мана, золото)
BOOK_DOTA.EquipData = EquipmentData
    EquipmentData.activeSlot  = data.activeSlot or ""
    EquipmentData.activeCdEnd = data.activeCdEnd or 0
    EquipmentData.gold        = data.gold or 0

    if IsValid(EquipmentFrame) then
        EquipmentFrame:Remove()
        EquipmentFrame = nil
        OpenEquipment()
    end
end)

net.Receive("Equip_SellResult", function()
    local success = net.ReadBool()
    local message = net.ReadString()
    if message and message ~= "" then
        chat.AddText(success and Color(120, 220, 120) or Color(220, 100, 100), "[Dota] " .. message)
    end
    if success then
        surface.PlaySound("dota/ui_buy.ogg")
    else
        surface.PlaySound("dota/ui_deny_cooldown.ogg")
    end
end)

local function ToggleEquipment()
    if IsValid(EquipmentFrame) then
        EquipmentFrame:Remove()
        SellMode = false
        return
    end
    if IsValid(_G.BookDotaShopFrame) then return end
    if IsValid(_G._BookDotaInfoFrame) then return end
    OpenEquipment()
end

hook.Add("PlayerButtonDown", "Equip_OpenInventory", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if button ~= GetEquipKey() then return end

    local focus = vgui.GetKeyboardFocus()
    if vgui.CursorVisible() and IsValid(focus) and focus ~= EquipmentFrame then
        if not IsValid(EquipmentFrame) then return end
    end

    if CurTime() < (BOOK_DOTA._nextEquipToggle or 0) then return end
    BOOK_DOTA._nextEquipToggle = CurTime() + 0.2
    ToggleEquipment()
end)

concommand.Add("dota_equipment", function() ToggleEquipment() end)

hook.Add("ShutDown", "Equip_Cleanup", function()
    if IsValid(EquipmentFrame) then EquipmentFrame:Remove() end
end)

-- =========================================================
-- HUD: активный предмет
-- =========================================================
local function GetActiveKeyName()
    local cv = GetConVar("bookdota_bind_active")
    if not cv then return "R" end
    local code = tonumber(cv:GetString())
    if not code then return "R" end
    local name = input.GetKeyName(code)
    if not name or name == "" then return "R" end
    return string.upper(name)
end

local function GetBindKeyName(cvarName, fallback)
    local cv = GetConVar(cvarName)
    if not cv then return fallback or "?" end
    local code = tonumber(cv:GetString())
    if not code then return fallback or "?" end
    local name = input.GetKeyName(code)
    if not name or name == "" then return fallback or "?" end
    return string.upper(name)
end

hook.Add("HUDPaint", "BookDota_ActiveItemHUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    if ply:GetNWBool("InLobby", false) then return end
    local t = ply:Team()
    if t ~= 2 and t ~= 3 then return end

    local BOX = 64
    local TP_BX = 20 + 270 + 16 + 96 + 16
    local TP_BY = ScrH() - 20 - 96 + (96 - BOX) / 2
    local MANA_GAP = 40

    local defaultAX = TP_BX + BOX + MANA_GAP
    local ax, ay = defaultAX, TP_BY
    if BOOK_DOTA.HUDLayout and BOOK_DOTA.HUDLayout.GetPosition then
        ax, ay = BOOK_DOTA.HUDLayout.GetPosition("activeitem", defaultAX, TP_BY)
    end
    local cx = ax + BOX / 2
    local cy = ay + BOX / 2

    local slot = EquipmentData.activeSlot or ""
    local classname = (slot ~= "") and EquipmentData.equipped[slot] or nil
    local def = classname and EQUIPMENT.Definitions[classname] or nil
    local active = def and def.active or nil

    local teamCol = t == 2 and Color(200, 40, 40) or Color(60, 200, 80)
    local bgCol = Color(12, 14, 16, 240)
    local frameCol = Color(45, 50, 55, 255)

    draw.RoundedBox(4, ax - 3, ay - 3, BOX + 6, BOX + 6, Color(0, 0, 0, 180))
    draw.RoundedBox(3, ax - 1, ay - 1, BOX + 2, BOX + 2, frameCol)
    draw.RoundedBox(2, ax, ay, BOX, BOX, bgCol)
    surface.SetDrawColor(teamCol)
    surface.DrawRect(ax, ay, BOX, 2)

    -- =====================================================
    -- Подсказки биндов переключения под квадратом:
    -- [ Z ]   [ X ]
    -- =====================================================
    local NAV_BOX = 24
    local NAV_GAP = 6
    local navTotalW = NAV_BOX * 2 + NAV_GAP
    local navBaseX  = ax + (BOX - navTotalW) / 2
    local navY      = ay + BOX + 4

    local prevKey = GetBindKeyName("bookdota_bind_active_prev", "Z")
    local nextKey = GetBindKeyName("bookdota_bind_active_next", "X")

    local function DrawNavBox(nx, label)
        -- тень + рамка в стиле остальных HUD-боксов
        draw.RoundedBox(3, nx - 2, navY - 2, NAV_BOX + 4, NAV_BOX + 4, Color(0, 0, 0, 160))
        draw.RoundedBox(2, nx - 1, navY - 1, NAV_BOX + 2, NAV_BOX + 2, frameCol)
        draw.RoundedBox(1, nx,     navY,     NAV_BOX,     NAV_BOX,     bgCol)

        -- цветная полоска команды сверху
        surface.SetDrawColor(teamCol.r, teamCol.g, teamCol.b, 200)
        surface.DrawRect(nx, navY, NAV_BOX, 2)

        draw.SimpleTextOutlined(
            label,
            "BookDota_ActiveNavKey",
            nx + NAV_BOX / 2, navY + NAV_BOX / 2,
            teamCol,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 220)
        )
    end

    DrawNavBox(navBaseX,                       prevKey)
    DrawNavBox(navBaseX + NAV_BOX + NAV_GAP,   nextKey)

    local keyName = GetActiveKeyName()

    if not active then
        draw.SimpleTextOutlined("—", "BookDota_ActiveNum", cx, cy - 4,
            Color(100, 100, 100, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))
        draw.SimpleTextOutlined(keyName, "BookDota_ActiveSmall", cx, ay + BOX - 12,
            Color(90, 90, 90, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))
        return
    end

    local now = CurTime()
    local left = math.max(0, (EquipmentData.activeCdEnd or 0) - now)
    local manaCost = active.mana_cost or 0

    if manaCost > 0 then
        local currentMana = ply:GetAmmoCount("book_mana")
        local hasMana = currentMana >= manaCost
        local manaCol = hasMana and Color(100, 200, 255, 245) or Color(255, 80, 80, 245)

        -- Стоимость маны отдельной плашкой над иконкой активного предмета.
        local manaText = tostring(manaCost)
        surface.SetFont("Equip_Small")
        local textW, textH = surface.GetTextSize(manaText)
        local badgeW = textW + 12
        local badgeH = textH + 4
        local badgeX = cx - badgeW / 2
        local badgeY = ay - badgeH - 5

        draw.RoundedBox(3, badgeX - 1, badgeY - 1, badgeW + 2, badgeH + 2,
            Color(0, 0, 0, 210))
        draw.RoundedBox(2, badgeX, badgeY, badgeW, badgeH,
            Color(12, 18, 24, 245))
        surface.SetDrawColor(manaCol.r, manaCol.g, manaCol.b, 230)
        surface.DrawOutlinedRect(badgeX, badgeY, badgeW, badgeH, 1)
        draw.SimpleTextOutlined(manaText, "Equip_Small",
            cx, badgeY + badgeH / 2, manaCol,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 230))
    end

    if left > 0 then
        DrawEquipVisual(cx, cy - 4, BOX * 0.55, classname, def, Color(120, 120, 130, 120))
        draw.RoundedBox(2, ax, ay, BOX, BOX, Color(0, 0, 0, 120))
        local text = left >= 60
            and string.format("%d:%02d", math.floor(left/60), math.floor(left%60))
            or tostring(math.ceil(left))
        draw.SimpleTextOutlined(text, "BookDota_ActiveNum", cx, cy,
            Color(255, 255, 255, 240), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 255))
        draw.SimpleTextOutlined("COOLDOWN", "BookDota_ActiveSmall", cx, ay + 8,
            Color(180, 180, 190, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0, 0, 0, 220))
else
    local rarityCol = RARITY[def.rarity or "common"] or RARITY.common

    DrawEquipVisual(cx, cy - 4, BOX * 0.55, classname, def, rarityCol)

    local bottomText = keyName
    local bottomColor = teamCol

    -- SABATONS OF MORDIGGIAN
    if active.sabatons_toggle then
        local isSabatonsActive = ply:GetNWBool(
            "BookDota_SabatonsActive",
            false
        )

        if isSabatonsActive then
            bottomText = "UNHOLY RAGE"
            bottomColor = Color(255, 80, 60)
        else
            bottomText = "INACTIVE"
            bottomColor = Color(150, 150, 150)
        end
    end

    draw.SimpleTextOutlined(
        bottomText,
        "BookDota_ActiveSmall",
        cx,
        ay + BOX - 12,
        bottomColor,
        TEXT_ALIGN_CENTER,
        TEXT_ALIGN_CENTER,
        1,
        Color(0, 0, 0, 200)
    )
end
end)

net.Receive("Equip_ApplyPush", function()
    local vel = net.ReadVector()
    print("[Push client] GOT vel =", tostring(vel))
end)

local nextRadianceParticle = 0

hook.Add("Think", "Equip_RadianceFX", function()
    local now = CurTime()
    if now < nextRadianceParticle then return end
    nextRadianceParticle = now + 0.05

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply.Equipped then continue end
        local hasRadiance = false
        for _, c in pairs(ply.Equipped) do
            local d = EQUIPMENT.Definitions[c]
            if d and d.radiance then hasRadiance = true break end
        end
        if not hasRadiance then continue end

        local emitter = ParticleEmitter(ply:GetPos())
        if emitter then
            local p = emitter:Add("particle/fire", ply:GetPos() + VectorRand() * 200 + Vector(0,0,20))
            if p then
                p:SetDieTime(0.8)
                p:SetStartSize(20)
                p:SetEndSize(1)
                p:SetStartAlpha(120)
                p:SetEndAlpha(0)
                p:SetColor(255, 100, 30)
                p:SetVelocity(VectorRand() * 20 + Vector(0,0,10))
            end
            emitter:Finish()
        end
    end
end)

hook.Add("CreateMove", "Equip_StunBlockMove", function(cmd)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_Stunned", false) then return end
    cmd:RemoveKey(IN_FORWARD) cmd:RemoveKey(IN_BACK)
    cmd:RemoveKey(IN_MOVELEFT) cmd:RemoveKey(IN_MOVERIGHT)
    cmd:RemoveKey(IN_JUMP) cmd:RemoveKey(IN_DUCK)
    cmd:RemoveKey(IN_ATTACK) cmd:RemoveKey(IN_ATTACK2)
end)

hook.Add("Think", "Equip_ShadowBladeVisual", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_ShadowBlade", false) then return end
    local vm = ply:GetViewModel()
    if IsValid(vm) then vm:SetColor(Color(255, 255, 255, 80)) end
end)

hook.Add("PostDrawViewModel", "Equip_ShadowBladeVMReset", function(vm, ply, weapon)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_ShadowBlade", false) then
        if IsValid(vm) then vm:SetColor(Color(255, 255, 255, 255)) end
    end
end)

timer.Create("Equip_GoldRefresh", 0.5, 0, function()
    if not IsValid(EquipmentFrame) then return end
    net.Start("Equip_RequestGold")
    net.SendToServer()
end)

net.Receive("Equip_SyncGold", function()
    EquipmentData.gold = net.ReadUInt(16)
    -- Gold is drawn from EquipmentData inside the existing panel Paint;
    -- don't destroy and rebuild the entire Q inventory every half-second.
end)


-- =========================================================
-- ACTIVE AURAS HUD
-- Shows only aura effects that currently apply to the local player.
-- =========================================================
local ActiveAuraHUD = {}

net.Receive("Equip_ActiveAuras", function()
    ActiveAuraHUD = net.ReadTable() or {}
end)

local ACTIVE_AURA_INFO = {
    assault_cuirass = { name = "Assault Cuirass", icon = "dota/assault_cuirass.png", color = Color(190, 205, 220) },
    vladmirs_offering = { name = "Vladmir's Offering", icon = "dota/vladmirs_offering.png", color = Color(190, 65, 65) },
    ristuls_devotion = { name = "Ristul's Devotion", icon = "dota/ristuls_devotion.png", color = Color(190, 75, 220) },
    radiance = { name = "Radiance", icon = "dota/radiance.png", color = Color(255, 175, 55) },
    fountain_regen = { name = "Fountain Regeneration", icon = "icon16/heart.png", color = Color(100, 220, 130) },
    outpost_regen = { name = "Outpost Regeneration", icon = "icon16/flag_blue.png", color = Color(100, 180, 255) },
}
local ActiveAuraMaterials = {}

local function GetActiveAuraMaterial(path)
    if ActiveAuraMaterials[path] ~= nil then return ActiveAuraMaterials[path] or nil end
    local mat = Material(path, "smooth mips")
    if not mat or mat:IsError() then
        ActiveAuraMaterials[path] = false
        return nil
    end
    ActiveAuraMaterials[path] = mat
    return mat
end

hook.Add("HUDPaint", "BookDota_ActiveAurasHUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() or ply:GetNWBool("InLobby", false) then return end
    local team = ply:Team()
    if team ~= 2 and team ~= 3 then return end

    local order = {
        "assault_cuirass",
        "vladmirs_offering",
        "ristuls_devotion",
        "fountain_regen",
        "outpost_regen",
        "radiance",
    }
    local x, y = 22, ScrH() * 0.30
    local iconSize, rowH, panelW = 30, 36, 240
    local count = 0
    for _, id in ipairs(order) do
        if ActiveAuraHUD[id] then count = count + 1 end
    end
    if count == 0 then return end

    for _, id in ipairs(order) do
        if not ActiveAuraHUD[id] then continue end
        local info = ACTIVE_AURA_INFO[id]
        if not info then continue end

        draw.RoundedBox(3, x, y, panelW, rowH, Color(8, 10, 13, 205))
        surface.SetDrawColor(info.color.r, info.color.g, info.color.b, 230)
        surface.DrawOutlinedRect(x, y, panelW, rowH, 1)

        local mat = GetActiveAuraMaterial(info.icon)
        if mat then
            surface.SetMaterial(mat)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawTexturedRect(x + 3, y + 3, iconSize, iconSize)
        else
            draw.SimpleText(string.sub(info.name, 1, 1), "Equip_Item",
                x + iconSize / 2 + 3, y + rowH / 2, info.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        draw.SimpleText(info.name, "Equip_Small",
            x + iconSize + 10, y + rowH / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        y = y + rowH + 4
    end
end)

-- =========================================================
-- SILENCE HUD: показываем «SILENCED», пока висит Orchid/Bloodthorn
-- =========================================================
hook.Add("HUDPaint", "BookDota_SilenceHUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or wep.Base ~= "weapon_book_base" then return end

    -- Читаем время окончания тишины с сервера
    local endTime = ply:GetNWFloat("BookDota_SilenceEnd", 0)

    -- Если сейчас меньше endTime — тишина активна
    if CurTime() >= endTime then return end

    local left = endTime - CurTime()  -- сколько секунд осталось

    -- Рисуем плашку
    local w, h = 260, 46
    local x = ScrW() / 2 - w / 2
    local y = ScrH() * 0.62

    draw.RoundedBox(4, x, y, w, h, Color(60, 10, 10, 220))
    surface.SetDrawColor(200, 40, 40, 240)
    surface.DrawOutlinedRect(x, y, w, h, 2)

    draw.SimpleTextOutlined(
        string.format("SILENCED  %.1fs", left),
        "Equip_Title",
        x + w / 2, y + h / 2,
        Color(255, 120, 120),
        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 220)
    )
end)

-- =========================================================
-- BLINK DAGGER: WORLD LANDING PREVIEW
-- =========================================================
local function GetBlinkPreviewPosition(ply)
    local maxRange = math.max(ply:GetNWInt("BookDota_BlinkRange", 1200), 1)
    local eyePos = ply:EyePos()
    local aim = ply:GetAimVector()
    if not isvector(aim) or aim:LengthSqr() < 0.001 then return nil end
    aim:Normalize()

    local lookTrace = util.TraceLine({
        start = eyePos,
        endpos = eyePos + aim * maxRange,
        filter = ply,
        mask = MASK_SHOT
    })

    local candidate = lookTrace.HitPos
    if not lookTrace.Hit then
        candidate = eyePos + aim * maxRange
    else
        candidate = candidate - aim * 18
    end

    local groundTrace = util.TraceHull({
        start = candidate + Vector(0, 0, 256),
        endpos = candidate - Vector(0, 0, 768),
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        filter = ply,
        mask = MASK_PLAYERSOLID
    })

    if not groundTrace.Hit or groundTrace.HitSky
        or not groundTrace.HitNormal or groundTrace.HitNormal.z < 0.65 then
        return nil
    end

    local pos = groundTrace.HitPos + Vector(0, 0, 2)
    if ply:GetPos():DistToSqr(pos) > (maxRange * maxRange) then return nil end

    local clearTrace = util.TraceHull({
        start = pos,
        endpos = pos + Vector(0, 0, 1),
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        filter = ply,
        mask = MASK_PLAYERSOLID
    })
    if clearTrace.StartSolid or clearTrace.AllSolid then return nil end
    return pos
end

hook.Add("PostDrawTranslucentRenderables", "BookDota_BlinkSelectionMarker", function()
    if not IsValid(LocalPlayer()) then return end
    local ply = LocalPlayer()
    if not ply:Alive() or not ply:GetNWBool("BookDota_BlinkSelecting", false) then return end

    local pos = GetBlinkPreviewPosition(ply)
    if not pos then return end

    local pulse = 0.75 + math.sin(CurTime() * 6) * 0.2
    local markerColor = Color(80, 190, 255, 220)
    render.DrawWireframeSphere(pos + Vector(0, 0, 5), 22 * pulse, 16, 8, markerColor, true)
    render.DrawWireframeSphere(pos + Vector(0, 0, 5), 12, 12, 6, Color(180, 235, 255, 180), true)

    local ringPoints = 32
    local radius = 30 * pulse
    for i = 0, ringPoints - 1 do
        local a1 = math.rad((i / ringPoints) * 360)
        local a2 = math.rad(((i + 1) / ringPoints) * 360)
        local p1 = pos + Vector(math.cos(a1) * radius, math.sin(a1) * radius, 3)
        local p2 = pos + Vector(math.cos(a2) * radius, math.sin(a2) * radius, 3)
        render.DrawBeam(p1, p2, 2, 0, 1, markerColor)
    end
end)




// =========================================================
// BLACK KING BAR: visual-only 1.25x scale and golden glow
// =========================================================
hook.Add("PrePlayerDraw", "BookDota_BlackKingBarVisual", function(ply)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_BlackKingBarActive", false) then
        if ply._BookDotaBKBMatrixApplied then
            ply:DisableMatrix("RenderMultiply")
            ply._BookDotaBKBMatrixApplied = nil
        end
        return
    end

    if not ply._BookDotaBKBMatrix then
        local matrix = Matrix()
        matrix:Scale(Vector(1.25, 1.25, 1.25))
        ply._BookDotaBKBMatrix = matrix
    end
    if not ply._BookDotaBKBMatrixApplied then
        ply:EnableMatrix("RenderMultiply", ply._BookDotaBKBMatrix)
        ply._BookDotaBKBMatrixApplied = true
    end
    ply._BookDotaBKBColorApplied = true
    render.SetColorModulation(1, 0.86, 0.28)
end)

hook.Add("PostPlayerDraw", "BookDota_BlackKingBarVisualReset", function(ply)
    if not IsValid(ply) then return end
    if ply._BookDotaBKBColorApplied then
        render.SetColorModulation(1, 1, 1)
        ply._BookDotaBKBColorApplied = nil
    end
end)

hook.Add("PreDrawHalos", "BookDota_BlackKingBarGlow", function()
    local affected = {}
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:GetNWBool("BookDota_BlackKingBarActive", false) then
            affected[#affected + 1] = ply
        end
    end
    if #affected > 0 then
        halo.Add(affected, Color(255, 220, 65), 3, 3, 2, true, true)
    end
end)

-- =========================================================
-- NULLIFIER: purple particles around debuffed players.
-- The server replicates BookDota_NullifierVisual; particles
-- are created clientside to avoid networking every particle.
-- =========================================================
do
    local nextNullifierParticle = {}

    hook.Add("Think", "BookDota_NullifierPurpleParticles", function()
        local now = CurTime()

        for _, ply in ipairs(player.GetAll()) do
            if IsValid(ply) and ply:Alive()
                and ply:GetNWBool("BookDota_NullifierVisual", false) then

                if (nextNullifierParticle[ply] or 0) <= now then
                    nextNullifierParticle[ply] = now + 0.08

                    local center = ply:WorldSpaceCenter()
                    local emitter = ParticleEmitter(center)
                    if emitter then
                        for i = 1, 2 do
                            local pos = center + Vector(
                                math.Rand(-15, 15),
                                math.Rand(-15, 15),
                                math.Rand(-28, 28)
                            )
                            local particle = emitter:Add("sprites/light_glow02_add", pos)
                            if particle then
                                particle:SetVelocity(Vector(
                                    math.Rand(-22, 22),
                                    math.Rand(-22, 22),
                                    math.Rand(25, 65)
                                ))
                                particle:SetDieTime(math.Rand(0.35, 0.65))
                                particle:SetStartAlpha(210)
                                particle:SetEndAlpha(0)
                                particle:SetStartSize(math.Rand(3, 6))
                                particle:SetEndSize(0)
                                particle:SetColor(175, 65, 255)
                                particle:SetRoll(math.Rand(0, 360))
                                particle:SetRollDelta(math.Rand(-2, 2))
                                particle:SetAirResistance(25)
                                particle:SetGravity(Vector(0, 0, 12))
                            end
                        end
                        emitter:Finish()
                    end
                end
            else
                nextNullifierParticle[ply] = nil
            end
        end
    end)
end


-- =========================================================
-- GHOST SCEPTER / ETHEREAL BLADE: green particles around
-- players affected by Ghost Form. Both items share the same
-- replicated state, so this also covers Ethereal Blade hits.
-- =========================================================
do
    local nextGhostParticle = {}

    hook.Add("Think", "BookDota_GhostFormGreenParticles", function()
        local now = CurTime()

        for _, ply in ipairs(player.GetAll()) do
            if IsValid(ply) and ply:Alive()
                and ply:GetNWBool("BookDota_GhostScepterActive", false) then

                if (nextGhostParticle[ply] or 0) <= now then
                    nextGhostParticle[ply] = now + 0.08

                    local center = ply:WorldSpaceCenter()
                    local emitter = ParticleEmitter(center)
                    if emitter then
                        for i = 1, 2 do
                            local pos = center + Vector(
                                math.Rand(-15, 15),
                                math.Rand(-15, 15),
                                math.Rand(-28, 28)
                            )
                            local particle = emitter:Add("sprites/light_glow02_add", pos)
                            if particle then
                                particle:SetVelocity(Vector(
                                    math.Rand(-22, 22),
                                    math.Rand(-22, 22),
                                    math.Rand(25, 65)
                                ))
                                particle:SetDieTime(math.Rand(0.35, 0.65))
                                particle:SetStartAlpha(210)
                                particle:SetEndAlpha(0)
                                particle:SetStartSize(math.Rand(3, 6))
                                particle:SetEndSize(0)
                                particle:SetColor(65, 255, 95)
                                particle:SetRoll(math.Rand(0, 360))
                                particle:SetRollDelta(math.Rand(-2, 2))
                                particle:SetAirResistance(25)
                                particle:SetGravity(Vector(0, 0, 12))
                            end
                        end
                        emitter:Finish()
                    end
                end
            else
                nextGhostParticle[ply] = nil
            end
        end
    end)
end



-- =========================================================
-- DAGON: randomized, continuously writhing yellow-orange-red beams.
-- Every cast gets its own set of ray shapes and animation parameters.
-- =========================================================
do
    local dagonBeams = {}
    local dagonBeamMaterial = Material("cable/redlaser")
    local DAGON_BEAM_LIFETIME = 0.32

    net.Receive("BookDota_DagonBeam", function()
        local startPos = net.ReadVector()
        local endPos = net.ReadVector()
        local level = math.Clamp(net.ReadUInt(3), 1, 5)
        local rayCount = level
        local rays = {}

        for ray = 1, rayCount do
            -- Slightly randomized fan spread; each ray also gets a unique
            -- curve, vibration frequency and animation phase per cast.
            local baseSpread = (ray - (rayCount + 1) / 2) * 5
            rays[ray] = {
                spread = baseSpread + math.Rand(-3.5, 3.5),
                phase = math.Rand(0, math.pi * 2),
                phase2 = math.Rand(0, math.pi * 2),
                waveFreq = math.Rand(3.5, 7.5),
                detailFreq = math.Rand(8, 15),
                amplitude = math.Rand(5, 13),
                detailAmplitude = math.Rand(2, 5),
                shakeAmplitude = math.Rand(1.5, 4.5),
                shakeSpeed = math.Rand(18, 30),
                animSpeed = math.Rand(5, 10),
                verticalBias = math.Rand(-2.5, 2.5),
            }
        end

        dagonBeams[#dagonBeams + 1] = {
            startPos = startPos,
            endPos = endPos,
            rays = rays,
            dieTime = CurTime() + DAGON_BEAM_LIFETIME,
        }
    end)

    hook.Add("PostDrawTranslucentRenderables", "BookDota_DagonBeamVisual", function()
        local now = CurTime()
        render.SetMaterial(dagonBeamMaterial)

        for i = #dagonBeams, 1, -1 do
            local beam = dagonBeams[i]
            if now >= beam.dieTime then
                table.remove(dagonBeams, i)
                continue
            end

            local delta = beam.endPos - beam.startPos
            local length = delta:Length()
            if length <= 1 then
                table.remove(dagonBeams, i)
                continue
            end

            local direction = delta / length
            local reference = math.abs(direction.z) > 0.92
                and Vector(0, 1, 0) or Vector(0, 0, 1)
            local side = direction:Cross(reference):GetNormalized()
            local up = direction:Cross(side):GetNormalized()
            local segments = 24
            local fade = math.Clamp((beam.dieTime - now) / DAGON_BEAM_LIFETIME, 0, 1)

            for rayIndex, ray in ipairs(beam.rays) do
                local function BeamPoint(t)
                    -- Large irregular bends form the main crooked path.
                    local mainWave = math.sin(t * math.pi * ray.waveFreq
                        + ray.phase + now * ray.animSpeed) * ray.amplitude
                    local detailWave = math.sin(t * math.pi * ray.detailFreq
                        + ray.phase2 - now * ray.animSpeed * 1.7) * ray.detailAmplitude

                    -- Higher-frequency motion makes the beam visibly shake
                    -- and writhe instead of keeping a static lightning shape.
                    local shake = math.sin(t * math.pi * 19
                        + now * ray.shakeSpeed + ray.phase2) * ray.shakeAmplitude
                    local verticalWave = math.sin(t * math.pi * (ray.waveFreq + 2)
                        - ray.phase + now * ray.animSpeed * 1.3) * ray.amplitude * 0.45

                    local sideOffset = mainWave + detailWave + shake + ray.spread
                    local upOffset = verticalWave + ray.verticalBias
                        + math.cos(t * math.pi * 13 + ray.phase + now * ray.shakeSpeed * 0.7)
                            * ray.shakeAmplitude * 0.65

                    return beam.startPos + delta * t
                        + side * sideOffset + up * upOffset
                end

                for segment = 0, segments - 1 do
                    local t1 = segment / segments
                    local t2 = (segment + 1) / segments
                    local p1 = BeamPoint(t1)
                    local p2 = BeamPoint(t2)

                    local outerWidth = 12 + rayIndex * 0.4
                    render.DrawBeam(p1, p2, outerWidth, 0, 1, Color(220, 35, 10, 165 * fade))
                    render.DrawBeam(p1, p2, 7, 0, 1, Color(255, 115, 15, 230 * fade))
                    render.DrawBeam(p1, p2, 2.8, 0, 1, Color(255, 235, 95, 255 * fade))
                end
            end
        end
    end)
end
