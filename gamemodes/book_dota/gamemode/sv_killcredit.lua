BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- LAST DAMAGER: [steamid жертвы] = { steamid, time }
-- =========================================================
local lastDamagers = {}

local function GetData(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end
    return BOOK_DOTA.State.players[ply:SteamID64()]
end

local function IsEnemy(a, b)
    local da, db = GetData(a), GetData(b)
    if not da or not db then return false end
    if not da.team or not db.team then return false end
    return da.team ~= db.team
end

-- =========================================================
-- 1. Запоминаем того, кто нанёс урон игроку
-- =========================================================
hook.Add("EntityTakeDamage", "BookDota_TrackLastDamager", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end

    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) or not attacker:IsPlayer() then return end
    if attacker == target then return end

    -- Только в фазе боя
    if BOOK_DOTA.State.phase ~= "battle" then return end

    -- Только враг (свой не считается)
    if not IsEnemy(target, attacker) then return end

    -- Только если был реальный урон
    if dmg:GetDamage() <= 0 then return end

    lastDamagers[target:SteamID64()] = {
        sid  = attacker:SteamID64(),
        time = CurTime(),
    }
end)

-- =========================================================
-- 2. Получить «зачётного» киллера при смерти не от игрока
-- =========================================================
local function PickClosestEnemy(victim)
    local myData = GetData(victim)
    if not myData or not myData.team then return nil end

    local best, bestDist
    local myPos = victim:GetPos()

    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) or p == victim then continue end
        if not p:IsPlayer() then continue end
        if not p:Alive() then continue end

        local d = GetData(p)
        if not d or not d.team or d.team == myData.team then continue end

        local dist = p:GetPos():DistToSqr(myPos)
        if not bestDist or dist < bestDist then
            bestDist = dist
            best = p
        end
    end

    return best
end

local function PickRandomEnemy(victim)
    local myData = GetData(victim)
    if not myData or not myData.team then return nil end

    local pool = {}
    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) or p == victim then continue end
        if not p:IsPlayer() then continue end
        if not p:Alive() then continue end

        local d = GetData(p)
        if not d or not d.team or d.team == myData.team then continue end
        pool[#pool + 1] = p
    end

    if #pool == 0 then return nil end
    return pool[math.random(#pool)]
end

-- =========================================================
-- 3. Основная функция начисления килла
--    Возвращает:
--      killerPly (или nil) — кому засчитали
--      source  — "player" | "lastDamager" | "closest" | "random" | "none"
-- =========================================================
function BOOK_DOTA:CreditKill(victim, realAttacker)
    if not IsValid(victim) or not victim:IsPlayer() then return nil, "none" end

    local victimData = GetData(victim)
    if not victimData then return nil, "none" end

    local killer = nil
    local source = "none"

    -- 1. Реальный игрок-атакующий
    if IsValid(realAttacker) and realAttacker:IsPlayer()
        and realAttacker ~= victim
        and IsEnemy(victim, realAttacker)
    then
        killer = realAttacker
        source = "player"
    end

    -- 2. Последний нанёсший урон — если это враг и недавно
    if not killer then
        local ld = lastDamagers[victim:SteamID64()]
        if ld then
            -- Свежесть: 15 секунд
            if CurTime() - ld.time <= 15 then
                local p = player.GetBySteamID64(ld.sid)
                if IsValid(p) and p ~= victim and p:Alive() and IsEnemy(victim, p) then
                    killer = p
                    source = "lastDamager"
                end
            end
            -- В любом случае чистим запись
            lastDamagers[victim:SteamID64()] = nil
        end
    end

    -- 3. Ближайший враг
    if not killer then
        killer = PickClosestEnemy(victim)
        if killer then source = "closest" end
    end

    -- 4. Случайный враг
    if not killer then
        killer = PickRandomEnemy(victim)
        if killer then source = "random" end
    end

    return killer, source
end

-- =========================================================
-- 4. Хук смерти: зачисление через CreditKill
--    Заменяет старую логику, если realAttacker — не игрок.
-- =========================================================
hook.Add("PlayerDeath", "BookDota_DeathCreditFallback", function(ply, inflictor, attacker)
    if BOOK_DOTA.State.phase ~= "battle" then return end

    -- Если убийца — валидный игрок, старый хук сам всё сделает.
    if IsValid(attacker) and attacker:IsPlayer() and attacker ~= ply then
        -- Только если это враг — старый хук уже обработает.
        -- Если это союзник — блокируем зачисление. Ничего не делаем.
        local da = GetData(attacker)
        local dv = GetData(ply)
        if da and dv and da.team and dv.team and da.team ~= dv.team then
            return
        end
        -- Союзник или невалидная ситуация — идём в fallback
    end

    -- Fallback: смерть не от игрока
    local killer, source = BOOK_DOTA:CreditKill(ply, nil)
if not killer then
        -- Врагов нет — deaths уже посчитан в BookDota_Death
        return
    end
    -- Применяем те же правила, что и в основном хуке, но без повторного +deaths
    -- Применяем те же правила, что и в основном хуке, но без повторного +deaths
    local killerData = GetData(killer)
    local victimData = GetData(ply)
    if not killerData or not victimData then return end

    local cfg       = BOOK_DOTA.KILL_GOLD or {}
    local baseGold  = cfg.BASE or 25
    local perKill   = cfg.PER_KILL or 5
    local roleBonus = (cfg.ROLE_BOUNTY and cfg.ROLE_BOUNTY[victimData.role]) or 0

    local victimLifeKills = victimData.lifeKills or 0
    local gold = baseGold + victimLifeKills * perKill + roleBonus

    killerData.kills     = (killerData.kills or 0) + 1
    killerData.lifeKills = (killerData.lifeKills or 0) + 1
    killerData.gold      = (killerData.gold or 0) + gold
    if BOOK_DOTA.NotifyGoldGain then
        BOOK_DOTA:NotifyGoldGain(killer, gold)
    end

    -- KILL ANNOUNCEMENTS (fallback path)
    if BOOK_DOTA.ProcessKillAnnouncement then
        BOOK_DOTA:ProcessKillAnnouncement(killer, ply)
    end

    -- Ачивки (симметрично sv_main.lua): первое убийство + rampage
    if BOOK_DOTA.UnlockAchievement then
        BOOK_DOTA:UnlockAchievement(killer, "first_blood")

        if killerData._multikillCount and killerData._multikillCount >= 5 then
            BOOK_DOTA:UnlockAchievement(killer, "soulseeker")
        end
    end

    -- Начисление ассистов (используем того же killer, но так как attacker = nil,
    -- окно всё равно отслеживает урон через DamageTracker)
    local assistList = {}
    if BOOK_DOTA.AwardAssists and IsValid(killer) then
        assistList = BOOK_DOTA:AwardAssists(ply, killer, gold) or {}
    end

    -- deaths в fallback НЕ увеличиваем (это сделает основной хук),
    -- а тут только начисление киллеру.

    BOOK_DOTA.State.teamKills[killerData.team] =
        (BOOK_DOTA.State.teamKills[killerData.team] or 0) + 1

    BOOK_DOTA:SyncStateToAll()

    -- =========================================================
    -- KILLFEED: обязательно пишем #assistList, иначе клиент
    -- прочитает мусор из следующего пакета (рассинхрон).
    -- =========================================================
    net.Start("BookDota_KillFeed")
        net.WriteUInt(killerData.team or 0, 8)
        net.WriteUInt(victimData.team or 0, 8)
        net.WriteString(killer:Nick())
        net.WriteString(ply:Nick())
        net.WriteUInt(math.min(gold, 65535), 16)
        net.WriteUInt(#assistList, 8)
        for _, a in ipairs(assistList) do
            net.WriteString(a.nick)
            net.WriteUInt(math.min(a.gold, 65535), 16)
        end
    net.Broadcast()

    -- Звук монет для убийцы + звук килла союзникам
    if IsValid(killer) then
        killer:EmitSound("dota/ui_coins.ogg", 75, 100)
    end

    local tk = BOOK_DOTA.State.teamKills[killerData.team] or 0
    if tk >= BOOK_DOTA.CONFIG.KILLS_TO_WIN then
        BOOK_DOTA:EndMatch(killerData.team)
    end

    -- Логируем источник (видно в консоли сервера)
    print(string.format("[Dota] Kill credited to %s (source=%s) for killing %s",
        killer:Nick(), source, ply:Nick()))
end)

-- =========================================================
-- 5. Чистка lastDamagers
-- =========================================================
hook.Add("PlayerDisconnected", "BookDota_LastDamagerCleanup", function(ply)
    if not IsValid(ply) then return end
    lastDamagers[ply:SteamID64()] = nil
end)

hook.Add("Initialize", "BookDota_LastDamagerReset", function()
    lastDamagers = {}
end)

-- =========================================================
-- 6. Консольная команда kill (для теста)
--    - без аргументов: суицид (проверка fallback)
--    - kill <ник>: убить игрока (не рекомендуется)
-- =========================================================
concommand.Add("kill", function(ply, cmd, args)
    -- Если консольная команда введена админом сервера — оставляем стандартное поведение
    -- Если игроком в игре — принудительный суицид с fallback.
    if not IsValid(ply) then
        -- Серверная консоль: стандартный kill
        return
    end

    if not ply:Alive() then return end

    -- Вне фазы боя — просто убиваем без зачёта
    if BOOK_DOTA.State.phase ~= "battle" then
        ply:Kill()
        return
    end

    -- В фазе боя — вызываем через fallback (attacker = nil)
    -- Так kill в консоли = проверка системы зачёта.
    ply:KillSilent()
    -- Отдельно запускаем хук смерти вручную, чтобы fallback сработал
    hook.Run("PlayerDeath", ply, ply, nil)
end)