BOOK_DOTA = BOOK_DOTA or {}
util.AddNetworkString("BookDota_DeathRecap")

local DAMAGE_WINDOW = 30 -- Храним урон за последние 30 секунд

-- Хелпер: Получить красивое имя источника (игрок, турель, крип)
local function GetSourceName(ent)
    if not IsValid(ent) then return "Environment" end
    
    if ent:IsPlayer() then
        return ent:Nick()
    end

    -- Если это турель или фонтан (thaum_*)
    if ent.GetTeamId then
        if ent:GetClass() == "thaum_tower" then return "Tower" end
        if ent:GetClass() == "thaum_fountain" then return "Fountain" end
        if ent:GetClass() == "thaum_avanpost" then return "Outpost" end
    end

    -- Если это крип или NPC
    if ent:IsNPC() or ent:IsNextBot() then
        return ent.PrintName or ent:GetClass()
    end

    -- Если это пуля, смотрим её владельца (Owner)
    if ent:IsWeapon() then
        local owner = ent:GetOwner()
        if IsValid(owner) then
            return GetSourceName(owner) -- Рекурсивно вызываем для владельца
        end
        local wep = weapons.GetStored(ent:GetClass())
        return wep and wep.PrintName or ent:GetClass()
    end

    -- Пули (proj_tower_bolt и т.д.)
    if ent:GetClass():find("proj_") then
        local owner = ent:GetOwner()
        if IsValid(owner) then
            return GetSourceName(owner)
        end
        return "Projectile"
    end

    return ent.PrintName or ent:GetClass()
end

-- Хелпер: Найти "настоящего" атакующего
local function ResolveAttacker(dmg)
    local inflictor = dmg:GetInflictor()
    local attacker = dmg:GetAttacker()

    -- Если инфликтор — пуля, идём к её владельцу
    if IsValid(inflictor) and inflictor:GetClass():find("proj_") then
        local owner = inflictor:GetOwner()
        if IsValid(owner) then return owner end
    end

    -- Если инфликтор — оружие, идём к его владельцу
    if IsValid(inflictor) and inflictor:IsWeapon() then
        local owner = inflictor:GetOwner()
        if IsValid(owner) then return owner end
    end

    -- Если сам attacker валидный и это не игрок (турель/крип) — возвращаем его
    if IsValid(attacker) then
        return attacker
    end

    -- Если ничего не нашли, возвращаем инфликтор (может быть nil)
    return inflictor
end

-- Инициализация таблицы урона при спавне
hook.Add("PlayerSpawn", "BookDota_DeathRecap_Init", function(ply)
    ply._DamageLog = {} -- { [attackerName] = { amount = 0, lastHit = 0, sources = {} } }
end)

-- Сбор урона
hook.Add("EntityTakeDamage", "BookDota_DeathRecap_Track", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if not target:Alive() then return end

    local amount = dmg:GetDamage()
    if amount <= 0 then return end

    -- Находим настоящего атакующего
    local sourceEnt = ResolveAttacker(dmg)
    local attackerName = GetSourceName(sourceEnt)

    -- Определяем источник (что именно ударило: пуля, оружие, способность)
    local inflictor = dmg:GetInflictor()
    local sourceName = "Unknown"
    
    if IsValid(inflictor) then
        if inflictor:GetClass():find("proj_") then
            sourceName = "Projectile"
        elseif inflictor:IsWeapon() then
            local wep = weapons.GetStored(inflictor:GetClass())
            sourceName = wep and wep.PrintName or inflictor:GetClass()
        else
            sourceName = inflictor.PrintName or inflictor:GetClass()
        end
    elseif IsValid(sourceEnt) then
        sourceName = "Melee"
    end

    -- Записываем в лог
    target._DamageLog = target._DamageLog or {}
    local entry = target._DamageLog[attackerName]
    
    if not entry then
        entry = { amount = 0, lastHit = 0, sources = {} }
        target._DamageLog[attackerName] = entry
    end

    -- Обновляем общий урон и время
    entry.amount = entry.amount + amount
    entry.lastHit = CurTime()

    -- Обновляем источники (оружие/способности)
    entry.sources[sourceName] = (entry.sources[sourceName] or 0) + amount
end)

-- Отправка данных при смерти
hook.Add("PlayerDeath", "BookDota_DeathRecap_Send", function(ply, inflictor, attacker)
    if not IsValid(ply) then return end
    local recap = {}
    local now = CurTime()
    local totalDamage = 0
    
    -- Определяем, кто убил (для подсветки FATAL)
    -- Если attacker = nil или не игрок, но есть inflictor (пуля) — ищем владельца
    local killerEnt = nil
    if IsValid(attacker) then
        killerEnt = attacker
    elseif IsValid(inflictor) then
        if inflictor:GetClass():find("proj_") then
            killerEnt = inflictor:GetOwner()
        elseif inflictor:IsWeapon() then
            killerEnt = inflictor:GetOwner()
        end
    end

    local killerName = GetSourceName(killerEnt)

    -- Собираем данные, отфильтровывая старый урон (> 30 сек)
    for attackerName, data in pairs(ply._DamageLog or {}) do
        if now - data.lastHit <= DAMAGE_WINDOW then
            local sourcesList = {}
            for srcName, dmgAmount in pairs(data.sources) do
                table.insert(sourcesList, { name = srcName, amount = dmgAmount })
            end
            -- Сортируем источники по убыванию урона
            table.sort(sourcesList, function(a, b) return a.amount > b.amount end)

            recap[#recap + 1] = {
                attacker = attackerName,
                total = data.amount,
                sources = sourcesList,
                isLethal = (attackerName == killerName) -- Сравниваем имена
            }
            totalDamage = totalDamage + data.amount
        end
    end

    -- Сортируем атакующих по общему урону
    table.sort(recap, function(a, b) return a.total > b.total end)

    -- Отправляем на клиент
    net.Start("BookDota_DeathRecap")
        net.WriteUInt(math.min(totalDamage, 65535), 16)
        net.WriteUInt(#recap, 8)
        for _, entry in ipairs(recap) do
            net.WriteString(entry.attacker)
            net.WriteUInt(math.min(entry.total, 65535), 16)
            net.WriteBool(entry.isLethal)
            
            net.WriteUInt(#entry.sources, 8)
            for _, src in ipairs(entry.sources) do
                net.WriteString(src.name)
                net.WriteUInt(math.min(src.amount, 65535), 16)
            end
        end
    net.Send(ply)
end)