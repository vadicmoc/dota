-- =========================================================
-- LOTB GEM MERCHANT
-- Один общий торговец, общий ассортимент для всех игроков.
-- =========================================================
BOOK_DOTA = BOOK_DOTA or {}
LOTB_GEM_MERCHANT = LOTB_GEM_MERCHANT or {}

local GMER = LOTB_GEM_MERCHANT

GMER.MOVE_INTERVAL = 60
GMER.STOCK_INTERVAL = 180
GMER.STOCK_SIZE = 9
GMER.USE_DISTANCE = 180

-- Цена растёт по ступеням, близким к стоимости крафта в EQUIPMENT.CraftRecipes.
GMER.PRICES = {
    common = 25,
    uncommon = 50,
    rare = 100,
    epic = 200,
    legendary = 400,
}

util.AddNetworkString("LOTB_GemMerchant_Open")
util.AddNetworkString("LOTB_GemMerchant_Update")
util.AddNetworkString("LOTB_GemMerchant_Buy")
util.AddNetworkString("LOTB_GemMerchant_Close")

local function GetPlayerData(ply)
    if not IsValid(ply) or not BOOK_DOTA.State or not BOOK_DOTA.State.players then return nil end
    return BOOK_DOTA.State.players[ply:SteamID64()]
end

local function WeightedRarity()
    local rarities = LOTB_GEMS and LOTB_GEMS.Rarities
    if not rarities then return "common" end

    local total = 0
    for _, def in pairs(rarities) do
        total = total + (tonumber(def.weight) or 0)
    end
    if total <= 0 then return "common" end

    local roll = math.random(1, total)
    for id, def in pairs(rarities) do
        roll = roll - (tonumber(def.weight) or 0)
        if roll <= 0 then return id end
    end
    return "common"
end

local function GenerateStock()
    if not LOTB_GEMS or not LOTB_GEMS.Colors or not LOTB_GEMS.Rarities then return end

    local colors = { "red", "blue", "green", "yellow" }
    local stock = {}
    local used = {}

    -- Не допускаем одинаковые сочетания цвета и редкости в одном ассортименте.
    local attempts = 0
    while #stock < GMER.STOCK_SIZE and attempts < 300 do
        attempts = attempts + 1
        local color = colors[math.random(#colors)]
        local rarity = WeightedRarity()
        local key = color .. "_" .. rarity

        if used[key] then continue end
        used[key] = true

        local colorDef = LOTB_GEMS.Colors[color]
        local rarityDef = LOTB_GEMS.Rarities[rarity]
        stock[#stock + 1] = {
            id = #stock + 1,
            color = color,
            rarity = rarity,
            name = rarityDef.name .. " " .. colorDef.name,
            price = GMER.PRICES[rarity] or 25,
        }
    end

    GMER.Stock = stock
    GMER.NextStockRefresh = CurTime() + GMER.STOCK_INTERVAL
end

local function CopyStock()
    local result = {}
    for i = 1, GMER.STOCK_SIZE do
        local item = GMER.Stock and GMER.Stock[i]
        if item then
            result[i] = {
                id = item.id,
                color = item.color,
                rarity = item.rarity,
                name = item.name,
                price = item.price,
            }
        end
    end
    return result
end

local function BuildMenuData(ply)
    local data = GetPlayerData(ply)
    local available = 0
    for i = 1, GMER.STOCK_SIZE do
        if GMER.Stock and GMER.Stock[i] then available = available + 1 end
    end

    return {
        stock = CopyStock(),
        gold = BOOK_DOTA:GetPlayerGold(ply),
        stockRemaining = math.max(0, (GMER.NextStockRefresh or CurTime()) - CurTime()),
        merchantRemaining = math.max(0, (GMER.NextMove or CurTime()) - CurTime()),
        soldOut = available == 0,
    }
end

local function SendUpdate(ply, message)
    if not IsValid(ply) then return end
    local payload = BuildMenuData(ply)
    payload.message = message or ""
    net.Start("LOTB_GemMerchant_Update")
        net.WriteTable(payload)
    net.Send(ply)
end

local function UpdateOpenMenus(message)
    for _, ply in ipairs(player.GetAll()) do
        if ply._LOTBGemMerchantMenuOpen then
            SendUpdate(ply, message)
        end
    end
end

function GMER.Open(ply)
    if not IsValid(ply) then return end
    if not IsValid(GMER.Merchant) then
        ply:ChatPrint("The Gem Merchant is currently travelling.")
        return
    end
    if ply:GetPos():DistToSqr(GMER.Merchant:GetPos()) > (GMER.USE_DISTANCE * GMER.USE_DISTANCE) then
        return
    end

    if not GMER.Stock then GenerateStock() end
    ply._LOTBGemMerchantMenuOpen = true

    net.Start("LOTB_GemMerchant_Open")
        net.WriteTable(BuildMenuData(ply))
    net.Send(ply)
end

local function RestoreTree(tree)
    if not IsValid(tree) or not tree._LOTBGemMerchantHidden then return end

    local saved = tree._LOTBGemMerchantSaved or {}
    tree:SetRenderMode(saved.renderMode or RENDERMODE_NORMAL)
    tree:SetColor(saved.color or Color(255, 255, 255, 255))
    tree:SetNotSolid(false)
    if saved.solid then tree:SetSolid(saved.solid) end
    if saved.collisionGroup then tree:SetCollisionGroup(saved.collisionGroup) end

    tree._LOTBGemMerchantHidden = nil
    tree._LOTBGemMerchantSaved = nil
end

local function HideTree(tree)
    if not IsValid(tree) or tree._LOTBGemMerchantHidden then return false end

    tree._LOTBGemMerchantSaved = {
        color = tree:GetColor(),
        renderMode = tree:GetRenderMode(),
        solid = tree:GetSolid(),
        collisionGroup = tree:GetCollisionGroup(),
    }

    -- Оставляем дерево существующим для системы map-spawn nodes,
    -- но делаем его невидимым и не имеющим коллизии.
    tree:SetRenderMode(RENDERMODE_TRANSCOLOR)
    tree:SetColor(Color(255, 255, 255, 0))
    tree:SetNotSolid(true)
    tree._LOTBGemMerchantHidden = true
    return true
end

local function GetAvailableTrees(exclude)
    local trees = {}
    for _, tree in ipairs(ents.FindByClass("book_dota_tree")) do
        if not IsValid(tree) or tree._LOTBGemMerchantHidden then continue end
        if tree == exclude then continue end
        trees[#trees + 1] = tree
    end
    return trees
end

local function CreateMerchant()
    if IsValid(GMER.Merchant) then return GMER.Merchant end

    local merchant = ents.Create("book_dota_gem_merchant")
    if not IsValid(merchant) then return nil end
    merchant:Spawn()
    merchant:Activate()
    GMER.Merchant = merchant
    return merchant
end

function GMER.MoveToRandomTree()
    local oldTree = GMER.CurrentTree
    RestoreTree(oldTree)
    GMER.CurrentTree = nil

    local trees = GetAvailableTrees(oldTree)
    -- Если на карте только одно дерево, разрешаем торговцу остаться на нём.
    if #trees == 0 and IsValid(oldTree) then
        trees = { oldTree }
    end

    if #trees == 0 then
        if IsValid(GMER.Merchant) then
            GMER.Merchant:SetNoDraw(true)
            GMER.Merchant:SetNotSolid(true)
        end
        timer.Simple(10, function()
            if GMER then GMER.MoveToRandomTree() end
        end)
        return false
    end

    local tree = trees[math.random(#trees)]
    if not HideTree(tree) then return false end

    local merchant = CreateMerchant()
    if not IsValid(merchant) then
        RestoreTree(tree)
        return false
    end

    GMER.CurrentTree = tree
    merchant:SetNoDraw(false)
    merchant:SetNotSolid(false)
    merchant:SetPos(tree:GetPos())
    merchant:SetAngles(Angle(0, math.random(0, 359), 0))

    GMER.NextMove = CurTime() + GMER.MOVE_INTERVAL
    UpdateOpenMenus("The merchant has moved to another tree.")
    return true
end

function GMER.Close(ply)
    if IsValid(ply) then
        ply._LOTBGemMerchantMenuOpen = nil
    end
end

net.Receive("LOTB_GemMerchant_Close", function(_, ply)
    GMER.Close(ply)
end)

net.Receive("LOTB_GemMerchant_Buy", function(_, ply)
    if not IsValid(ply) then return end

    local slot = net.ReadUInt(4)
    if slot < 1 or slot > GMER.STOCK_SIZE then return end

    local merchant = GMER.Merchant
    if not IsValid(merchant)
        or ply:GetPos():DistToSqr(merchant:GetPos()) > (GMER.USE_DISTANCE * GMER.USE_DISTANCE) then
        SendUpdate(ply, "You are too far away from the merchant.")
        return
    end

    local item = GMER.Stock and GMER.Stock[slot]
    if not item then
        SendUpdate(ply, "This gem has already been bought.")
        return
    end

    local data = GetPlayerData(ply)
    if not data then
        SendUpdate(ply, "Player data is unavailable.")
        return
    end

    local price = tonumber(item.price) or GMER.PRICES[item.rarity] or 25
    if BOOK_DOTA:GetPlayerGold(ply) < price then
        SendUpdate(ply, "Not enough gold.")
        return
    end

    if not LOTB_GEMS or not LOTB_GEMS.GiveGem then
        SendUpdate(ply, "Gem inventory is unavailable.")
        return
    end

    local spent = BOOK_DOTA:SpendPlayerGold(ply, price)
    if not spent then
        SendUpdate(ply, "Not enough gold.")
        return
    end

    if not LOTB_GEMS.GiveGem(ply, item.color, item.rarity) then
        BOOK_DOTA:AddPlayerGold(ply, price)
        SendUpdate(ply, "The purchase failed.")
        return
    end

    -- Удаляем позицию из единого серверного ассортимента.
    GMER.Stock[slot] = nil

    ply:EmitSound("dota/ui_buy.ogg", 75, 100)
    ply:ChatPrint("Bought " .. item.name .. " for " .. price .. "g.")

    if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
    if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end

    UpdateOpenMenus(item.name .. " was purchased.")
end)

hook.Add("PlayerDisconnected", "LOTB_GemMerchant_CloseMenu", function(ply)
    GMER.Close(ply)
end)

hook.Add("InitPostEntity", "LOTB_GemMerchant_Start", function()
    timer.Simple(3, function()
        if not GMER.Stock then GenerateStock() end
        GMER.MoveToRandomTree()

        timer.Create("LOTB_GemMerchant_MoveTimer", GMER.MOVE_INTERVAL, 0, function()
            GMER.MoveToRandomTree()
        end)

        timer.Create("LOTB_GemMerchant_StockTimer", GMER.STOCK_INTERVAL, 0, function()
            GenerateStock()
            UpdateOpenMenus("The gem assortment has been refreshed.")
        end)
    end)
end)

hook.Add("ShutDown", "LOTB_GemMerchant_Cleanup", function()
    timer.Remove("LOTB_GemMerchant_MoveTimer")
    timer.Remove("LOTB_GemMerchant_StockTimer")
    RestoreTree(GMER.CurrentTree)
end)
