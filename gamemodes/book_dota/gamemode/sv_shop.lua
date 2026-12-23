BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_OpenShop")
util.AddNetworkString("BookDota_ShopGold_Request")
util.AddNetworkString("BookDota_ShopGold_Sync")
util.AddNetworkString("BookDota_BuyWeapon")
util.AddNetworkString("BookDota_BuyGemTool")
util.AddNetworkString("BookDota_ShopSync")
-- =========================================================
-- ХЕЛПЕР: находится ли игрок у своего фонтана
-- =========================================================
local function IsNearOwnFountain(ply)
    if not IsValid(ply) then return false end
    local myTeam = ply:Team()
    if myTeam ~= 2 and myTeam ~= 3 then return false end

    local radius = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.FOUNTAIN_SHOP_RADIUS) or 400
    local r2 = radius * radius
    local plyPos = ply:GetPos()

    for _, fountain in ipairs(ents.FindByClass("thaum_fountain")) do
        if not IsValid(fountain) then continue end
        if not fountain.GetTeamId then continue end
        if fountain:GetTeamId() ~= myTeam then continue end
        if fountain:GetPos():DistToSqr(plyPos) <= r2 then
            return true
        end
    end
    return false
end
-- =========================================================
-- СБОР ВСЕХ SWEP ИЗ АДДОНА
-- =========================================================
local SHOP_TAG_RULES = {
    { id = "Charged Attack", words = { "charge", "charged", "charging" } },
    { id = "Swing Attack", words = { "swing", "slash", "slashes", "sweeping", "sweep" } },
    { id = "AoE Attack", words = { "aoe", "area", "radius", "explosion", "explosive", "nearby enemies", "multiple enemies" } },
    { id = "Mobility", words = { "mobility", "dash", "blink", "teleport", "leap", "jump", "movement speed", "move quickly" } },
    { id = "Damage", words = { "damage", "attack", "strike", "critical", "crit", "bleed", "burn", "poison" } },
    { id = "Survivability", words = { "heal", "healing", "health", "armor", "shield", "resist", "invulnerab", "damage reduction", "evasion" } },
    { id = "Crowd Control", words = { "stun", "slow", "freeze", "root", "pull", "knockback", "knock back", "silence", "immobil" } },
    { id = "Summoning", words = { "summon", "summoning", "turret", "minion", "creature", "companion" } },
    { id = "Ranged Attack", words = { "projectile", "ranged", "throw", "shoot", "bullet", "missile", "arrow" } },
    { id = "Support", words = { "ally", "allies", "team", "support", "mana restore", "buff", "aura" } },
    { id = "Utility", words = { "utility", "vision", "reveal", "dispel", "steal", "resource", "gather" } },
}

local function BuildShopWeaponTags(wep)
    local tags, seen = {}, {}
    local function AddTag(tag)
        if not isstring(tag) or tag == "" then return end
        if seen[string.lower(tag)] then return end
        seen[string.lower(tag)] = true
        tags[#tags + 1] = tag
    end

    -- Ручные теги полностью заменяют автоопределение.
    -- Пример в файле SWEP:
    -- SWEP.ShopTags = { "Damage", "Mobility", "AoE Attack" }
    if istable(wep.ShopTags) then
        for _, tag in ipairs(wep.ShopTags) do AddTag(tag) end
        if #tags > 0 then
            return tags
        end
    end

    -- Если ручные теги не заданы (или список пустой), используем автоопределение.
    local text = string.lower(table.concat({
        tostring(wep.Purpose or ""),
        tostring(wep.Instructions or wep.Instruction or ""),
        tostring(wep.PrintName or ""),
        tostring(wep.SubCategory or ""),
    }, " "))

    for _, rule in ipairs(SHOP_TAG_RULES) do
        for _, word in ipairs(rule.words) do
            if string.find(text, word, 1, true) then
                AddTag(rule.id)
                break
            end
        end
    end

    return tags
end

function BOOK_DOTA:GetShopWeapons(shopCategories)
    local list = {}

    local normalized = {}
    if shopCategories then
        for k, v in pairs(shopCategories) do
            normalized[string.lower(k)] = v
        end
    end

    for class, data in pairs(weapons.GetList()) do
        if not data.ClassName then continue end
        local classname = data.ClassName

        local wep = weapons.GetStored(classname)
        if not wep then continue end

        local sub = wep.SubCategory or "Misc"
        local subLower = string.lower(sub)

        local isSpecial = (subLower == "special")

        -- Special берём независимо от Category/Spawnable.
        -- Всё остальное — только из "Library of the Banished" и только Spawnable.
        if not isSpecial then
            if not wep.Spawnable then continue end
            if not wep.Category then continue end
            if wep.Category ~= "Library of the Banished" then continue end
        end

        -- Фильтр по категориям (сравнение без регистра)
        if shopCategories and not normalized[subLower] then continue end

        list[#list + 1] = {
            class = classname,
            name = wep.PrintName or classname,
            category = wep.Category,
            subcategory = sub,
            price = BOOK_DOTA:GetWeaponPrice(classname),
            model = wep.WorldModel or "",
            purpose = wep.Purpose or "",
            instruction = wep.Instructions or wep.Instruction or "",
            tags = BuildShopWeaponTags(wep),
        }
    end

    table.sort(list, function(a, b)
        if a.subcategory ~= b.subcategory then
            return a.subcategory < b.subcategory
        end
        return a.name < b.name
    end)

    return list
end
-- =========================================================
-- ЦЕНА
-- =========================================================
-- Базовая цена по подкатегории. Можно расширить.
BOOK_DOTA.PRICES = {
    ["Artifacts"]    = 325,
    ["Combat"]       = 200,
    ["Thaumaturgy"]  = 200,
    ["Agility"]        = 175,
    ["Support"]      = 150,
    ["Other"]         = 100,
	    ["Summoning"]         = 250,
		["Ranged"]         = 350,
}

function BOOK_DOTA:GetWeaponPrice(classname)
    local wep = weapons.GetStored(classname)
    if not wep then return 100 end

    -- 1. Централизованная таблица
    if BOOK_DOTA.CUSTOM_PRICES and BOOK_DOTA.CUSTOM_PRICES[classname] then
        return BOOK_DOTA.CUSTOM_PRICES[classname]
    end

    -- 2. Индивидуальная цена из SWEP
    if wep.Price and isnumber(wep.Price) and wep.Price > 0 then
        return wep.Price
    end

    -- 3. По подкатегории
    local sub = wep.SubCategory or "Misc"
    return BOOK_DOTA.PRICES[sub] or 100
end
function BOOK_DOTA:GetShopForPhase(phase)
    if phase == "battle" then
        return BOOK_DOTA.CONFIG.SHOP_BATTLE_CATEGORIES
    end
    return BOOK_DOTA.CONFIG.SHOP_START_CATEGORIES
end
-- =========================================================
-- ПРОВЕРКА ДОСТУПА
-- =========================================================
function BOOK_DOTA:CanBuy(ply, wep)
    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if not data or not data.role then return false, "No role" end

    local phase = BOOK_DOTA.State.phase or "waiting"
    local sub = string.lower(wep.subcategory or "")

    -- В фазе battle: Special всегда, артефакты/книги — только у фонтана.
    -- В остальных фазах: всё, что в SHOP_START_CATEGORIES.
    local allowedCategories = {}
    if phase == "battle" then
        for k, v in pairs(BOOK_DOTA.CONFIG.SHOP_BATTLE_CATEGORIES or {}) do
            allowedCategories[string.lower(k)] = v
        end
        for k, v in pairs(BOOK_DOTA.CONFIG.SHOP_BATTLE_FOUNTAIN_ONLY or {}) do
            allowedCategories[string.lower(k)] = v
        end
    else
        for k, v in pairs(BOOK_DOTA:GetShopForPhase(phase) or {}) do
            allowedCategories[string.lower(k)] = v
        end
    end

    if not allowedCategories[sub] then
        return false, "This item is not available in the current shop."
    end

    -- Ограничение по роли (только для артефактов/книг, не для расходников)
    if sub ~= "special" then
        local allowed = BOOK_DOTA.ROLE_SHOP[data.role] or {}
        local normalizedAllowed = {}
        for k, v in pairs(allowed) do
            normalizedAllowed[string.lower(k)] = v
        end
        if not normalizedAllowed[sub] then
            return false, "Your role cannot buy this."
        end
    end

    -- В фазе battle артефакты и книги — только у своего фонтана
    if phase == "battle" and not BOOK_DOTA.CONFIG.SHOP_BATTLE_CATEGORIES[string.lower(wep.subcategory or "")] then
        if not IsNearOwnFountain(ply) then
            return false, "Buy this at your fountain."
        end
    end

    if BOOK_DOTA:GetPlayerGold(ply) < wep.price then
        return false, "Not enough gold."
    end

    local count = 0

    for _, w in ipairs(ply:GetWeapons()) do
        local cls = w:GetClass()
        if cls ~= "weapon_book_throwing_kniver"
            and cls ~= "weapon_book_arcane_sword" then
            count = count + 1
        end
    end
    if count >= BOOK_DOTA.CONFIG.MAX_WEAPONS then
        return false, "Inventory full."
    end

    return true
end
-- =========================================================
-- =========================================================
-- ПОДСЧЁТ SWEP В ИНВЕНТАРЕ
-- =========================================================
function BOOK_DOTA:GetWeaponInventoryCount(ply)
    if not IsValid(ply) then return 0 end

    local count = 0
    for _, wep in ipairs(ply:GetWeapons()) do
        if not IsValid(wep) then continue end
        local class = wep:GetClass()
        if class ~= "weapon_book_throwing_kniver"
            and class ~= "weapon_book_arcane_sword" then
            count = count + 1
        end
    end

    return count
end

function BOOK_DOTA:OpenShop(ply)
    if not IsValid(ply) then return end
    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if not data then return end

    local phase = BOOK_DOTA.State.phase or "waiting"

    local shopCategories
    if phase == "battle" then
        shopCategories = table.Copy(BOOK_DOTA.CONFIG.SHOP_BATTLE_CATEGORIES or {})
        for k, v in pairs(BOOK_DOTA.CONFIG.SHOP_BATTLE_FOUNTAIN_ONLY or {}) do
            shopCategories[k] = v
        end
    else
        shopCategories = BOOK_DOTA:GetShopForPhase(phase)
    end

    net.Start("BookDota_OpenShop")
    net.WriteTable({
        gold = BOOK_DOTA:GetPlayerGold(ply),
        role = data.role,
        team = data.team,
        phase = phase,
        shopCategories = shopCategories,
        weapons = BOOK_DOTA:GetShopWeapons(shopCategories),
        allowed = BOOK_DOTA.ROLE_SHOP[data.role] or {},
        prices = BOOK_DOTA.PRICES,
        nearFountain = IsNearOwnFountain(ply),
        -- Gem tools are available in every game phase, but only at the player's own fountain.
        gemShopAvailable = IsNearOwnFountain(ply),
        gemTools = {
            { id = "extractor", class = "book_dota_gem_tool_extractor", name = "Gem Extractor", desc = "Extracts a socketed gem and returns it to your gem inventory. Consumed on use.", price = 150 },
            { id = "copier", class = "book_dota_gem_tool_copier", name = "Echo Prism", desc = "Adds a permanent 30% copy of the effects of every other gem socketed in this item. Can be used only once per item.", price = 200 },
            { id = "socket_cell", class = "book_dota_gem_tool_socket_cell", name = "Gem Socket Cell", desc = "Permanently adds one extra gem socket to one item. One use per item.", price = 200 },
        },
        equipment = BOOK_DOTA:GetEquipmentShopList(ply),
        equipmentInventoryCount = #(ply.EquipInventory or {}),
        equipmentInventoryMax = 10,
        weaponInventoryCount = BOOK_DOTA:GetWeaponInventoryCount(ply),
        weaponInventoryMax = BOOK_DOTA.CONFIG.MAX_WEAPONS or 6,
    })
net.Send(ply)
end
-- =========================================================
net.Receive("BookDota_BuyGemTool", function(_, ply)
    if not IsValid(ply) then return end
    local toolID = net.ReadString()
    local prices = { extractor = 150, copier = 200, socket_cell = 200 }
    local price = prices[toolID]
    if not price then return end

    local data = BOOK_DOTA.State and BOOK_DOTA.State.players[ply:SteamID64()]
    if not data or not data.role then return end

    if not IsNearOwnFountain(ply) then
        ply:ChatPrint("Gem tools can only be purchased at your fountain.")
        return
    end
    if BOOK_DOTA:GetPlayerGold(ply) < price then
        ply:ChatPrint("Not enough gold.")
        return
    end
    if not LOTB_GEMS or not LOTB_GEMS.AddTool or not LOTB_GEMS.AddTool(ply, toolID, 1) then return end

    local spent = BOOK_DOTA:SpendPlayerGold(ply, price)
    if not spent then return end
    ply:ChatPrint("Bought " .. (toolID == "extractor" and "Gem Extractor" or (toolID == "copier" and "Echo Prism" or "Gem Socket Cell")) .. " for " .. price .. "g")
    ply:EmitSound("dota/ui_buy.ogg", 75, 100)
    BOOK_DOTA:OpenShop(ply)
end)

net.Receive("BookDota_BuyWeapon", function(_, ply)
    local classname = net.ReadString()
    if not isstring(classname) then return end

    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if not data then return end

    -- Фаза: только prebattle или battle (опционально — только prebattle)
    local phase = BOOK_DOTA.State.phase
if phase ~= "waiting" and phase ~= "prep" and phase ~= "battle" then
    ply:ChatPrint("Shop is closed.")
    return
end

    local wepStored = weapons.GetStored(classname)
    if not wepStored then return end
    if wepStored.Category ~= "Library of the Banished" then return end

    local wep = {
        class = classname,
        name = wepStored.PrintName or classname,
        subcategory = wepStored.SubCategory or "Misc",
        price = BOOK_DOTA:GetWeaponPrice(classname),
    }

    local ok, err = BOOK_DOTA:CanBuy(ply, wep)
    if not ok then
        ply:ChatPrint("" .. err)
        return
    end

    -- Списываем золото
    local spent = BOOK_DOTA:SpendPlayerGold(ply, wep.price)
    if not spent then
        ply:ChatPrint("Not enough gold.")
        return
    end

    -- Выдаём оружие
	-- Если оружие уже есть — добавляем патроны
if ply:HasWeapon(classname) then
    local existing = ply:GetWeapon(classname)
    if IsValid(existing) then
        -- Если у оружия есть Clip1 — добавляем 1 патрон
        if existing.Clip1 and existing.SetClip1 then
            local maxClip = existing.Primary and existing.Primary.ClipSize or 1
            -- Не ограничиваем сверху — пусть копится
            existing:SetClip1(existing:Clip1() + 1)
        end
    end
else
    -- Новое оружие — выдаём
    ply:Give(classname)

    -- Устанавливаем стартовые патроны
    local newWep = ply:GetWeapon(classname)
    if IsValid(newWep) and newWep.Clip1 and newWep.SetClip1 then
        local defaultClip = newWep.Primary and newWep.Primary.DefaultClip or 1
        newWep:SetClip1(defaultClip)
    end
end

ply:ChatPrint("Bought " .. wep.name .. " for " .. wep.price .. "g")
ply:EmitSound("dota/ui_buy.ogg", 75, 100)
	-- Сохраняем в data.savedWeapons, чтобы выдать после респавна
if not data.savedWeapons then data.savedWeapons = {} end
data.savedWeapons[#data.savedWeapons + 1] = classname

    -- Обновляем магазин
    BOOK_DOTA:OpenShop(ply)
end)

-- =========================================================
-- ЗАКРЫТИЕ МАГАЗИНА
-- =========================================================
function BOOK_DOTA:CloseShop(ply)
    if not IsValid(ply) then return end
    net.Start("BookDota_ShopSync")
        net.WriteBool(false)
    net.Send(ply)
end

net.Receive("BookDota_ShopGold_Request", function(_, ply)
    if not IsValid(ply) then return end

    local gold = math.Clamp(math.floor(tonumber(BOOK_DOTA:GetPlayerGold(ply)) or 0), 0, 65535)
    net.Start("BookDota_ShopGold_Sync")
        net.WriteUInt(gold, 16)
        net.WriteUInt(math.Clamp(#(ply.EquipInventory or {}), 0, 255), 8)
        net.WriteUInt(math.Clamp(BOOK_DOTA:GetWeaponInventoryCount(ply), 0, 255), 8)
    net.Send(ply)
end)

util.AddNetworkString("BookDota_RequestShop")

net.Receive("BookDota_RequestShop", function(_, ply)
    if not IsValid(ply) then return end

    local phase = BOOK_DOTA.State.phase
    if phase ~= "waiting" and phase ~= "prep" and phase ~= "battle" then
        ply:ChatPrint("Shop is closed.")
        return
    end

    BOOK_DOTA:OpenShop(ply)
end)

-- =========================================================
-- ЭКИПИРОВКА В МАГАЗИНЕ
-- =========================================================
function BOOK_DOTA:GetEquipmentShopList(ply)
    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if not data or not data.role then return {} end

    local list = {}
       for classname, def in pairs(EQUIPMENT.Definitions) do
        if def.neutral  then continue end  -- нейтральные не продаются
        if def.crafted  then continue end  -- создаётся только в кузне
        if not def.component and EQUIPMENT.CraftRecipes and EQUIPMENT.CraftRecipes[classname] then
            continue                       -- есть рецепт и не компонент → только кузня
        end
        if EQUIPMENT.CanRoleBuy(data.role, def.slot) then
        local stats = table.Copy(def.buffs or {})
        if isnumber(def.evasion) then stats.evasion = def.evasion end
        if isnumber(def.regen) then stats.regen = def.regen end
        if isnumber(def.regen_flat) then stats.regen_flat = def.regen_flat end
        if isnumber(def.regen_armor_flat) then stats.regen_armor_flat = def.regen_armor_flat end
        if isnumber(def.regen_armor_threshold) then stats.regen_armor_threshold = def.regen_armor_threshold end
        if isnumber(def.aura_armor_regen) then stats.aura_armor_regen = def.aura_armor_regen end
        if isnumber(def.aura_armor_regen) then
            stats.aura_armor_regen = def.aura_armor_regen
            stats.aura_armor_regen_threshold = def.aura_armor_regen_threshold or def.regen_armor_threshold
        end
        if istable(def.tranquil) and isnumber(def.tranquil.regen_hp_per_sec) then
            stats.conditional_regen_hp_per_sec = def.tranquil.regen_hp_per_sec
        end
        if istable(def.lifesteal) and isnumber(def.lifesteal.percent) then
            stats.lifesteal_percent = def.lifesteal.percent
        end
        if istable(def.spell_lifesteal) and isnumber(def.spell_lifesteal.percent) then
            stats.spell_lifesteal_percent = def.spell_lifesteal.percent
        end
        if istable(def.aura) then
            stats.aura_damage = def.aura.damage
            stats.aura_lifesteal_percent = def.aura.lifesteal
            stats.aura_spell_lifesteal_percent = def.aura.spell_lifesteal
            stats.aura_mana_regen_per_sec = def.aura.mana_regen_per_sec
            stats.aura_armor_regen = def.aura.armor_regen
            stats.aura_armor_cap = def.aura.armor_cap
        end
        if isnumber(def.mana_regen_per_sec) then stats.mana_regen_per_sec = def.mana_regen_per_sec end
        if isnumber(def.cooldown_reduction) then stats.cooldown_reduction = def.cooldown_reduction end
        if isnumber(def.teleport_cooldown_reduction_percent) then
            stats.teleport_cooldown_reduction_percent = def.teleport_cooldown_reduction_percent
        end
        list[#list + 1] = {
            class = classname,
            name = def.name,
            slot = def.slot,
            rarity = def.rarity,
            price = EQUIPMENT.ShopPrices[classname] or 100,
            desc = def.desc,
            stats = stats,
        }
    end
end
    table.sort(list, function(a, b)
        if a.slot ~= b.slot then return a.slot < b.slot end
        return a.name < b.name
    end)
    return list
end