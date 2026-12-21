EQUIPMENT = EQUIPMENT or {}

util.AddNetworkString("BookDota_BuyEquipment")
util.AddNetworkString("Equip_RequestGold")
util.AddNetworkString("Equip_SyncGold")
util.AddNetworkString("Equip_RequestEquip")
util.AddNetworkString("Equip_RequestUnequip")
util.AddNetworkString("Equip_SellEquipment")

-- =========================================================
-- Добавление предмета в инвентарь экипировки.
-- Используется магазином и кузней.
-- =========================================================
function EQUIPMENT.GiveItem(ply, classname)
    if not IsValid(ply) or not ply:IsPlayer() then return false end

    local def = EQUIPMENT.Definitions and EQUIPMENT.Definitions[classname]
    if not def then return false end

    ply.EquipInventory = ply.EquipInventory or {}
    if #ply.EquipInventory >= 10 then return false end

    table.insert(ply.EquipInventory, classname)

    ply.Equipped = ply.Equipped or {}
    ply.EquipBuffs = EQUIPMENT.ComputeBuffs
        and EQUIPMENT.ComputeBuffs(ply.Equipped) or (ply.EquipBuffs or {})

    -- Синхронизируем инвентарь с клиентом, не пересоздавая серверные данные.
    net.Start("Equip_SyncFull")
        net.WriteTable({
            inventory = ply.EquipInventory,
            equipped = ply.Equipped,
            buffs = ply.EquipBuffs,
            activeSlot = ply.EquipActiveSlot or "",
            activeCdEnd = ply.EquipActiveCdEnd or 0,
            gold = BOOK_DOTA and BOOK_DOTA.GetPlayerGold
                and BOOK_DOTA:GetPlayerGold(ply) or 0,
        })
    net.Send(ply)

    return true
end



-- =========================================================
-- ЭКИПИРОВКА / СНЯТИЕ / ПРОДАЖА ПРЕДМЕТОВ ИНВЕНТАРЯ
-- =========================================================
local function SyncEquipment(ply)
    if not IsValid(ply) then return end

    ply.EquipInventory = ply.EquipInventory or {}
    ply.Equipped = ply.Equipped or {}
    ply.EquipBuffs = EQUIPMENT.ComputeBuffs(ply.Equipped)

    -- Apply actual player stats immediately; syncing the UI alone is not enough.
    if EQUIPMENT.ReapplyAfterRoleSpawn then
        EQUIPMENT.ReapplyAfterRoleSpawn(ply)
    end

    local activeItems = EQUIPMENT.GetActiveItems(ply.Equipped)
    local activeSlotValid = false
    for _, item in ipairs(activeItems) do
        if item.slot == ply.EquipActiveSlot then
            activeSlotValid = true
            break
        end
    end
    if not activeSlotValid then
        ply.EquipActiveSlot = activeItems[1] and activeItems[1].slot or ""
    end

    ply.EquipActiveCdEnd = ply.EquipActiveCdEnd or 0
    ply:SetNWFloat("BookDota_ActiveItemCooldown", ply.EquipActiveCdEnd)

    net.Start("Equip_SyncFull")
        net.WriteTable({
            inventory = ply.EquipInventory,
            equipped = ply.Equipped,
            buffs = ply.EquipBuffs,
            activeSlot = ply.EquipActiveSlot,
            activeCdEnd = ply.EquipActiveCdEnd,
            gold = BOOK_DOTA and BOOK_DOTA.GetPlayerGold
                and BOOK_DOTA:GetPlayerGold(ply) or 0,
        })
    net.Send(ply)
end

local function FindInventoryItem(ply, classname)
    for index, itemClass in ipairs(ply.EquipInventory or {}) do
        if itemClass == classname then return index end
    end
end

local function GetEquipmentSlot(ply, def)
    if def.slot ~= "ring" then return def.slot end
    local equipped = ply.Equipped or {}
    if not equipped.ring1 then return "ring1" end
    if not equipped.ring2 then return "ring2" end
    return "ring1"
end

net.Receive("Equip_RequestSetActive", function(_, ply)
    local requestedSlot = net.ReadString()
    if not IsValid(ply) or not isstring(requestedSlot) then return end

    ply.Equipped = ply.Equipped or {}
    local activeItems = EQUIPMENT.GetActiveItems and EQUIPMENT.GetActiveItems(ply.Equipped) or {}
    local selectedSlot = ""

    if requestedSlot ~= "" then
        for _, item in ipairs(activeItems) do
            if item.slot == requestedSlot then
                selectedSlot = requestedSlot
                break
            end
        end

        if selectedSlot == "" then return end
    end

    ply.EquipActiveSlot = selectedSlot
    ply.EquipActiveCdEnd = ply.EquipActiveCdEnd or 0
    ply:SetNWFloat("BookDota_ActiveItemCooldown", ply.EquipActiveCdEnd)

    net.Start("Equip_SyncFull")
        net.WriteTable({
            inventory = ply.EquipInventory or {},
            equipped = ply.Equipped,
            buffs = ply.EquipBuffs or {},
            activeSlot = ply.EquipActiveSlot,
            activeCdEnd = ply.EquipActiveCdEnd,
            gold = BOOK_DOTA and BOOK_DOTA.GetPlayerGold
                and BOOK_DOTA:GetPlayerGold(ply) or 0,
        })
    net.Send(ply)
end)

net.Receive("Equip_RequestEquip", function(_, ply)
    local classname = net.ReadString()
    if not IsValid(ply) or not isstring(classname) then return end

    local def = EQUIPMENT.Definitions and EQUIPMENT.Definitions[classname]
    if not def then return end

    ply.EquipInventory = ply.EquipInventory or {}
    ply.Equipped = ply.Equipped or {}

    local inventoryIndex = FindInventoryItem(ply, classname)
    if not inventoryIndex then return end

    local slot = GetEquipmentSlot(ply, def)
    if not slot or not EQUIPMENT.Slots[slot] then return end

    local oldClass = ply.Equipped[slot]
    if oldClass and #ply.EquipInventory >= 10 then
        ply:ChatPrint("Equipment inventory is full.")
        return
    end

    table.remove(ply.EquipInventory, inventoryIndex)
    if oldClass then
        table.insert(ply.EquipInventory, oldClass)
    end
    ply.Equipped[slot] = classname

    SyncEquipment(ply)
    ply:ChatPrint("Equipped " .. (def.name or classname) .. ".")
end)

net.Receive("Equip_RequestUnequip", function(_, ply)
    local slot = net.ReadString()
    if not IsValid(ply) or not isstring(slot) then return end
    if not EQUIPMENT.Slots[slot] then return end

    ply.EquipInventory = ply.EquipInventory or {}
    ply.Equipped = ply.Equipped or {}

    local classname = ply.Equipped[slot]
    if not classname then return end
    if #ply.EquipInventory >= 10 then
        ply:ChatPrint("Equipment inventory is full.")
        return
    end

    ply.Equipped[slot] = nil
    table.insert(ply.EquipInventory, classname)
    SyncEquipment(ply)
end)

net.Receive("Equip_SellEquipment", function(_, ply)
    local classname = net.ReadString()
    if not IsValid(ply) or not isstring(classname) then return end

    local def = EQUIPMENT.Definitions and EQUIPMENT.Definitions[classname]
    if not def or def.no_sell or def.neutral then
        if IsValid(ply) then ply:ChatPrint("This item cannot be sold.") end
        return
    end

    ply.EquipInventory = ply.EquipInventory or {}
    local inventoryIndex = FindInventoryItem(ply, classname)
    if not inventoryIndex then return end

    local basePrice = tonumber(EQUIPMENT.ShopPrices and EQUIPMENT.ShopPrices[classname]) or 0
    if basePrice <= 0 then return end
    local sellPrice = math.max(math.floor(basePrice * (EQUIPMENT.SELL_PERCENT or 0.60)), 1)

    table.remove(ply.EquipInventory, inventoryIndex)
    if BOOK_DOTA and BOOK_DOTA.AddPlayerGold then
        BOOK_DOTA:AddPlayerGold(ply, sellPrice)
    end

    SyncEquipment(ply)
    ply:ChatPrint("Sold " .. (def.name or classname) .. " for " .. sellPrice .. "g.")
end)


-- Клиент периодически запрашивает актуальное золото для окна экипировки.
net.Receive("Equip_RequestGold", function(_, ply)
    if not IsValid(ply) then return end

    local state = BOOK_DOTA and BOOK_DOTA.State
    local data = state and state.players and state.players[ply:SteamID64()]
    local gold = math.Clamp(math.floor(tonumber(BOOK_DOTA:GetPlayerGold(ply)) or 0), 0, 65535)

    net.Start("Equip_SyncGold")
        net.WriteUInt(gold, 16)
    net.Send(ply)
end)

-- =========================================================
-- ХЕЛПЕР: покупка предметов экипировки
-- =========================================================
net.Receive("BookDota_BuyEquipment", function(_, ply)
    local classname = net.ReadString()
    if not isstring(classname) then return end
    if not IsValid(ply) then return end

    local def = EQUIPMENT.Definitions[classname]
    if not def then return end
	if def.crafted then
        ply:ChatPrint("This item can only be crafted at the forge.")
        return
    end
    -- Нейтральные предметы нельзя купить
    if def.neutral then
        ply:ChatPrint("This item cannot be bought — it can only be found.")
        return
    end

    -- Данные игрока (роль, золото)
    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if not data or not data.role then
        ply:ChatPrint("No role.")
        return
    end

    -- Фаза: как у магазина — waiting / prep / battle
    local phase = BOOK_DOTA.State.phase
    if phase ~= "waiting" and phase ~= "prep" and phase ~= "battle" then
        ply:ChatPrint("Shop is closed.")
        return
    end

    -- Роль должна позволять покупать этот слот
    if not EQUIPMENT.CanRoleBuy(data.role, def.slot) then
        ply:ChatPrint("Your role cannot buy " .. def.slot .. ".")
        return
    end

    -- В фазе battle — только у фонтана (как артефакты)
    if phase == "battle" then
        local myTeam = ply:Team()
        local near = false
        for _, fountain in ipairs(ents.FindByClass("thaum_fountain")) do
            if IsValid(fountain) and fountain.GetTeamId
                and fountain:GetTeamId() == myTeam
                and fountain:Health() > 0
                and fountain:GetPos():DistToSqr(ply:GetPos()) <= 400 * 400
            then
                near = true
                break
            end
        end
        if not near then
            ply:ChatPrint("Buy equipment at your fountain.")
            return
        end
    end

    -- Цена
    local price = EQUIPMENT.ShopPrices[classname] or 100
    if BOOK_DOTA:GetPlayerGold(ply) < price then
        ply:ChatPrint("Not enough gold (" .. price .. "g).")
        return
    end

    -- Проверка лимита инвентаря экипировки (10 слотов)
    ply.EquipInventory = ply.EquipInventory or {}
    if #ply.EquipInventory >= 10 then
        ply:ChatPrint("Equipment inventory is full.")
        return
    end

    -- Списываем золото
    local spent = BOOK_DOTA:SpendPlayerGold(ply, price)
    if not spent then
        ply:ChatPrint("Not enough gold (" .. price .. "g).")
        return
    end

    -- Выдаём в инвентарь экипировки
    if not EQUIPMENT.GiveItem(ply, classname) then
        BOOK_DOTA:AddPlayerGold(ply, price)
        ply:ChatPrint("Failed to give item.")
        return
    end

    ply:ChatPrint("Bought " .. def.name .. " for " .. price .. "g")
    ply:EmitSound("dota/ui_buy.ogg", 75, 100)

    if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
    if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end

    -- Обновляем магазин
    BOOK_DOTA:OpenShop(ply)
end)