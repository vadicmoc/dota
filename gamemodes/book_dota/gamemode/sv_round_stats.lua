BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_RoundSummary")

-- =========================================================
-- Трекинг урона (dealt / taken)
-- Регистрируется последним — читает финальный GetDamage()
-- =========================================================
hook.Add("EntityTakeDamage", "BookDota_RoundStats_Damage", function(target, dmg)
    if not BOOK_DOTA.State or not BOOK_DOTA.State.players then return end

    local attacker = dmg:GetAttacker()
    local inflictor = dmg:GetInflictor()

    -- Резолвим владельца, если attacker — пуля/предмет
    if not IsValid(attacker) or not attacker:IsPlayer() then
        if IsValid(inflictor) and inflictor.GetOwner then
            local owner = inflictor:GetOwner()
            if IsValid(owner) and owner:IsPlayer() then
                attacker = owner
            end
        end
    end

    local amount = dmg:GetDamage()
    if amount <= 0 then return end

    local S = BOOK_DOTA.State.players

    if IsValid(attacker) and attacker:IsPlayer() and attacker ~= target then
        local data = S[attacker:SteamID64()]
        if data and data.team then
            data.round_damage_dealt = (data.round_damage_dealt or 0) + amount
        end
    end

    -- =========================================================
    -- Урон по постройкам (турели, фонтаны, аванпосты, кузни)
    -- =========================================================
    if IsValid(attacker) and attacker:IsPlayer() and IsValid(target) and target ~= attacker then
        local cls = target:GetClass()
        if cls == "thaum_tower"
            or cls == "thaum_fountain"
            or cls == "thaum_avanpost" then
            local data = S[attacker:SteamID64()]
            if data and data.team then
                data.round_building_damage = (data.round_building_damage or 0) + amount
            end
        end
    end

    if IsValid(target) and target:IsPlayer() then
        local tdata = S[target:SteamID64()]
        if tdata and tdata.team then
            tdata.round_damage_taken = (tdata.round_damage_taken or 0) + amount
        end
    end
end)

-- =========================================================
-- Сборка сводки для конкретного игрока
-- =========================================================
function BOOK_DOTA:BuildRoundSummary(ply)
    local S = BOOK_DOTA.State
    if not S or not S.players then return nil end

    local participants = {}
    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) then continue end
        local d = S.players[p:SteamID64()]
        if not d or not d.team then continue end

        participants[#participants + 1] = {
            sid         = p:SteamID64(),
            nick        = p:Nick(),
            isBot       = p:IsBot(),
            kills       = d.kills or 0,
            deaths      = d.deaths or 0,
            assists     = d.assists or 0,
            damageDealt = math.floor(d.round_damage_dealt or 0),
            damageTaken = math.floor(d.round_damage_taken or 0),
            creepKills  = math.floor(d.round_creep_kills or 0),
            buildingDmg = math.floor(d.round_building_damage or 0), -- ← NEW
            gold        = d.gold or 0,
        }
    end

  local CATEGORIES = {
        { id = "kills",    label = "MOST KILLS",           field = "kills" },
        { id = "damage",   label = "MOST DAMAGE",          field = "damageDealt" },
        { id = "absorbed", label = "MOST DAMAGE TAKEN",    field = "damageTaken" },
        { id = "deaths",   label = "MOST DEATHS",          field = "deaths" },
        { id = "creeps",   label = "MOST CREEP KILLS",     field = "creepKills" },
        { id = "building", label = "MOST BUILDING DAMAGE", field = "buildingDmg" }, -- ← NEW
        { id = "gold",     label = "MOST GOLD",            field = "gold" },
        { id = "assists",  label = "MOST ASSISTS",         field = "assists" },
    }

    local top = {}
    for _, cat in ipairs(CATEGORIES) do
        local best, bestVal = nil, 0
        for _, e in ipairs(participants) do
            local v = e[cat.field] or 0
            if v > bestVal then
                best, bestVal = e, v
            end
        end
        top[#top + 1] = {
            id    = cat.id,
            label = cat.label,
            sid   = best and best.sid or "",
            nick  = best and best.nick or "",
            isBot = best and best.isBot or false,
            value = bestVal,
        }
    end

    local personal = nil
    if IsValid(ply) then
        local sid = ply:SteamID64()
        for _, e in ipairs(participants) do
            if e.sid == sid then
                personal = e
                break
            end
        end
    end

    return { top = top, personal = personal }
end

-- =========================================================
-- Отправка сводки всем
-- =========================================================
function BOOK_DOTA:SendRoundSummary()
    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) then continue end
        local summary = self:BuildRoundSummary(p)
        if not summary then continue end

        net.Start("BookDota_RoundSummary")
            net.WriteUInt(#summary.top, 8)
            for _, e in ipairs(summary.top) do
                net.WriteString(e.id)
                net.WriteString(e.label)
                net.WriteString(e.sid)
                net.WriteString(e.nick)
                net.WriteBool(e.isBot)
                net.WriteUInt(math.min(e.value, 1048575), 20)
            end

            if summary.personal then
                local pp = summary.personal
                net.WriteBool(true)
                net.WriteUInt(math.min(pp.kills,       1048575), 20)
                net.WriteUInt(math.min(pp.deaths,      1048575), 20)
                net.WriteUInt(math.min(pp.assists,     1048575), 20)
                net.WriteUInt(math.min(pp.damageDealt, 1048575), 20)
                net.WriteUInt(math.min(pp.damageTaken, 1048575), 20)
                net.WriteUInt(math.min(pp.creepKills,  1048575), 20)
                net.WriteUInt(math.min(pp.buildingDmg, 1048575), 20) -- ← NEW
                net.WriteUInt(math.min(pp.gold,        1048575), 20)
            else
                net.WriteBool(false)
            end
        net.Send(p)
    end
end