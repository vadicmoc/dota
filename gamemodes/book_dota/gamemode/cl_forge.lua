EQUIPMENT = EQUIPMENT or {}
BOOK_DOTA = BOOK_DOTA or {}

surface.CreateFont("Forge_Title", { font = "Segoe UI", size = 30, weight = 900 })
surface.CreateFont("Forge_Head",  { font = "Segoe UI", size = 17, weight = 800 })
surface.CreateFont("Forge_Body",  { font = "Segoe UI", size = 15, weight = 500 })
surface.CreateFont("Forge_Small", { font = "Segoe UI", size = 13, weight = 700 })
surface.CreateFont("Forge_Tip",   { font = "Segoe UI", size = 14, weight = 600 })
surface.CreateFont("Forge_TipHd", { font = "Segoe UI", size = 18, weight = 900 })
surface.CreateFont("Forge_Stat",  { font = "Segoe UI", size = 14, weight = 700 })

local forgeFrame = nil
local FORGE_DATA = { gold = 0, recipes = {} }
local LAST_FORGE_SLOT = ""

-- =========================================================
-- ТЕМА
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

local RARITY = EQUIPMENT.RARITY_COLORS or {
    common    = Color(200, 200, 200),
    uncommon  = Color(80, 200, 80),
    rare      = Color(80, 150, 255),
    epic      = Color(200, 100, 255),
    legendary = Color(255, 180, 50),
}

local EQUIP_SLOT_ORDER = {
    { id = "",         name = "All" },
    { id = "helmet",   name = "Helmet" },
    { id = "amulet",   name = "Amulet" },
    { id = "chest",    name = "Chest" },
    { id = "gloves",   name = "Gloves" },
    { id = "accessory",name = "Accessory" },
    { id = "boots",    name = "Boots" },
    { id = "weapon",   name = "Weapon" },
    { id = "offhand",  name = "Off-hand" },
    { id = "ring",     name = "Ring" },
}

local ICON_CACHE = {}
local function GetItemIcon(class)
    if not class or class == "" then return nil end
    if ICON_CACHE[class] ~= nil then return ICON_CACHE[class] or nil end
    local path = "dota/" .. class .. ".png"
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

local function DrawItemIcon(x, y, w, h, class, fallbackCol, fallbackText)
    local mat = GetItemIcon(class)
    if mat then
        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(x, y, w, h)
        return true
    end
    if fallbackText and fallbackText ~= "" then
        draw.SimpleText(
            string.sub(fallbackText, 1, 1):upper(),
            "BookDota_HUD_Value",
            x + w / 2, y + h / 2,
            fallbackCol or THEME.value,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
        )
    end
    return false
end

local function FormatPercent(value)
    return string.format("%g%%", (tonumber(value) or 0) * 100)
end

-- Собираем характеристики экипировки из её определения.
-- В кузне отображаются только параметры экипировки, без данных SWEP.
local function GetEquipmentStatLines(def)
    if not istable(def) then return {} end

    local lines = {}
    local buffs = def.buffs or {}
    local buffNames = {
        health = "Health",
        armor = "Armor",
        damage = "Attack damage",
        speed = "Movement speed",
        mana = "Max mana",
    }

    for key, label in pairs(buffNames) do
        local value = tonumber(buffs[key]) or 0
        if value ~= 0 then
            local suffix = (key == "speed") and "%" or ""
            lines[#lines + 1] = string.format("%s: %+g%s", label, value, suffix)
        end
    end

    local function add(label, value, suffix)
        value = tonumber(value)
        if value and value ~= 0 then
            lines[#lines + 1] = string.format("%s: %g%s", label, value, suffix or "")
        end
    end

    add("Health regeneration", def.regen, "% max HP/sec")
    add("Health regeneration", def.regen_flat, " HP/sec")
    if istable(def.tranquil) then
        add("Health regeneration (after 6s without damage)", def.tranquil.regen_hp_per_sec, " HP/sec")
    end
    add("Armor regeneration", def.regen_armor_flat, " armor/sec")
    add("Armor regeneration cap", def.regen_armor_threshold, " armor")
    if def.aura_armor_regen and def.aura_armor_regen > 0 then
        add("Ally armor regeneration aura", def.aura_armor_regen, " armor/sec")
        add("Ally armor regeneration cap", def.aura_armor_regen_threshold or def.regen_armor_threshold, " armor")
    end
    add("Mana regeneration", def.mana_regen_per_sec, " mana/sec")
    if istable(def.aura) then
        add("Aura physical damage", def.aura.damage, "")
        add("Aura physical lifesteal", (def.aura.lifesteal or 0) * 100, "%")
        add("Aura spell lifesteal", (def.aura.spell_lifesteal or 0) * 100, "%")
        add("Aura mana regeneration", def.aura.mana_regen_per_sec, " mana/sec")
        add("Aura armor regeneration", def.aura.armor_regen, " armor/sec")
        add("Aura armor regeneration cap", def.aura.armor_cap, " armor")
        add("Aura radius", def.aura.radius, "")
    end
    add("Evasion", def.evasion, "%")
    add("Teleport cooldown reduction", def.teleport_cd_reduction, " sec")
    add("Bonus damage to creeps", def.creep_bonus, "")

    if istable(def.lifesteal) then
        add("Lifesteal", (def.lifesteal.percent or 0) * 100, "%")
    end
    if istable(def.spell_lifesteal) then
        add("Spell lifesteal", (def.spell_lifesteal.percent or 0) * 100, "%")
    end
    if istable(def.damage_block) then
        add("Damage block", def.damage_block.amount, " damage")
        add("Block chance", (def.damage_block.chance or 0) * 100, "%")
    end
    if def.mana_burn then
        add("Mana burn", def.mana_burn, " mana")
    end
    if def.gold_per_second then
        add("Bonus gold", def.gold_per_second, " gold/sec")
    end

    local active = def.active
    if istable(active) then
        local activeParts = {}
        if active.cooldown then activeParts[#activeParts + 1] = tostring(active.cooldown) .. "s cooldown" end
        if active.duration then activeParts[#activeParts + 1] = tostring(active.duration) .. "s duration" end
        if active.mana_cost then activeParts[#activeParts + 1] = tostring(active.mana_cost) .. " mana" end
        if active.range then activeParts[#activeParts + 1] = tostring(active.range) .. " range" end
        if #activeParts > 0 then
            lines[#lines + 1] = "Active: " .. table.concat(activeParts, "  •  ")
        else
            lines[#lines + 1] = "Active ability"
        end
    end

    if def.neutral then lines[#lines + 1] = "Neutral item" end
    if def.crafted then lines[#lines + 1] = "Crafted equipment" end

    return lines
end

local function CloseForge()
    if IsValid(forgeFrame) then forgeFrame:Remove() end
    forgeFrame = nil
end

-- =========================================================
-- КАСТОМНЫЙ ТУЛТИП (карточка предмета)
-- =========================================================
local tipFrame = nil

local function HideTip()
    if IsValid(tipFrame) then tipFrame:Remove() end
    tipFrame = nil
end

local function ShowItemTip(payload)
    HideTip()

    local w = 380
    local h = 230

    local f = vgui.Create("DPanel")
    tipFrame = f
    f:SetSize(w, h)
    f:SetMouseInputEnabled(false)
    f:SetKeyboardInputEnabled(false)
    f:SetDrawOnTop(true)

    -- Позиция: справа-снизу от курсора
    local cx, cy = gui.MousePos()
    local px, py = cx + 18, cy + 18
    if px + w > ScrW() then px = cx - w - 18 end
    if py + h > ScrH() then py = cy - h - 18 end
    f:SetPos(px, py)

    f.Paint = function(_, w2, h2)
        -- Фон + рамка в стиле HUD
        draw.RoundedBox(3, 0, 0, w2, h2, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w2, h2, 1)
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(2, 2, w2 - 4, 1)
        surface.SetDrawColor(THEME.cornerBot)
        surface.DrawRect(2, h2 - 3, w2 - 4, 1)

        local rarityCol = RARITY[payload.rarity or "common"] or THEME.value

        -- Иконка в углу
        draw.RoundedBox(2, 8, 8, 40, 40, Color(10, 12, 14, 255))
        surface.SetDrawColor(rarityCol.r, rarityCol.g, rarityCol.b, 220)
        surface.DrawOutlinedRect(8, 8, 40, 40, 1)
        DrawItemIcon(10, 10, 36, 36, payload.class, rarityCol, payload.name)

        -- Название
        draw.SimpleText(payload.name or "?", "Forge_TipHd",
            56, 10, rarityCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        -- Редкость + слот
        local subline = string.upper(payload.rarity or "common")
        if payload.slot and payload.slot ~= "" then
            subline = subline .. "  •  " .. string.upper(payload.slot)
        end
        draw.SimpleText(subline, "Forge_Small",
            56, 30, THEME.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        -- Разделитель
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(8, 54, w2 - 16, 1)

        -- Пустое описание не занимает место: характеристики поднимаются выше.
        local description = string.Trim(tostring(payload.desc or ""))
        if description ~= "" then
            draw.DrawText(description, "Forge_Tip",
                8, 60, THEME.value, TEXT_ALIGN_LEFT)
        end

        local statY = description ~= "" and 116 or 60
        for _, line in ipairs(payload.stats or {}) do
            draw.SimpleText(line, "Forge_Stat", 8, statY, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            statY = statY + 17
            if statY > h2 - 18 then break end
        end
    end
end

-- =========================================================
-- РЕЦЕПТ
-- =========================================================
local function BuildRecipeRow(parent, recipe)
    local resultDef = EQUIPMENT.Definitions and EQUIPMENT.Definitions[recipe.result]
    local rarityCol = RARITY[recipe.rarity or "common"] or THEME.value

    local ROW_H = 244
    local ICON_SIZE = 104
    local PAD = 10              -- было 8

    local row = vgui.Create("DPanel", parent)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, 8)
    row:SetTall(ROW_H)
    row.Paint = function(_, w, h)
        draw.RoundedBox(4, 0, 0, w, h, THEME.panelAlt)
        surface.SetDrawColor(rarityCol.r, rarityCol.g, rarityCol.b, 160)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(2, 2, w - 4, 1)
        surface.SetDrawColor(THEME.cornerBot)
        surface.DrawRect(2, h - 3, w - 4, 1)
    end

    -- =========================================================
    -- Иконка результата + тултип
    -- =========================================================
    local iconPanel = vgui.Create("DButton", row)
    iconPanel:SetText("")
    iconPanel.Paint = function(self, w, h)
        draw.RoundedBox(3, 0, 0, w, h, Color(10, 12, 14, 255))
        surface.SetDrawColor(rarityCol.r, rarityCol.g, rarityCol.b, 200)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        DrawItemIcon(4, 4, w - 8, h - 8, recipe.result, rarityCol, recipe.name)

        if self:IsHovered() then
            surface.SetDrawColor(255, 255, 255, 40)
            surface.DrawRect(0, 0, w, h)
        end
    end

    iconPanel.OnCursorEntered = function()
        ShowItemTip({
            class  = recipe.result,
            name   = recipe.name,
            rarity = recipe.rarity,
            slot   = resultDef and resultDef.slot or "",
            desc   = recipe.desc or "",
            stats  = GetEquipmentStatLines(resultDef),
        })
    end
    iconPanel.OnCursorExited = function()
        HideTip()
    end

    -- =========================================================
    -- Имя / описание
    -- =========================================================
    local name = vgui.Create("DLabel", row)
    name:SetFont("Equip_Item")
    name:SetTextColor(rarityCol)
    name:SetText(recipe.name .. "  (" .. (recipe.rarity or "common") .. ")")
    name:SetWrap(false)

    local slotLabel = vgui.Create("DLabel", row)
    slotLabel:SetFont("Forge_Small")
    slotLabel:SetTextColor(THEME.dim)
    slotLabel:SetText(string.upper((resultDef and resultDef.slot) or "EQUIPMENT") .. "  •  " .. string.upper(recipe.rarity or "common"))

    local recipeDescription = string.Trim(tostring(recipe.desc or ""))
    local hasDescription = recipeDescription ~= ""

    local desc = vgui.Create("DLabel", row)
    desc:SetFont("Equip_Small")
    desc:SetTextColor(THEME.value)
    desc:SetWrap(true)
    desc:SetText(recipeDescription)
    desc:SetVisible(hasDescription)

    local statsLabel = vgui.Create("DLabel", row)
    statsLabel:SetFont("Forge_Stat")
    statsLabel:SetTextColor(THEME.value)
    statsLabel:SetWrap(true)
    statsLabel:SetText(table.concat(GetEquipmentStatLines(resultDef), "\n"))

    -- =========================================================
    -- Ингредиенты + тултипы
    -- =========================================================
    local ingredients = recipe.ingredients or {}
    local ING_ICON = 22         -- было 18
    local ING_GAP = 10
    local ingPanels = {}

    for i, ing in ipairs(ingredients) do
        local ok = (ing.have or 0) >= (ing.need or 1)
        local col = ok and THEME.ok or THEME.bad

        local ingPanel = vgui.Create("DButton", row)
        ingPanel:SetText("")

        ingPanel.Paint = function(self, w, h)
            local mat = GetItemIcon(ing.class)
            if mat then
                surface.SetMaterial(mat)
                surface.SetDrawColor(255, 255, 255, 255)
                surface.DrawTexturedRect(0, 0, ING_ICON, ING_ICON)
            else
                draw.RoundedBox(2, 0, 0, ING_ICON, ING_ICON, THEME.panelAlt)
                surface.SetDrawColor(col.r, col.g, col.b, 200)
                surface.DrawOutlinedRect(0, 0, ING_ICON, ING_ICON, 1)
                draw.SimpleText(
                    string.sub(ing.name or "?", 1, 1):upper(),
                    "Equip_Small",
                    ING_ICON / 2, ING_ICON / 2, col,
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
                )
            end

            if self:IsHovered() then
                surface.SetDrawColor(255, 255, 255, 40)
                surface.DrawRect(0, 0, ING_ICON, ING_ICON)
            end

            -- Счётчик
            draw.SimpleText(
                string.format("%d/%d", ing.have or 0, ing.need or 1),
                "Equip_Small",
                ING_ICON + 6, ING_ICON / 2,
                col,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER
            )
        end

        ingPanel.OnCursorEntered = function()
            local ingDef = EQUIPMENT.Definitions and EQUIPMENT.Definitions[ing.class]
            ShowItemTip({
                class  = ing.class,
                name   = ing.name or ing.class,
                rarity = (ingDef and ingDef.rarity) or "common",
                slot   = (ingDef and ingDef.slot) or "",
                desc   = "Owned: " .. tostring(ing.have or 0) .. " / " .. tostring(ing.need or 1)
                    .. ((ingDef and string.Trim(tostring(ingDef.desc or "")) ~= "")
                        and ("\n" .. string.Trim(tostring(ingDef.desc))) or ""),
                stats  = GetEquipmentStatLines(ingDef),
            })
        end
        ingPanel.OnCursorExited = function()
            HideTip()
        end

        ingPanels[i] = ingPanel
    end

    local goldLbl = vgui.Create("DLabel", row)
    goldLbl:SetFont("Equip_Small")
    goldLbl:SetTextColor(THEME.gold)
    goldLbl:SetText(tostring(recipe.gold or 0))

    local goldIconSmall = vgui.Create("DImage", row)
    goldIconSmall:SetSize(14, 14)
    goldIconSmall:SetImage("dota/gold.png")

    local canCraft = (FORGE_DATA.gold or 0) >= (recipe.gold or 0)
    for _, ing in ipairs(ingredients) do
        if (ing.have or 0) < (ing.need or 1) then canCraft = false; break end
    end

    local btn = vgui.Create("DButton", row)
    btn:SetText("")
    btn.Paint = function(self, w, h)
        local bg = canCraft
            and (self:IsHovered() and THEME.btnHover or THEME.btn)
            or THEME.btnDeny
        draw.RoundedBox(4, 0, 0, w, h, bg)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText(
            canCraft and "CRAFT" or "MISSING",
            "Equip_Item",
            w / 2, h / 2,
            THEME.value,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
        )
    end
    btn.DoClick = function()
        if not canCraft then
            surface.PlaySound("dota/ui_deny_cooldown.ogg")
            return
        end
        net.Start("BookDota_Forge_Craft")
            net.WriteString(recipe.result)
        net.SendToServer()
        surface.PlaySound("dota/Ui_buttonclick.ogg")
    end

    -- =========================================================
    -- LAYOUT
    -- =========================================================
    row.PerformLayout = function(_, w, h)
        iconPanel:SetPos(PAD, (h - ICON_SIZE) / 2)
        iconPanel:SetSize(ICON_SIZE, ICON_SIZE)

        local leftX = PAD + ICON_SIZE + 14
        local rightPad = 12
        local btnW = 150
        local btnH = 36
        local btnX = w - rightPad - btnW
        local btnY = (h - btnH) / 2

        btn:SetPos(btnX, btnY)
        btn:SetSize(btnW, btnH)

        local textRight = btnX - 12
        local textW = math.max(textRight - leftX, 10)

        name:SetPos(leftX, 7)
        name:SetSize(textW, 26)

        slotLabel:SetPos(leftX, 31)
        slotLabel:SetSize(textW, 18)

        local statsY = hasDescription and 92 or 50
        if hasDescription then
            desc:SetPos(leftX, 50)
            desc:SetSize(textW, 40)
        end

        statsLabel:SetPos(leftX, statsY)
        statsLabel:SetSize(textW, 76)

        -- Ингредиенты
        local blockW = ING_ICON + 6 + 60
        local gap = ING_GAP
        local iy = hasDescription and 176 or 134
        local ix = leftX
        for _, ingPanel in ipairs(ingPanels) do
            if ix + blockW > textRight then
                ix = leftX
                iy = iy + 24
            end
            ingPanel:SetPos(ix, iy)
            ingPanel:SetSize(blockW, ING_ICON)
            ix = ix + blockW + gap
        end

        goldIconSmall:SetPos(leftX, h - 20)
        goldLbl:SetPos(leftX + 18, h - 22)
        goldLbl:SetSize(100, 18)
    end

    return row
end

-- =========================================================
-- КОНТЕНТ
-- =========================================================
local function RebuildForgeContent(f)
    if not IsValid(f) then return end
    if IsValid(f._content) then f._content:Remove() end

    local content = vgui.Create("DPanel", f)
    f._content = content
    content:SetPos(15, 70)
    content:SetSize(f:GetWide() - 30, f:GetTall() - 85)
    content.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end

    -- =========================================================
    -- ВЕРХНЯЯ ПАНЕЛЬ: ЗОЛОТО И БРОНЯ
    -- =========================================================
    local topBar = vgui.Create("DPanel", content)
    topBar:SetPos(8, 8)
    topBar:SetSize(content:GetWide() - 16, 48)
    topBar.Paint = function() end

    local goldBox = vgui.Create("DPanel", topBar)
    goldBox:SetPos(0, 6)
    goldBox:SetSize(280, 28)
    goldBox.Paint = function() end

    local goldIcon = vgui.Create("DImage", goldBox)
    goldIcon:SetPos(0, 4)
    goldIcon:SetSize(20, 20)
    goldIcon:SetImage("dota/gold.png")

    local goldLbl = vgui.Create("DLabel", goldBox)
    goldLbl:SetPos(28, 0)
    goldLbl:SetSize(240, 28)
    goldLbl:SetText("Your gold: " .. (FORGE_DATA.gold or 0))
    goldLbl:SetFont("Equip_Label")
    goldLbl:SetTextColor(THEME.gold)
    goldLbl:SetContentAlignment(4)

    local armorPanel = vgui.Create("DPanel", topBar)
    armorPanel:SetPos(topBar:GetWide() - 300, 4)
    armorPanel:SetSize(300, 40)
    armorPanel.Paint = function(_, w, h)
        draw.RoundedBox(3, 0, 0, w, h, THEME.panelAlt)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local armorLabel = vgui.Create("DLabel", armorPanel)
    armorLabel:SetPos(10, 10)
    armorLabel:SetSize(160, 20)
    armorLabel:SetText("Armor: ...")
    armorLabel:SetFont("Equip_Small")
    armorLabel:SetTextColor(THEME.dim)

    local buyArmorBtn = vgui.Create("DButton", armorPanel)
    buyArmorBtn:SetPos(175, 6)
    buyArmorBtn:SetSize(115, 28)
    buyArmorBtn:SetText("BUY")
    buyArmorBtn.Paint = function(self, w, h)
        local bg = self:IsHovered() and THEME.btnHover or THEME.btn
        draw.RoundedBox(3, 0, 0, w, h, bg)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText(self:GetText(), "Equip_Item", w / 2, h / 2, THEME.value,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    buyArmorBtn.DoClick = function()
        net.Start("BookDota_FountainArmorBuy")
        net.SendToServer()
        surface.PlaySound("dota/Ui_buttonclick.ogg")
        timer.Simple(0.1, function()
            net.Start("BookDota_FountainArmorRequest")
            net.SendToServer()
        end)
    end

    local armorData = { role = "", gold = 0, maxArmor = 0, nearForge = false, ready = false }
    net.Start("BookDota_FountainArmorRequest")
    net.SendToServer()

    local function RefreshArmorPanel()
        if not IsValid(armorLabel) or not IsValid(buyArmorBtn) then return end
        local lp = LocalPlayer()
        local curArmor = IsValid(lp) and lp:Armor() or 0
        local maxArmor = armorData.maxArmor or 100
        local cost = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.FOUNTAIN_ARMOR_BUY_COST) or 75
        armorLabel:SetText(string.format("Armor: %d / %d", curArmor, maxArmor))
        local canBuy = armorData.ready and armorData.nearForge and (curArmor < maxArmor) and (armorData.gold >= cost)
        if canBuy then
            buyArmorBtn:SetText("BUY: " .. cost .. "g")
            buyArmorBtn:SetEnabled(true)
        else
            buyArmorBtn:SetText("UNAVAILABLE")
            buyArmorBtn:SetEnabled(false)
        end
    end

    hook.Add("BookDota_Forge_ArmorData", "Forge_ArmorDataReceiver", function(data)
        armorData = data
        RefreshArmorPanel()
    end)
    RefreshArmorPanel()

    -- =========================================================
    -- ПОИСК
    -- =========================================================
    local searchEntry = vgui.Create("DTextEntry", content)
    searchEntry:SetPos(8, 64)
    searchEntry:SetSize(content:GetWide() - 16, 32)
    searchEntry:SetPlaceholderText("Search recipes...")
    searchEntry:SetFont("Equip_Item")

    -- =========================================================
    -- ФИЛЬТР ПО СЛОТАМ
    -- =========================================================
    local PopulateScroll

    local slotFilter = vgui.Create("DPanel", content)
    slotFilter:SetPos(8, 102)
    slotFilter:SetSize(content:GetWide() - 16, 36)
    slotFilter.Paint = function(_, w, h)
        draw.RoundedBox(3, 0, 0, w, h, THEME.panelAlt)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local slotFilterScroll = vgui.Create("DScrollPanel", slotFilter)
    slotFilterScroll:Dock(FILL)
    slotFilterScroll:DockMargin(4, 4, 4, 4)
    slotFilterScroll.Paint = function() end

    local slotRow = vgui.Create("DPanel", slotFilterScroll)
    slotRow:Dock(TOP)
    slotRow:SetTall(28)
    slotRow.Paint = function() end

    local prevX = 0
    for _, slotDef in ipairs(EQUIP_SLOT_ORDER) do
        local b = vgui.Create("DButton", slotRow)
        b:SetTall(26)
        b:SetText("")
        b._slot = slotDef.id
        b.Paint = function(self2, w2, h2)
            local selected = (LAST_FORGE_SLOT == self2._slot)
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
                w2 / 2, h2 / 2,
                selected and THEME.value or THEME.dim,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
            )
        end
        surface.SetFont("Equip_Small")
        local tw = surface.GetTextSize(slotDef.name) + 22
        b:SetSize(tw, 26)
        b:SetPos(prevX, 0)
        prevX = prevX + tw + 4

        b.DoClick = function()
            LAST_FORGE_SLOT = slotDef.id
            surface.PlaySound("dota/Ui_buttonrollover.ogg")
            PopulateScroll()
        end
    end
    slotRow:SetWide(math.max(prevX, 100))

    -- =========================================================
    -- СПИСОК РЕЦЕПТОВ
    -- =========================================================
    local scroll = vgui.Create("DScrollPanel", content)
    scroll:SetPos(8, 146)
    scroll:SetSize(content:GetWide() - 16, content:GetTall() - 154)
    scroll:DockPadding(4, 4, 4, 4)
    scroll.Paint = function() end

    PopulateScroll = function()
        scroll:Clear()
        local query = string.lower(searchEntry:GetValue() or "")
        local hasAny = false

        local function matchesSearch(recipe)
            if query == "" then return true end
            local nameStr = string.lower(recipe.name or "")
            if string.find(nameStr, query, 1, true) then return true end
            local descStr = string.lower(recipe.desc or "")
            if descStr ~= "" and string.find(descStr, query, 1, true) then return true end
            return false
        end

        for _, recipe in ipairs(FORGE_DATA.recipes) do
            local slotOk = true
            if LAST_FORGE_SLOT ~= "" then
                local def = EQUIPMENT.Definitions and EQUIPMENT.Definitions[recipe.result]
                local recipeSlot = def and def.slot
                slotOk = (recipeSlot == LAST_FORGE_SLOT)
            end
            if slotOk and matchesSearch(recipe) then
                hasAny = true
                BuildRecipeRow(scroll, recipe)
            end
        end

        if not hasAny then
            local empty = vgui.Create("DLabel", scroll)
            empty:Dock(TOP)
            empty:SetTall(40)
            empty:SetFont("Equip_Label")
            empty:SetTextColor(THEME.dim)
            empty:SetText(LAST_FORGE_SLOT ~= "" and "No recipes for this slot." or "No recipes found.")
        end
    end

    searchEntry.OnChange = PopulateScroll
    PopulateScroll()
end

-- =========================================================
-- ОТКРЫТИЕ
-- =========================================================
net.Receive("BookDota_Forge_Data", function()
    local data = net.ReadTable()
    if not data then return end
    FORGE_DATA = data

    if IsValid(forgeFrame) then
        RebuildForgeContent(forgeFrame)
        return
    end

    local f = vgui.Create("DFrame")
    forgeFrame = f
    f:SetSize(math.min(1320, ScrW() * 0.94), math.min(880, ScrH() * 0.94))
    f:Center()
    f:SetTitle("")
    f:ShowCloseButton(false)
    f:MakePopup()

    f.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        draw.SimpleTextOutlined(
            "FORGE", "Forge_Title",
            w / 2, 12,
            THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )

        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 50, w - 40, 1)
    end

    f.OnRemove = function()
        if forgeFrame == f then forgeFrame = nil end
        HideTip()
    end

    f.OnKeyCodePressed = function(self, key)
        if key == KEY_ESCAPE then
            self:Remove()
            return true
        end
    end

    local close = vgui.Create("DButton", f)
    close:SetSize(30, 30)
    close:SetPos(f:GetWide() - 38, 10)
    close:SetText("X")
    close.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(140, 50, 50, 240) or Color(60, 30, 35, 230))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("X", "DermaDefaultBold", w / 2, h / 2, THEME.value,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = function() f:Remove() end

    RebuildForgeContent(f)
end)

-- =========================================================
-- ПРИБОРКА ТУЛТИПА ПРИ ЗАКРЫТИИ / СМЕНЕ ФОКУСА
-- =========================================================
hook.Add("Think", "Forge_HideTipOnCursorChange", function()
    if not IsValid(tipFrame) then return end
    if not IsValid(forgeFrame) then
        HideTip()
        return
    end

    local hovered = vgui.GetHoveredPanel and vgui.GetHoveredPanel() or nil
    if not IsValid(hovered) then
        HideTip()
    end
end)

net.Receive("BookDota_Forge_CraftResult", function()
    local ok  = net.ReadBool()
    local msg = net.ReadString()

    if msg and msg ~= "" then
        chat.AddText(ok and THEME.ok or THEME.bad, "[Forge] " .. msg)
    end

    if ok then
        surface.PlaySound("dota/ui_combine.ogg")
    else
        surface.PlaySound("dota/ui_deny_cooldown.ogg")
    end
end)

hook.Add("ShutDown", "Forge_Cleanup", function()
    CloseForge()
    HideTip()
end)

net.Receive("BookDota_FountainArmorData", function()
    local role = net.ReadString() or ""
    local gold = net.ReadUInt(16)
    local team = net.ReadUInt(8)
    local maxArmor = net.ReadUInt(16)
    local nearForge = net.ReadBool()

    hook.Run("BookDota_Forge_ArmorData", {
        role = role,
        gold = gold,
        team = team,
        maxArmor = maxArmor,
        nearForge = nearForge,
        ready = true,
    })
end)