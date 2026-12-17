BOOK_DOTA = BOOK_DOTA or {}
if not SERVER then return end

util.AddNetworkString("BookDota_XPGain")
util.AddNetworkString("BookDota_LevelUp")
util.AddNetworkString("BookDota_LevelSync")

local L = BOOK_DOTA.Levels

-- =========================================================
-- Доступ к данным игрока
-- =========================================================
local function GetData(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end
    return BOOK_DOTA.State
        and BOOK_DOTA.State.players
        and BOOK_DOTA.State.players[ply:SteamID64()]
end

-- =========================================================
-- Инициализация полей
-- =========================================================
function BOOK_DOTA.Levels.InitPlayerData(data)
    if not data then return end
    data.level    = data.level    or 1
    data.xp       = data.xp       or 0
    data.xpTotal  = data.xpTotal  or 0
end

-- =========================================================
-- Прогресс (уровень, доля до следующего, сколько осталось)
-- =========================================================
function BOOK_DOTA.Levels.GetLevelProgress(data)
    if not data then return 1, 0, 0 end
    local level = math.Clamp(data.level or 1, 1, L.MAX_LEVEL)
    if level >= L.MAX_LEVEL then
        return level, 1, 0
    end
    local need = L.GetXpToNext(level) or 1
    local cur  = math.Clamp(data.xp or 0, 0, need)
    return level, cur / math.max(need, 1), need - cur
end

-- =========================================================
-- Применение бонусов уровня.
--   С новой системой HP/armor/mana/damage от уровня вшиты
--   в EquipBuffs через EQUIPMENT.ApplyBuffs (единственный
--   источник истины). Здесь — только пересчёт и запись
--   _Level* для обратной совместимости.
-- =========================================================
function BOOK_DOTA.Levels.ApplyBonuses(ply)
    if not IsValid(ply) then return end
    local data = GetData(ply)
    if not data or not data.role then return end

    local bonuses = L.GetBonuses(data.role, data.level or 1)

    -- Кэш-поля для старых мест (если кто-то читает)
    ply._LevelDamageBonus = bonuses.damage
    ply._LevelManaBonus   = bonuses.mana
    local stats = BOOK_DOTA.GetRoleStats and BOOK_DOTA.GetRoleStats(data.role) or {}
    ply._LevelBaseMana    = stats.manaAmmo or 0

    -- Единственный источник статов — EQUIPMENT.ApplyBuffs.
    if EQUIPMENT and EQUIPMENT.ApplyBuffs and ply:Alive() then
        EQUIPMENT.ApplyBuffs(ply)
    end
end

-- =========================================================
-- Сброс (совместимость с PlayerSpawn / PlayerDeath)
-- =========================================================
function BOOK_DOTA.Levels.ResetApplied(ply)
    if not IsValid(ply) then return end
    -- HP/armor управляются ApplyBuffs; здесь чистить нечего.
end

-- =========================================================
-- Начисление XP игроку
-- =========================================================
function BOOK_DOTA.Levels.AddXp(ply, amount, opts)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    if not amount or amount <= 0 then return end
    -- Боты тоже получают XP — это игроки в матче.
    -- Если хочешь отключить — раскомментируй:
    -- if ply:IsBot() and not (opts and opts.allowBots) then return end

    local data = GetData(ply)
    if not data or not data.team or not data.role then return end

    BOOK_DOTA.Levels.InitPlayerData(data)

    if data.level >= L.MAX_LEVEL then
        return
    end

    data.xp      = (data.xp or 0)      + amount
    data.xpTotal = (data.xpTotal or 0) + amount

    -- Может быть, набрали на несколько уровней
    while data.level < L.MAX_LEVEL do
        local need = L.GetXpToNext(data.level)
        if not need then break end
        if data.xp < need then break end

        data.xp = data.xp - need
        data.level = data.level + 1

        BOOK_DOTA.Levels.OnLevelUp(ply, data.level)
    end

    -- Флоатер "+XP"
    net.Start("BookDota_XPGain")
        net.WriteUInt(math.min(math.floor(amount), 65535), 16)
        net.WriteUInt(math.min(data.level, 255), 8)
    net.Send(ply)

    BOOK_DOTA.Levels.SyncToPlayer(ply)
end

-- =========================================================
-- Повышение уровня
-- =========================================================
function BOOK_DOTA.Levels.OnLevelUp(ply, newLevel)
    if not IsValid(ply) then return end

    -- Пересчёт всех бонусов (роль + экипировка + уровень)
    BOOK_DOTA.Levels.ApplyBonuses(ply)

    ply:EmitSound("dota/ui_hero_picked.ogg", 100, 100)
    local eff = EffectData()
    eff:SetOrigin(ply:WorldSpaceCenter())
    eff:SetScale(2)
    eff:SetColor(200)
    util.Effect("cball_explode", eff, true, true)

    net.Start("BookDota_LevelUp")
        net.WriteUInt(math.min(newLevel, 255), 8)
    net.Send(ply)

end

-- =========================================================
-- Шаринг XP союзникам в радиусе
-- =========================================================
function BOOK_DOTA.Levels.ShareXp(origin, baseAmount, shareTeam, excludePly)
    if not isvector(origin) then return end
    if not baseAmount or baseAmount <= 0 then return end
    if not shareTeam or (shareTeam ~= 2 and shareTeam ~= 3) then return end

    local r2 = L.XP_SHARE_RADIUS * L.XP_SHARE_RADIUS
    local eligible = {}

    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) or p == excludePly then continue end
        if not p:Alive() then continue end
        if p:Team() ~= shareTeam then continue end

        local data = GetData(p)
        if not data or not data.role then continue end

        if p:GetPos():DistToSqr(origin) <= r2 then
            eligible[#eligible + 1] = p
        end
    end

    -- n = количество союзников в радиусе (из формулы Dota).
    -- Если n = 0 — некому давать, выходим.
    local n = #eligible
    if n == 0 then return end

    -- Формула: (base + streak) / n
    -- math.floor, но не меньше 1 на игрока (чтобы округление
    -- вниз не съело XP полностью).
    local perPlayer = math.floor(baseAmount / n)
    if perPlayer < 1 then perPlayer = 1 end

    for _, p in ipairs(eligible) do
        BOOK_DOTA.Levels.AddXp(p, perPlayer)
    end
end
-- =========================================================
-- Хуки на смерть
-- =========================================================
function BOOK_DOTA.Levels.OnPlayerKilled(victim, killer)
    if not IsValid(victim) then return end

    local vData = GetData(victim)
    if not vData or not vData.team then return end

    BOOK_DOTA.Levels.InitPlayerData(vData)

    local victimLevel  = vData.level  or 1
    local victimXpTot  = vData.xpTotal or 0
    local victimStreak = vData.lifeKills or 0   -- серия жертвы на момент смерти

    -- Полный XP за убийство (base + streak) до деления на n
    local totalXp = L.GetHeroKillXp(victimXpTot, victimLevel, victimStreak)

    -- Определяем команду, которая получит XP
    local shareTeam = nil
    if IsValid(killer) and killer:IsPlayer() then
        local kData = GetData(killer)
        if kData and kData.team then
            shareTeam = kData.team
        end
    end
    if not shareTeam then
        if vData.team == 2 then shareTeam = 3
        elseif vData.team == 3 then shareTeam = 2 end
    end
    if not shareTeam then return end

    BOOK_DOTA.Levels.ShareXp(victim:GetPos(), totalXp, shareTeam, nil)
end
function BOOK_DOTA.Levels.OnCreepKilled(creep, killer)
    if not IsValid(creep) then return end

    local xp = creep.Exp or 5

    local creepTeam = creep.TeamIdAssign or 0
    local shareTeam = nil

    if creepTeam == 2 then
        shareTeam = 3
    elseif creepTeam == 3 then
        shareTeam = 2
    else
        -- Нейтрал: XP идёт команде убийцы
        if IsValid(killer) and killer:IsPlayer() then
            local kData = GetData(killer)
            if kData and kData.team then
                shareTeam = kData.team
            end
        end
    end

    if not shareTeam then return end

    BOOK_DOTA.Levels.ShareXp(creep:GetPos(), xp, shareTeam, nil)
end

-- =========================================================
-- Синхронизация в HUD
-- =========================================================
function BOOK_DOTA.Levels.SyncToPlayer(ply)
    if not IsValid(ply) then return end
    local data = GetData(ply)
    if not data then return end

    local level = data.level or 1
    local xp    = data.xp    or 0
    local need  = L.GetXpToNext(level) or 0

    net.Start("BookDota_LevelSync")
        net.WriteUInt(math.min(level, 255), 8)
        net.WriteUInt(math.min(xp, 65535), 16)
        net.WriteUInt(math.min(need, 65535), 16)
    net.Send(ply)
end

-- =========================================================
-- Хуки: смерть игрока → XP
-- =========================================================
hook.Add("PlayerDeath", "BookDota_Levels_OnPlayerDeath", function(ply, inflictor, attacker)
    if BOOK_DOTA.State.phase ~= "battle" then return end
    if not IsValid(ply) then return end
    BOOK_DOTA.Levels.OnPlayerKilled(ply, attacker)
end)

-- Крипы сами вызывают OnCreepKilled из book_dota_creep_base.Die.
-- Здесь — только фоллбэк на случай внешней чистки.
hook.Add("EntityRemoved", "BookDota_Levels_OnCreepRemoved", function(ent)
    if not IsValid(ent) then return end
    if not ent.CreepClass then return end
    if ent._dying then return end
    -- XP выдаётся только через Die(); здесь ничего не делаем.
end)

-- =========================================================
-- PlayerSpawn / PlayerInitialSpawn
-- =========================================================
hook.Add("PlayerSpawn", "BookDota_Levels_OnSpawn", function(ply)
    local data = GetData(ply)
    if not data then return end
    BOOK_DOTA.Levels.InitPlayerData(data)

    -- HP/armor/mana/урон выставит EQUIPMENT.ApplyBuffs (см. Equip_SpawnApply).
    -- Тут только синхронизируем HUD через 0.5с — к этому моменту
    -- ApplyBuffs уже отработал (таймер 0.3с в Equip_SpawnApply).
    timer.Simple(0.5, function()
        if IsValid(ply) then
            BOOK_DOTA.Levels.SyncToPlayer(ply)
        end
    end)
end)

hook.Add("PlayerInitialSpawn", "BookDota_Levels_OnInit", function(ply)
    timer.Simple(1, function()
        if not IsValid(ply) then return end
        local data = GetData(ply)
        if data then
            BOOK_DOTA.Levels.InitPlayerData(data)
            BOOK_DOTA.Levels.SyncToPlayer(ply)
        end
    end)
end)

-- =========================================================
-- Сброс при смерти (для совместимости; ApplyBuffs всё
-- пересчитает при респавне)
-- =========================================================
hook.Add("PlayerDeath", "BookDota_Levels_ResetOnDeath", function(ply)
    if not IsValid(ply) then return end
    BOOK_DOTA.Levels.ResetApplied(ply)
end)

-- =========================================================
-- КОНСОЛЬНЫЕ КОМАНДЫ
-- =========================================================

-- dota_xp <amount> [nick]
concommand.Add("dota_xp", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only.")
        return
    end

    local amount = tonumber(args[1])
    if not amount then
        local msg = "[Dota] Usage: dota_xp <amount> [nick]"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end
    amount = math.floor(amount)
    if amount <= 0 then
        local msg = "[Dota] Amount must be > 0."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local target = nil

    if args[2] and args[2] ~= "" then
        local wanted = string.lower(args[2])
        local matches = {}
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) and string.find(string.lower(p:Nick()), wanted, 1, true) then
                matches[#matches + 1] = p
            end
        end

        if #matches == 0 then
            local msg = "[Dota] No player matches: " .. args[2]
            if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
            return
        end
        if #matches > 1 then
            local names = {}
            for _, p in ipairs(matches) do names[#names + 1] = p:Nick() end
            local msg = "[Dota] Ambiguous: " .. table.concat(names, ", ")
            if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
            return
        end
        target = matches[1]
    else
        if IsValid(ply) then
            target = ply
        else
            local msg = "[Dota] From server console, specify a nick or use dota_xp_all."
            print(msg)
            return
        end
    end

    if not IsValid(target) then
        local msg = "[Dota] Invalid target."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local data = BOOK_DOTA.State.players[target:SteamID64()]
    if not data then
        local msg = "[Dota] Player has no data (not in match)."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    if not data.role then
        local msg = "[Dota] Player has no role yet — XP requires a role."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    BOOK_DOTA.Levels.InitPlayerData(data)
    local beforeLevel = data.level or 1
    local beforeXp    = data.xp    or 0

    BOOK_DOTA.Levels.AddXp(target, amount)

    local line = string.format("[Dota] %s: +%d XP  (Lv %d → %d, xp=%d)",
        target:Nick(), amount, beforeLevel, data.level or 1, data.xp or 0)

    if IsValid(ply) then ply:ChatPrint(line) end
    print(line)
end)

-- dota_xp_all <amount>
concommand.Add("dota_xp_all", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only.")
        return
    end

    local amount = tonumber(args[1])
    if not amount then
        local msg = "[Dota] Usage: dota_xp_all <amount>"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end
    amount = math.floor(amount)
    if amount <= 0 then
        local msg = "[Dota] Amount must be > 0."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local affected = 0
    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) then continue end
        local data = BOOK_DOTA.State.players[p:SteamID64()]
        if not data or not data.role then continue end

        BOOK_DOTA.Levels.InitPlayerData(data)
        BOOK_DOTA.Levels.AddXp(p, amount)
        affected = affected + 1
        p:ChatPrint(string.format("[Dota] +%d XP (Lv %d, xp %d)", amount,
            data.level or 1, data.xp or 0))
    end

    local summary = string.format("[Dota] Gave %d XP to %d player(s).", amount, affected)
    if IsValid(ply) then ply:ChatPrint(summary) else print(summary) end
end)

-- dota_level <level> [nick]
concommand.Add("dota_level", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only.")
        return
    end

    local wantLevel = tonumber(args[1])
    if not wantLevel then
        local msg = "[Dota] Usage: dota_level <1..30> [nick]"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end
    wantLevel = math.Clamp(math.floor(wantLevel), 1, BOOK_DOTA.Levels.MAX_LEVEL)

    local target = nil
    if args[2] and args[2] ~= "" then
        local wanted = string.lower(args[2])
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) and string.find(string.lower(p:Nick()), wanted, 1, true) then
                target = p
                break
            end
        end
        if not IsValid(target) then
            local msg = "[Dota] No player matches: " .. args[2]
            if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
            return
        end
    else
        if not IsValid(ply) then
            print("[Dota] From server console, specify a nick.")
            return
        end
        target = ply
    end

    local data = BOOK_DOTA.State.players[target:SteamID64()]
    if not data then
        local msg = "[Dota] Player has no data."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end
    if not data.role then
        local msg = "[Dota] Player has no role yet."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local oldLevel = data.level or 1

    data.level   = wantLevel
    data.xp      = 0
    data.xpTotal = BOOK_DOTA.Levels.GetXpTotalForLevel(wantLevel)

    -- Пересчёт всех бонусов (роль + экипировка + уровень)
    if target:Alive() and EQUIPMENT and EQUIPMENT.ApplyBuffs then
        EQUIPMENT.ApplyBuffs(target)
        target:SetHealth(math.min(target:Health(), target:GetMaxHealth()))
    end

    BOOK_DOTA.Levels.SyncToPlayer(target)

    local line = string.format("[Dota] %s: level %d → %d",
        target:Nick(), oldLevel, wantLevel)
    if IsValid(ply) then ply:ChatPrint(line) end
    print(line)

    if wantLevel > oldLevel then
        for lvl = oldLevel + 1, wantLevel do
            BOOK_DOTA.Levels.OnLevelUp(target, lvl)
        end
    else
        target:EmitSound("dota/ui_deny_cooldown.ogg", 100, 100)
    end
end)