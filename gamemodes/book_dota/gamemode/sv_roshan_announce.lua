BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_RoshanEvent")

-- Хелпер для цвета команд
local function GetTeamColor(team)
    local cfg = BOOK_DOTA.CONFIG or {}
    local col = cfg.TEAM_COLORS and cfg.TEAM_COLORS[team]
    return col or Color(255, 255, 255)
end

-- =========================================================
-- 1. СМЕРТЬ РОШАНА
-- =========================================================
hook.Add("OnNPCKilled", "BookDota_RoshanDeathEvent", function(npc, attacker, inflictor)
    -- Мы слушаем базовый NextBot через EntityRemoved, 
    -- но проще всего это сделать из самого крипа.
    -- Поэтому перехватываем через кастомный флаг (см. правку Рошана).
end)

-- Перехватываем удаление ентити (когда Рошан умирает, он удаляется)
hook.Add("EntityRemoved", "BookDota_RoshanDeathEvent", function(ent)
    if not IsValid(ent) then return end
    if ent:GetClass() ~= "book_dota_creep_roshan" then return end
    if ent._roshanAnnounced then return end
    ent._roshanAnnounced = true

    -- Звук для всех (глобальный)
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) then
            p:EmitSound("dota/Misc_rosh_death.ogg", 150, 100)
        end
    end

    -- Сетевой пакет: все видят сообщение в чате
    net.Start("BookDota_RoshanEvent")
        net.WriteString("died") -- тип события
        net.WriteString("")     -- имя убийцы (пока пусто)
    net.Broadcast()
end)

-- =========================================================
-- 2. ПОДБОР СЕРДЦА
-- =========================================================
hook.Add("EntityRemoved", "BookDota_RoshanHeartPickupEvent", function(ent)
    if not IsValid(ent) then return end
    if ent:GetClass() ~= "heart_of_roshan" then return end
    if ent._heartAnnounced then return end
    
    -- Сработает только если сердце подобрали (не просто удалили админом)
    if not ent._taken then return end
    
    ent._heartAnnounced = true

    -- Найдём игрока с сердцем
    local picker = nil
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:GetNWBool("HasRoshanHeart", false) then
            -- Учитываем, что это может быть не он (если игроков несколько, 
            -- но сердце одно — так что подойдёт первый попавшийся с флагом)
            if not picker then
                picker = p
            end
        end
    end

    if picker then
        net.Start("BookDota_RoshanEvent")
            net.WriteString("heart") -- тип события
            net.WriteString(picker:Nick()) -- имя подобравшего
        net.Broadcast()
    end
end)