-- =========================================================
-- LOTB GEM / SOCKET MENU
-- Key is configurable in the F4 menu. Default: I.
-- Separate from the Q equipment inventory.
-- =========================================================
LOTB_GEMS = LOTB_GEMS or {}

CreateClientConVar("bookdota_bind_gems", tostring(KEY_I), true, false, "Key to open the gem sockets menu")

local GemData = { gems = {}, items = {}, tools = { extractor = 0, copier = 0, socket_cell = 0 } }
local GemFrame
local UpgradeFrame
local UpgradePending = false
local CraftFrame
local CraftPending = false
local SelectedItem
local SelectedSocket = 1
local SelectedGemColor = "all"
local SelectedGemRarity = "all"

local function PlayGemUISound()
    surface.PlaySound("menus/jar" .. math.random(1, 4) .. ".ogg")
end

net.Receive("LOTB_Gems_PlayReceiveSound", function()
    surface.PlaySound("menus/crystal.ogg")
end)

surface.CreateFont("Gem_Title", { font = "Segoe UI", size = 22, weight = 900, antialias = true })
surface.CreateFont("Gem_Label", { font = "Segoe UI", size = 16, weight = 800, antialias = true })
surface.CreateFont("Gem_Item", { font = "Segoe UI", size = 16, weight = 700, antialias = true })
surface.CreateFont("Gem_Small", { font = "Segoe UI", size = 14, weight = 700, antialias = true })

local THEME = {
    shadow = Color(0, 0, 0, 180),
    frameOuter = Color(45, 50, 55, 255),
    frameInner = Color(12, 14, 16, 245),
    cornerTop = Color(110, 120, 130, 220),
    cornerBot = Color(30, 35, 40, 255),
    cornerSide = Color(70, 78, 86, 230),
    value = Color(235, 235, 235, 255),
    title = Color(255, 220, 120, 255),
    dim = Color(150, 150, 160, 220),
    gold = Color(255, 220, 120, 255),
    ok = Color(100, 200, 100),
    bad = Color(220, 100, 100),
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

local function UpgradeGems(color, rarity)
    net.Start("LOTB_Gems_Upgrade")
        net.WriteString(color)
        net.WriteString(rarity)
    net.SendToServer()
end

local function CraftGem(recipe, rarity)
    net.Start("LOTB_Gems_Craft")
        net.WriteString(recipe)
        net.WriteString(rarity)
    net.SendToServer()
end

local function CountGemSet(color, rarity)
    local count = 0
    for _, gem in ipairs(GemData.gems or {}) do
        if gem.color == color and gem.rarity == rarity then
            count = count + 1
        end
    end
    return count
end

local function CanUpgradeAnyGem()
    for _, rarity in ipairs({"common", "uncommon", "rare", "epic"}) do
        for _, color in ipairs({"red", "blue", "green", "yellow", "purple", "orange", "brown", "lime", "turquoise", "cyan"}) do
            if CountGemSet(color, rarity) >= 3 then return true end
        end
    end
    return false
end

local COLORS = {
    red = Color(235, 65, 65),
    blue = Color(75, 145, 255),
    green = Color(75, 205, 105),
    yellow = Color(245, 205, 65),
    purple = Color(175, 95, 235),
    orange = Color(245, 145, 55),
    brown = Color(135, 85, 55),
    lime = Color(175, 225, 75),
    turquoise = Color(55, 205, 185),
    cyan = Color(105, 205, 245),
}
local RARITIES = {
    common = { name = "Rough", color = Color(175, 175, 175) },
    uncommon = { name = "Flawed", color = Color(105, 190, 125) },
    rare = { name = "Fine", color = Color(75, 145, 255) },
    epic = { name = "Flawless", color = Color(195, 90, 255) },
    legendary = { name = "Perfect", color = Color(255, 190, 65) },
}
local GEM_NAMES = {
    red = "RUBY",
    blue = "SAPPHIRE",
    green = "EMERALD",
    yellow = "TOPAZ",
    purple = "AMETHYST",
    orange = "AMBER",
    brown = "CITRINE",
    lime = "PERIDOT",
    turquoise = "TURQUOISE",
    cyan = "AQUAMARINE",
}
local STAT_NAMES = {
    red = "Damage",
    blue = "Armor",
    green = "Maximum HP",
    yellow = "Movement speed",
    purple = "Evasion + Mana",
    orange = "Active item cooldown",
    brown = "Armor regeneration",
    lime = "Health regeneration",
    turquoise = "Mana regeneration",
    cyan = "Physical + magical lifesteal",
}

local function GemValue(gem)
    local values = {
        red = { common = 1, uncommon = 2, rare = 4, epic = 6, legendary = 8 },
        blue = { common = 4, uncommon = 8, rare = 12, epic = 16, legendary = 20 },
        green = { common = 4, uncommon = 8, rare = 12, epic = 16, legendary = 20 },
        yellow = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 },
    }
    return values[gem.color] and values[gem.color][gem.rarity] or 0
end

local SPECIAL_GEM_VALUES = {
    purple = {
        evasion = { common = 2, uncommon = 4, rare = 6, epic = 8, legendary = 10 },
        mana = { common = 2, uncommon = 3, rare = 4, epic = 6, legendary = 8 },
    },
    orange = {
        cooldown = { common = 6, uncommon = 8, rare = 10, epic = 12, legendary = 15 },
    },
    brown = { armor_regen = { common = 1, uncommon = 1.5, rare = 2, epic = 3, legendary = 4 } },
    lime = { health_regen = { common = 1, uncommon = 1.5, rare = 2, epic = 3, legendary = 4 } },
    turquoise = { mana_regen = { common = 1, uncommon = 1.5, rare = 2, epic = 3, legendary = 4 } },
    cyan = {
        lifesteal = { common = 1, uncommon = 1.5, rare = 2, epic = 3, legendary = 4 },
        spell_lifesteal = { common = 1, uncommon = 1.5, rare = 2, epic = 3, legendary = 4 },
    },
}

local function GemEffectText(gem)
    local rarity = gem.rarity or "common"
    if gem.color == "purple" then
        local v = SPECIAL_GEM_VALUES.purple
        return string.format("Evasion +%d%%  ·  Mana +%d", v.evasion[rarity] or 0, v.mana[rarity] or 0)
    elseif gem.color == "orange" then
        return string.format("Active item cooldown -%d%%", SPECIAL_GEM_VALUES.orange.cooldown[rarity] or 0)
    elseif gem.color == "brown" then
        return string.format("Armor regen +%g per 8s", SPECIAL_GEM_VALUES.brown.armor_regen[rarity] or 1)
    elseif gem.color == "lime" then
        return string.format("Health regen +%g per 8s", SPECIAL_GEM_VALUES.lime.health_regen[rarity] or 1)
    elseif gem.color == "turquoise" then
        return string.format("Mana regen +%g per 8s", SPECIAL_GEM_VALUES.turquoise.mana_regen[rarity] or 1)
    elseif gem.color == "cyan" then
        local v = SPECIAL_GEM_VALUES.cyan
        return string.format("Lifesteal +%g%% / Spell +%g%%", v.lifesteal[rarity] or 1, v.spell_lifesteal[rarity] or 1)
    end
    return (STAT_NAMES[gem.color] or "Stat") .. " +" .. GemValue(gem)
end

local function DrawSocketIndicators(record, x, y, size, gap)
    if not record then return end
    size = size or 10
    gap = gap or 3
    for i = 1, (record.sockets or 0) do
        local gem = record.gems and record.gems[i]
        local sx = x + (i - 1) * (size + gap)
        draw.RoundedBox(1, sx, y, size, size, gem and (COLORS[gem.color] or color_white) or Color(12, 15, 18, 245))
        surface.SetDrawColor(gem and Color(235, 235, 235, 220) or Color(110, 115, 125, 220))
        surface.DrawOutlinedRect(sx, y, size, size, 1)
    end
end

-- Иконки используются теми же путями, что и в основном инвентаре.
local GEM_EQUIP_ICON_CACHE = {}
local GEM_WEAPON_ICON_CACHE = {}

local function GetGemItemIcon(class, isWeapon)
    if not class or class == "" then return nil end
    local cache = isWeapon and GEM_WEAPON_ICON_CACHE or GEM_EQUIP_ICON_CACHE
    if cache[class] ~= nil then return cache[class] or nil end

    local path = isWeapon and ("entities/" .. class .. ".png") or ("dota/" .. class .. ".png")
    if not file.Exists("materials/" .. path, "GAME") then
        cache[class] = false
        return nil
    end

    local mat = Material(path, "noclamp smooth mips")
    if not mat or mat:IsError() then
        cache[class] = false
        return nil
    end
    cache[class] = mat
    return mat
end

local function DrawGemItemIcon(class, isWeapon, x, y, size, fallback)
    local mat = GetGemItemIcon(class, isWeapon)
    if mat then
        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(x, y, size, size)
    else
        draw.SimpleTextOutlined(
            string.sub(fallback or class or "?", 1, 1):upper(),
            "Gem_Label", x + size / 2, y + size / 2,
            Color(205, 205, 215), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 220)
        )
    end
end

local function PrettyName(record)
    return record.name or record.class or "Unknown item"
end

local function RequestSync()
    net.Start("LOTB_Gems_RequestSync")
    net.SendToServer()
end

local function InsertGem(itemID, socket, gemID)
    local pending = { itemID = itemID, socket = socket }
    _G.LOTB_GemPendingInsert = pending
    timer.Simple(2, function()
        if _G.LOTB_GemPendingInsert == pending then
            _G.LOTB_GemPendingInsert = nil
        end
    end)
    net.Start("LOTB_Gems_Insert")
        net.WriteString(itemID)
        net.WriteUInt(socket, 8)
        net.WriteString(gemID)
    net.SendToServer()
end

local function UseGemTool(tool, itemID, socket)
    net.Start("LOTB_Gems_UseTool")
        net.WriteString(tool)
        net.WriteString(itemID)
        net.WriteUInt(socket or 0, 8)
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
    -- Do not let the parent menu steal focus from crafting/upgrading windows.
    if IsValid(CraftFrame) or IsValid(UpgradeFrame) then return end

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
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
        draw.SimpleTextOutlined("GEM SOCKETS", "Gem_Title", w / 2, 12, THEME.title, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0, 0, 0, 255))
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 46, w - 40, 1)
        draw.SimpleText("Insert a gem to replace the current one. Replaced gems are destroyed.", "Gem_Small", w / 2, 57, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local close = vgui.Create("DButton", frame)
    close:SetText("X")
    close:SetFont("DermaDefaultBold")
    close:SetTextColor(Color(245, 225, 225))
    close:SetSize(34, 30)
    close:SetPos(frame:GetWide() - 44, 11)
    close.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(140, 50, 50, 240) or Color(60, 30, 35, 230))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
    close.DoClick = function() frame:Close() end

    local left = vgui.Create("DPanel", frame)
    left:SetPos(16, 66)
    left:SetSize(330, frame:GetTall() - 84)
    left.Paint = function(self, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
        draw.SimpleText("INVENTORY", "Gem_Label", 14, 14, THEME.gold)
    end

    local itemList = vgui.Create("DScrollPanel", left)
    itemList:SetPos(8, 40)
    itemList:SetSize(left:GetWide() - 16, left:GetTall() - 94)

    local right = vgui.Create("DPanel", frame)
    right:SetPos(360, 66)
    right:SetSize(frame:GetWide() - 376, frame:GetTall() - 84)
    right.Paint = function(self, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end

    -- The whole item detail area scrolls, so high-socket items (e.g. Dagon 5)
    -- never push the gem list and filters outside the visible panel.
    local rightScroll = vgui.Create("DScrollPanel", right)
    rightScroll:SetPos(8, 8)
    rightScroll:SetSize(right:GetWide() - 16, right:GetTall() - 16)

    local function RefreshRight()
        local rightPanel = right
        right = rightScroll:GetCanvas()
        right:Clear()
        right:SetWide(rightScroll:GetWide() - 4)
        right:SetTall(rightPanel:GetTall())
        if not SelectedItem then
            MakeLabel(right, "TOTAL GEM SUMMARY", 20, 16, right:GetWide() - 40, 28, "DermaLarge", THEME.gold)
            local totals = { damage=0, armor=0, health=0, speed=0, mana=0, armorRegen=0, healthRegen=0, manaRegen=0, life=0, spell=0, evasionLeft=1, cooldownLeft=1 }
            local summaryScroll = vgui.Create("DScrollPanel", right)
            summaryScroll:SetPos(12, 48)
            summaryScroll:SetSize(right:GetWide() - 24, right:GetTall() - 136)
            local summaryCanvas = summaryScroll:GetCanvas()
            local y = 4
            MakeLabel(summaryCanvas, "Bonuses from equipped gear and all owned weapons:", 8, y, summaryScroll:GetWide()-16, 20, "DermaDefaultBold", THEME.value)
            y = y + 24
            local function AddGemSummary(gem, scale)
                local rarity = gem.rarity or "common"
                local v = SPECIAL_GEM_VALUES
                if gem.color == "red" then totals.damage = totals.damage + GemValue(gem) * scale
                elseif gem.color == "blue" then totals.armor = totals.armor + GemValue(gem) * scale
                elseif gem.color == "green" then totals.health = totals.health + GemValue(gem) * scale
                elseif gem.color == "yellow" then totals.speed = totals.speed + GemValue(gem) * scale
                elseif gem.color == "purple" then
                    totals.evasionLeft = totals.evasionLeft * (1 - ((v.purple.evasion[rarity] or 0) * scale) / 100)
                    totals.mana = totals.mana + (v.purple.mana[rarity] or 0) * scale
                elseif gem.color == "orange" then
                    totals.cooldownLeft = totals.cooldownLeft * (1 - ((v.orange.cooldown[rarity] or 0) * scale) / 100)
                elseif gem.color == "brown" then totals.armorRegen = totals.armorRegen + (v.brown.armor_regen[rarity] or 1) * scale
                elseif gem.color == "lime" then totals.healthRegen = totals.healthRegen + (v.lime.health_regen[rarity] or 1) * scale
                elseif gem.color == "turquoise" then totals.manaRegen = totals.manaRegen + (v.turquoise.mana_regen[rarity] or 1) * scale
                elseif gem.color == "cyan" then
                    totals.life = totals.life + (v.cyan.lifesteal[rarity] or 1) * scale
                    totals.spell = totals.spell + (v.cyan.spell_lifesteal[rarity] or 1) * scale
                end
            end

            for _, item in ipairs(GemData.items or {}) do
                local active = item.kind == "weapon" or item.location == "equipped"
                local effects = {}
                for _, gem in pairs(item.gems or {}) do
                    if active then AddGemSummary(gem, 1) end
                    effects[#effects+1] = GemEffectText(gem)
                end
                local copierCount = (item.copycat or (tonumber(item.copycatCount) or 0) > 0) and 1 or 0
                if copierCount > 0 then
                    if active then
                        for _, gem in pairs(item.gems or {}) do
                            AddGemSummary(gem, 0.3)
                        end
                    end
                    effects[#effects+1] = "Echo Prism: +30% copied effects"
                end
                if #effects > 0 then
                    MakeLabel(summaryCanvas, PrettyName(item) .. (active and "  [ACTIVE]" or "  [inactive]"), 8, y, summaryScroll:GetWide()-16, 18, "DermaDefaultBold", active and Color(175,220,175) or THEME.dim)
                    y = y + 17
                    local effectsLabel = MakeLabel(summaryCanvas, table.concat(effects, "  ·  "), 20, y, summaryScroll:GetWide()-28, 32, "DermaDefault", Color(195,190,210))
                    effectsLabel:SetWrap(true)
                    y = y + 34
                end
            end
            summaryScroll:GetCanvas():SetTall(y + 8)
            local summary = string.format("DMG +%d | Armor +%d | HP +%d | Speed +%d%% | Mana +%d | Armor regen %.1f/8s | HP regen %.1f/8s | Mana regen %.1f/8s | Lifesteal %.1f%% / Spell %.1f%% | Evasion %.1f%% | Active CD -%.1f%%",
                totals.damage, totals.armor, totals.health, totals.speed, totals.mana, totals.armorRegen, totals.healthRegen, totals.manaRegen, totals.life, totals.spell, (1-totals.evasionLeft)*100, (1-totals.cooldownLeft)*100)
            local summaryLabel = MakeLabel(right, summary, 22, right:GetTall()-76, right:GetWide()-44, 68, "DermaDefaultBold", Color(175,215,180))
            summaryLabel:SetWrap(true)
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

        local effectParts = {}
        for _, gem in pairs(record.gems or {}) do
            effectParts[#effectParts + 1] = GemEffectText(gem)
        end
        local copierCount = (record.copycat or (tonumber(record.copycatCount) or 0) > 0) and 1 or 0
        if copierCount > 0 then
            effectParts[#effectParts + 1] = "Echo Prism: +30% of other socketed gem effects"
        end
        local bonusText = #effectParts > 0 and ("Gem bonuses: " .. table.concat(effectParts, "  ·  ")) or "Gem bonuses: none"
        MakeLabel(right, bonusText, 22, 108, right:GetWide() - 44, 34, "DermaDefault", Color(175, 205, 175))

        MakeLabel(right, "SOCKETS", 22, 150, 200, 22, "DermaDefaultBold", Color(190, 195, 215))
        local socketY = 178
        for i = 1, (record.sockets or 0) do
            local gem = record.gems and record.gems[i]
            local socket = vgui.Create("DButton", right)
            socket:SetPos(22 + (i - 1) * 40, socketY + 4)
            socket:SetSize(32, 32)
            socket:SetText("")
            socket:SetTooltip(gem and (GemEffectText(gem) .. " · " .. ((RARITIES[gem.rarity] or {}).name or "Rough")) or ("Empty socket " .. i))
            socket.Paint = function(self, w, h)
                local active = SelectedSocket == i
                draw.RoundedBox(2, 0, 0, w, h, gem and (COLORS[gem.color] or color_white) or Color(12, 15, 18, 245))
                surface.SetDrawColor(active and THEME.gold or (gem and Color(235, 235, 235, 220) or Color(110, 115, 125, 220)))
                surface.DrawOutlinedRect(0, 0, w, h, active and 2 or 1)
                draw.SimpleText(tostring(i), "DermaDefaultBold", w / 2, h / 2, gem and Color(20, 20, 20) or Color(155, 160, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            socket.DoClick = function()
                PlayGemUISound()
                SelectedSocket = i
                RefreshRight()
            end
            socketY = socketY + 48
        end

        MakeLabel(right, "SOCKETS  ·  select a square, then click a gem", 22, socketY + 8, right:GetWide() - 44, 22, "DermaDefaultBold", Color(190, 195, 215))

        local tools = GemData.tools or {}
        local toolY = socketY + 34
        MakeLabel(right, "GEM TOOLS  ·  " .. string.format("Extractor %d  |  Echo Prism %d  |  Socket Cell %d", tools.extractor or 0, tools.copier or 0, tools.socket_cell or 0), 22, toolY, right:GetWide() - 44, 20, "DermaDefaultBold", Color(195, 190, 210))

        local toolButtons = {
            { id = "extractor", text = "EXTRACT", count = tools.extractor or 0, tip = "Extract the gem from the selected socket and return it to your inventory." },
            { id = "copier", text = record.copycat and "ECHO PRISM · USED" or "ECHO PRISM +30%", count = tools.copier or 0, tip = "Apply Echo Prism once: permanently copy 30% of the other gems' effects on this item." },
            { id = "socket_cell", text = "+1 SOCKET", count = tools.socket_cell or 0, tip = "Permanently add one extra socket to this item." },
        }
        for i, tool in ipairs(toolButtons) do
            local toolButton = vgui.Create("DButton", right)
            toolButton:SetPos(22 + (i - 1) * ((right:GetWide() - 44) / 3 + 2), toolY + 22)
            toolButton:SetSize((right:GetWide() - 52) / 3, 30)
            toolButton:SetText("")
            toolButton:SetTooltip(tool.tip .. " Available: " .. tool.count)
            toolButton:SetEnabled(tool.count > 0 and not (tool.id == "copier" and record.copycat))
            toolButton.Paint = function(self, w, h)
                local available = tool.count > 0 and not (tool.id == "copier" and record.copycat)
                local bg = available and (self:IsHovered() and Color(65, 75, 58) or Color(35, 45, 34)) or Color(28, 30, 32)
                draw.RoundedBox(2, 0, 0, w, h, bg)
                surface.SetDrawColor(available and Color(145, 180, 110) or Color(80, 85, 90))
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                draw.SimpleText(tool.text .. " (" .. tool.count .. ")", "DermaDefaultBold", w / 2, h / 2, available and Color(215, 230, 195) or THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            toolButton.DoClick = function()
                if tool.id == "extractor" and not (record.gems and record.gems[SelectedSocket]) then
                    chat.AddText(Color(240, 190, 90), "[Gems] Select a filled socket first.")
                    return
                end
                if tool.id == "copier" and record.copycat then
                    chat.AddText(Color(240, 190, 90), "[Gems] Echo Prism has already been used on this item.")
                    return
                end
                if tool.id == "socket_cell" and record.socketCellUsed then
                    chat.AddText(Color(240, 190, 90), "[Gems] A Socket Cell has already been used on this item.")
                    return
                end
                UseGemTool(tool.id, record.id, SelectedSocket or 0)
            end
        end

        local colorFilter = vgui.Create("DComboBox", right)
        colorFilter:SetPos(22, socketY + 92)
        colorFilter:SetSize(190, 28)
        colorFilter:SetValue(SelectedGemColor == "all" and "All colors" or ((GEM_NAMES[SelectedGemColor] or SelectedGemColor:upper())))
        colorFilter:AddChoice("All colors", "all")
        for _, colorName in ipairs({"red", "blue", "green", "yellow", "purple", "orange", "brown", "lime", "turquoise", "cyan"}) do
            colorFilter:AddChoice(GEM_NAMES[colorName] or colorName:upper(), colorName)
        end
        colorFilter.OnSelect = function(_, _, _, data)
            SelectedGemColor = data or "all"
            RefreshRight()
        end

        local rarityFilter = vgui.Create("DComboBox", right)
        rarityFilter:SetPos(222, socketY + 92)
        rarityFilter:SetSize(190, 28)
        rarityFilter:SetValue(SelectedGemRarity == "all" and "All rarities" or ((RARITIES[SelectedGemRarity] or {}).name or "All rarities"))
        rarityFilter:AddChoice("All rarities", "all")
        for _, rarityName in ipairs({"common", "uncommon", "rare", "epic", "legendary"}) do
            rarityFilter:AddChoice(RARITIES[rarityName].name, rarityName)
        end
        rarityFilter.OnSelect = function(_, _, _, data)
            SelectedGemRarity = data or "all"
            RefreshRight()
        end

        local gemsPanel = vgui.Create("DScrollPanel", right)
        gemsPanel:SetPos(22, socketY + 128)
        gemsPanel:SetSize(
            right:GetWide() - 44,
            math.max(180, rightPanel:GetTall() - socketY - 142)
        )

        local shownGems = 0
        for _, gem in ipairs(GemData.gems or {}) do
            local matchesColor = SelectedGemColor == "all" or gem.color == SelectedGemColor
            local matchesRarity = SelectedGemRarity == "all" or gem.rarity == SelectedGemRarity
            if not matchesColor or not matchesRarity then continue end

            shownGems = shownGems + 1
            local button = vgui.Create("DButton", gemsPanel)
            button:Dock(TOP)
            button:DockMargin(0, 0, 0, 5)
            button:SetTall(42)
            button:SetText("")
            button.Paint = function(self, w, h)
                draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(48, 52, 48) or Color(20, 23, 24))
                surface.SetDrawColor(THEME.frameOuter)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                draw.RoundedBox(3, 9, 9, 22, 22, COLORS[gem.color] or color_white)
                draw.SimpleText(gem.name or "Gem", "DermaDefaultBold", 42, 12, Color(230, 230, 240))
                draw.SimpleText(GemEffectText(gem), "DermaDefault", 42, 27, (RARITIES[gem.rarity] or {}).color or color_white)
            end
            button.DoClick = function()
                if not SelectedSocket or SelectedSocket < 1 or SelectedSocket > (record.sockets or 0) then
                    chat.AddText(Color(240, 190, 90), "[Gems] Select a socket first.")
                    return
                end
                PlayGemUISound()
                InsertGem(record.id, SelectedSocket, gem.id)
            end
        end
        if shownGems == 0 then
            MakeLabel(gemsPanel, "No gems match the selected filters.", 4, 4, 300, 22)
        end

        -- Extend the outer canvas only as far as its actual contents.
        -- The inner gemsPanel remains independently scrollable.
        right:SetTall(math.max(rightPanel:GetTall(), gemsPanel:GetY() + gemsPanel:GetTall() + 16))
    end

    local summaryButton = vgui.Create("DButton", left)
    summaryButton:SetPos(8, 40)
    summaryButton:SetSize(left:GetWide() - 16, 28)
    summaryButton:SetText("")
    summaryButton.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(65, 60, 42) or Color(35, 34, 27))
        surface.SetDrawColor(THEME.gold)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("TOTAL SUMMARY", "Gem_Small", w/2, h/2, THEME.gold, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    summaryButton.DoClick = function()
        SelectedItem = nil
        RefreshRight()
    end

    local gemGuideFrame
    local gemGuideButton = vgui.Create("DButton", left)
    gemGuideButton:SetPos(8, 74)
    gemGuideButton:SetSize(left:GetWide() - 16, 28)
    gemGuideButton:SetText("")
    gemGuideButton.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(42, 52, 62) or Color(25, 34, 42))
        surface.SetDrawColor(Color(105, 165, 205))
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("GEM GUIDE  ·  ALL EFFECTS", "Gem_Small", w / 2, h / 2, Color(155, 210, 245), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    gemGuideButton.DoClick = function()
        if IsValid(gemGuideFrame) then
            gemGuideFrame:MakePopup()
            gemGuideFrame:MoveToFront()
            return
        end

        local guide = vgui.Create("DFrame")
        gemGuideFrame = guide
        guide:SetSize(620, 560)
        guide:Center()
        guide:SetTitle("")
        guide:ShowCloseButton(false)
        guide:MakePopup()
        guide:SetDrawOnTop(true)
        guide.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 250))
            DrawPanelFrame(2, 2, w - 4, h - 4)
            draw.SimpleTextOutlined("GEM GUIDE", "Gem_Title", w / 2, 14, THEME.title, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0, 0, 0, 255))
            draw.SimpleText("Effects by gem color · higher rarities provide stronger bonuses", "Gem_Small", w / 2, 43, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local closeGuide = vgui.Create("DButton", guide)
        closeGuide:SetPos(578, 8)
        closeGuide:SetSize(30, 28)
        closeGuide:SetText("X")
        closeGuide.DoClick = function()
            gemGuideFrame = nil
            guide:Remove()
        end
        guide.OnRemove = function()
            if gemGuideFrame == guide then gemGuideFrame = nil end
        end

        local guideScroll = vgui.Create("DScrollPanel", guide)
        guideScroll:SetPos(14, 78)
        guideScroll:SetSize(592, 466)

        local guideEntries = {
            { color = "red", name = "RUBY", effect = "Increases attack damage.", values = "+1 / +2 / +4 / +6 / +8 damage" },
            { color = "blue", name = "SAPPHIRE", effect = "Increases armor.", values = "+4 / +8 / +12 / +16 / +20 armor" },
            { color = "green", name = "EMERALD", effect = "Increases maximum health.", values = "+4 / +8 / +12 / +16 / +20 max HP" },
            { color = "yellow", name = "TOPAZ", effect = "Increases movement speed.", values = "+1% / +2% / +3% / +4% / +5% speed" },
            { color = "purple", name = "AMETHYST", effect = "Grants evasion and increases maximum mana.", values = "Evasion: 2% / 4% / 6% / 8% / 10%; Mana: +2 / +3 / +4 / +6 / +8" },
            { color = "orange", name = "AMBER", effect = "Reduces the cooldown of the active item slot.", values = "Cooldown reduction: 6% / 8% / 10% / 12% / 15%" },
            { color = "brown", name = "CITRINE", effect = "Regenerates armor over time.", values = "+1 / +1.5 / +2 / +3 / +4 armor per 8 sec" },
            { color = "lime", name = "PERIDOT", effect = "Regenerates health over time.", values = "+1 / +1.5 / +2 / +3 / +4 HP per 8 sec" },
            { color = "turquoise", name = "TURQUOISE", effect = "Regenerates mana over time.", values = "+1 / +1.5 / +2 / +3 / +4 mana per 8 sec" },
            { color = "cyan", name = "AQUAMARINE", effect = "Grants physical and magical lifesteal.", values = "Physical and spell lifesteal: 1% / 1.5% / 2% / 3% / 4% each" },
        }

        for _, entry in ipairs(guideEntries) do
            local row = vgui.Create("DPanel", guideScroll)
            row:Dock(TOP)
            row:DockMargin(0, 0, 0, 6)
            row:SetTall(66)
            row.Paint = function(self, w, h)
                draw.RoundedBox(2, 0, 0, w, h, Color(20, 23, 25, 245))
                surface.SetDrawColor(COLORS[entry.color] or THEME.frameOuter)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                draw.RoundedBox(3, 10, 13, 30, 30, COLORS[entry.color] or color_white)
                draw.SimpleText(entry.name, "Gem_Label", 52, 8, COLORS[entry.color] or THEME.value)
                draw.SimpleText(entry.effect, "DermaDefault", 52, 29, THEME.value)
                draw.SimpleText(entry.values, "DermaDefault", 52, 46, THEME.dim)
            end
        end
    end

    itemList:SetPos(8, 108)
    itemList:SetTall(left:GetTall() - 162)

    local records = GemData.items or {}
    table.sort(records, function(a, b)
        if a.kind ~= b.kind then return a.kind == "equipment" end
        return PrettyName(a) < PrettyName(b)
    end)

    for _, record in ipairs(records) do
        local btn = vgui.Create("DButton", itemList)
        btn:Dock(TOP)
        btn:DockMargin(0, 0, 0, 5)
        btn:SetTall(60)
        btn:SetText("")
        btn.Paint = function(self, w, h)
            local active = SelectedItem == record.id
            draw.RoundedBox(2, 0, 0, w, h, active and Color(55, 58, 48) or (self:IsHovered() and Color(38, 42, 40) or Color(18, 21, 22)))
            surface.SetDrawColor(active and THEME.gold or THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            local iconSize = 34
            local iconX, iconY = 7, (h - iconSize) / 2
            draw.RoundedBox(2, iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, Color(0, 0, 0, 210))
            surface.SetDrawColor(record.kind == "weapon" and Color(95, 70, 125) or Color(80, 95, 75))
            surface.DrawOutlinedRect(iconX - 1, iconY - 1, iconSize + 2, iconSize + 2, 1)
            DrawGemItemIcon(record.class, record.kind == "weapon", iconX + 1, iconY + 1, iconSize - 2, PrettyName(record))

            local textX = iconX + iconSize + 8
            draw.SimpleText(PrettyName(record), "Gem_Item", textX, 7, THEME.value)
            local location = record.kind == "weapon" and "Weapon" or (record.location == "equipped" and "Equipped" or "Inventory")
            draw.SimpleText(location .. "  ·  " .. tostring(record.sockets or 0) .. " sockets", "Gem_Small", textX, 27, THEME.dim)
            DrawSocketIndicators(record, textX, 44, 9, 3)
        end
        btn.DoClick = function()
            SelectedItem = record.id
            SelectedSocket = 1
            RefreshRight()
        end
    end

    if #records == 0 then
        MakeLabel(itemList, "No eligible items found.", 8, 8, 260, 24, "Gem_Small", THEME.dim)
    end

    local upgradeButton = vgui.Create("DButton", left)
    upgradeButton:SetPos(8, left:GetTall() - 46)
    upgradeButton:SetSize(left:GetWide() - 16, 38)
    upgradeButton:SetText("")
    upgradeButton.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(62, 55, 35) or Color(35, 32, 24))
        surface.SetDrawColor(THEME.gold)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("UPGRADE GEMS  ·  3 TO 1", "Gem_Label", w / 2, h / 2, THEME.gold, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    local craftButton = vgui.Create("DButton", left)
    craftButton:SetPos(8, left:GetTall() - 92)
    craftButton:SetSize(left:GetWide() - 16, 38)
    craftButton:SetText("")
    craftButton.Paint = function(self, w, h)
        draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and Color(65, 43, 31) or Color(37, 27, 22))
        surface.SetDrawColor(Color(245, 145, 55))
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("CRAFT SPECIAL GEMS", "Gem_Label", w / 2, h / 2, Color(255, 180, 105), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    craftButton.DoClick = function()
        if IsValid(CraftFrame) then
            CraftFrame:SetDrawOnTop(true)
            CraftFrame:MakePopup()
            CraftFrame:MoveToFront()
            return
        end

        local craftFrame = vgui.Create("DFrame")
        CraftFrame = craftFrame
        CraftPending = false
        craftFrame:SetSize(700, 500)
        craftFrame:Center()
        craftFrame:SetTitle("")
        craftFrame:MakePopup()
        craftFrame:SetDrawOnTop(true)
        craftFrame:MoveToFront()
        craftFrame:SetKeyboardInputEnabled(true)
        craftFrame:SetMouseInputEnabled(true)
        craftFrame:ShowCloseButton(false)
        craftFrame.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 250))
            DrawPanelFrame(2, 2, w - 4, h - 4)
            draw.SimpleTextOutlined("SPECIAL GEM CRAFTING", "Gem_Title", w / 2, 14, THEME.title, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0,0,0,255))
            draw.SimpleText("Combine two gems of the same rarity.", "Gem_Small", w / 2, 44, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local closeCraft = vgui.Create("DButton", craftFrame)
        closeCraft:SetPos(660, 8)
        closeCraft:SetSize(30, 28)
        closeCraft:SetText("X")
        closeCraft.DoClick = function()
            CraftPending = false
            CraftFrame = nil
            craftFrame:Remove()
        end
        craftFrame.OnRemove = function()
            if CraftFrame == craftFrame then
                CraftFrame = nil
                CraftPending = false
            end
        end

        local rarities = {"common", "uncommon", "rare", "epic", "legendary"}
        local recipes = {
            { color = "purple", ingredients = {"red", "blue"}, input = "Ruby + Sapphire" },
            { color = "orange", ingredients = {"red", "yellow"}, input = "Ruby + Topaz" },
            { color = "brown", ingredients = {"red", "blue"}, input = "Ruby + Sapphire" },
            { color = "lime", ingredients = {"green", "yellow"}, input = "Emerald + Topaz" },
            { color = "turquoise", ingredients = {"blue", "green"}, input = "Sapphire + Emerald" },
            { color = "cyan", ingredients = {"blue", "yellow"}, input = "Sapphire + Topaz" },
        }

        local craftScroll = vgui.Create("DScrollPanel", craftFrame)
        craftScroll:SetPos(12, 94)
        craftScroll:SetSize(676, 392)
        local craftCanvas = craftScroll:GetCanvas()
        local cardIndex = 0

        for _, rarity in ipairs(rarities) do
            for _, recipeData in ipairs(recipes) do
                cardIndex = cardIndex + 1
                local recipe = recipeData.color
                local ingredients = recipeData.ingredients
                local col = (cardIndex - 1) % 3
                local row = math.floor((cardIndex - 1) / 3)
                local btn = vgui.Create("DButton", craftCanvas)
                btn:SetPos(8 + col * 222, row * 60)
                btn:SetSize(214, 52)
                btn:SetText("")
                btn.Paint = function(self, w, h)
                    local a = CountGemSet(ingredients[1], rarity)
                    local b = CountGemSet(ingredients[2], rarity)
                    local canCraft = a >= 1 and b >= 1 and not CraftPending
                    self:SetEnabled(canCraft)
                    draw.RoundedBox(2, 0, 0, w, h, canCraft and (self:IsHovered() and Color(55, 48, 42) or Color(30, 28, 27)) or Color(20, 21, 21))
                    surface.SetDrawColor(canCraft and COLORS[recipe] or THEME.frameOuter)
                    surface.DrawOutlinedRect(0, 0, w, h, 1)
                    draw.SimpleText(RARITIES[rarity].name .. " " .. GEM_NAMES[recipe], "Gem_Small", 8, 7, COLORS[recipe])
                    draw.SimpleText(recipeData.input .. "  (" .. a .. "/1, " .. b .. "/1)", "DermaDefault", 8, 29, canCraft and THEME.value or THEME.dim)
                end
                btn.DoClick = function()
                    if CraftPending then return end
                    if CountGemSet(ingredients[1], rarity) < 1 or CountGemSet(ingredients[2], rarity) < 1 then return end
                    CraftPending = true
                    CraftGem(recipe, rarity)
                end
            end
        end
        craftCanvas:SetTall(math.ceil(cardIndex / 3) * 60)
    end

    upgradeButton.DoClick = function()
        if IsValid(UpgradeFrame) then
            UpgradeFrame:SetDrawOnTop(true)
            UpgradeFrame:MakePopup()
            UpgradeFrame:MoveToFront()
            return
        end

        local upgradeFrame = vgui.Create("DFrame")
        UpgradeFrame = upgradeFrame
        UpgradePending = false
        upgradeFrame:SetSize(660, 500)
        upgradeFrame:Center()
        upgradeFrame:SetTitle("")
        upgradeFrame:MakePopup()
        upgradeFrame:SetDrawOnTop(true)
        upgradeFrame:MoveToFront()
        upgradeFrame:SetKeyboardInputEnabled(true)
        upgradeFrame:SetMouseInputEnabled(true)
        upgradeFrame:ShowCloseButton(false)
        upgradeFrame.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 250))
            DrawPanelFrame(2, 2, w - 4, h - 4)
            draw.SimpleTextOutlined("GEM UPGRADING", "Gem_Title", w / 2, 16, THEME.title, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0,0,0,255))
            draw.SimpleText("3 gems of the same color and rarity become 1 stronger gem.", "Gem_Small", w / 2, 50, THEME.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("The upgraded gem keeps its original color.", "Gem_Small", w / 2, 70, THEME.gold, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        local closeUpgrade = vgui.Create("DButton", upgradeFrame)
        closeUpgrade:SetPos(620, 8)
        closeUpgrade:SetSize(30, 28)
        closeUpgrade:SetText("X")
        closeUpgrade.DoClick = function()
            UpgradePending = false
            UpgradeFrame = nil
            upgradeFrame:Remove()
        end
        upgradeFrame.OnRemove = function()
            if UpgradeFrame == upgradeFrame then
                UpgradeFrame = nil
                UpgradePending = false
            end
        end

        local upgradeRarities = {"common", "uncommon", "rare", "epic"}
        for rarityIndex, rarity in ipairs(upgradeRarities) do
            for colorIndex, color in ipairs({"red", "blue", "green", "yellow", "purple", "orange", "brown", "lime", "turquoise", "cyan"}) do
                local count = CountGemSet(color, rarity)
                local nextRarity = ({
                    common = "uncommon",
                    uncommon = "rare",
                    rare = "epic",
                    epic = "legendary",
                })[rarity]
                local btn = vgui.Create("DButton", upgradeFrame)
                local col = (colorIndex - 1) % 5
                local row = math.floor((colorIndex - 1) / 5)
                btn:SetPos(14 + col * 128, 100 + (rarityIndex - 1) * 92 + row * 44)
                btn:SetSize(126, 42)
                btn:SetText("")
                btn:SetEnabled(count >= 3)
                btn.Paint = function(self, w, h)
                    -- Counts are read from the latest server sync, so the
                    -- upgrade list updates without closing this window.
                    local currentCount = CountGemSet(color, rarity)
                    local canUpgrade = currentCount >= 3 and not UpgradePending
                    self:SetEnabled(canUpgrade)
                    draw.RoundedBox(2, 0, 0, w, h, canUpgrade and (self:IsHovered() and Color(58, 54, 38) or Color(31, 30, 24)) or Color(20, 21, 21))
                    surface.SetDrawColor(canUpgrade and THEME.gold or THEME.frameOuter)
                    surface.DrawOutlinedRect(0, 0, w, h, 1)
                    draw.SimpleText((RARITIES[rarity].name .. " " .. (GEM_NAMES[color] or color:upper())), "Gem_Small", 8, 8, COLORS[color])
                    draw.SimpleText(currentCount .. "/3  →  " .. nextRarity:upper(), "Gem_Small", 8, 25, canUpgrade and THEME.value or THEME.dim)
                end
                btn.DoClick = function()
                    if UpgradePending then return end
                    if CountGemSet(color, rarity) < 3 then return end
                    UpgradePending = true
                    UpgradeGems(color, rarity)
                end
            end
        end
    end

    RefreshRight()
    if not skipRequest then RequestSync() end
end

net.Receive("LOTB_Gems_UpgradeResult", function()
    local success = net.ReadBool()
    if not IsValid(UpgradeFrame) or not UpgradePending then return end

    UpgradePending = false
    if success then PlayGemUISound() end
    if IsValid(UpgradeFrame) then
        -- Keep the upgrade window open after the operation. The next sync
        -- updates gem counts while this dialog remains above the socket menu.
        UpgradeFrame:SetDrawOnTop(true)
        UpgradeFrame:MakePopup()
        UpgradeFrame:MoveToFront()
    end
end)

net.Receive("LOTB_Gems_CraftResult", function()
    local success = net.ReadBool()
    CraftPending = false
    if success then PlayGemUISound() end
    if not success then
        chat.AddText(Color(240, 150, 100), "[Gems] Not enough matching gems to craft this recipe.")
    end

    -- Crafting never closes its window. Server sync refreshes the counts.
    if IsValid(CraftFrame) then
        CraftFrame:SetDrawOnTop(true)
        CraftFrame:MakePopup()
        CraftFrame:MoveToFront()
    end
end)

net.Receive("LOTB_Gems_Sync", function()
    local data = net.ReadTable() or {}
    GemData.gems = data.gems or {}
    GemData.items = data.items or {}
    GemData.tools = data.tools or { extractor = 0, copier = 0, socket_cell = 0 }
    LOTB_GEMS.ClientData = GemData

    local pendingInsert = _G.LOTB_GemPendingInsert
    if pendingInsert then
        _G.LOTB_GemPendingInsert = nil
        PlayGemUISound()
        for _, record in ipairs(GemData.items) do
            if record.id == pendingInsert.itemID then
                local socketCount = tonumber(record.sockets) or 0
                local startSocket = tonumber(pendingInsert.socket) or 0
                local nextSocket
                for offset = 1, socketCount do
                    local candidate = ((startSocket + offset - 1) % socketCount) + 1
                    if not (record.gems and record.gems[candidate]) then
                        nextSocket = candidate
                        break
                    end
                end
                if nextSocket then SelectedSocket = nextSocket end
                break
            end
        end
    end

    -- Keep modal windows on top. Rebuilding the parent here would call
    -- MakePopup() and place the gem menu over the craft/upgrade dialog.
    if IsValid(GemFrame) and not IsValid(CraftFrame) and not IsValid(UpgradeFrame) then
        local oldSelection = SelectedItem
        GemFrame:Remove()
        GemFrame = nil
        SelectedItem = oldSelection
        OpenGemMenu(true)
    end
end)

hook.Add("PlayerButtonDown", "LOTB_Gems_OpenMenu", function(ply, key)
    local bind = GetConVar("bookdota_bind_gems")
    local gemKey = tonumber(bind and bind:GetString() or tostring(KEY_I)) or KEY_I
    if ply ~= LocalPlayer() or gemKey <= 0 or key ~= gemKey then return end
    if vgui.GetKeyboardFocus() and vgui.CursorVisible() then return end
    if CurTime() < (LOTB_GEMS.NextToggle or 0) then return end
    LOTB_GEMS.NextToggle = CurTime() + 0.25
    OpenGemMenu()
end)

concommand.Add("lotb_gems", OpenGemMenu)

timer.Simple(2, function()
    if RequestSync then RequestSync() end
end)

hook.Add("ShutDown", "LOTB_Gems_Cleanup", function()
    if IsValid(GemFrame) then GemFrame:Remove() end
end)
