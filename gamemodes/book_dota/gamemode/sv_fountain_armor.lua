BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_FountainArmorBuy")
util.AddNetworkString("BookDota_FountainArmorInfo")
util.AddNetworkString("BookDota_FountainArmorRequest")
util.AddNetworkString("BookDota_FountainArmorData")

-- =========================================================
-- Настройки
-- =========================================================
local COST       = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.FOUNTAIN_ARMOR_BUY_COST)     or 75
local PERCENT    = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.FOUNTAIN_ARMOR_BUY_PERCENT)  or 0.50
local RADIUS     = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.FOUNTAIN_ARMOR_BUY_RADIUS)   or 400
local COOLDOWN   = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.FOUNTAIN_ARMOR_BUY_COOLDOWN) or 0.5

local function GetData(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end
    return BOOK_DOTA.State.players[ply:SteamID64()]
end

-- Проверка: игрок в радиусе СВОЕЙ КУЗНИ?
local function IsNearOwnForge(ply)
    if not IsValid(ply) then return false end

    local myTeam = ply:Team()
    if myTeam ~= 2 and myTeam ~= 3 then return false end

    local plyPos = ply:GetPos()
    local r2 = RADIUS * RADIUS

    for _, forge in ipairs(ents.FindByClass("thaum_forge")) do
        if not IsValid(forge) then continue end
        if not forge.GetTeamId then continue end
        
        local fTeam = forge:GetTeamId()
        -- Разрешаем нейтральные (0) и свои
        if fTeam ~= 0 and fTeam ~= myTeam then continue end
     --   if forge.Health and forge:Health() <= 0 then continue end

        if forge:GetPos():DistToSqr(plyPos) <= r2 then
            return true
        end
    end

    return false
end
local function GetRoleMaxArmor(ply)
    local data = GetData(ply)
    if not data or not data.role then return 0 end

    local stats = BOOK_DOTA.GetRoleStats and BOOK_DOTA.GetRoleStats(data.role)
    return (stats and stats.maxArmor) or 0
end

local function SendInfo(ply, text, color)
    if not IsValid(ply) then return end

    net.Start("BookDota_FountainArmorInfo")
        net.WriteString(text or "")
        net.WriteColor(color or Color(220, 220, 220))
    net.Send(ply)
end

-- =========================================================
-- Приём запроса от клиента (покупка)
-- =========================================================
net.Receive("BookDota_FountainArmorBuy", function(_, ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    if not ply:Alive() then return end
    if ply:GetNWBool("InLobby", false) then return end

    ply._nextFountainArmorBuy = ply._nextFountainArmorBuy or 0
    if CurTime() < ply._nextFountainArmorBuy then return end
    ply._nextFountainArmorBuy = CurTime() + COOLDOWN

    -- Проверка: у СВОЕЙ кузни?
    if not IsNearOwnForge(ply) then
        SendInfo(ply, "Buy this at your forge.", Color(220, 100, 100))
        return
    end

    local data = GetData(ply)
    if not data then return end

    local maxArmor = GetRoleMaxArmor(ply)
    if maxArmor <= 0 then
        SendInfo(ply, "Your role has no armor.", Color(220, 100, 100))
        return
    end

    if ply:Armor() >= maxArmor then
        SendInfo(ply, "Armor is already at maximum.", Color(220, 200, 100))
        return
    end

    if BOOK_DOTA:GetPlayerGold(ply) < COST then
        SendInfo(ply, "Not enough gold (" .. COST .. "g).", Color(220, 100, 100))
        return
    end

    local spent = BOOK_DOTA:SpendPlayerGold(ply, COST)
    if not spent then
        SendInfo(ply, "Not enough gold (" .. COST .. "g).", Color(220, 100, 100))
        return
    end

    local addAmount = math.max(1, math.floor(maxArmor * PERCENT))
    local newArmor = math.min(ply:Armor() + addAmount, maxArmor)
    ply:SetArmor(newArmor)

    if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
    if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end

    ply:EmitSound("dota/ui_buy.ogg", 75, 100)
    ply:ChatPrint(string.format("[Dota] +%d armor for %dg (now %d / %d)",
        addAmount, COST, newArmor, maxArmor))

    local eff = EffectData()
    eff:SetOrigin(ply:WorldSpaceCenter())
    eff:SetScale(2)
    util.Effect("cball_explode", eff, true, true)

    SendInfo(ply, string.format("Armor restored: +%d (now %d / %d)", addAmount, newArmor, maxArmor), Color(120, 220, 255))
end)

-- =========================================================
-- Запрос данных для меню
-- =========================================================
net.Receive("BookDota_FountainArmorRequest", function(_, ply)
    if not IsValid(ply) then return end

    local data = GetData(ply)
    local role = data and data.role or ""
    local gold = data and BOOK_DOTA:GetPlayerGold(ply) or 0
    local team = data and data.team or ply:Team() or 0

    local maxArmor = 0
    if role ~= "" and BOOK_DOTA.GetRoleStats then
        local stats = BOOK_DOTA.GetRoleStats(role)
        maxArmor = stats and stats.maxArmor or 0
    end

    local nearForge = IsNearOwnForge(ply)

    net.Start("BookDota_FountainArmorData")
        net.WriteString(role)
        net.WriteUInt(math.min(gold, 65535), 16)
        net.WriteUInt(team, 8)
        net.WriteUInt(math.min(maxArmor, 65535), 16)
        net.WriteBool(nearForge)
    net.Send(ply)
end)