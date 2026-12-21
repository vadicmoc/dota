util.AddNetworkString("BookDota_DamageHit")

-- =========================================================
-- Отправка «кто кого ударил» заинтересованным клиентам.
--
-- ВАЖНО:
--   • dmg (CTakeDamageInfo) валиден ТОЛЬКО внутри хука.
--     Нельзя читать dmg:GetDamage() в timer.Simple.
--   • По крипам BookDota урон уже обрабатывается отдельным
--     хуком BookDota_CreepDamage (в book_dota_creep_base.lua) —
--     там свой net.Send, поэтому здесь крипов ПРОПУСКАЕМ,
--     чтобы не было двойных флоатеров.
--   • Камни и башни тоже отправляют собственный BookDota_DamageHit
--     из OnTakeDamage, поскольку там применяются множители урона.
--     Здесь их пропускаем, иначе клиент получает два флоатера:
--     исходный урон и урон после множителя.
--   • По защищённым постройкам урон не применяется — проверяем HP-дифф
--     в следующем кадре и, если HP не изменился, отменяем пакет.
-- =========================================================
hook.Add("EntityTakeDamage", "BookDota_NotifyHit", function(target, dmg)
    if not IsValid(target) then return end

    -- Эти сущности отправляют собственный флоатер с уже изменённым уроном.
    local targetClass = target:GetClass()
    if target.CreepClass
        or targetClass == "book_dota_rock"
        or targetClass == "thaum_tower" then
        return
    end

    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) then return end
    if attacker == target then return end

    -- Эхо-урон не показываем
    local custom = dmg:GetDamageCustom()
    if custom == 1001 or custom == 1002 or custom == 1003 then return end

    local rawDmg = dmg:GetDamage()
    if rawDmg <= 0 then return end

    local isAttackerPlayer = attacker:IsPlayer()
    local isTargetPlayer   = target:IsPlayer()
    if not isAttackerPlayer and not isTargetPlayer then return end

    local dmgInt = math.min(math.floor(rawDmg + 0.5), 65535)
    if dmgInt <= 0 then return end

    local attackerRef = attacker
    local targetRef   = target
    local hpBefore    = targetRef.Health and targetRef:Health() or nil

    timer.Simple(0, function()
        if not IsValid(attackerRef) or not IsValid(targetRef) then return end

        -- Проверка «урон реально применён»:
        -- если цель — постройка/NPC и HP не изменился (например,
        -- защищённая башня), флоутер не показываем.
        if hpBefore ~= nil then
            local hpAfter = targetRef.Health and targetRef:Health() or nil
            if hpAfter ~= nil and hpAfter >= hpBefore then
                return
            end
        end

        if attackerRef:IsPlayer() then
            net.Start("BookDota_DamageHit")
                net.WriteEntity(targetRef)
                net.WriteEntity(attackerRef)
                net.WriteUInt(dmgInt, 16)
                net.WriteBool(false)
            net.Send(attackerRef)
        end

        if targetRef:IsPlayer() then
            net.Start("BookDota_DamageHit")
                net.WriteEntity(targetRef)
                net.WriteEntity(attackerRef)
                net.WriteUInt(dmgInt, 16)
                net.WriteBool(true)
            net.Send(targetRef)
        end
    end)
end)
