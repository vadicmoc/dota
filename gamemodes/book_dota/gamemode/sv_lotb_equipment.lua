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


-- =========================================================
-- LOTB ACTIVE ITEMS: Blink Dagger / Eul's Scepter
-- =========================================================
util.AddNetworkString("BookDota_ActivateSpecialEquipment")

local BLINK_RANGE = 1200
local BLINK_COOLDOWN = 12
local BLINK_DAMAGE_LOCK = 3
local EULS_COOLDOWN = 20
local EULS_DURATION = 2.5
local EULS_MANA_COST = 6
local EULS_DAMAGE = 15


-- =========================================================
-- LOTB EQUIPMENT STATS
-- Apply equipped item bonuses on top of the selected role stats.
-- =========================================================
local function GetEquipmentRoleStats(ply)
    if not IsValid(ply) or not BOOK_DOTA or not BOOK_DOTA.State then return nil end
    local data = BOOK_DOTA.State.players and BOOK_DOTA.State.players[ply:SteamID64()]
    if not data or not data.role or not BOOK_DOTA.GetRoleStats then return nil end
    return BOOK_DOTA.GetRoleStats(data.role)
end

function EQUIPMENT.ReapplyAfterRoleSpawn(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if not EQUIPMENT.ComputeBuffs then return false end

    local roleStats = GetEquipmentRoleStats(ply)
    if not roleStats then return false end

    ply.Equipped = ply.Equipped or {}
    local buffs = EQUIPMENT.ComputeBuffs(ply.Equipped)

    -- Socketed gems are a separate progression system. Merge their bonuses
    -- into the same runtime table used by the combat/regen hooks.
    local gemBonuses = LOTB_GEMS and LOTB_GEMS.GetBonusesForPlayer
        and LOTB_GEMS.GetBonusesForPlayer(ply) or nil
    if istable(gemBonuses) then
        for _, key in ipairs({ "health", "armor", "speed", "damage", "mana" }) do
            buffs[key] = (tonumber(buffs[key]) or 0) + (tonumber(gemBonuses[key]) or 0)
        end

        local gemEvasion = tonumber(gemBonuses.gemEvasion) or 0
        if gemEvasion > 0 then
            local current = tonumber(buffs.evasion) or 0
            buffs.evasion = (1 - (1 - current / 100) * (1 - gemEvasion / 100)) * 100
        end

        buffs.armor_regen = (tonumber(buffs.armor_regen) or 0)
            + (tonumber(gemBonuses.gemArmorRegen) or 0)
        buffs.regen_flat = (tonumber(buffs.regen_flat) or 0)
            + (tonumber(gemBonuses.gemHealthRegen) or 0)
        buffs.mana_regen = (tonumber(buffs.mana_regen) or 0)
            + (tonumber(gemBonuses.gemManaRegen) or 0)
        buffs.lifesteal = math.max(tonumber(buffs.lifesteal) or 0,
            (tonumber(gemBonuses.gemLifesteal) or 0) * 100)
        buffs.spell_lifesteal = math.max(tonumber(buffs.spell_lifesteal) or 0,
            (tonumber(gemBonuses.gemSpellLifesteal) or 0) * 100)
        buffs.gem_cooldown_reduction = tonumber(gemBonuses.cooldownReduction) or 0
    end

    ply.EquipBuffs = buffs

    local oldHealthBonus = ply._LOTBAppliedHealthBonus or 0
    local oldArmorBonus = ply._LOTBAppliedArmorBonus or 0
    local oldManaBonus = ply._LOTBAppliedManaBonus or 0

    local healthBonus = tonumber(buffs.health) or 0
    local armorBonus = tonumber(buffs.armor) or 0
    local manaBonus = tonumber(buffs.mana) or 0
    local targetMaxHealth = math.max(1, (roleStats.health or 100) + healthBonus)
    local targetMaxArmor = math.max(0, (roleStats.maxArmor or roleStats.armor or 0) + armorBonus)

    local currentHealth = ply:Health()
    local currentArmor = ply:Armor()
    local currentMana = ply:GetAmmoCount("book_mana")

    ply:SetMaxHealth(targetMaxHealth)
    ply:SetHealth(math.Clamp(currentHealth + healthBonus - oldHealthBonus, 0, targetMaxHealth))

    if ply.SetMaxArmor then ply:SetMaxArmor(targetMaxArmor) end
    ply:SetArmor(math.Clamp(currentArmor + armorBonus - oldArmorBonus, 0, targetMaxArmor))

    local baseSpeed = 400 * (roleStats.speed or 1)
    local speedMultiplier = 1 + ((tonumber(buffs.speed) or 0) / 100)
    local finalSpeed = math.max(1, baseSpeed * speedMultiplier)
    ply:SetWalkSpeed(finalSpeed)
    ply:SetRunSpeed(finalSpeed)

    local maxMana = math.max(0, (roleStats.manaAmmo or 0) + manaBonus)
    ply:SetNWInt("BookDota_MaxMana", maxMana)
    ply:SetAmmo(math.Clamp(currentMana + manaBonus - oldManaBonus, 0, maxMana), "book_mana")

    ply._LOTBAppliedHealthBonus = healthBonus
    ply._LOTBAppliedArmorBonus = armorBonus
    ply._LOTBAppliedManaBonus = manaBonus
    ply._LOTBBaseRoleStats = table.Copy(roleStats)

    return true
end

-- Public compatibility entry point used by the gem/socket system after
-- inserting, extracting, or changing a socketed gem.
function EQUIPMENT.ApplyBuffs(ply)
    return EQUIPMENT.ReapplyAfterRoleSpawn(ply)
end

-- Keep equipped bonuses active after every respawn. sv_main.lua calls this
-- after role stats have been initialized; this hook also covers late loads.
hook.Add("PlayerSpawn", "BookDota_EquipmentReapplyAfterSpawn", function(ply)
    -- sv_main.lua restores role base stats on spawn, so previous-life bonuses
    -- must not be subtracted from the freshly initialized values.
    ply._LOTBAppliedHealthBonus = 0
    ply._LOTBAppliedArmorBonus = 0
    ply._LOTBAppliedManaBonus = 0
    ply._LOTBManaRegenFraction = 0
    ply._LOTBHealthRegenFraction = 0
    ply._LOTBArmorRegenFraction = 0

    timer.Simple(0.4, function()
        if IsValid(ply) then EQUIPMENT.ReapplyAfterRoleSpawn(ply) end
    end)
end)

-- Passive regeneration from equipped items.
timer.Create("BookDota_EquipmentPassiveRegen", 0.5, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then continue end
        local buffs = ply.EquipBuffs
        if not istable(buffs) then continue end

        local hpRegen = tonumber(buffs.regen_flat) or 0
        if hpRegen > 0 and ply:Health() < ply:GetMaxHealth() then
            ply._LOTBHealthRegenFraction = (ply._LOTBHealthRegenFraction or 0) + hpRegen * 0.5
            local whole = math.floor(ply._LOTBHealthRegenFraction)
            if whole > 0 then
                ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + whole))
                ply._LOTBHealthRegenFraction = ply._LOTBHealthRegenFraction - whole
            end
        end

        local armorRegen = tonumber(buffs.armor_regen) or 0
        local maxArmor = ply.GetMaxArmor and ply:GetMaxArmor() or 0
        if armorRegen > 0 and ply:Armor() < maxArmor then
            ply._LOTBArmorRegenFraction = (ply._LOTBArmorRegenFraction or 0) + armorRegen * 0.5
            local whole = math.floor(ply._LOTBArmorRegenFraction)
            if whole > 0 then
                ply:SetArmor(math.min(maxArmor, ply:Armor() + whole))
                ply._LOTBArmorRegenFraction = ply._LOTBArmorRegenFraction - whole
            end
        end

        local manaRegen = tonumber(buffs.mana_regen) or 0
        if manaRegen > 0 then
            local maxMana = ply:GetNWInt("BookDota_MaxMana", 0)
            if maxMana > 0 and ply:GetAmmoCount("book_mana") < maxMana then
                ply._LOTBManaRegenFraction = (ply._LOTBManaRegenFraction or 0) + manaRegen * 0.5
                local whole = math.floor(ply._LOTBManaRegenFraction)
                if whole > 0 then
                    ply:SetAmmo(math.min(maxMana, ply:GetAmmoCount("book_mana") + whole), "book_mana")
                    ply._LOTBManaRegenFraction = ply._LOTBManaRegenFraction - whole
                end
            end
        end
    end
end)

-- Generic combat bonuses: flat damage, creep damage, crit, evasion,
-- damage block and physical/spell lifesteal.
hook.Add("EntityTakeDamage", "BookDota_EquipmentCombatStats", function(target, dmg)
    if not IsValid(target) or not dmg then return end
    local attacker = dmg:GetAttacker()
    local attackerIsPlayer = IsValid(attacker) and attacker:IsPlayer()
    local targetIsPlayer = target:IsPlayer()

    if targetIsPlayer then
        local defense = target.EquipBuffs or {}
        local offense = attackerIsPlayer and attacker.EquipBuffs or {}
        local trueStrike = tonumber(offense.true_strike) or 0
        local evasion = tonumber(defense.evasion) or 0
        if evasion > 0 and trueStrike < 1 and math.Rand(0, 100) < evasion then
            dmg:SetDamage(0)
            dmg:SetDamageForce(vector_origin)
            return true
        end

        local blockChance = tonumber(defense.block_chance) or 0
        local blockAmount = tonumber(defense.block_flat) or 0
        if blockChance > 0 and blockAmount > 0 and math.Rand(0, 1) < blockChance then
            dmg:SetDamage(math.max(0, dmg:GetDamage() - blockAmount))
        end
    end

    if not attackerIsPlayer or attacker == target then return end
    local offense = attacker.EquipBuffs or {}
    local damage = dmg:GetDamage()
    if damage <= 0 then return end

    local flatDamage = (tonumber(offense.damage) or 0) - (tonumber(offense.damage_pen) or 0)
    if target.CreepClass then
        flatDamage = flatDamage + (tonumber(offense.creep_bonus) or 0)
    end
    local critChance = tonumber(offense.crit_chance) or 0
    local critMulti = tonumber(offense.crit_multi) or 1
    if critChance > 0 and math.Rand(0, 1) < critChance then
        damage = damage * math.max(1, critMulti)
    end
    dmg:SetDamage(math.max(0, damage + flatDamage))
end)

hook.Add("PostEntityTakeDamage", "BookDota_EquipmentLifesteal", function(target, dmg, took)
    if not took or not IsValid(target) or not IsValid(dmg:GetAttacker()) then return end
    local attacker = dmg:GetAttacker()
    if not attacker:IsPlayer() or attacker == target or not attacker:Alive() then return end

    local buffs = attacker.EquipBuffs or {}
    local life = tonumber(buffs.lifesteal) or 0
    local spellLife = tonumber(buffs.spell_lifesteal) or 0
    local total = math.max(life, spellLife) / 100
    if total <= 0 then return end

    local dealt = math.max(0, dmg:GetDamage())
    local heal = dealt * total
    if heal > 0 then
        attacker:SetHealth(math.min(attacker:GetMaxHealth(), attacker:Health() + heal))
    end
end)

local EULS_CYCLONED = EULS_CYCLONED or {}
local function GetActiveEquipment(ply)
    if not IsValid(ply) then return nil end
    local slot = ply.EquipActiveSlot
    if not slot or slot == "" then return nil end
    local equipped = ply.Equipped or {}
    local class = equipped[slot]
    local def = class and EQUIPMENT and EQUIPMENT.Definitions and EQUIPMENT.Definitions[class]
    if not def or not def.active then return nil end
    return slot, class, def
end

local function GetItemCooldowns(ply)
    ply._LOTBItemCooldowns = ply._LOTBItemCooldowns or {}
    return ply._LOTBItemCooldowns
end

local function SetItemCooldown(ply, class, duration, extendOnly)
    if not IsValid(ply) then return end
    local cooldowns = GetItemCooldowns(ply)
    local endTime = CurTime() + duration
    if extendOnly then
        endTime = math.max(cooldowns[class] or 0, endTime)
    end
    cooldowns[class] = endTime
    local _, activeClass = GetActiveEquipment(ply)
    if activeClass == class then
        ply.EquipActiveCdEnd = endTime
        ply:SetNWFloat("BookDota_ActiveItemCooldown", endTime)
    end
end

local function SyncActiveEquipment(ply)
    if not IsValid(ply) then return end
    local _, class = GetActiveEquipment(ply)
    local cooldowns = GetItemCooldowns(ply)
    ply.EquipActiveCdEnd = class and (cooldowns[class] or 0) or 0
    ply:SetNWFloat("BookDota_ActiveItemCooldown", ply.EquipActiveCdEnd)
    net.Start("Equip_SyncFull")
        net.WriteTable({
            inventory = ply.EquipInventory or {},
            equipped = ply.Equipped or {},
            buffs = ply.EquipBuffs or {},
            activeSlot = ply.EquipActiveSlot or "",
            activeCdEnd = ply.EquipActiveCdEnd,
            gold = BOOK_DOTA and BOOK_DOTA.GetPlayerGold and BOOK_DOTA:GetPlayerGold(ply) or 0,
        })
    net.Send(ply)
end

local IsPlayerControlLocked

-- Legacy LOTB active-item controls. Blink Dagger and Eul's are handled by
-- BookDota_ActivateSpecialEquipment; all original active items use these nets.
local function GetActiveTarget(ply, range)
    local tr = util.TraceLine({
        start = ply:EyePos(),
        endpos = ply:EyePos() + ply:GetAimVector() * (range or 600),
        filter = ply,
        mask = MASK_SHOT
    })
    if IsValid(tr.Entity) and tr.Entity:IsPlayer() and tr.Entity:Alive()
        and tr.Entity:Team() ~= ply:Team() then
        return tr.Entity, tr
    end
    return nil, tr
end

local function ForNearbyAllies(ply, radius, callback)
    for _, target in ipairs(ents.FindInSphere(ply:GetPos(), radius or 600)) do
        if IsValid(target) and target:IsPlayer() and target:Alive()
            and target:Team() == ply:Team() then
            callback(target)
        end
    end
end

local function HealPlayer(target, amount)
    if not IsValid(target) or not target:IsPlayer() or amount <= 0 then return end
    target:SetHealth(math.min(target:GetMaxHealth(), target:Health() + amount))
end

local function ApplyTimedSlow(target, duration, multiplier)
    if not IsValid(target) or not target:IsPlayer() then return end
    target._LOTBSlowToken = (target._LOTBSlowToken or 0) + 1
    local token = target._LOTBSlowToken
    local oldWalk, oldRun = target:GetWalkSpeed(), target:GetRunSpeed()
    target:SetWalkSpeed(math.max(1, oldWalk * multiplier))
    target:SetRunSpeed(math.max(1, oldRun * multiplier))
    timer.Simple(duration, function()
        if not IsValid(target) or target._LOTBSlowToken ~= token then return end
        target:SetWalkSpeed(oldWalk)
        target:SetRunSpeed(oldRun)
    end)
end

local function ApplyTimedRoot(target, duration)
    if not IsValid(target) or not target:IsPlayer()
        or target:GetNWBool("BookDota_ControlDisabled", false)
        or target:GetNWBool("BookDota_Stunned", false)
        or target:GetNWBool("BookDota_Frozen", false)
        or target:GetNWBool("BookDota_EulCycloned", false)
        or target:InVehicle() then return end
    target._LOTBRootToken = (target._LOTBRootToken or 0) + 1
    local token = target._LOTBRootToken
    target:Freeze(true)
    target:SetNWBool("BookDota_ControlDisabled", true)
    timer.Simple(duration, function()
        if not IsValid(target) or target._LOTBRootToken ~= token then return end
        target:Freeze(false)
        target:SetNWBool("BookDota_ControlDisabled", false)
    end)
end

net.Receive("Equip_CycleActive", function(_, ply)
    if not IsValid(ply) or not ply:Alive() or IsPlayerControlLocked(ply) then return end
    local direction = net.ReadInt(8)
    local items = EQUIPMENT.GetActiveItems(ply.Equipped or {})
    table.sort(items, function(a, b) return tostring(a.slot) < tostring(b.slot) end)
    if #items == 0 then
        ply.EquipActiveSlot = ""
        SyncActiveEquipment(ply)
        return
    end

    local current = 0
    for i, item in ipairs(items) do
        if item.slot == ply.EquipActiveSlot then current = i break end
    end
    local step = direction < 0 and -1 or 1
    current = ((current - 1 + step) % #items) + 1
    ply.EquipActiveSlot = items[current].slot
    SyncActiveEquipment(ply)
end)

net.Receive("Equip_ActivateActive", function(_, ply)
    if not IsValid(ply) or not ply:Alive() or IsPlayerControlLocked(ply) then return end
    local aim = net.ReadVector()
    local slot, classname, def = GetActiveEquipment(ply)
    if not classname or classname == "blink_dagger" or classname == "euls_scepter_of_divinity" then return end

    local active = def.active or {}
    local cooldowns = GetItemCooldowns(ply)
    local now = CurTime()
    if (cooldowns[classname] or 0) > now then return end

    local cooldown = tonumber(active.cooldown) or 0
    if LOTB_GEMS and LOTB_GEMS.GetCooldownReduction then
        local reduction = math.Clamp(LOTB_GEMS.GetCooldownReduction(ply) or 0, 0, 0.75)
        cooldown = cooldown * (1 - reduction)
    end

    local manaCost = tonumber(active.mana_cost) or 0
    if ply:GetAmmoCount("book_mana") < manaCost then
        ply:ChatPrint("Not enough mana.")
        return
    end

    local target, trace = GetActiveTarget(ply, tonumber(active.range) or 600)
    local used = false

    if active.mana and active.radius then
        ForNearbyAllies(ply, active.radius, function(ally)
            ally:GiveAmmo(math.max(0, math.floor(active.mana)), "book_mana", true)
        end)
        used = true
    elseif active.heal and active.radius then
        ForNearbyAllies(ply, active.radius, function(ally) HealPlayer(ally, active.heal) end)
        used = true
    elseif active.heal then
        HealPlayer(ply, active.heal)
        if active.bonus_hp and active.duration then
            ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + active.bonus_hp))
        end
        used = true
    elseif active.push_self then
        local dir = ply:GetAimVector()
        ply:SetVelocity(dir * active.push_self + Vector(0, 0, 80))
        used = true
    elseif active.push_enemy and target then
        target:SetVelocity(ply:GetAimVector() * active.push_enemy + Vector(0, 0, 60))
        if active.push_self_from_enemy then
            ply:SetVelocity(-ply:GetAimVector() * active.push_self_from_enemy)
        end
        used = true
    elseif active.bonus_armor and active.radius then
        ForNearbyAllies(ply, active.radius, function(ally)
            ally._LOTBTempArmor = (ally._LOTBTempArmor or 0) + active.bonus_armor
            ally:SetArmor(math.min(ally:GetMaxArmor(), ally:Armor() + active.bonus_armor))
        end)
        used = true
    elseif active.sabatons_toggle then
        ply:SetNWBool("BookDota_SabatonsActive", not ply:GetNWBool("BookDota_SabatonsActive", false))
        used = true
    elseif active.duration and active.reflect then
        ply._LOTBBladeMailUntil = now + active.duration
        ply._LOTBBladeMailReflect = active.reflect
        used = true
    elseif active.duration and active.multiplier then
        ply._LOTBActiveLifestealUntil = now + active.duration
        ply._LOTBActiveLifestealMultiplier = active.multiplier
        used = true
    elseif active.duration and active.spell_lifesteal_active then
        ply._LOTBSpellLifestealUntil = now + active.duration
        used = true
    elseif active.duration and (active.slow_amount or active.invisBonus or active.soul_burn_damage) then
        if target and active.slow_amount then
            ApplyTimedSlow(target, active.duration, 1 - math.Clamp(active.slow_amount, 0, 0.9))
        end
        if active.self_speed_bonus then
            local oldWalk, oldRun = ply:GetWalkSpeed(), ply:GetRunSpeed()
            ply:SetWalkSpeed(oldWalk * (1 + active.self_speed_bonus))
            ply:SetRunSpeed(oldRun * (1 + active.self_speed_bonus))
            timer.Simple(active.duration, function()
                if IsValid(ply) then ply:SetWalkSpeed(oldWalk) ply:SetRunSpeed(oldRun) end
            end)
        end
        if active.invisBonus then
            ply:SetNWBool("BookDota_ShadowBladeActive", true)
            ply._LOTBShadowBladeUntil = now + active.duration
        end
        if target and active.soul_burn_damage then
            local damage = DamageInfo()
            damage:SetDamage(active.soul_burn_damage * (active.duration or 1))
            damage:SetAttacker(ply)
            damage:SetInflictor(ply)
            damage:SetDamageType(DMG_BURN)
            target:TakeDamageInfo(damage)
            ApplyTimedRoot(target, 1)
        end
        used = true
    elseif active.duration and active.range then
        if target then
            ApplyTimedRoot(target, active.duration)
            used = true
        end
    elseif active.illusionCount then
        -- Manta's defensive purge/invulnerability window is retained even if
        -- this gamemode does not create full player-controlled illusions.
        ply:SetNWFloat("BookDota_MantaInvulnerableUntil", now + (active.invulnTime or 0.15))
        used = true
    end

    if not used then return end
    if manaCost > 0 then ply:RemoveAmmo(manaCost, "book_mana") end
    if cooldown > 0 then SetItemCooldown(ply, classname, cooldown, false) end
    if active.sound and active.sound ~= "" then ply:EmitSound(active.sound, 75, 100) end
    SyncActiveEquipment(ply)
end)

IsPlayerControlLocked = function(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return true end
    return (ply.IsFrozen and ply:IsFrozen())
        or ply:InVehicle()
        or ply:GetMoveType() == MOVETYPE_NONE
        or ply:GetNWBool("BookDota_ControlDisabled", false)
        or ply:GetNWBool("BookDota_Stunned", false)
        or ply:GetNWBool("BookDota_Frozen", false)
        or ply:GetNWBool("BookDota_EulCycloned", false)
        or ply:GetNWBool("BookDota_Cycloned", false)
end

local function GetBlinkDestination(ply, aim)
    if not isvector(aim) or aim:LengthSqr() < 0.5 then return nil end
    aim = aim:GetNormalized()
    local eye = ply:EyePos()
    local tr = util.TraceLine({
        start = eye,
        endpos = eye + aim * BLINK_RANGE,
        filter = ply,
        mask = MASK_PLAYERSOLID
    })
    local point = tr.Hit and tr.HitPos or (eye + aim * BLINK_RANGE)
    if tr.HitSky then return nil end

    local ground = util.TraceHull({
        start = point + Vector(0, 0, 96),
        endpos = point - Vector(0, 0, 512),
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        filter = ply,
        mask = MASK_PLAYERSOLID
    })
    if not ground.Hit or ground.HitSky then return nil end
    local destination = ground.HitPos + Vector(0, 0, 2)
    if ply:GetPos():DistToSqr(destination) > BLINK_RANGE * BLINK_RANGE then return nil end

    local clear = util.TraceHull({
        start = destination,
        endpos = destination,
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        filter = ply,
        mask = MASK_PLAYERSOLID
    })
    if clear.StartSolid or clear.Hit then return nil end
    return destination
end

local function CancelBlinkSelection(ply)
    if not IsValid(ply) then return end
    ply._LOTB_BlinkTarget = nil
    ply:SetNWBool("BookDota_BlinkSelecting", false)
    ply:SetNWVector("BookDota_BlinkTarget", vector_origin)
end

local function StartEulsCyclone(caster, target)
    if not IsValid(target) or not target:IsPlayer() or not target:Alive() then return false end
    if IsPlayerControlLocked(target) then return false end
    local state = {
        target = target,
        caster = caster,
        start = CurTime(),
        finish = CurTime() + EULS_DURATION,
        pos = target:GetPos(),
        angles = target:EyeAngles(),
        nextUpdate = 0,
    }
    EULS_CYCLONED[target] = state
    target:Freeze(true)
    target:SetNWBool("BookDota_EulCycloned", true)
    target:SetNWBool("BookDota_ControlDisabled", true)
    target:SetNWFloat("BookDota_EulCycloneEnd", state.finish)
    return true
end

local function EndEulsCyclone(target, state)
    if not IsValid(target) then return end
    state = state or EULS_CYCLONED[target]
    EULS_CYCLONED[target] = nil
    target:SetNWBool("BookDota_EulCycloned", false)
    target:SetNWBool("BookDota_ControlDisabled", false)
    target:SetNWFloat("BookDota_EulCycloneEnd", 0)
    target:Freeze(false)
    if target:GetMoveType() == MOVETYPE_NONE then target:SetMoveType(MOVETYPE_WALK) end
    if state and state.pos then
        target:SetPos(state.pos)
        target:SetAngles(Angle(0, state.angles.y, 0))
        target:SetEyeAngles(Angle(0, state.angles.y, 0))
    end
    if state and IsValid(state.caster) and state.caster ~= target and target:Alive() then
        local dmg = DamageInfo()
        dmg:SetDamage(EULS_DAMAGE)
        dmg:SetDamageType(DMG_GENERIC)
        dmg:SetAttacker(state.caster)
        dmg:SetInflictor(state.caster)
        target:TakeDamageInfo(dmg)
    end
end





net.Receive("BookDota_ActivateSpecialEquipment", function(_, ply)
    if not IsValid(ply) or not ply:Alive() or IsPlayerControlLocked(ply) then return end
    local aim = net.ReadVector()
    local slot, class, def = GetActiveEquipment(ply)
    if not class then return end

    local now = CurTime()
    local cooldowns = GetItemCooldowns(ply)
    local cdEnd = cooldowns[class] or 0
    if cdEnd > now then
        ply:ChatPrint(string.format("Item on cooldown: %.1fs", cdEnd - now))
        return
    end

    if class == "blink_dagger" then
        if not ply:GetNWBool("BookDota_BlinkSelecting", false) then
            local destination = GetBlinkDestination(ply, aim)
            if not destination then
                ply:ChatPrint("Blink Dagger: no valid position in range.")
                return
            end
            ply._LOTB_BlinkTarget = destination
            ply:SetNWVector("BookDota_BlinkTarget", destination)
            ply:SetNWBool("BookDota_BlinkSelecting", true)
            ply:ChatPrint("Blink Dagger: press the active item key again to blink.")
            return
        end

        local destination = ply._LOTB_BlinkTarget
        if not isvector(destination) or ply:GetPos():DistToSqr(destination) > BLINK_RANGE * BLINK_RANGE then
            CancelBlinkSelection(ply)
            return
        end
        local clear = util.TraceHull({
            start = destination,
            endpos = destination,
            mins = Vector(-16, -16, 0),
            maxs = Vector(16, 16, 72),
            filter = ply,
            mask = MASK_PLAYERSOLID
        })
        if clear.StartSolid or clear.Hit then
            CancelBlinkSelection(ply)
            ply:ChatPrint("Blink Dagger: destination is blocked.")
            return
        end

        CancelBlinkSelection(ply)
        ply:SetPos(destination)
        ply:SetEyeAngles(Angle(0, ply:EyeAngles().y, 0))
        ply:SetNWFloat("BookDota_BlinkInvulnerableUntil", now + 0.2)
        SetItemCooldown(ply, class, BLINK_COOLDOWN, false)
        ply:EmitSound("dota/items_force_staff.ogg", 75, 100)
        SyncActiveEquipment(ply)
        return
    end

    if class == "euls_scepter_of_divinity" then
        if ply:GetAmmoCount("book_mana") < EULS_MANA_COST then
            ply:ChatPrint("Not enough mana.")
            return
        end

        local target
        local tr = util.TraceLine({
            start = ply:EyePos(),
            endpos = ply:EyePos() + (isvector(aim) and aim:GetNormalized() or ply:GetAimVector()) * 1200,
            filter = ply,
            mask = MASK_SHOT
        })
        if IsValid(tr.Entity) and tr.Entity:IsPlayer()
            and tr.Entity ~= ply and tr.Entity:Team() ~= ply:Team()
            and tr.Entity:Alive() and not tr.Entity:GetNWBool("InLobby", false) then
            target = tr.Entity
        else
            target = ply
        end
        if IsPlayerControlLocked(target) then
            ply:ChatPrint("That target cannot be cycloned right now.")
            return
        end

        ply:RemoveAmmo(EULS_MANA_COST, "book_mana")
        SetItemCooldown(ply, class, EULS_COOLDOWN, false)
        if not StartEulsCyclone(ply, target) then
            ply:GiveAmmo(EULS_MANA_COST, "book_mana", true)
            cooldowns[class] = nil
            return
        end
        ply:EmitSound("dota/items_rod_of_atos.ogg", 75, 100)
        SyncActiveEquipment(ply)
        return
    end
end)

hook.Add("Think", "BookDota_LOTBActiveItems", function()
    local now = CurTime()
    for target, state in pairs(EULS_CYCLONED) do
        if not IsValid(target) or not target:Alive() then
            EULS_CYCLONED[target] = nil
            continue
        end
        if now >= state.finish then
            EndEulsCyclone(target, state)
            continue
        end
        if now >= (state.nextUpdate or 0) then
            state.nextUpdate = now + 0.025
            local elapsed = now - state.start
            local height = 18 + math.sin(elapsed * 8) * 12
            target:SetPos(state.pos + Vector(0, 0, height))
            local yaw = (state.angles.y + elapsed * 540) % 360
            target:SetAngles(Angle(0, yaw, 0))
            target:SetEyeAngles(Angle(0, yaw, 0))
        end
    end
end)

hook.Add("StartCommand", "BookDota_EulsBlockCommands", function(ply, cmd)
    if not IsValid(ply) or not EULS_CYCLONED[ply] then return end
    cmd:ClearButtons()
    cmd:SetForwardMove(0)
    cmd:SetSideMove(0)
    cmd:SetUpMove(0)
end)

hook.Add("PlayerSwitchWeapon", "BookDota_EulsBlockWeaponSwitch", function(ply)
    if EULS_CYCLONED[ply] then return true end
end)

hook.Add("EntityTakeDamage", "BookDota_LOTBItemProtection", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    local now = CurTime()

    if EULS_CYCLONED[target] or target:GetNWBool("BookDota_EulCycloned", false)
        or (target:GetNWFloat("BookDota_BlinkInvulnerableUntil", 0) > now) then
        dmg:SetDamage(0)
        dmg:SetDamageForce(vector_origin)
        return true
    end

    local attacker = dmg:GetAttacker()
    if target:GetNWBool("BookDota_BlinkSelecting", false)
        and IsValid(attacker) and attacker:IsPlayer()
        and dmg:GetDamage() > 2 then
        CancelBlinkSelection(target)
    end

    local equipped = target.Equipped or {}
    for _, equippedClass in pairs(equipped) do
        if equippedClass == "blink_dagger" and IsValid(attacker)
            and attacker:IsPlayer() and attacker ~= target
            and dmg:GetDamage() > 2 then
            local cooldowns = GetItemCooldowns(target)
            local currentEnd = cooldowns.blink_dagger or 0
            if currentEnd < now + BLINK_DAMAGE_LOCK then
                SetItemCooldown(target, "blink_dagger", BLINK_DAMAGE_LOCK, true)
                SyncActiveEquipment(target)
            end
            break
        end
    end
end)

hook.Add("PlayerDeath", "BookDota_EulsDeathCleanup", function(ply)
    if EULS_CYCLONED[ply] then
        local state = EULS_CYCLONED[ply]
        EULS_CYCLONED[ply] = nil
        ply:SetNWBool("BookDota_EulCycloned", false)
        ply:SetNWBool("BookDota_ControlDisabled", false)
        ply:Freeze(false)
    end
    CancelBlinkSelection(ply)
end)

hook.Add("PlayerDisconnected", "BookDota_EulsDisconnectCleanup", function(ply)
    EULS_CYCLONED[ply] = nil
    CancelBlinkSelection(ply)
end)
