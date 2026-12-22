-- =========================================================
-- LOTB GEM / SOCKET SYSTEM
-- Persistent per-player gems and per-item sockets.
-- =========================================================
LOTB_GEMS = LOTB_GEMS or {}

local G = LOTB_GEMS
local DATA_DIR = "book_dota/gems"
local DATA_PREFIX = DATA_DIR .. "/"
local SAVE_DELAY = 2
local SendSync

G.Rarities = {
    common    = { name = "Rough",    color = Color(170, 170, 170), weight = 60 },
    uncommon  = { name = "Flawed",  color = Color(105, 190, 125), weight = 25 },
    rare      = { name = "Fine",      color = Color(70, 145, 255),  weight = 10 },
    epic      = { name = "Flawless",      color = Color(190, 80, 255),  weight = 4  },
    legendary = { name = "Perfect", color = Color(255, 190, 65),  weight = 1  },
}

G.Colors = {
    red    = { name = "Ruby",    stat = "damage", values = { common = 1, uncommon = 2, rare = 4, epic = 6, legendary = 8 }, color = Color(235, 65, 65) },
    blue   = { name = "Sapphire", stat = "armor",  values = { common = 4, uncommon = 8, rare = 12, epic = 16, legendary = 20 }, color = Color(75, 145, 255) },
    green  = { name = "Emerald",  stat = "health", values = { common = 4, uncommon = 8, rare = 12, epic = 16, legendary = 20 }, color = Color(75, 205, 105) },
    yellow = { name = "Topaz",    stat = "speed",  values = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }, color = Color(245, 205, 65) },
    purple = { name = "Amethyst", stat = "special", values = {}, color = Color(175, 95, 235), special = true },
    orange = { name = "Amber", stat = "special", values = {}, color = Color(245, 145, 55), special = true },
    brown = { name = "Citrine", stat = "special", values = {}, color = Color(135, 85, 55), special = true },
    lime = { name = "Peridot", stat = "special", values = {}, color = Color(175, 225, 75), special = true },
    turquoise = { name = "Turquoise", stat = "special", values = {}, color = Color(55, 205, 185), special = true },
    cyan = { name = "Aquamarine", stat = "special", values = {}, color = Color(105, 205, 245), special = true },
}

-- Common values are the baseline; higher rarities improve the special effect.
G.SpecialValues = {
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

util.AddNetworkString("LOTB_Gems_Sync")
util.AddNetworkString("LOTB_Gems_PlayReceiveSound")

-- Ship custom gem sounds when the files exist in sound/menus.
for _, soundName in ipairs({ "crystal.ogg", "jar1.ogg", "jar2.ogg", "jar3.ogg", "jar4.ogg" }) do
    local soundPath = "sound/menus/" .. soundName
    if file.Exists(soundPath, "GAME") then resource.AddFile(soundPath) end
end
util.AddNetworkString("LOTB_Gems_RequestSync")
util.AddNetworkString("LOTB_Gems_Insert")
util.AddNetworkString("LOTB_Gems_Upgrade")
util.AddNetworkString("LOTB_Gems_UpgradeResult")
util.AddNetworkString("LOTB_Gems_Craft")
util.AddNetworkString("LOTB_Gems_CraftResult")
util.AddNetworkString("LOTB_Gems_UseTool")

local function GetSteamKey(ply)
    if not IsValid(ply) or ply:IsBot() then return nil end
    local sid = ply:SteamID64()
    if not sid or sid == "" or sid == "0" then return nil end
    return sid
end

-- Самоцветы существуют только в пределах текущей сессии/раунда.
-- Функция оставлена для совместимости с остальным кодом системы.
local function SavePlayer(ply)
    return
end

local function QueueSave(ply)
    if not IsValid(ply) then return end
    local sid = GetSteamKey(ply)
    if not sid then return end
    timer.Create("LOTB_Gems_Save_" .. sid, SAVE_DELAY, 1, function()
        if IsValid(ply) then SavePlayer(ply) end
    end)
end

local function NewItemID(data)
    data.nextItemID = (tonumber(data.nextItemID) or 0) + 1
    return "item_" .. tostring(data.nextItemID)
end

local function NewGemID(data)
    data.nextGemID = (tonumber(data.nextGemID) or 0) + 1
    return "gem_" .. tostring(data.nextGemID)
end

local function LoadPlayer(ply)
    if not IsValid(ply) then return end
    local sid = GetSteamKey(ply)
    if not sid then
        ply.LOTBGemData = { nextItemID = 0, nextGemID = 0, gems = {}, items = {}, tools = { extractor = 0, copier = 0, socket_cell = 0 }, equipmentMap = { inventory = {}, equipped = {} }, weaponMap = {} }
        return
    end

    -- Не загружаем JSON с диска: каждый новый заход начинает
    -- новую сессию без самоцветов и старых сокетов.
    ply.LOTBGemData = {
        nextItemID = 0,
        nextGemID = 0,
        gems = {},
        items = {},
        tools = { extractor = 0, copier = 0, socket_cell = 0 },
        equipmentMap = { inventory = {}, equipped = {} },
        weaponMap = {},
    }
end

local function EnsureData(ply)
    if not IsValid(ply) then return nil end
    if not ply.LOTBGemData then LoadPlayer(ply) end
    ply.LOTBGemData.tools = istable(ply.LOTBGemData.tools) and ply.LOTBGemData.tools or { extractor = 0, copier = 0, socket_cell = 0 }
    for _, key in ipairs({ "extractor", "copier", "socket_cell" }) do
        ply.LOTBGemData.tools[key] = math.max(0, math.floor(tonumber(ply.LOTBGemData.tools[key]) or 0))
    end
    return ply.LOTBGemData
end

local function CreateGem(data, color, rarity)
    local def = G.Colors[color]
    local rar = G.Rarities[rarity]
    if not def or not rar then return nil end
    return {
        id = NewGemID(data),
        color = color,
        rarity = rarity,
        name = rar.name .. " " .. def.name,
    }
end

local function RandomGem(data, forcedRarity, forcedColor)
    -- Only the four basic gems are generated by random drops.
    -- Special gems must be crafted or granted administratively.
    local colors = { "red", "blue", "green", "yellow" }
    local color = forcedColor or colors[math.random(#colors)]
    local roll = math.random(1, 100)
    local rarity = forcedRarity or (roll <= 60 and "common"
        or (roll <= 85 and "uncommon"
        or (roll <= 95 and "rare"
        or (roll <= 99 and "epic" or "legendary"))))
    return CreateGem(data, color, rarity)
end

local function PlayGemReceiveSound(ply)
    if not IsValid(ply) then return end
    net.Start("LOTB_Gems_PlayReceiveSound")
    net.Send(ply)
end

function G.GiveGem(ply, color, rarity)
    if not IsValid(ply) then return false end
    local data = EnsureData(ply)
    if not data or not G.Colors[color] or not G.Rarities[rarity] then return false end
    local gem = RandomGem(data, rarity, color)
    if not gem then return false end
    data.gems[#data.gems + 1] = gem
    SavePlayer(ply)
    SendSync(ply)
    PlayGemReceiveSound(ply)
    return true
end

function G.AddTool(ply, tool, amount)
    if not IsValid(ply) then return false end
    if tool ~= "extractor" and tool ~= "copier" and tool ~= "socket_cell" then return false end
    local data = EnsureData(ply)
    if not data then return false end
    amount = math.max(1, math.floor(tonumber(amount) or 1))
    data.tools[tool] = (data.tools[tool] or 0) + amount
    SendSync(ply)
    return true
end

-- Bulk grant used by administrative commands. Sync once after all gems are created.
function G.GiveGems(ply, color, rarity, amount)
    if not IsValid(ply) then return false, 0 end
    local data = EnsureData(ply)
    if not data or not G.Colors[color] or not G.Rarities[rarity] then return false, 0 end

    amount = math.floor(tonumber(amount) or 0)
    amount = math.Clamp(amount, 1, 1000)
    local given = 0

    for _ = 1, amount do
        local gem = RandomGem(data, rarity, color)
        if not gem then break end
        data.gems[#data.gems + 1] = gem
        given = given + 1
    end

    if given <= 0 then return false, 0 end
    SavePlayer(ply)
    SendSync(ply)
    PlayGemReceiveSound(ply)
    return true, given
end

local function GetGemValue(gem)
    if not istable(gem) then return nil end
    local color = G.Colors[gem.color]
    if not color or color.special then return nil end
    local rarity = G.Rarities[gem.rarity] and gem.rarity or "common"
    return color.stat, color.values[rarity] or 0
end

local function GetSocketCount(price, excluded)
    if excluded then return 0 end
    return math.Clamp(math.floor(math.max(0, tonumber(price) or 0) / 100), 0, 255)
end

local function EquipmentPrice(classname, def)
    local price = EQUIPMENT.ShopPrices and EQUIPMENT.ShopPrices[classname]
    if not isnumber(price) or price <= 0 then
        price = def and (def.price or def.Price or def.cost) or 100
    end
    return tonumber(price) or 100
end

local function IsEquipmentExcluded(def)
    if not istable(def) then return true end
    return def.consumable == true or def.temporary == true or def.oneUse == true
        or def.one_use == true or def.consumable == true or def.subcategory == "Special"
end

local function EnsureEquipmentIDs(ply)
    local data = EnsureData(ply)
    if not data then return end
    local map = data.equipmentMap

    for i, classname in ipairs(ply.EquipInventory or {}) do
        local entry = map.inventory[tostring(i)]
        if not istable(entry) or entry.class ~= classname or not entry.id then
            map.inventory[tostring(i)] = { class = classname, id = NewItemID(data) }
        end
    end
    for key in pairs(map.inventory) do
        local idx = tonumber(key)
        if not idx or not (ply.EquipInventory or {})[idx] then map.inventory[key] = nil end
    end

    for slot, classname in pairs(ply.Equipped or {}) do
        local entry = map.equipped[slot]
        if not istable(entry) or entry.class ~= classname or not entry.id then
            map.equipped[slot] = { class = classname, id = NewItemID(data) }
        end
    end
    for slot in pairs(map.equipped) do
        if not (ply.Equipped or {})[slot] then map.equipped[slot] = nil end
    end
end

local function GetEquipmentRecord(ply, classname, id, location, slot, inventoryIndex)
    local data = EnsureData(ply)
    local def = EQUIPMENT.Definitions and EQUIPMENT.Definitions[classname]
    if not def then return nil end
    local price = EquipmentPrice(classname, def)
    local excluded = IsEquipmentExcluded(def)
    local sockets = GetSocketCount(price, excluded)
    data.items[id] = data.items[id] or { gems = {} }
    data.items[id].gems = istable(data.items[id].gems) and data.items[id].gems or {}
    local itemData = data.items[id]
    sockets = sockets + (tonumber(itemData.extraSockets) or 0)
    return {
        id = id, class = classname, name = def.name or def.PrintName or classname,
        kind = "equipment", location = location, slot = slot or "", index = inventoryIndex,
        sockets = sockets, gems = itemData.gems, copycat = itemData.copycat == true, copycatCount = tonumber(itemData.copycatCount) or (itemData.copycat and 1 or 0), socketCellUsed = itemData.socketCellUsed == true, price = price,
    }
end

local function WeaponPrice(classname, stored)
    if BOOK_DOTA and BOOK_DOTA.GetWeaponPrice then
        local p = BOOK_DOTA:GetWeaponPrice(classname)
        if isnumber(p) and p > 0 then return p end
    end
    return (stored and tonumber(stored.Price)) or 100
end

local function GetWeaponRecords(ply, records)
    local data = EnsureData(ply)
    local byClass = {}
    local weaponsList = ply:GetWeapons()
    table.sort(weaponsList, function(a, b)
        if a:GetClass() == b:GetClass() then return a:EntIndex() < b:EntIndex() end
        return a:GetClass() < b:GetClass()
    end)

    for _, wep in ipairs(weaponsList) do
        if not IsValid(wep) then continue end
        local classname = wep:GetClass()
        local stored = weapons.GetStored(classname)
        if not stored then continue end
        byClass[classname] = (byClass[classname] or 0) + 1
        local ordinal = byClass[classname]
        data.weaponMap[classname] = istable(data.weaponMap[classname]) and data.weaponMap[classname] or {}
        local id = data.weaponMap[classname][tostring(ordinal)]
        if not id then
            id = NewItemID(data)
            data.weaponMap[classname][tostring(ordinal)] = id
        end

        local special = string.lower(stored.SubCategory or "") == "special"
            or classname == "weapon_book_throwing_kniver"
        local price = WeaponPrice(classname, stored)
        local sockets = GetSocketCount(price, special)
        data.items[id] = data.items[id] or { gems = {} }
        data.items[id].gems = istable(data.items[id].gems) and data.items[id].gems or {}
        local itemData = data.items[id]
        sockets = sockets + (tonumber(itemData.extraSockets) or 0)
        records[#records + 1] = {
            id = id, class = classname, name = stored.PrintName or classname,
            kind = "weapon", location = "weapon", slot = "", entIndex = wep:EntIndex(),
            sockets = sockets, gems = itemData.gems, copycat = itemData.copycat == true, copycatCount = tonumber(itemData.copycatCount) or (itemData.copycat and 1 or 0), socketCellUsed = itemData.socketCellUsed == true, price = price,
        }
    end
end

local function BuildRecords(ply)
    local records = {}
    EnsureEquipmentIDs(ply)
    local map = ply.LOTBGemData.equipmentMap

    for i, classname in ipairs(ply.EquipInventory or {}) do
        local entry = map.inventory[tostring(i)]
        local rec = GetEquipmentRecord(ply, classname, entry.id, "inventory", nil, i)
        if rec then records[#records + 1] = rec end
    end
    for slot, classname in pairs(ply.Equipped or {}) do
        local entry = map.equipped[slot]
        local rec = GetEquipmentRecord(ply, classname, entry.id, "equipped", slot)
        if rec then records[#records + 1] = rec end
    end

    GetWeaponRecords(ply, records)
    return records
end

SendSync = function(ply)
    if not IsValid(ply) then return end
    local data = EnsureData(ply)
    if not data then return end
    local records = BuildRecords(ply)
    net.Start("LOTB_Gems_Sync")
        net.WriteTable({ gems = data.gems, items = records, tools = data.tools })
    net.Send(ply)
    QueueSave(ply)
end

function G.GetBonusesForPlayer(ply)
    local total = {
        health = 0, armor = 0, speed = 0, damage = 0, mana = 0,
        gemEvasion = 0, cooldownReduction = 0,
        gemArmorRegen = 0, gemHealthRegen = 0, gemManaRegen = 0,
        gemLifesteal = 0, gemSpellLifesteal = 0,
    }
    if not IsValid(ply) then return total end
    local data = EnsureData(ply)
    if not data then return total end

    local evasionRemaining = 1
    local cooldownRemaining = 1
    local records = BuildRecords(ply)

    local function AddGemBonus(gem, scale)
        local stat, value = GetGemValue(gem)
        if stat and total[stat] ~= nil then
            total[stat] = total[stat] + value * scale
            return
        end
        if not istable(gem) or not G.SpecialValues then return end
        local rarity = G.Rarities[gem.rarity] and gem.rarity or "common"
        if gem.color == "purple" then
            local evasion = ((G.SpecialValues.purple.evasion[rarity] or 0) * scale) / 100
            evasionRemaining = evasionRemaining * (1 - evasion)
            total.mana = total.mana + (G.SpecialValues.purple.mana[rarity] or 0) * scale
        elseif gem.color == "orange" then
            local reduction = ((G.SpecialValues.orange.cooldown[rarity] or 0) * scale) / 100
            cooldownRemaining = cooldownRemaining * (1 - reduction)
        elseif gem.color == "brown" then
            total.gemArmorRegen = total.gemArmorRegen + (G.SpecialValues.brown.armor_regen[rarity] or 0) * scale / 8
        elseif gem.color == "lime" then
            total.gemHealthRegen = total.gemHealthRegen + (G.SpecialValues.lime.health_regen[rarity] or 0) * scale / 4
        elseif gem.color == "turquoise" then
            total.gemManaRegen = total.gemManaRegen + (G.SpecialValues.turquoise.mana_regen[rarity] or 0) * scale / 4
        elseif gem.color == "cyan" then
            total.gemLifesteal = total.gemLifesteal + (G.SpecialValues.cyan.lifesteal[rarity] or 0) * scale / 100
            total.gemSpellLifesteal = total.gemSpellLifesteal + (G.SpecialValues.cyan.spell_lifesteal[rarity] or 0) * scale / 100
        end
    end

    for _, record in ipairs(records) do
        local active = record.kind == "weapon" or record.location == "equipped"
        if not active then continue end

        for _, gem in pairs(record.gems or {}) do
            AddGemBonus(gem, 1)
        end
        local copierCount = (record.copycat or (tonumber(record.copycatCount) or 0) > 0) and 1 or 0
        if copierCount > 0 then
            for _, gem in pairs(record.gems or {}) do
                AddGemBonus(gem, 0.3)
            end
        end
    end

    total.gemEvasion = (1 - evasionRemaining) * 100
    total.cooldownReduction = math.Clamp(1 - cooldownRemaining, 0, 0.75)
    return total
end
function G.GetCooldownReduction(ply)
    if not IsValid(ply) then return 0 end

    local data = EnsureData(ply)
    if not data then return 0 end

    -- Для перезарядки активного слота нужны только Amber.
    -- Не строим полные gem records и не сортируем весь список SWEP.
    EnsureEquipmentIDs(ply)

    local cooldownRemaining = 1
    local cooldownValues = G.SpecialValues
        and G.SpecialValues.orange
        and G.SpecialValues.orange.cooldown

    if not cooldownValues then return 0 end

    local function AddAmberFromItem(itemID)
        if not itemID then return end
        local itemData = data.items[itemID]
        if not istable(itemData) then return end

        local gems = itemData.gems
        if not istable(gems) then return end

        local scale = (itemData.copycat == true
            or (tonumber(itemData.copycatCount) or 0) > 0) and 1.3 or 1

        for _, gem in pairs(gems) do
            if not istable(gem) or gem.color ~= "orange" then continue end

            local rarity = G.Rarities[gem.rarity] and gem.rarity or "common"
            local reduction = (cooldownValues[rarity] or 0) * scale / 100
            cooldownRemaining = cooldownRemaining * (1 - reduction)
        end
    end

    -- Самоцветы надетой экипировки активны; инвентарь не учитываем.
    local equippedMap = data.equipmentMap and data.equipmentMap.equipped or {}
    for slot in pairs(ply.Equipped or {}) do
        local entry = equippedMap[slot]
        if istable(entry) then
            AddAmberFromItem(entry.id)
        end
    end

    -- Для оружия достаточно количества экземпляров каждого класса:
    -- порядок внутри одного класса не влияет на суммарный бонус,
    -- а каждый ordinal сохраняет собственный набор сокетов.
    local weaponCounts = {}
    for _, wep in ipairs(ply:GetWeapons()) do
        if not IsValid(wep) then continue end

        local classname = wep:GetClass()
        if not weapons.GetStored(classname) then continue end

        weaponCounts[classname] = (weaponCounts[classname] or 0) + 1
    end

    for classname, count in pairs(weaponCounts) do
        local classMap = data.weaponMap[classname]
        if not istable(classMap) then continue end

        for ordinal = 1, count do
            AddAmberFromItem(classMap[tostring(ordinal)])
        end
    end

    return math.Clamp(1 - cooldownRemaining, 0, 0.75)
end

local function FindItemRecord(ply, itemID)
    for _, record in ipairs(BuildRecords(ply)) do
        if record.id == itemID then return record end
    end
    return nil
end

-- Возвращает копию самоцветов, вставленных именно в этот экземпляр SWEP.
function G.GetWeaponGems(ply, wep)
    if not IsValid(ply) or not IsValid(wep) then return {} end
    for _, record in ipairs(BuildRecords(ply)) do
        if record.kind == "weapon" and record.entIndex == wep:EntIndex() then
            local result = {}
            for socket, gem in pairs(record.gems or {}) do
                if istable(gem) then result[#result + 1] = { socket = socket, gem = table.Copy(gem) } end
            end
            table.sort(result, function(x, y) return (tonumber(x.socket) or 0) < (tonumber(y.socket) or 0) end)
            local gems = {}
            for _, entry in ipairs(result) do gems[#gems + 1] = entry.gem end
            return gems
        end
    end
    return {}
end

-- Поглощает сокеты только указанного экземпляра оружия.
function G.ConsumeWeaponGems(ply, wep)
    if not IsValid(ply) or not IsValid(wep) then return {} end
    local record
    for _, candidate in ipairs(BuildRecords(ply)) do
        if candidate.kind == "weapon" and candidate.entIndex == wep:EntIndex() then
            record = candidate
            break
        end
    end
    if not record then return {} end

    local data = EnsureData(ply)
    local itemData = data and data.items[record.id]
    if not itemData then return {} end

    local indexed = {}
    for socket, gem in pairs(itemData.gems or {}) do
        if istable(gem) then indexed[#indexed + 1] = { socket = socket, gem = table.Copy(gem) } end
    end
    table.sort(indexed, function(x, y) return (tonumber(x.socket) or 0) < (tonumber(y.socket) or 0) end)
    local consumed = {}
    for _, entry in ipairs(indexed) do consumed[#consumed + 1] = entry.gem end
    itemData.gems = {}
    SavePlayer(ply)
    SendSync(ply)
    return consumed
end

net.Receive("LOTB_Gems_RequestSync", function(_, ply)
    if not IsValid(ply) then return end
    SendSync(ply)
end)

net.Receive("LOTB_Gems_Upgrade", function(_, ply)
    if not IsValid(ply) then return end
    local color = net.ReadString()
    local rarity = net.ReadString()
    local nextRarity = ({
        common = "uncommon",
        uncommon = "rare",
        rare = "epic",
        epic = "legendary",
    })[rarity]
    if not G.Colors[color] or not nextRarity then
        net.Start("LOTB_Gems_UpgradeResult") net.WriteBool(false) net.Send(ply)
        return
    end

    local data = EnsureData(ply)
    local found = {}
    for i, gem in ipairs(data.gems) do
        if istable(gem) and gem.color == color and gem.rarity == rarity then
            found[#found + 1] = i
            if #found == 3 then break end
        end
    end
    if #found < 3 then
        net.Start("LOTB_Gems_UpgradeResult") net.WriteBool(false) net.Send(ply)
        return
    end

    table.sort(found, function(a, b) return a > b end)
    for _, index in ipairs(found) do table.remove(data.gems, index) end
    data.gems[#data.gems + 1] = RandomGem(data, nextRarity, color)

    SavePlayer(ply)
    SendSync(ply)

    -- Explicit acknowledgement: the client evaluates remaining combinations
    -- only after this particular upgrade has been completed and synced.
    net.Start("LOTB_Gems_UpgradeResult")
        net.WriteBool(true)
    net.Send(ply)
end)

net.Receive("LOTB_Gems_Craft", function(_, ply)
    if not IsValid(ply) then return end
    local recipe = net.ReadString()
    local rarity = net.ReadString()
    local ingredients = ({
        purple = { "red", "blue" },       -- Amethyst
        orange = { "red", "yellow" },     -- Amber
        brown = { "red", "blue" },        -- Citrine
        lime = { "green", "yellow" },     -- Peridot
        turquoise = { "blue", "green" },  -- Turquoise
        cyan = { "blue", "yellow" },      -- Aquamarine
    })[recipe]

    if not ingredients or not G.Rarities[rarity] then
        net.Start("LOTB_Gems_CraftResult") net.WriteBool(false) net.Send(ply)
        return
    end

    local data = EnsureData(ply)
    local found = {}
    for _, color in ipairs(ingredients) do
        local index
        for i, gem in ipairs(data.gems) do
            if istable(gem) and gem.color == color and gem.rarity == rarity and not found[i] then
                index = i
                break
            end
        end
        if not index then
            net.Start("LOTB_Gems_CraftResult") net.WriteBool(false) net.Send(ply)
            return
        end
        found[index] = true
    end

    local indices = {}
    for index in pairs(found) do indices[#indices + 1] = index end
    table.sort(indices, function(a, b) return a > b end)
    for _, index in ipairs(indices) do table.remove(data.gems, index) end

    local crafted = CreateGem(data, recipe, rarity)
    if not crafted then
        net.Start("LOTB_Gems_CraftResult") net.WriteBool(false) net.Send(ply)
        return
    end
    data.gems[#data.gems + 1] = crafted

    -- Every crafted special gem has a 50% chance to produce one extra gem
    -- of the same type and rarity.
    if math.random(1, 100) <= 50 then
        local extra = CreateGem(data, recipe, rarity)
        if extra then data.gems[#data.gems + 1] = extra end
    end

    SavePlayer(ply)
    SendSync(ply)
    net.Start("LOTB_Gems_CraftResult") net.WriteBool(true) net.Send(ply)
end)

net.Receive("LOTB_Gems_UseTool", function(_, ply)
    if not IsValid(ply) then return end
    local tool = net.ReadString()
    local itemID = net.ReadString()
    local socket = net.ReadUInt(8)
    if itemID == "" then return end

    local data = EnsureData(ply)
    if not data or (data.tools[tool] or 0) < 1 then
        ply:ChatPrint("[Gems] You do not have this tool.")
        return
    end

    local record = FindItemRecord(ply, itemID)
    if not record then return end
    local itemData = data.items[itemID]
    if not itemData then return end
    itemData.gems = istable(itemData.gems) and itemData.gems or {}

    if tool == "extractor" then
        if socket < 1 or socket > (record.sockets or 0) then return end
        local gem = itemData.gems[socket]
        if not istable(gem) then
            ply:ChatPrint("[Gems] This socket is empty.")
            return
        end
        itemData.gems[socket] = nil
        data.gems[#data.gems + 1] = gem
        PlayGemReceiveSound(ply)
    elseif tool == "copier" then
        if itemData.copycat == true or (tonumber(itemData.copycatCount) or 0) > 0 then
            ply:ChatPrint("[Gems] Echo Prism has already been used on this item.")
            return
        end
        local hasGem = false
        for _, gem in pairs(itemData.gems) do
            if istable(gem) then hasGem = true break end
        end
        if not hasGem then
            ply:ChatPrint("[Gems] Insert at least one gem before using Echo Prism.")
            return
        end
        itemData.copycat = true
        itemData.copycatCount = 1
    elseif tool == "socket_cell" then
        if itemData.socketCellUsed then
            ply:ChatPrint("[Gems] A Socket Cell has already been used on this item.")
            return
        end
        itemData.socketCellUsed = true
        itemData.extraSockets = (tonumber(itemData.extraSockets) or 0) + 1
    else
        return
    end

    data.tools[tool] = math.max(0, (data.tools[tool] or 0) - 1)
    if EQUIPMENT and EQUIPMENT.ApplyBuffs then EQUIPMENT.ApplyBuffs(ply) end
    SavePlayer(ply)
    SendSync(ply)
end)

net.Receive("LOTB_Gems_Insert", function(_, ply)
    if not IsValid(ply) then return end
    local itemID = net.ReadString()
    local socket = net.ReadUInt(8)
    local gemID = net.ReadString()
    if itemID == "" or gemID == "" or socket < 1 then return end

    local data = EnsureData(ply)
    local record = FindItemRecord(ply, itemID)
    if not record or socket > (record.sockets or 0) then return end

    local ownedIndex
    for i, gem in ipairs(data.gems) do
        if istable(gem) and gem.id == gemID then ownedIndex = i break end
    end
    if not ownedIndex then return end

    local itemData = data.items[itemID]
    if not itemData then return end
    itemData.gems = istable(itemData.gems) and itemData.gems or {}

    -- Старый самоцвет уничтожается при замене.
    itemData.gems[socket] = table.remove(data.gems, ownedIndex)

    -- Achievement: socket three Legendary gems into this exact item.
    local legendaryCount = 0
    for _, socketedGem in pairs(itemData.gems) do
        if istable(socketedGem) and socketedGem.rarity == "legendary" then
            legendaryCount = legendaryCount + 1
        end
    end
    if legendaryCount >= 3 and BOOK_DOTA and BOOK_DOTA.UnlockAchievement then
        BOOK_DOTA:UnlockAchievement(ply, "gem_collector")
    end

    if EQUIPMENT and EQUIPMENT.ApplyBuffs then EQUIPMENT.ApplyBuffs(ply) end
    SavePlayer(ply)
    SendSync(ply)
end)

-- Keep socket IDs attached to individual equipment instances when moving
-- between inventory and equipment slots.
local oldGiveItem = EQUIPMENT.GiveItem
if oldGiveItem then
    EQUIPMENT.GiveItem = function(ply, classname, ...)
        if IsValid(ply) then EnsureEquipmentIDs(ply) end
        local before = IsValid(ply) and #(ply.EquipInventory or {}) or 0
        local result = oldGiveItem(ply, classname, ...)
        if result and IsValid(ply) then
            local data = EnsureData(ply)
            data.equipmentMap.inventory[tostring(before + 1)] = { class = classname, id = NewItemID(data) }
            SendSync(ply)
        end
        return result
    end
end

local oldEquip = EQUIPMENT.Equip
if oldEquip then
    EQUIPMENT.Equip = function(ply, classname, ...)
        if not IsValid(ply) then return oldEquip(ply, classname, ...) end
        EnsureEquipmentIDs(ply)
        local data = EnsureData(ply)
        local map = data.equipmentMap
        local idx
        for i, c in ipairs(ply.EquipInventory or {}) do
            if c == classname then idx = i break end
        end
        local def = EQUIPMENT.Definitions[classname]
        local slot = def and def.slot
        if slot == "ring" then
            slot = not ply.Equipped.ring1 and "ring1" or (not ply.Equipped.ring2 and "ring2" or "ring1")
        end
        if not idx or not slot or not EQUIPMENT.Slots[slot] then
            return oldEquip(ply, classname, ...)
        end

        local previousMap = table.Copy(map)
        local newEntry = map.inventory[tostring(idx)]
        local oldEntry = map.equipped[slot]

        -- Move records before the legacy function calls ApplyBuffs().
        for i = idx, #ply.EquipInventory - 1 do
            map.inventory[tostring(i)] = map.inventory[tostring(i + 1)]
        end
        map.inventory[tostring(#ply.EquipInventory)] = nil
        if oldEntry then
            map.inventory[tostring(#ply.EquipInventory)] = oldEntry
        end
        map.equipped[slot] = newEntry

        local result = oldEquip(ply, classname, ...)
        if not result then
            data.equipmentMap = previousMap
            return result
        end
        SendSync(ply)
        return result
    end
end

local oldUnequip = EQUIPMENT.Unequip
if oldUnequip then
    EQUIPMENT.Unequip = function(ply, slot, ...)
        if not IsValid(ply) then return oldUnequip(ply, slot, ...) end
        EnsureEquipmentIDs(ply)
        local data = EnsureData(ply)
        local map = data.equipmentMap
        local entry = map.equipped[slot]
        if not entry then return oldUnequip(ply, slot, ...) end

        local previousMap = table.Copy(map)
        map.equipped[slot] = nil
        map.inventory[tostring(#ply.EquipInventory + 1)] = entry

        local result = oldUnequip(ply, slot, ...)
        if not result then
            data.equipmentMap = previousMap
            return result
        end
        SendSync(ply)
        return result
    end
end

-- Preserve the equipment IDs while the existing death/respawn code moves
-- all equipped items into EquipInventory and later restores EquipSnapshot.
-- Rebuild the inventory map instead of filling only empty indices: stale indices
-- or duplicate item classes must never cause a socketed item record to be replaced.
hook.Add("PlayerDeath", "LOTB_Gems_TrackEquipmentDeath", function(ply)
    if not IsValid(ply) then return end

    local data = EnsureData(ply)
    if not data then return end

    -- Capture equipped item IDs immediately, before the death/respawn flow
    -- can clear or rebuild the equipment tables. IDs, not class names, own gems.
    local equippedSnapshot = {}
    local map = data.equipmentMap
    map.inventory = istable(map.inventory) and map.inventory or {}
    map.equipped = istable(map.equipped) and map.equipped or {}
    for slot, entry in pairs(map.equipped) do
        if istable(entry) and entry.id and entry.class then
            equippedSnapshot[slot] = { id = entry.id, class = entry.class }
        end
    end

    -- Keep this snapshot on the player as well as in the delayed callback.
    -- Respawn can happen before the 0.1s reconciliation timer fires.
    ply._LOTBGemDeathEquippedSnapshot = table.Copy(equippedSnapshot)

    timer.Simple(0.1, function()
        if not IsValid(ply) then return end

        local currentData = EnsureData(ply)
        if not currentData then return end

        local currentMap = currentData.equipmentMap
        currentMap.inventory = istable(currentMap.inventory) and currentMap.inventory or {}
        currentMap.equipped = istable(currentMap.equipped) and currentMap.equipped or {}

        -- Keep records belonging to items that were already in inventory.
        local oldInventory = currentMap.inventory
        local used = {}
        local rebuilt = {}

        -- The death hook moves equipped items into EquipInventory. Preserve
        -- their original IDs from the slot snapshot, including duplicate classes.
        local equippedByClass = {}
        for slot, snapshotEntry in pairs(equippedSnapshot) do
            local snapshotClass = (ply.EquipSnapshot and ply.EquipSnapshot[slot]) or snapshotEntry.class
            if snapshotClass == snapshotEntry.class then
                equippedByClass[snapshotEntry.class] = equippedByClass[snapshotEntry.class] or {}
                equippedByClass[snapshotEntry.class][#equippedByClass[snapshotEntry.class] + 1] = snapshotEntry
            end
        end

        for i, classname in ipairs(ply.EquipInventory or {}) do
            local entry = oldInventory[tostring(i)]

            -- Preserve the exact inventory item at this index first.
            if istable(entry) and entry.class == classname and entry.id and not used[entry.id] then
                rebuilt[tostring(i)] = entry
                used[entry.id] = true
            else
                -- Recover an inventory record if earlier removals shifted indices.
                for _, oldEntry in pairs(oldInventory) do
                    if istable(oldEntry) and oldEntry.id and not used[oldEntry.id] and oldEntry.class == classname then
                        rebuilt[tostring(i)] = oldEntry
                        used[oldEntry.id] = true
                        break
                    end
                end
            end

            if not rebuilt[tostring(i)] then
                local queue = equippedByClass[classname]
                while queue and #queue > 0 do
                    local candidate = table.remove(queue, 1)
                    if candidate and candidate.id and not used[candidate.id] then
                        rebuilt[tostring(i)] = { class = candidate.class, id = candidate.id }
                        used[candidate.id] = true
                        break
                    end
                end
            end
        end

        currentMap.inventory = rebuilt
        currentMap.equipped = {}

        -- The synchronous respawn wrapper may already have consumed this snapshot.
        if ply._LOTBGemDeathEquippedSnapshot then
            ply._LOTBGemDeathEquippedSnapshot = nil
        end

        -- Create IDs only for genuinely new items. Never replace the records
        -- in currentData.items that contain the socketed gems.
        EnsureEquipmentIDs(ply)
        SavePlayer(ply)
        SendSync(ply)
    end)
end)

-- Move socket records for items stripped on death back into the inventory map
-- BEFORE EnsureEquipmentIDs() runs. The legacy death hook clears ply.Equipped,
-- so calling EnsureEquipmentIDs first would otherwise delete map.equipped.
local function RestorePendingDeathGemRecords(ply)
    if not IsValid(ply) then return end

    local data = EnsureData(ply)
    if not data then return end

    local pending = ply._LOTBGemDeathEquippedSnapshot
    if not istable(pending) or not next(pending) then return end

    local map = data.equipmentMap
    map.inventory = istable(map.inventory) and map.inventory or {}
    map.equipped = istable(map.equipped) and map.equipped or {}

    local queues = {}
    local usedIDs = {}

    local function QueueEntry(classname, entry)
        if not classname or not istable(entry) or not entry.id or usedIDs[entry.id] then return end
        if entry.class ~= classname then return end
        queues[classname] = queues[classname] or {}
        queues[classname][#queues[classname] + 1] = entry
        usedIDs[entry.id] = true
    end

    -- Existing inventory instances keep priority and their exact IDs.
    for i, classname in ipairs(ply.EquipInventory or {}) do
        QueueEntry(classname, map.inventory[tostring(i)])
    end

    -- Add records for equipped instances that the death handler moved to inventory.
    for slot, snapshotEntry in pairs(pending) do
        local currentEntry = map.equipped[slot]
        if istable(currentEntry) and currentEntry.class == snapshotEntry.class then
            QueueEntry(snapshotEntry.class, currentEntry)
        elseif snapshotEntry.id then
            QueueEntry(snapshotEntry.class, snapshotEntry)
        end
    end

    local rebuilt = {}
    for i, classname in ipairs(ply.EquipInventory or {}) do
        local queue = queues[classname]
        if queue and #queue > 0 then
            rebuilt[tostring(i)] = table.remove(queue, 1)
        end
    end

    map.inventory = rebuilt
    for slot, snapshotEntry in pairs(pending) do
        if not (ply.Equipped and ply.Equipped[slot]) then
            map.equipped[slot] = nil
        end
    end

    ply._LOTBGemDeathEquippedSnapshot = nil
end

local oldRestore = EQUIPMENT.RestoreEquipmentOnSpawn
if oldRestore then
    EQUIPMENT.RestoreEquipmentOnSpawn = function(ply, ...)
        if not IsValid(ply) then return oldRestore(ply, ...) end
        RestorePendingDeathGemRecords(ply)
        EnsureEquipmentIDs(ply)
        local data = EnsureData(ply)
        local map = data.equipmentMap

        -- Snapshot the inventory's item records before the legacy restore
        -- function removes matching class names from the string inventory.
        local queues = {}
        for i, classname in ipairs(ply.EquipInventory or {}) do
            local entry = map.inventory[tostring(i)]
            if entry and entry.class == classname then
                queues[classname] = queues[classname] or {}
                queues[classname][#queues[classname] + 1] = entry
            end
        end

        local restoreIDs = {}
        for slot, classname in pairs(ply.EquipSnapshot or {}) do
            local queue = queues[classname]
            if queue and #queue > 0 then
                restoreIDs[slot] = table.remove(queue, 1)
            end
        end

        local result = oldRestore(ply, ...)

        for slot, entry in pairs(restoreIDs) do
            if ply.Equipped and ply.Equipped[slot] then
                map.equipped[slot] = entry
            end
        end

        -- Rebuild index keys after table.remove shifted the inventory.
        local rebuilt = {}
        for i, classname in ipairs(ply.EquipInventory or {}) do
            local queue = queues[classname]
            if queue and #queue > 0 then
                rebuilt[tostring(i)] = table.remove(queue, 1)
            end
        end
        map.inventory = rebuilt
        EnsureEquipmentIDs(ply)
        if EQUIPMENT and EQUIPMENT.ApplyBuffs then EQUIPMENT.ApplyBuffs(ply) end
        SavePlayer(ply)
        return result
    end
end

-- При входе игрок получает пустой инвентарь самоцветов.
-- Никаких стартовых самоцветов не выдаём.
hook.Add("PlayerInitialSpawn", "LOTB_Gems_LoadAndGrantStarter", function(ply)
    timer.Simple(1, function()
        if not IsValid(ply) then return end
        local data = EnsureData(ply)
        if not data then return end
        EnsureEquipmentIDs(ply)
        SendSync(ply)
    end)
end)

-- Полный сброс самоцветов и сокетов в начале каждого нового раунда.
function G.ResetRound(ply)
    if not IsValid(ply) then return end

    ply.LOTBGemData = {
        nextItemID = 0,
        nextGemID = 0,
        gems = {},
        items = {},
        tools = { extractor = 0, copier = 0, socket_cell = 0 },
        equipmentMap = { inventory = {}, equipped = {} },
        weaponMap = {},
    }

    EnsureEquipmentIDs(ply)
    if EQUIPMENT and EQUIPMENT.ApplyBuffs then
        EQUIPMENT.ApplyBuffs(ply)
    end
    SendSync(ply)
end

hook.Add("PlayerSpawn", "LOTB_Gems_ReapplyStats", function(ply)
    timer.Simple(0.6, function()
        if not IsValid(ply) then return end
        if EQUIPMENT and EQUIPMENT.ApplyBuffs then EQUIPMENT.ApplyBuffs(ply) end
        SendSync(ply)
    end)
end)

-- Weapon gem stats are active while the weapon remains in the player's inventory.
-- Refresh only when the weapon inventory changes. Compare class counts directly:
-- this avoids sorting the weapon list and building a temporary concatenated string
-- every half-second, while still treating duplicate weapons as separate entries.
timer.Create("LOTB_Gems_WeaponInventoryWatch", 0.5, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply.LOTBGemData then continue end

        local currentCounts = {}
        for _, wep in ipairs(ply:GetWeapons()) do
            if IsValid(wep) then
                local classname = wep:GetClass()
                currentCounts[classname] = (currentCounts[classname] or 0) + 1
            end
        end

        local previousCounts = ply._LOTBGemWeaponCounts
        local changed = not previousCounts

        if not changed then
            for classname, count in pairs(currentCounts) do
                if previousCounts[classname] ~= count then
                    changed = true
                    break
                end
            end

            if not changed then
                for classname, count in pairs(previousCounts) do
                    if currentCounts[classname] ~= count then
                        changed = true
                        break
                    end
                end
            end
        end

        if changed then
            ply._LOTBGemWeaponCounts = currentCounts
            if EQUIPMENT and EQUIPMENT.ApplyBuffs then EQUIPMENT.ApplyBuffs(ply) end
            SendSync(ply)
        end
    end
end)

hook.Add("PlayerDisconnected", "LOTB_Gems_SaveDisconnect", function(ply)
    SavePlayer(ply)
end)

hook.Add("ShutDown", "LOTB_Gems_SaveShutdown", function()
    for _, ply in ipairs(player.GetAll()) do SavePlayer(ply) end
end)

concommand.Add("lotb_gems_reset_starter", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    for _, target in ipairs(IsValid(ply) and { ply } or player.GetAll()) do
        local data = EnsureData(target)
        data.starterGranted = false
        SavePlayer(target)
        target:ChatPrint("[Gems] Starter gem grant reset. Reconnect to receive three gems.")
    end
end)

print("[LOTB] Gem and socket system loaded.")
