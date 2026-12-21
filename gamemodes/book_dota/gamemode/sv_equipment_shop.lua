EQUIPMENT = EQUIPMENT or {}

util.AddNetworkString("BookDota_BuyEquipment")
util.AddNetworkString("Equip_RequestGold")
util.AddNetworkString("Equip_SyncGold")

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