EQUIPMENT = EQUIPMENT or {}
BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_Forge_Open")
util.AddNetworkString("BookDota_Forge_Data")
util.AddNetworkString("BookDota_Forge_Craft")
util.AddNetworkString("BookDota_Forge_CraftResult")

-- =========================================================
-- Сборка данных для клиента (глобальная — нужна ENT:Use)
-- =========================================================
function EQUIPMENT.BuildForgeData(ply)
    local inv = ply.EquipInventory or {}

    local countMap = {}
    for _, classname in ipairs(inv) do
        countMap[classname] = (countMap[classname] or 0) + 1
    end

    local recipes = {}
    for resultClass, recipe in pairs(EQUIPMENT.CraftRecipes or {}) do
        local def = EQUIPMENT.Definitions[resultClass]
        if def then
            local ingredients = {}
            for _, ing in ipairs(recipe.ingredients or {}) do
                local ingDef = EQUIPMENT.Definitions[ing.class]
                ingredients[#ingredients + 1] = {
                    class = ing.class,
                    name  = (ingDef and ingDef.name) or ing.class,
                    need  = ing.count or 1,
                    have  = countMap[ing.class] or 0,
                }
            end

            recipes[#recipes + 1] = {
                result      = resultClass,
                name        = def.name or resultClass,
                rarity      = def.rarity,
                desc        = def.desc,
                gold        = recipe.gold or 0,
                ingredients = ingredients,
            }
        end
    end

    local gold = BOOK_DOTA:GetPlayerGold(ply)

    -- Сначала показываем рецепты, которые игрок может собрать прямо сейчас.
    for _, recipeData in ipairs(recipes) do
        local canCraft = gold >= (recipeData.gold or 0)
        for _, ing in ipairs(recipeData.ingredients or {}) do
            if (ing.have or 0) < (ing.need or 1) then
                canCraft = false
                break
            end
        end
        recipeData.canCraft = canCraft
    end

    table.sort(recipes, function(a, b)
        if a.canCraft ~= b.canCraft then
            return a.canCraft
        end
        return string.lower(a.name or "") < string.lower(b.name or "")
    end)

    local data = BOOK_DOTA.State and BOOK_DOTA.State.players
        and BOOK_DOTA.State.players[ply:SteamID64()]

    return { gold = gold, recipes = recipes }
end

-- =========================================================
-- (опционально) клиент может попросить данные через сеть
-- =========================================================
net.Receive("BookDota_Forge_Open", function(_, ply)
    if not IsValid(ply) then return end
    local data = EQUIPMENT.BuildForgeData(ply)
    net.Start("BookDota_Forge_Data")
        net.WriteTable(data)
    net.Send(ply)
end)

-- =========================================================
-- Крафт
-- =========================================================
net.Receive("BookDota_Forge_Craft", function(_, ply)
    if not IsValid(ply) then return end

    local resultClass = net.ReadString()
    if not resultClass or resultClass == "" then return end

    local recipe = EQUIPMENT.CraftRecipes and EQUIPMENT.CraftRecipes[resultClass]
    if not recipe then
        net.Start("BookDota_Forge_CraftResult")
            net.WriteBool(false)
            net.WriteString("Unknown recipe.")
        net.Send(ply)
        return
    end

    local def = EQUIPMENT.Definitions[resultClass]
    if not def then
        net.Start("BookDota_Forge_CraftResult")
            net.WriteBool(false)
            net.WriteString("Unknown item.")
        net.Send(ply)
        return
    end

    local phase = BOOK_DOTA.State and BOOK_DOTA.State.phase
    if phase == "ended" then
        net.Start("BookDota_Forge_CraftResult")
            net.WriteBool(false)
            net.WriteString("Match ended.")
        net.Send(ply)
        return
    end

    local data = BOOK_DOTA.State and BOOK_DOTA.State.players
        and BOOK_DOTA.State.players[ply:SteamID64()]
    if not data then return end

    ply.EquipInventory = ply.EquipInventory or {}

    local needMap = {}
    for _, ing in ipairs(recipe.ingredients or {}) do
        needMap[ing.class] = (needMap[ing.class] or 0) + (ing.count or 1)
    end

    local countMap = {}
    for _, classname in ipairs(ply.EquipInventory) do
        countMap[classname] = (countMap[classname] or 0) + 1
    end

    for classname, need in pairs(needMap) do
        local have = countMap[classname] or 0
        if have < need then
            local ingName = (EQUIPMENT.Definitions[classname]
                and EQUIPMENT.Definitions[classname].name) or classname
            net.Start("BookDota_Forge_CraftResult")
                net.WriteBool(false)
                net.WriteString(string.format(
                    "Missing ingredient: %s (need %d, have %d)",
                    ingName, need, have))
            net.Send(ply)
            return
        end
    end

    local goldCost = recipe.gold or 0
    local currentGold = BOOK_DOTA:GetPlayerGold(ply)
    if currentGold < goldCost then
        net.Start("BookDota_Forge_CraftResult")
            net.WriteBool(false)
            net.WriteString(string.format(
                "Not enough gold (need %dg, have %dg)",
                goldCost, currentGold))
        net.Send(ply)
        return
    end

    for classname, need in pairs(needMap) do
        local removed = 0
        for i = #ply.EquipInventory, 1, -1 do
            if ply.EquipInventory[i] == classname then
                table.remove(ply.EquipInventory, i)
                removed = removed + 1
                if removed >= need then break end
            end
        end
    end

    local spent = BOOK_DOTA:SpendPlayerGold(ply, goldCost)
    if not spent then
        net.Start("BookDota_Forge_CraftResult")
            net.WriteBool(false)
            net.WriteString("Not enough gold.")
        net.Send(ply)
        return
    end

    if not EQUIPMENT.GiveItem(ply, resultClass) then
        net.Start("BookDota_Forge_CraftResult")
            net.WriteBool(false)
            net.WriteString("Craft failed: could not give item (inventory full?)")
        net.Send(ply)
        return
    end

    ply:ChatPrint(string.format("[Forge] Crafted %s for %dg + ingredients",
        def.name or resultClass, goldCost))
    ply:EmitSound("dota/ui_combine.ogg", 75, 100)

    if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
    if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end

    net.Start("BookDota_Forge_CraftResult")
        net.WriteBool(true)
        net.WriteString(string.format("Crafted %s", def.name or resultClass))
    net.Send(ply)

    net.Start("BookDota_Forge_Data")
        net.WriteTable(EQUIPMENT.BuildForgeData(ply))
    net.Send(ply)
end)