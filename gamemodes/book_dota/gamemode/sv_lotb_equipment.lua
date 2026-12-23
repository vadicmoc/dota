EQUIPMENT = EQUIPMENT or {}

util.AddNetworkString("Equip_ActiveAuras")
util.AddNetworkString("Equip_SyncFull")
util.AddNetworkString("Equip_RequestEquip")
util.AddNetworkString("Equip_RequestUnequip")
util.AddNetworkString("Equip_SellWeapon")
util.AddNetworkString("Equip_SellEquipment")
util.AddNetworkString("Equip_SellResult")
util.AddNetworkString("BookDota_DamageFloater")
util.AddNetworkString("BookDota_DagonBeam")
util.AddNetworkString("Equip_RequestSetActive")
util.AddNetworkString("Equip_ActivateActive")
util.AddNetworkString("Equip_RequestGold")     -- уже был
util.AddNetworkString("Equip_SyncGold")        -- ← добавить
util.AddNetworkString("Equip_CycleActive")
-- =========================================================
-- DamageCustom маркеры (числа, не строки!)
-- =========================================================
local DMG_CUSTOM_SOULBURN = BOOK_DOTA.DAMAGE_CUSTOM_FLAGS.SOULBURN
local DMG_CUSTOM_REFLECT = BOOK_DOTA.DAMAGE_CUSTOM_FLAGS.REFLECT
local DMG_CUSTOM_CLEAVE = BOOK_DOTA.DAMAGE_CUSTOM_FLAGS.CLEAVE
local DMG_CUSTOM_MAGIC_PROC = BOOK_DOTA.DAMAGE_CUSTOM_FLAGS.MAGIC_PROC

-- Black King Bar: 100% resistance to magical damage during its active window.
-- Pure damage is intentionally unaffected.
hook.Add("EntityTakeDamage", "BookDota_BlackKingBarMagicResistance", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() or not target:Alive() then return end
    if not target:GetNWBool("BookDota_BlackKingBarActive", false) then return end
    if BOOK_DOTA.GetDamageType(dmg) ~= BOOK_DOTA.DAMAGE_TYPES.MAGICAL then return end
    dmg:SetDamage(0)
    dmg:SetDamageForce(vector_origin)
    return true
end)

-- =========================================================
-- Тег на флоутер урона (CRIT! / PIERCE! / SOULBURN!)
-- =========================================================
local function SendDamageTag(target, tag)
    if not IsValid(target) then return end
    if not tag or tag == "" then return end
    net.Start("BookDota_DamageFloater")
        net.WriteEntity(target)
        net.WriteString(tag)
    net.Broadcast()
end

-- Наносит отдельную часть магического урона без повторного применения
-- атакующих бонусов, критов, проков и Cleave.
local function ApplyMagicalProcDamage(target, sourceDmg, amount, customFlag)
    if not IsValid(target) or not sourceDmg then return end

    amount = tonumber(amount) or 0
    if amount <= 0 then return end

    local procDmg = DamageInfo()
    procDmg:SetDamage(amount)
    procDmg:SetAttacker(sourceDmg:GetAttacker())
    procDmg:SetInflictor(sourceDmg:GetInflictor())
    procDmg:SetDamageType(DMG_GENERIC)
    procDmg:SetDamagePosition(sourceDmg:GetDamagePosition())

    BOOK_DOTA.SetDamageType(procDmg, BOOK_DOTA.DAMAGE_TYPES.MAGICAL)
    BOOK_DOTA.AddDamageFlag(procDmg, customFlag)

    target:TakeDamageInfo(procDmg)
end

-- Bridge to the Book addon status HUD; the base implementation is untouched.
local function SetEquipmentStatus(ply, id, name, duration, color)
    if not IsValid(ply) or not isfunction(ApplyBookEffect) then return end
    ply._BookDotaStatusTokens = ply._BookDotaStatusTokens or {}
    local token = {}
    ply._BookDotaStatusTokens[id] = token
    -- nil, 0 and negative durations represent a permanent status.
    -- The effect is removed explicitly when the corresponding state ends.
    duration = tonumber(duration) or 0
    ApplyBookEffect(ply, "dota_" .. id, name, duration,
        color or Color(100, 170, 255, 255))
    if duration > 0 then
        timer.Simple(duration + 0.2, function()
            if not IsValid(ply) or not ply._BookDotaStatusTokens
                or ply._BookDotaStatusTokens[id] ~= token then return end
            ply._BookDotaStatusTokens[id] = nil
            if isfunction(RemoveBookEffect) then RemoveBookEffect(ply, "dota_" .. id) end
        end)
    end
end

local function ClearEquipmentStatus(ply, id)
    if not IsValid(ply) then return end
    if ply._BookDotaStatusTokens then ply._BookDotaStatusTokens[id] = nil end
    if isfunction(RemoveBookEffect) then RemoveBookEffect(ply, "dota_" .. id) end
end

-- =========================================================
-- PHASED MOVEMENT
-- Several independent sources can keep a player phased at once.
-- =========================================================
local function IsPhasedCollisionUnit(ent)
    if not IsValid(ent) then return false end
    if ent:IsPlayer() or ent:IsNPC() then return true end
    if ent.IsNextBot and ent:IsNextBot() then return true end
    -- Do not affect buildings or generic team entities; only mode creeps.
    if ent.CreepClass ~= nil then return true end
    if BOOK_DOTA and BOOK_DOTA.CREEPS and BOOK_DOTA.CREEPS[ent:GetClass()] then return true end
    return false
end

local function IsPhasedTraceBlocked(ply, pos, mins, maxs)
    local tr = util.TraceHull({
        start = pos,
        endpos = pos,
        mins = mins,
        maxs = maxs,
        mask = MASK_PLAYERSOLID,
        filter = function(ent)
            if ent == ply then return false end
            if IsPhasedCollisionUnit(ent) and ent._BookDotaPhasedActive then return false end
            return true
        end
    })
    return tr.StartSolid or tr.AllSolid
end

local function FindPhasedExitPosition(ply)
    local mins, maxs = ply:GetCollisionBounds()
    local origin = ply:GetPos()
    if not IsPhasedTraceBlocked(ply, origin, mins, maxs) then return origin end

    local directions = 16
    for radius = 32, 320, 16 do
        for height = 0, 96, 24 do
            for i = 0, directions - 1 do
                local angle = math.rad((360 / directions) * i)
                local candidate = origin + Vector(math.cos(angle) * radius, math.sin(angle) * radius, height)
                if not IsPhasedTraceBlocked(ply, candidate, mins, maxs) then
                    return candidate
                end
            end
        end
    end

    for height = 120, 384, 24 do
        local candidate = origin + Vector(0, 0, height)
        if not IsPhasedTraceBlocked(ply, candidate, mins, maxs) then return candidate end
    end
    return nil
end

local function FinishPhasedMovement(ply)
    if not IsValid(ply) or not ply:Alive() then return end
    local destination = FindPhasedExitPosition(ply)
    if destination and destination:DistToSqr(ply:GetPos()) > 1 then
        ply:SetPos(destination)
    end
end

function EQUIPMENT.AddPhasedMovement(ply, source, duration)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    source = tostring(source or "unknown")
    ply._BookDotaPhasedSources = ply._BookDotaPhasedSources or {}

    local entry = { token = {} }
    local seconds = tonumber(duration)
    if seconds and seconds > 0 then entry.expires = CurTime() + seconds end
    ply._BookDotaPhasedSources[source] = entry
    ply._BookDotaPhasedActive = true
    ply:SetNWBool("BookDota_PhasedMovement", true)
    ply:SetCustomCollisionCheck(true)

    if entry.expires then
        local token = entry.token
        timer.Simple(seconds, function()
            if not IsValid(ply) or not ply._BookDotaPhasedSources then return end
            local current = ply._BookDotaPhasedSources[source]
            if current and current.token == token then
                EQUIPMENT.RemovePhasedMovement(ply, source)
            end
        end)
    end
    return true
end

function EQUIPMENT.RemovePhasedMovement(ply, source)
    if not IsValid(ply) then return false end
    local sources = ply._BookDotaPhasedSources
    if not sources then return false end
    sources[tostring(source or "unknown")] = nil
    if next(sources) ~= nil then return true end

    ply._BookDotaPhasedSources = nil
    ply._BookDotaPhasedActive = nil
    ply:SetNWBool("BookDota_PhasedMovement", false)
    ply:SetCustomCollisionCheck(true)
    timer.Simple(0, function() FinishPhasedMovement(ply) end)
    return true
end

hook.Add("ShouldCollide", "BookDota_PhasedMovement", function(ent1, ent2)
    if not IsValid(ent1) or not IsValid(ent2) then return end
    if ent1:IsPlayer() and ent1._BookDotaPhasedActive and IsPhasedCollisionUnit(ent2) then return false end
    if ent2:IsPlayer() and ent2._BookDotaPhasedActive and IsPhasedCollisionUnit(ent1) then return false end
end)
local function RestoreGhostScepter(ply)
    if not IsValid(ply) then return end
    local appearance = ply._GhostScepterOriginalAppearance
    if appearance then
        ply:SetMaterial(appearance.material or "")
        ply:SetColor(appearance.color or Color(255, 255, 255, 255))
        ply:SetRenderMode(appearance.renderMode or RENDERMODE_NORMAL)
    end
    ply._GhostScepterOriginalAppearance = nil
    ply._GhostScepterUntil = nil
    ply:SetNWBool("BookDota_GhostScepterActive", false)
    ClearEquipmentStatus(ply, "ghost_scepter")
end

local function ActivateGhostScepter(ply, duration)
    if not IsValid(ply) then return false end
    if (ply._GhostScepterUntil or 0) > CurTime() then return false end

    ply._GhostScepterOriginalAppearance = {
        material = ply:GetMaterial(),
        color = ply:GetColor(),
        renderMode = ply:GetRenderMode(),
    }
    ply._GhostScepterUntil = CurTime() + math.max(tonumber(duration) or 4, 0.1)
    ply:SetMaterial("models/shiny")
    ply:SetColor(Color(65, 255, 85, 255))
    ply:SetRenderMode(RENDERMODE_NORMAL)
    ply:SetNWBool("BookDota_GhostScepterActive", true)
    SetEquipmentStatus(ply, "ghost_scepter", "Ghost Form", duration, Color(100, 255, 130, 255))

    local expectedEnd = ply._GhostScepterUntil
    timer.Simple(math.max(tonumber(duration) or 4, 0.1) + 0.05, function()
        if IsValid(ply) and (ply._GhostScepterUntil or 0) <= CurTime()
            and ply._GhostScepterUntil == expectedEnd then
            RestoreGhostScepter(ply)
        end
    end)
    return true
end

local function ApplyEtherealSlow(target, duration)
    if not IsValid(target) or not target:IsPlayer() then return false end
    if target._EtherealSlowUntil and target._EtherealSlowUntil > CurTime() then return false end

    local oldWalk = target:GetWalkSpeed()
    local oldRun = target:GetRunSpeed()
    local token = {}
    target._EtherealSlowToken = token
    target._EtherealSlowUntil = CurTime() + duration
    target:SetWalkSpeed(oldWalk * 0.5)
    target:SetRunSpeed(oldRun * 0.5)
    SetEquipmentStatus(target, "ethereal_slow", "Ethereal Blade: Slow", duration, Color(100, 255, 130, 255))

    timer.Simple(duration + 0.05, function()
        if not IsValid(target) or target._EtherealSlowToken ~= token then return end
        target._EtherealSlowToken = nil
        target._EtherealSlowUntil = nil
        target:SetWalkSpeed(oldWalk)
        target:SetRunSpeed(oldRun)
        ClearEquipmentStatus(target, "ethereal_slow")
    end)
    return true
end

local function SpawnEtherealProjectile(owner, target, duration, launchSound, hitSound)
    if not IsValid(owner) or not IsValid(target) or not target:IsPlayer() then return false end
    local projectile = ents.Create("book_dota_ethereal_projectile")
    if not IsValid(projectile) then return false end

    projectile:SetPos(owner:WorldSpaceCenter() + owner:GetAimVector() * 18)
    projectile.EtherealOwner = owner
    projectile.EtherealTarget = target
    projectile.EtherealSpeed = 2200
    projectile.EtherealOnHit = function(proj, victim)
        if not IsValid(victim) or not victim:IsPlayer() or not victim:Alive() then return end
        if hitSound and hitSound ~= "" then
            victim:EmitSound(hitSound, 75, 100)
        end
        if not IsValid(owner) or not owner:Alive() then return end
        if not ActivateGhostScepter(victim, duration) then return end

        if victim ~= owner and victim:Team() ~= owner:Team() then
            local damage = DamageInfo()
            damage:SetDamage(50)
            damage:SetDamageType(DMG_GENERIC)
            damage:SetAttacker(owner)
            damage:SetInflictor(proj)
            damage:SetDamagePosition(victim:WorldSpaceCenter())
            BOOK_DOTA.SetDamageType(damage, BOOK_DOTA.DAMAGE_TYPES.MAGICAL)
            victim:TakeDamageInfo(damage)
            if IsValid(victim) then ApplyEtherealSlow(victim, duration) end
        end
    end
    projectile:Spawn()
    projectile:Activate()
    if launchSound and launchSound ~= "" then
        owner:EmitSound(launchSound, 75, 100)
    end
    return true
end

local function EnsureData(ply)
    if not ply.EquipInventory then ply.EquipInventory = {} end
    if not ply.Equipped then ply.Equipped = {} end
    if not ply.EquipActiveSlot then ply.EquipActiveSlot = nil end
    if not ply.EquipActiveCdEnd then ply.EquipActiveCdEnd = 0 end
    if not ply.EquipBuffs then
        ply.EquipBuffs = { health = 0, armor = 0, speed = 0, damage = 0, mana = 0 }
    end
    if not ply.EquipBaseStats then
        ply.EquipBaseStats = { walk = 200, run = 400 }
    end
    if not ply.EquipSlotApplied then ply.EquipSlotApplied = {} end
    if not ply.EquipSnapshot then ply.EquipSnapshot = {} end
end
-- =========================================================
-- ЦЕНА SWEP'а (по той же логике, что в магазине)
-- =========================================================
local function GetWeaponSellPrice(classname)
    if not classname or classname == "" then return 0 end
    if not BOOK_DOTA or not BOOK_DOTA.GetWeaponPrice then return 0 end

    local basePrice = BOOK_DOTA:GetWeaponPrice(classname)
    if not basePrice or basePrice <= 0 then return 0 end

    local sellPct = (EQUIPMENT.SELL_PERCENT or 0.60)
    local sellPrice = math.floor(basePrice * sellPct)
    return math.max(sellPrice, 1)
end

-- =========================================================
-- ЦЕНА экипировки
-- =========================================================
local function GetEquipmentSellPrice(classname)
    if not classname or classname == "" then return 0 end
    local basePrice = EQUIPMENT.ShopPrices and EQUIPMENT.ShopPrices[classname]
    if not basePrice or basePrice <= 0 then return 0 end

    local sellPct = (EQUIPMENT.SELL_PERCENT or 0.60)
    local sellPrice = math.floor(basePrice * sellPct)
    return math.max(sellPrice, 1)
end
local function ResolveSlot(ply, slotDef)
    if not slotDef then return nil end
    if EQUIPMENT.Slots[slotDef] then return slotDef end
    if slotDef == "ring" then
        if not ply.Equipped.ring1 then return "ring1" end
        if not ply.Equipped.ring2 then return "ring2" end
        return "ring1"
    end
    return nil
end
-- =========================================================
-- ДРОП НЕЙТРАЛЬНОЙ ЭКИПИРОВКИ С КРИПОВ
-- =========================================================
local NEUTRAL_DROP_CHANCE = 0.10   -- 10% базовый шанс
local NEUTRAL_DROP_RADIUS = 48     -- радиус разброса от трупа

-- Пул нейтральных предметов — собирается автоматически из определений
local function BuildNeutralPool()
    local pool = {}
    for classname, def in pairs(EQUIPMENT.Definitions) do
        if def.neutral then
            pool[#pool + 1] = classname
        end
    end
    return pool
end

local NEUTRAL_POOL = BuildNeutralPool()

-- Пул можно расширять/пересобирать при необходимости
function EQUIPMENT.RebuildNeutralPool()
    NEUTRAL_POOL = BuildNeutralPool()
    return #NEUTRAL_POOL
end

-- Спавн предмета рядом с точкой
local function SpawnNeutralDrop(classname, pos)
    if not classname or classname == "" then return end
    if not EQUIPMENT.Definitions[classname] then return end

    local ent = ents.Create("ent_equipment_item")
    if not IsValid(ent) then return end

    local offset = Vector(
        math.Rand(-NEUTRAL_DROP_RADIUS, NEUTRAL_DROP_RADIUS),
        math.Rand(-NEUTRAL_DROP_RADIUS, NEUTRAL_DROP_RADIUS),
        16
    )
    ent:SetPos(pos + offset)
    ent:SetAngles(Angle(0, math.random(0, 360), 0))
    ent:SetEquipClass(classname)
    ent:Spawn()
    ent:Activate()
    ent:UpdateFromDefinition()

    -- Небольшой эффект при дропе (видно всем рядом)
    local eff = EffectData()
    eff:SetOrigin(ent:GetPos())
    eff:SetScale(1.5)
    util.Effect("cball_explode", eff, true, true)

    return ent
end

-- Попытка дропа (вызывается из хука смерти крипа)
function EQUIPMENT.TryCreepDrop(creep, killer)
     if not IsValid(creep) then return end
    if #NEUTRAL_POOL == 0 then return end

    -- Шанс по типу крипа
    local chance = NEUTRAL_DROP_CHANCE
    local creepClass = creep.CreepClass
    if creepClass and BOOK_DOTA.CREEPS and BOOK_DOTA.CREEPS[creepClass] then
        local cfg = BOOK_DOTA.CREEPS[creepClass]
        if cfg.neutralDropChance then
            chance = cfg.neutralDropChance
        end
    end

    if math.Rand(0, 1) >= chance then return end

    -- Случайный предмет из пула
    local classname = NEUTRAL_POOL[math.random(#NEUTRAL_POOL)]
    local pos = creep:WorldSpaceCenter()
    if not pos then pos = creep:GetPos() end

    SpawnNeutralDrop(classname, pos)

    -- Лог и уведомление
    local def = EQUIPMENT.Definitions[classname]
    local itemName = def and def.name or classname
 --   print(string.format("[Dota] Neutral drop: %s from %s", itemName, creep:GetClass()))

    -- Уведомление убийце (если это игрок)
    if IsValid(killer) and killer:IsPlayer() then
        killer:ChatPrint("Neutral item dropped: " .. itemName)
        killer:EmitSound("dota/ui_gift_item_received.ogg", 100, 100)
    end
end
-- =========================================================
-- Временные баффы от активных предметов
-- =========================================================
local function EnsureTimedBuffs(ply)
    if not ply._EquipTimedBuffs then ply._EquipTimedBuffs = {} end
end

-- =========================================================
-- DEBUFF SYSTEM
-- Strong: cannot be dispelled and ignores BKB.
-- Normal: dispellable and blocked by active BKB.
-- =========================================================
local function IsNormalDebuffBlocked(ply)
    return IsValid(ply) and ply:IsPlayer()
        and ply:GetNWBool("BookDota_BlackKingBarActive", false)
end

local function RegisterNormalDebuff(ply, id, removeFn)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    ply._BookDotaNormalDebuffs = ply._BookDotaNormalDebuffs or {}
    ply._BookDotaNormalDebuffs[id] = removeFn
end

local function UnregisterNormalDebuff(ply, id)
    if not IsValid(ply) or not ply._BookDotaNormalDebuffs then return end
    ply._BookDotaNormalDebuffs[id] = nil
end

local function DispelNormalDebuffs(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    local debuffs = ply._BookDotaNormalDebuffs
    if debuffs then
        local callbacks = {}
        for id, removeFn in pairs(debuffs) do
            callbacks[#callbacks + 1] = { id = id, fn = removeFn }
        end
        for _, entry in ipairs(callbacks) do
            if debuffs[entry.id] == entry.fn then
                debuffs[entry.id] = nil
                if isfunction(entry.fn) then entry.fn() end
            end
        end
    end

    -- Root uses the shared stun controller, but is a normal debuff.
    if ply._StunEnd and not ply._StunStrong then
        ply._StunEnd = nil
        timer.Remove("Equip_Stun_" .. ply:SteamID64())
        ply:SetNWBool("BookDota_Stunned", false)
        ClearEquipmentStatus(ply, "root")
        local controlled = ply:GetNWBool("BookDota_ControlDisabled", false)
            or ply:GetNWBool("BookDota_Frozen", false)
            or ply:GetNWBool("BookDota_EulCycloned", false)
        if not controlled then ply:Freeze(false) end
    end
end

EQUIPMENT.DispelNormalDebuffs = DispelNormalDebuffs

-- Public API for future equipment and status effects.
EQUIPMENT.DEBUFF_TYPES = EQUIPMENT.DEBUFF_TYPES or {
    NORMAL = "normal",
    STRONG = "strong",
}
EQUIPMENT.IsNormalDebuffBlocked = IsNormalDebuffBlocked

-- =========================================================
-- STUN: strong Bash or normal Root.
-- =========================================================
local function StunPlayer(ply, duration, stunSound, isStrong)
    if not IsValid(ply) or not ply:Alive() then return end
    if ply:HasGodMode() then return end
    isStrong = isStrong == true
    if not isStrong and IsNormalDebuffBlocked(ply) then return end

    duration = duration or 1.2
    local now = CurTime()
    if ply._StunEnd and ply._StunEnd > now then
        ply._StunEnd = math.max(ply._StunEnd, now + duration)
    else
        ply._StunEnd = now + duration
    end
    if isStrong then ply._StunStrong = true end
    if not ply._StunStrong then
        RegisterNormalDebuff(ply, "root", function()
            if not IsValid(ply) or ply._StunStrong then return end
            ply._StunEnd = nil
            timer.Remove("Equip_Stun_" .. ply:SteamID64())
            ply:SetNWBool("BookDota_Stunned", false)
            ClearEquipmentStatus(ply, "root")
            local controlled = ply:GetNWBool("BookDota_ControlDisabled", false)
                or ply:GetNWBool("BookDota_Frozen", false)
                or ply:GetNWBool("BookDota_EulCycloned", false)
            if not controlled then ply:Freeze(false) end
        end)
    else
        UnregisterNormalDebuff(ply, "root")
    end

    ply:Freeze(true)
    ply:SetNWBool("BookDota_Stunned", true)
    SetEquipmentStatus(ply, "root", isStrong and "Bash" or "Root", duration, Color(190, 90, 90, 255))
    ply:EmitSound(stunSound or "dota/Items_skull_basher.ogg", 100, 100)

    local eff = EffectData()
    eff:SetOrigin(ply:WorldSpaceCenter())
    eff:SetScale(2)
    util.Effect("cball_explode", eff, true, true)

    local sid = ply:SteamID64()
    local timerName = "Equip_Stun_" .. sid
    timer.Remove(timerName)
    timer.Create(timerName, 0.1, 0, function()
        if not IsValid(ply) then timer.Remove(timerName) return end
        if not ply._StunEnd or CurTime() >= ply._StunEnd then
            ply._StunEnd = nil
            ply._StunStrong = nil
            UnregisterNormalDebuff(ply, "root")
            ply:SetNWBool("BookDota_Stunned", false)
            local controlled = ply:GetNWBool("BookDota_ControlDisabled", false)
                or ply:GetNWBool("BookDota_Frozen", false)
                or ply:GetNWBool("BookDota_EulCycloned", false)
            if not controlled then ply:Freeze(false) end
            timer.Remove(timerName)
        end
    end)
end

-- =========================================================
-- HOMING ROOT PROJECTILES: Rod of Atos / Gleipnir
-- Root is applied only when the projectile reaches its target.
-- =========================================================
local function SpawnRootProjectile(owner, target, duration, rootSound)
    if not IsValid(owner) or not IsValid(target) or not target:IsPlayer() then return false end

    local projectile = ents.Create("book_dota_root_projectile")
    if not IsValid(projectile) then return false end

    projectile:SetPos(owner:WorldSpaceCenter() + owner:GetAimVector() * 18)
    projectile.RootOwner = owner
    projectile.RootTarget = target
    projectile.RootSpeed = 2200
    projectile.RootOnHit = function(proj, victim)
        if not IsValid(owner) or not owner:Alive() then return end
        if not IsValid(victim) or not victim:IsPlayer() or not victim:Alive() then return end
        if victim == owner or victim:Team() == owner:Team() then return end

        -- BKB and Eul are checked at impact, not at cast time.
        -- This gives the target the projectile's travel time to react.
        if IsNormalDebuffBlocked(victim)
            or victim:GetNWBool("BookDota_EulCycloned", false) then
            return
        end

        -- Linken Sphere also blocks the spell on impact.
        if TryLinkenBlock(victim, owner) then return end

        StunPlayer(victim, duration, rootSound or "dota/Items_rod_of_atos.ogg", false)
    end

    projectile:Spawn()
    projectile:Activate()
    return true
end

-- =========================================================
-- SHADOW BLADE: снять невидимость
-- =========================================================
local function BreakShadowBlade(ply, reason)
    if not IsValid(ply) then return end
    if not ply._ShadowBladeUntil then return end

    ply._ShadowBladeUntil = nil
    ply._ShadowBladeBonus = nil
    ply._ShadowBladeBroken = true
    ply:SetRenderMode(RENDERMODE_NORMAL)
    ply:SetColor(Color(255, 255, 255, 255))
    ply:SetNWBool("BookDota_ShadowBlade", false)
    ClearEquipmentStatus(ply, "shadow_blade")

    local timerName = "Equip_ShadowBlade_" .. ply:SteamID64()
    timer.Remove(timerName)

    if reason then
     --   ply:ChatPrint("[Shadow Blade] Invisibility broken: " .. reason)
    end
end
local function GetTimedArmorBonus(ply)
    if not ply._EquipTimedBuffs then return 0 end
    local total = 0
    for _, b in pairs(ply._EquipTimedBuffs) do
        if CurTime() < b.expireAt then
            total = total + (b.armor or 0)
        end
    end
    return total
end

local function GrantTimedArmor(ply, amount, duration, sourceName)
    if not IsValid(ply) or not ply:Alive() then return end
    EnsureTimedBuffs(ply)

    local id = "armor_" .. tostring(sourceName or "generic")
    ply._EquipTimedBuffs[id] = {
        armor    = amount or 0,
        expireAt = CurTime() + (duration or 8),
    }

    local cur = ply:Armor()
    local add = GetTimedArmorBonus(ply)
    ply:SetArmor(math.min(cur + amount, ply:GetMaxArmor() + add + amount))
end

timer.Create("Equip_TimedBuffsTick", 1, 0, function()
    local now = CurTime()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        if not ply._EquipTimedBuffs then continue end

        for id, b in pairs(ply._EquipTimedBuffs) do
            if now >= b.expireAt then
                local cur = ply:Armor()
                ply:SetArmor(math.max(0, cur - (b.armor or 0)))
                ply._EquipTimedBuffs[id] = nil
            end
        end
    end
end)

-- =========================================================
-- Базовые статы роли
-- =========================================================
local function GetRoleBase(ply)
    local base = { health = 100, armor = 0, maxArmor = 0, manaAmmo = 0 }
    local S = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players
    if S and ply and ply.SteamID64 then
        local data = S[ply:SteamID64()]
        if data and data.role and BOOK_DOTA.GetRoleStats then
            local s = BOOK_DOTA.GetRoleStats(data.role)
            if s then
                base.health   = s.health   or 100
                base.armor    = s.armor    or 0
                base.maxArmor = s.maxArmor or 0
                base.manaAmmo = s.manaAmmo or 0
            end
        end
    end
    return base
end

local function ApplyBuffs(ply)
    EnsureData(ply)
    local newBuffs = EQUIPMENT.ComputeBuffs(ply.Equipped)

    -- =========================================================
    -- Бонусы уровня: сливаем в тот же столбец, что и предметы.
    -- Работает как «виртуальный предмет» — уровень добавляет
    -- health / armor / damage / mana к тем же полям.
    -- =========================================================
    if BOOK_DOTA.Levels and BOOK_DOTA.Levels.GetBuffsForPlayer then
        local lvlBuffs = BOOK_DOTA.Levels.GetBuffsForPlayer(ply)
        newBuffs.health = (newBuffs.health or 0) + (lvlBuffs.health or 0)
        newBuffs.armor  = (newBuffs.armor  or 0) + (lvlBuffs.armor  or 0)
        newBuffs.damage = (newBuffs.damage or 0) + (lvlBuffs.damage or 0)
        newBuffs.mana   = (newBuffs.mana   or 0) + (lvlBuffs.mana   or 0)
    end

    -- Самоцветы добавляются к уже рассчитанным бонусам экипировки и уровня.
    -- Это сохраняет совместимость с существующей системой характеристик.
    if LOTB_GEMS and LOTB_GEMS.GetBonusesForPlayer then
        local gemBuffs = LOTB_GEMS.GetBonusesForPlayer(ply)
        newBuffs.health = (newBuffs.health or 0) + (gemBuffs.health or 0)
        newBuffs.armor  = (newBuffs.armor or 0) + (gemBuffs.armor or 0)
        newBuffs.damage = (newBuffs.damage or 0) + (gemBuffs.damage or 0)
        newBuffs.speed  = (newBuffs.speed or 0) + (gemBuffs.speed or 0)
        newBuffs.mana   = (newBuffs.mana or 0) + (gemBuffs.mana or 0)
        -- Evasion from amethysts is kept separate and stacks multiplicatively
        -- with the player's existing equipment evasion.
        newBuffs.gemEvasion = gemBuffs.gemEvasion or 0
        newBuffs.gemArmorRegen = gemBuffs.gemArmorRegen or 0
        newBuffs.gemHealthRegen = gemBuffs.gemHealthRegen or 0
        newBuffs.gemManaRegen = gemBuffs.gemManaRegen or 0
        newBuffs.gemLifesteal = gemBuffs.gemLifesteal or 0
        newBuffs.gemSpellLifesteal = gemBuffs.gemSpellLifesteal or 0
    end

    ply.EquipBuffs = newBuffs

    local base = GetRoleBase(ply)

    -- =========================================================
    -- HP / Armor: применяем, СОХРАНЯЯ разницу к текущим значениям.
    -- Прибавка к максимуму должна также прибавляться к текущему,
    -- иначе левелап "не даёт" HP/броню.
    -- =========================================================
    local oldMaxHp = ply:GetMaxHealth()
    local newMaxHp = math.max(1, (base.health or 100) + (newBuffs.health or 0))

    if newMaxHp ~= oldMaxHp then
        local deltaHp = newMaxHp - oldMaxHp

        ply:SetMaxHealth(newMaxHp)

        if deltaHp > 0 then
            -- Максимум вырос — прибавляем ту же дельту к текущему HP
            local newHp = math.min(ply:Health() + deltaHp, newMaxHp)
            ply:SetHealth(math.max(newHp, 1))
        else
            -- Максимум упал (снял предмет / понизил уровень) — только капаем
            if ply:Health() > newMaxHp then
                ply:SetHealth(newMaxHp)
            end
        end
    end

    -- Armor — аналогично
    local oldMaxArmor = ply:GetMaxArmor()
    local newMaxArmor = (base.maxArmor or 0) + (newBuffs.armor or 0)
    if newMaxArmor > 0 then
        if newMaxArmor ~= oldMaxArmor then
            local deltaArmor = newMaxArmor - oldMaxArmor

            ply:SetMaxArmor(newMaxArmor)

            if deltaArmor > 0 then
                local newArmor = math.min(ply:Armor() + deltaArmor, newMaxArmor)
                ply:SetArmor(math.max(newArmor, 0))
            else
                if ply:Armor() > newMaxArmor then
                    ply:SetArmor(newMaxArmor)
                end
            end
        end
    end
 





    -- =========================================================
    -- СКОРОСТЬ: управляется ТОЛЬКО тикером Equip_DynamicSpeed.
    -- Здесь мы не трогаем SetWalkSpeed/SetRunSpeed вообще.
    -- Сбрасываем ожидание/внешний буфер, чтобы тикер не принял
    -- разницу, вызванную сменой экипировки, за "внешнее вмешательство".
    -- =========================================================
    ply._SpeedExpected = { walk = 0, run = 0 }
    ply._SpeedExternal = { walk = 0, run = 0 }
    ply._BookExternalSpeedSources = {}
    ply._BookExternalSpeedMultipliers = {}

    -- Кешируем базовые значения для возможных внешних проверок
    local roleSpeed = 1.0
    local S = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players
    if S and ply and ply.SteamID64 then
        local d = S[ply:SteamID64()]
        if d and d.role and BOOK_DOTA.GetRoleStats then
            local rs = BOOK_DOTA.GetRoleStats(d.role)
            roleSpeed = (rs and rs.speed) or 1.0
        end
    end
    local roleMoveSpeed = 400 * roleSpeed
    ply.EquipBaseStats.walk = roleMoveSpeed
    ply.EquipBaseStats.run  = roleMoveSpeed

    -- =========================================================
    -- Mana: не даём абузить переодеванием
    -- =========================================================
    local baseMana   = base.manaAmmo or 0
    local equipBonus = newBuffs.mana or 0
    local newMaxMana = baseMana + equipBonus

    if not ply.EquipManaBonusApplied then
        ply.EquipManaBonusApplied = 0
    end

    local currentMana = ply:GetAmmoCount("book_mana")

    if equipBonus > ply.EquipManaBonusApplied then
        currentMana = currentMana + (equipBonus - ply.EquipManaBonusApplied)
        ply.EquipManaBonusApplied = equipBonus
    end

    if currentMana > newMaxMana then
        currentMana = newMaxMana
    end
    if currentMana < 0 then currentMana = 0 end

    ply:SetAmmo(currentMana, "book_mana")

    -- =========================================================
    -- Публикуем максимум маны на клиент через NWInt,
    -- чтобы HUD-бар маны показывал точное значение.
    -- newMaxMana включает роль + экипировку + уровень.
    -- =========================================================
    ply:SetNWInt("BookDota_MaxMana", math.max(0, math.floor(newMaxMana)))
    if EQUIPMENT.RecomputeSpeed then
        EQUIPMENT.RecomputeSpeed(ply)
    end

end
EQUIPMENT.ApplyBuffs = ApplyBuffs 
local function SyncPlayer(ply)
    EnsureData(ply)

    -- Если активный слот больше не Blink Dagger, отменяем режим выбора точки.
    local selectedClass = ply.EquipActiveSlot and ply.Equipped[ply.EquipActiveSlot]
    local selectedDef = selectedClass and EQUIPMENT.Definitions[selectedClass]
    if ply:GetNWBool("BookDota_BlinkSelecting", false)
        and not (selectedDef and selectedDef.active and selectedDef.active.blink_dagger) then
        ply:SetNWBool("BookDota_BlinkSelecting", false)
        ply:SetNWInt("BookDota_BlinkRange", 0)
    end

    -- подтягиваем актуальное золото из BOOK_DOTA.State
    local S = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players
    local gold = 0
    if S and ply.SteamID64 then
        local data = S[ply:SteamID64()]
        if data then gold = data.gold or 0 end
    end

    net.Start("Equip_SyncFull")
    net.WriteTable({
        inventory   = ply.EquipInventory,
        equipped    = ply.Equipped,
        buffs       = ply.EquipBuffs,
        activeSlot  = ply.EquipActiveSlot or "",
        activeCdEnd = ply._BookDotaWTF and 0 or (ply.EquipActiveCdEnd or 0),
        gold        = gold,
    })
    net.Send(ply)
end
util.AddNetworkString("Equip_RequestGold")

net.Receive("Equip_RequestGold", function(_, ply)
    if not IsValid(ply) then return end
    local S = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players
    local gold = 0
    if S and ply.SteamID64 then
        local data = S[ply:SteamID64()]
        if data then gold = data.gold or 0 end
    end

    net.Start("Equip_SyncGold")
        net.WriteUInt(math.min(gold, 65535), 16)
    net.Send(ply)
end)
-- =========================================================
-- API
-- =========================================================
function EQUIPMENT.GiveItem(ply, classname)
    if not IsValid(ply) then return false end
    if not EQUIPMENT.Definitions[classname] then return false end
    EnsureData(ply)
    table.insert(ply.EquipInventory, classname)
    SyncPlayer(ply)
    return true
end

function EQUIPMENT.Equip(ply, classname)
    if not IsValid(ply) then return false end
    EnsureData(ply)
    local def = EQUIPMENT.Definitions[classname]
    if not def then return false end

    local idx
    for i, c in ipairs(ply.EquipInventory) do
        if c == classname then idx = i; break end
    end
    if not idx then return false end

    local slot = ResolveSlot(ply, def.slot)
    if not slot then return false end

    if ply.Equipped[slot] then
        table.insert(ply.EquipInventory, ply.Equipped[slot])
    end

    ply.Equipped[slot] = classname
    table.remove(ply.EquipInventory, idx)

    ApplyBuffs(ply)

    if not ply.EquipSlotApplied[slot] then
        ply.EquipSlotApplied[slot] = true
        if def.buffs and def.buffs.health and def.buffs.health > 0 and ply:Alive() then
            ply:SetHealth(math.min(ply:Health() + def.buffs.health, ply:GetMaxHealth()))
        end
        if def.buffs and def.buffs.armor and def.buffs.armor > 0 then
            ply:SetArmor(math.min(ply:Armor() + def.buffs.armor, ply:GetMaxArmor()))
        end
    end

    SyncPlayer(ply)
    return true
end

function EQUIPMENT.Unequip(ply, slot)
    if not IsValid(ply) then return false end
    EnsureData(ply)
    local classname = ply.Equipped[slot]
    if not classname then return false end

    table.insert(ply.EquipInventory, classname)
    ply.Equipped[slot] = nil
    if ply.EquipActiveSlot == slot then
        ply.EquipActiveSlot = nil
    end

    ApplyBuffs(ply)
    SyncPlayer(ply)
    return true
end

function EQUIPMENT.RestoreEquipmentOnSpawn(ply)
    if not IsValid(ply) then return end
    EnsureData(ply)

    if not ply.EquipSnapshot or not next(ply.EquipSnapshot) then return end

    for slot, classname in pairs(ply.EquipSnapshot) do
        local idx
        for i, c in ipairs(ply.EquipInventory) do
            if c == classname then idx = i; break end
        end
        if idx then
            table.remove(ply.EquipInventory, idx)
            ply.Equipped[slot] = classname
        end
    end

    ply.EquipSnapshot = {}

    ply.EquipSlotApplied = {}
    ply.EquipBuffs = { health = 0, armor = 0, speed = 0, damage = 0, mana = 0 }
    ApplyBuffs(ply)

    for slot, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.buffs then
            ply.EquipSlotApplied[slot] = true
            if def.buffs.health and def.buffs.health > 0 and ply:Alive() then
                ply:SetHealth(math.min(ply:Health() + def.buffs.health, ply:GetMaxHealth()))
            end
            if def.buffs.armor and def.buffs.armor > 0 then
                ply:SetArmor(math.min(ply:Armor() + def.buffs.armor, ply:GetMaxArmor()))
            end
        end
    end

    SyncPlayer(ply)
end

function EQUIPMENT.ReapplyAfterRoleSpawn(ply)
    if not IsValid(ply) then return end
    EnsureData(ply)

    -- Базовую скорость берём из роли (внутри ApplyBuffs),
    -- тут ничего из GetWalkSpeed/GetRunSpeed не пишем.
    EQUIPMENT.RestoreEquipmentOnSpawn(ply)

    ply.EquipSlotApplied = {}
    ply.EquipBuffs = { health = 0, armor = 0, speed = 0, damage = 0, mana = 0 }
    ApplyBuffs(ply)

    for slot, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.buffs then
            ply.EquipSlotApplied[slot] = true
            if def.buffs.health and def.buffs.health > 0 and ply:Alive() then
                ply:SetHealth(math.min(ply:Health() + def.buffs.health, ply:GetMaxHealth()))
            end
            if def.buffs.armor and def.buffs.armor > 0 then
                ply:SetArmor(math.min(ply:Armor() + def.buffs.armor, ply:GetMaxArmor()))
            end
        end
    end

    SyncPlayer(ply)
end

util.AddNetworkString("Equip_RequestSetActive")
util.AddNetworkString("Equip_ActivateActive")

-- Установить активный слот
net.Receive("Equip_RequestSetActive", function(_, ply)
    if not IsValid(ply) then return end
    local slot = net.ReadString()
    if not slot or slot == "" then
        ply.EquipActiveSlot = nil
        SyncPlayer(ply)
        return
    end
    local classname = ply.Equipped and ply.Equipped[slot]
    if not classname then return end
    local def = EQUIPMENT.Definitions[classname]
    if not def or not def.active then return end
    ply.EquipActiveSlot = slot
    SyncPlayer(ply)
end)

-- =========================================================
-- ПЕРЕКЛЮЧЕНИЕ АКТИВНОГО ПРЕДМЕТА
--   Порядок слотов фиксированный (weapon → offhand → boots → ...),
--   чтобы prev / next вели себя предсказуемо, а не как table.pairs.
-- =========================================================
local SLOT_NAV_ORDER = {
    weapon    = 1,
    offhand   = 2,
    boots     = 3,
    helmet    = 4,
    chest     = 5,
    amulet    = 6,
    gloves    = 7,
    accessory = 8,
    ring1     = 9,
    ring2     = 10,
}

net.Receive("Equip_CycleActive", function(_, ply)
    if not IsValid(ply) then return end
    if not ply:Alive() then return end
    if (ply.IsFrozen and ply:IsFrozen())
        or ply:GetMoveType() == MOVETYPE_NONE
        or ply:GetNWBool("BookDota_Stunned", false)
        or ply:GetNWBool("BookDota_ControlDisabled", false)
        or ply:GetNWBool("BookDota_Frozen", false)
        or ply:GetNWBool("BookDota_EulCycloned", false) then return end
    EnsureData(ply)

    local dir = net.ReadInt(8)
    if dir ~= 1 and dir ~= -1 then return end

    -- Серверный rate-limit: та же задержка, что на клиенте.
    -- Покрывает случай, когда клиентский дебаунс не сработал
    -- (например, у сетевого клиента дважды пришёл PlayerButtonDown).
    local now = CurTime()
    if now < (ply._nextActiveCycle or 0) then return end
    ply._nextActiveCycle = now + 0.15

    -- Собираем слоты, где реально есть активный предмет
    local activeSlots = {}
    for slot, classname in pairs(ply.Equipped or {}) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.active then
            activeSlots[#activeSlots + 1] = slot
        end
    end

    if #activeSlots == 0 then
        ply:ChatPrint("No active items equipped.")
        return
    end

    table.sort(activeSlots, function(a, b)
        local oa = SLOT_NAV_ORDER[a] or 99
        local ob = SLOT_NAV_ORDER[b] or 99
        if oa ~= ob then return oa < ob end
        return a < b
    end)

    -- Позиция текущего активного предмета
    local currentPos = 0
    for i, slot in ipairs(activeSlots) do
        if slot == ply.EquipActiveSlot then
            currentPos = i
            break
        end
    end

    -- Циклим (по кругу), учитывая случай «ещё ничего не выбрано»
    local newPos
    if currentPos == 0 then
        newPos = 1
    else
        newPos = currentPos + dir
        if newPos > #activeSlots then newPos = 1 end
        if newPos < 1             then newPos = #activeSlots end
    end

    -- Если предмет не сменился (один активный) — тихо выходим,
    -- чтобы не спамить SyncFull
    if #activeSlots == 1 and ply.EquipActiveSlot == activeSlots[1] then
        return
    end

    ply.EquipActiveSlot = activeSlots[newPos]
    SyncPlayer(ply)

    local classname = ply.Equipped[ply.EquipActiveSlot]
    local def = classname and EQUIPMENT.Definitions[classname]
    if def then
    --    ply:ChatPrint("[Equip] Active: " .. (def.name or classname))
    end
end)

-- =========================================================
-- ТОЛЧОК (для игрока — пошаговое движение через SetPos)
-- =========================================================
local function PushEntity(ent, dir, speed, upSpeed)
    if not IsValid(ent) then return end
    if ent:IsPlayer() and not ent:Alive() then return end

    speed   = speed   or 300
    upSpeed = upSpeed or 250

    if not ent:IsPlayer() then
        ent:SetVelocity(dir * speed + Vector(0, 0, upSpeed))
        return
    end

    local endTime = CurTime() + 0.2
    -- 0.015 ≈ средний FrameTime на 66 tick. speed в юнитах/сек.
    local horizontalStep = speed   * 0.015
    local verticalStep   = upSpeed * 0.015
    local ply = ent

    local timerName = "Equip_PushMove_" .. ply:SteamID64()
    timer.Remove(timerName)

    timer.Create(timerName, 0, 0, function()
        if not IsValid(ply) or not ply:Alive() then
            timer.Remove(timerName)
            return
        end
        if CurTime() > endTime then
            timer.Remove(timerName)
            return
        end

        local cur = ply:GetPos()
        local moveTo = cur + dir * horizontalStep + Vector(0, 0, verticalStep)

        local tr = util.TraceHull({
            start  = cur,
            endpos = moveTo,
            mins   = Vector(-16, -16, 0),
            maxs   = Vector(16, 16, 72),
            filter = ply,
        })

        if tr.Hit then
            ply:SetPos(tr.HitPos)
            timer.Remove(timerName)
            return
        end

        ply:SetPos(moveTo)
    end)
end

-- =========================================================
-- Правильная нормализация aim (горизонталь)
-- =========================================================
local function NormalizeAim(aim, ply)
    -- aim уже должен быть нормализованным (или близко к этому)
    local flat = Vector(aim.x, aim.y, 0)

    -- Если игрок смотрит строго вверх/вниз, горизонтальная проекция ~0
    if flat:LengthSqr() < 1e-4 then
        -- берём yaw игрока (или из самого aim)
        local yaw
        if IsValid(ply) then
            yaw = ply:EyeAngles().y
        else
            yaw = aim:Angle().y
        end
        flat = Angle(0, yaw, 0):Forward()
        flat.z = 0
    end

    flat:Normalize()
    return flat
end

-- =========================================================
-- Black King Bar protects its owner from hostile targeted equipment actives.
local function IsBlackKingBarActive(target)
    return IsValid(target) and target:IsPlayer()
        and target:GetNWBool("BookDota_BlackKingBarActive", false)
end

local function RejectBlackKingBarTarget(caster, target)
    if not IsBlackKingBarActive(target) then return false end
    if IsValid(caster) then
        caster:ChatPrint("That target is protected by Black King Bar.")
        caster:EmitSound("dota/Ui_deny_mana.ogg", 75, 100)
    end
    return true
end

-- Применить эффект активного предмета
--   aimOverride — вектор направления взгляда с клиента
-- =========================================================
local function ApplyActiveEffect(ply, def, aimOverride)
    local A = def.active
    if not A then return false end

    local myTeam = ply:Team()
    local center = ply:GetPos()
	    -- =========================================================
    -- SABATONS OF MORDIGGIAN: UNHOLY RAGE TOGGLE
    -- =========================================================
    if A.sabatons_toggle then
        local sab = def.sabatons
        if not sab then return false end

        -- Нельзя включить при критически низком HP
        if not ply._SabatonsActive
            and ply:Health() <= (sab.hp_min or 10) then

            ply:ChatPrint("Not enough health to activate Unholy Rage!")
            return false
        end

        -- Переключаем состояние
        ply._SabatonsActive = not ply._SabatonsActive

        ply:SetNWBool(
            "BookDota_SabatonsActive",
            ply._SabatonsActive
        )

        if ply._SabatonsActive then
            ply._SabatonsLastDrain = CurTime()
            EQUIPMENT.AddPhasedMovement(ply, "sabatons_of_mordiggian")
            SetEquipmentStatus(ply, "sabatons", "Sabatons: Unholy Rage", nil, Color(210, 70, 70, 255))
            ply:EmitSound("dota/Items_armlet_activate.ogg", 100, 100)
        else
            ply._SabatonsLastDrain = 0
            EQUIPMENT.RemovePhasedMovement(ply, "sabatons_of_mordiggian")
            ClearEquipmentStatus(ply, "sabatons")
            ply:EmitSound("dota/Items_armlet_deactivate.ogg", 100, 100)
        end

        return true
    end
   if A.multiplier and A.duration and A.duration > 0 then
        if A.spell_lifesteal_active then
            ply._BloodstoneActiveUntil = CurTime() + A.duration
            ply._BloodstoneMultiplier  = A.multiplier or 4
            SetEquipmentStatus(ply, "bloodstone", "Bloodstone: Spell Lifesteal", A.duration, Color(130, 90, 220, 255))
        else
            -- Satanic activation applies a basic dispel.
            DispelNormalDebuffs(ply)
            ply._SatanicActiveUntil = CurTime() + A.duration
            ply._SatanicMultiplier  = A.multiplier or 4
            SetEquipmentStatus(ply, "satanic", "Satanic: Lifesteal", A.duration, Color(210, 65, 65, 255))
        end

        if A.sound then
            ply:EmitSound(A.sound, 100, 100)
        end

        return true
    end
    -- =========================================================
    -- ESSENCE RING
    -- =========================================================
    if A.bonus_hp and A.duration then
        if A.heal and A.heal > 0 then
            local maxHp = math.max(ply:GetMaxHealth(), 1)
            ply:SetHealth(math.min(ply:Health() + A.heal, maxHp))
        end

        local bonusHp = A.bonus_hp or 0
        local oldMax  = ply:GetMaxHealth()
        local newMax  = oldMax + bonusHp
        ply:SetMaxHealth(newMax)
        ply:SetHealth(math.min(ply:Health() + bonusHp, newMax))

        SetEquipmentStatus(ply, "essence_ring", "Essence Ring: Vitality", A.duration, Color(110, 220, 170, 255))
        local timerName = "Equip_EssenceRing_" .. ply:SteamID64()
        timer.Remove(timerName)
        timer.Create(timerName, A.duration, 1, function()
            if not IsValid(ply) then timer.Remove(timerName); return end
            local base  = GetRoleBase(ply)
            local buffs = ply.EquipBuffs or {}
            local baseMax = math.max(1, (base.health or 100) + (buffs.health or 0))
            ply:SetMaxHealth(baseMax)
            if ply:Health() > baseMax then ply:SetHealth(baseMax) end
            timer.Remove(timerName)
        end)

        if A.sound then ply:EmitSound(A.sound, 100, 100) end
        return true
    end

    -- =========================================================
    -- PHASE BOOTS
    -- =========================================================
    if A.speed_bonus_percent and A.duration then
        ply._PhaseBootsActiveUntil = CurTime() + A.duration
        ply._PhaseBootsActiveBonus = A.speed_bonus_percent
        EQUIPMENT.AddPhasedMovement(ply, "phase_boots", A.duration)
        if A.sound then ply:EmitSound(A.sound, 100, 100) end
        return true
    end

    -- =========================================================
    -- BOOTS OF TRAVEL
    -- =========================================================
    if A.open_building_tp_menu then
        if not BOOK_DOTA.BuildTeleportMenuPayload then
            ply:ChatPrint("Building menu is not available.")
            return false
        end
        local payload = BOOK_DOTA:BuildTeleportMenuPayload(ply)
        net.Start("BookDota_BuildingTP_OpenMenu")
            net.WriteTable(payload)
        net.Send(ply)
        if A.sound then ply:EmitSound(A.sound, 100, 100) end
        return true
    end

    -- =========================================================
    -- SHADOW BLADE / SILVER EDGE
    -- =========================================================
    if A.duration and A.cooldown and not A.stun_target and not A.push_self and not A.push_enemy then
        if A.invisBonus or A.duration == 6 then
            ply._ShadowBladeUntil = CurTime() + (A.duration or 6)
            ply._ShadowBladeBonus = A.invisBonus or 6
            ply._ShadowBladeBroken = false
            ply:SetRenderMode(RENDERMODE_TRANSALPHA)
            ply:SetColor(Color(255, 255, 255, 40))
            ply:SetNWBool("BookDota_ShadowBlade", true)
            SetEquipmentStatus(ply, "shadow_blade", "Shadow Blade: Invisibility", A.duration, Color(120, 150, 210, 255))
            ply:EmitSound(A.sound or "weapons/glimmer.ogg", 100, 100)

            local sid = ply:SteamID64()
            local timerName = "Equip_ShadowBlade_" .. sid
            timer.Remove(timerName)
            timer.Create(timerName, 0.1, 0, function()
                if not IsValid(ply) then timer.Remove(timerName); return end
                if not ply._ShadowBladeUntil or CurTime() >= ply._ShadowBladeUntil then
                    if ply._ShadowBladeUntil then
                        ply._ShadowBladeUntil = nil
                        ply._ShadowBladeBonus = nil
                        ply:SetRenderMode(RENDERMODE_NORMAL)
                        ply:SetColor(Color(255, 255, 255, 255))
                        ply:SetNWBool("BookDota_ShadowBlade", false)
                        ClearEquipmentStatus(ply, "shadow_blade")
                    end
                    timer.Remove(timerName)
                end
            end)

            return true
        end
    end

    -- =========================================================
    -- ABYSSAL BLADE: цель обязательна
    -- =========================================================
    if A.range and A.duration and A.range <= 200 then
        local plyEye = ply:GetShootPos()
        local dir    = ply:GetAimVector()
        local tr = util.TraceLine({
            start  = plyEye,
            endpos = plyEye + dir * A.range,
            filter = ply,
            mask   = MASK_SHOT,
        })

        local ent = tr.Entity
        if IsValid(ent) and ent:IsPlayer() and ent ~= ply then
            local myData = BOOK_DOTA.State.players[ply:SteamID64()]
            local tTeam  = ent:Team()
            if myData and myData.team and tTeam ~= myData.team and (tTeam == 2 or tTeam == 3) then
                -- Linken block
                if TryLinkenBlock(ent, ply) then
                    -- Успех для атакующего (мана и КД уже ушли)
                    return true
                end
                StunPlayer(ent, A.duration, nil, true)
                return true
            else
                ply:ChatPrint("Target is an ally.")
                return false
            end
        else
          ply:ChatPrint("No valid target in sight.")
            return false
        end
    end
    -- =========================================================
    -- AoE-эффекты (mana / heal / bonus_armor / push / manta / satanic)
    -- Всегда успешны — «промахнуться» невозможно
    -- =========================================================
    local rawAim = aimOverride
    if not rawAim or not isvector(rawAim) or rawAim:LengthSqr() < 1e-4 then
        rawAim = ply:GetAimVector()
    end
    local aim = NormalizeAim(rawAim, ply)

    if A.mana and A.mana > 0 and A.radius then
        local r2 = A.radius * A.radius
        for _, p in ipairs(player.GetAll()) do
            if not IsValid(p) or not p:Alive() then continue end
            if p:Team() ~= myTeam then continue end
            if p:GetPos():DistToSqr(center) > r2 then continue end
            p:SetAmmo(p:GetAmmoCount("book_mana") + A.mana, "book_mana")
        end
    end

    if A.heal and A.heal > 0 and A.radius then
        local r2 = A.radius * A.radius
        for _, p in ipairs(player.GetAll()) do
            if not IsValid(p) or not p:Alive() then continue end
            if p:Team() ~= myTeam then continue end
            if p:GetPos():DistToSqr(center) > r2 then continue end
            local maxHp = math.max(p:GetMaxHealth(), 1)
            p:SetHealth(math.min(p:Health() + A.heal, maxHp))
            if p ~= ply then
                p:EmitSound("dota/Items_mek_target0" .. math.random(1, 3) .. ".ogg", 100, 100)
            end
        end
    end

    if A.bonus_armor and A.bonus_armor > 0 and A.radius then
        local r2 = A.radius * A.radius
        local dur = A.buff_duration or 8
        for _, p in ipairs(player.GetAll()) do
            if not IsValid(p) or not p:Alive() then continue end
            if p:Team() ~= myTeam then continue end
            if p:GetPos():DistToSqr(center) > r2 then continue end
            GrantTimedArmor(p, A.bonus_armor, dur, def.name or "active")
        end
    end

    if A.push_self and A.push_self > 0 then
        PushEntity(ply, aim, A.push_self * 3, 250)
    end

    local enemyPushed = false
    if A.push_enemy and A.push_enemy > 0 and A.range then
        local range2 = A.range * A.range
        local best, bestDist = nil, nil
        for _, p in ipairs(player.GetAll()) do
            if not IsValid(p) or not p:Alive() then continue end
            if p == ply then continue end
            if p:Team() == myTeam then continue end
            if IsBlackKingBarActive(p) then continue end
            local dist = p:GetPos():DistToSqr(center)
            if dist <= range2 and (not bestDist or dist < bestDist) then
                bestDist = dist
                best = p
            end
        end

        if best then
            enemyPushed = true
            local toEnemy = best:GetPos() - center
            toEnemy.z = 0
            if toEnemy:LengthSqr() < 1e-4 then toEnemy = Vector(1, 0, 0) end
            toEnemy:Normalize()
            PushEntity(best, toEnemy, A.push_enemy * 3, 250)
            local selfPush = A.push_self_from_enemy or 0
            if selfPush > 0 then
                PushEntity(ply, -toEnemy, selfPush * 3, 250)
            end
        end
    end

    if A.push_enemy and A.push_enemy > 0 and not enemyPushed then
        local selfPush = A.push_self_from_enemy or 200
        if A.push_self and A.push_self > 0 then
            selfPush = A.push_self
        end
        PushEntity(ply, aim, selfPush * 3, 250)
    end

    if A.illusionCount and A.illusionCount > 0 then
        if A.invulnTime and A.invulnTime > 0 then
            local oldGod = ply:HasGodMode()
            ply:GodEnable()
            ply._MantaInvuln = true
            SetEquipmentStatus(ply, "manta_invulnerability", "Manta: Invulnerability", A.invulnTime, Color(150, 190, 255, 255))
            timer.Simple(A.invulnTime, function()
                if not IsValid(ply) then return end
                if not ply._MantaInvuln then return end
                ply._MantaInvuln = nil
                ClearEquipmentStatus(ply, "manta_invulnerability")
                if not oldGod then ply:GodDisable() end
            end)
        end

        local myPos = ply:GetPos()
        local myAng = Angle(0, ply:EyeAngles().y, 0)
        local right = ply:GetRight()
        local forward = ply:GetForward()
        local offsets = { right * 60 + forward * 10, -right * 60 + forward * 10 }
        local life = A.illusionLife or 10
        local count = math.min(A.illusionCount, #offsets)

        for i = 1, count do
            local spawnPos = myPos + offsets[i]
            local skel = ents.Create("npc_blademaster")
            if IsValid(skel) then
                skel:SetPos(spawnPos + Vector(0, 0, 5))
                skel:SetAngles(myAng)
                skel.OwnerPlayer = ply
                skel:Spawn()
                skel:Activate()
                timer.Simple(life, function()
                    if IsValid(skel) then skel:RemoveMinion() end
                end)
                local eff = EffectData()
                eff:SetOrigin(spawnPos + Vector(0, 0, 40))
                eff:SetScale(2)
                eff:SetColor(200)
                util.Effect("cball_explode", eff, true, true)
            end
        end
    end



    -- =========================================================
    -- BLADE MAIL
    -- =========================================================
    if A.reflect then
        ply._BladeMailActiveUntil = CurTime() + A.duration
        SetEquipmentStatus(ply, "blade_mail", "Blade Mail: Damage Return", A.duration, Color(180, 180, 200, 255))
        ply:EmitSound(A.sound or "dota/Items_dota_item_blade_mail.ogg", 100, 100)
        return true
    end

    -- =========================================================
    -- DIFFUSAL / DISPERSER: цель обязательна
    -- =========================================================
    if A.slow_amount and A.range then
        local eyePos = ply:GetShootPos()
        local dir = ply:GetAimVector()
        local tr = util.TraceLine({ start = eyePos, endpos = eyePos + dir * A.range, filter = ply, mask = MASK_SHOT })
        local target = tr.Entity

        if IsValid(target) and target:IsPlayer() and target ~= ply and target:Team() ~= ply:Team() then
            if RejectBlackKingBarTarget(ply, target) then return false end
            -- Linken block
            if TryLinkenBlock(target, ply) then
                return true
            end

            local mult = 1 - A.slow_amount
            
            -- Сохраняем текущую скорость
            local oldWalk = target:GetWalkSpeed()
            local oldRun = target:GetRunSpeed()
            
            -- Применяем замедление
            target:SetWalkSpeed(oldWalk * mult)
            target:SetRunSpeed(oldRun * mult)
            target:EmitSound("dota/Items_item_diffusalblade.ogg", 100, 100)

            -- ВАЖНО: обновляем _SpeedExternal, чтобы таймер скорости не сбросил дебафф
            target._SpeedExternal = target._SpeedExternal or { walk = 0, run = 0 }
            target._SpeedExternal.walk = target._SpeedExternal.walk + (oldWalk * mult - oldWalk)
            target._SpeedExternal.run = target._SpeedExternal.run + (oldRun * mult - oldRun)
            SetEquipmentStatus(target, "diffusal_slow", "Diffusal Blade: Slow", A.duration, Color(100, 170, 255, 255))
            local slowToken = {}
            target._DiffusalSlowToken = slowToken
            local slowWalkDelta = oldWalk * mult - oldWalk
            local slowRunDelta = oldRun * mult - oldRun
            RegisterNormalDebuff(target, "diffusal_slow", function()
                if not IsValid(target) or target._DiffusalSlowToken ~= slowToken then return end
                target._DiffusalSlowToken = nil
                ClearEquipmentStatus(target, "diffusal_slow")
                target._SpeedExternal = target._SpeedExternal or { walk = 0, run = 0 }
                target._SpeedExternal.walk = target._SpeedExternal.walk - slowWalkDelta
                target._SpeedExternal.run = target._SpeedExternal.run - slowRunDelta
                if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end
            end)

            if A.self_speed_bonus then
                local selfMult = 1 + A.self_speed_bonus
                local myWalk = ply:GetWalkSpeed()
                local myRun = ply:GetRunSpeed()
                
                ply:SetWalkSpeed(myWalk * selfMult)
                ply:SetRunSpeed(myRun * selfMult)
                ply:EmitSound("dota/Items_disperser_target_enemy.ogg", 100, 100)
                
                -- ВАЖНО: сохраняем бафф скорости для себя
                ply._SpeedExternal = ply._SpeedExternal or { walk = 0, run = 0 }
                ply._SpeedExternal.walk = ply._SpeedExternal.walk + (myWalk * selfMult - myWalk)
                ply._SpeedExternal.run = ply._SpeedExternal.run + (myRun * selfMult - myRun)

                timer.Simple(A.duration, function()
                    if IsValid(ply) then
                        -- При откате убираем бафф из _SpeedExternal
                        ply._SpeedExternal.walk = ply._SpeedExternal.walk - (myWalk * selfMult - myWalk)
                        ply._SpeedExternal.run = ply._SpeedExternal.run - (myRun * selfMult - myRun)
                        ply:SetWalkSpeed(ply.EquipBaseStats.walk)
                        ply:SetRunSpeed(ply.EquipBaseStats.run)
                    end
                end)
            end

            timer.Simple(A.duration, function()
                if not IsValid(target) or target._DiffusalSlowToken ~= slowToken then return end
                target._DiffusalSlowToken = nil
                ClearEquipmentStatus(target, "diffusal_slow")
                UnregisterNormalDebuff(target, "diffusal_slow")
                target._SpeedExternal = target._SpeedExternal or { walk = 0, run = 0 }
                target._SpeedExternal.walk = target._SpeedExternal.walk - slowWalkDelta
                target._SpeedExternal.run = target._SpeedExternal.run - slowRunDelta
                if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end
            end)
            return true
        else
            ply:ChatPrint("No enemy in sight.")
            return false
        end
    end

    -- =========================================================
    -- ROD OF ATOS: launch a fast homing projectile at the target.
    -- Root, BKB/Eul and Linken checks happen on projectile impact.
    -- =========================================================
    if A.root_projectile then
        local eyePos = ply:GetShootPos()
        local dir = ply:GetAimVector()
        local tr = util.TraceLine({ start = eyePos, endpos = eyePos + dir * A.range, filter = ply, mask = MASK_SHOT })
        local target = tr.Entity

        if IsValid(target) and target:IsPlayer() and target ~= ply
            and target:Alive() and target:Team() ~= ply:Team() then
            return SpawnRootProjectile(ply, target, A.duration, A.sound)
        end

        ply:ChatPrint("No enemy in sight.")
        return false
    end
    -- =========================================================
    -- GLEIPNIR: launch one homing root projectile per affected enemy.
    -- A hero target selects that hero and nearby teammates; a ground
    -- target selects enemies near the point where the aim trace lands.
    -- =========================================================
    if A.gleipnir_aoe then
        local eyePos = ply:GetShootPos()
        local dir = ply:GetAimVector()
        local tr = util.TraceLine({
            start = eyePos,
            endpos = eyePos + dir * A.range,
            filter = ply,
            mask = MASK_SHOT
        })

        local primary = tr.Entity
        local rootPos = tr.HitPos
        local candidates = {}

        if IsValid(primary) and primary:IsPlayer() and primary ~= ply
            and primary:Alive() and primary:Team() ~= ply:Team() then
            rootPos = primary:GetPos()
            candidates[primary] = true

            for _, target in ipairs(player.GetAll()) do
                if not IsValid(target) or not target:Alive() then continue end
                if target == ply or target:Team() ~= primary:Team() then continue end
                if target:GetPos():DistToSqr(rootPos) > 100 * 100 then continue end
                candidates[target] = true
            end
        else
            for _, target in ipairs(player.GetAll()) do
                if not IsValid(target) or not target:Alive() then continue end
                if target == ply or target:Team() == ply:Team() then continue end
                if target:Team() ~= 2 and target:Team() ~= 3 then continue end
                if target:GetPos():DistToSqr(rootPos) > 100 * 100 then continue end
                candidates[target] = true
            end
        end

        local launched = 0
        for target in pairs(candidates) do
            if SpawnRootProjectile(ply, target, A.duration, A.sound) then
                launched = launched + 1
            end
        end

        if launched == 0 then
            ply:ChatPrint("No enemies in range.")
            return false
        end

        if A.sound then ply:EmitSound(A.sound, 100, 100) end
        return true
    end
    -- =========================================================
    -- ORCHID / BLOODTHORN: цель обязательна
    -- =========================================================
    if A.soul_burn_damage then
        local eyePos = ply:GetShootPos()
        local dir = ply:GetAimVector()
        local tr = util.TraceLine({ start = eyePos, endpos = eyePos + dir * A.range, filter = ply, mask = MASK_SHOT })
        local target = tr.Entity

        if IsValid(target) and target:IsPlayer() and target ~= ply and target:Team() ~= ply:Team() then
            if RejectBlackKingBarTarget(ply, target) then return false end
            if TryLinkenBlock(target, ply) then
                return true
            end
            ply:EmitSound("dota/Items_bloodthorn.ogg", 100, 100)
            target:EmitSound("dota/Items_bloodthorn.ogg", 100, 100)
target._SoulBurnDebuffUntil = CurTime() + A.duration
            SetEquipmentStatus(target, "silence", def.name == "Bloodthorn" and "Bloodthorn: Silence" or "Orchid: Silence", A.duration, Color(190, 80, 190, 255))
target._SoulBurnDamage = A.soul_burn_damage
target._SoulBurnThreshold = A.soul_burn_threshold
target:SetNWFloat("BookDota_SilenceEnd", target._SoulBurnDebuffUntil)
RegisterNormalDebuff(target, "soul_burn", function()
    if not IsValid(target) then return end
    target._SoulBurnDebuffUntil = nil
    target._SoulBurnDamage = nil
    target._SoulBurnThreshold = nil
    target._BloodthornDebuffUntil = nil
    target:SetNWFloat("BookDota_SilenceEnd", 0)
    ClearEquipmentStatus(target, "silence")
end)

if def.name == "Bloodthorn" then
    target._BloodthornDebuffUntil = CurTime() + A.duration
    target:SetNWFloat("BookDota_SilenceEnd", target._BloodthornDebuffUntil) -- NEW
end

            -- Если это Bloodthorn — ставим отдельный флаг "no evasion"
            if def.name == "Bloodthorn" then
                target._BloodthornDebuffUntil = CurTime() + A.duration
            end

            return true
        else
            ply:ChatPrint("No enemy in sight.")
            return false
        end
    end

    -- =========================================================
    -- Fallback — успех (для AoE-предметов, manta, satanic и т.п.)
    -- =========================================================
    if A.sound then
        ply:EmitSound(A.sound, 100, 100)
    end
    return true
end

-- КРИТ: собрать суммарные шанс и множитель с надетых предметов
--   Если надето несколько крит-предметов — берём ЛУЧШИЙ по множителю.
--   Шансы НЕ складываются, чтобы избежать экспоненциального роста.
-- =========================================================
local function GetCritStats(ply)
    if not IsValid(ply) or not ply.Equipped then return 0, 1 end

    local bestChance = 0
    local bestMulti  = 1

    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.crit then
            local c = def.crit.chance or 0
            local m = def.crit.multi  or 1
            if c > bestChance or (c == bestChance and m > bestMulti) then
                bestChance = c
                bestMulti  = m
            end
        end
    end

    return bestChance, bestMulti
end
-- =========================================================
-- PHYSICAL DAMAGE BONUS: лучший бонус к физическому урону
-- Применяется независимо от категории оружия/источника урона.
-- =========================================================
local function GetPhysicalDamageBonus(ply)
    if not IsValid(ply) or not ply.Equipped then return 0 end
    local best = 0
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.physical_damage_bonus and def.physical_damage_bonus > best then
            best = def.physical_damage_bonus
        end
    end
    return best
end

-- Является ли инфликтор оружием категории Artifacts?
-- Является ли инфликтор оружием категории Artifacts?
-- Для ranged-оружия инфликтор — это снаряд (projectile),
-- поэтому поднимаемся по цепочке GetOwner/Owner, пока не дойдём
-- до оружия или игрока.
local function IsArtifactWeapon(ent)
    if not IsValid(ent) then return false end

    local seen = {}
    local cur  = ent

    while IsValid(cur) and not seen[cur] do
        seen[cur] = true

        if cur.GetClass then
            local class  = cur:GetClass()
            local stored = weapons.GetStored(class)

            if stored and stored.SubCategory == "Artifacts" then
                return true
            end

            -- Экипировка-артефакт (если инфликтор — сам предмет)
            if EQUIPMENT and EQUIPMENT.Definitions[class] then
                local def = EQUIPMENT.Definitions[class]
                if def.slot == "weapon" and def.rarity then
                    return true
                end
            end
        end

        -- Идём к владельцу (снаряд → оружие → игрок)
        local owner = nil
        if cur.GetOwner then owner = cur:GetOwner() end
        if not IsValid(owner) and cur.Owner then owner = cur.Owner end

        if IsValid(owner) and owner ~= cur then
            cur = owner
        else
            break
        end
    end

    return false
end
-- =========================================================
-- BASH: суммарный шанс, мин.урон, длительность (лучший)
-- =========================================================
local function GetBashStats(ply)
    if not IsValid(ply) or not ply.Equipped then return nil end
    local best = nil
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.bash then
            local b = def.bash
            if not best or (b.chance or 0) > (best.chance or 0) then
                best = b
            end
        end
    end
    return best
end
-- =========================================================
-- SABATONS OF MORDIGGIAN: проверка наличия предмета
-- =========================================================
local function GetSabatonsStats(ply)
    if not IsValid(ply) or not ply.Equipped then return nil end

    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]

        if def and def.sabatons then
            return def.sabatons
        end
    end

    return nil
end

-- =========================================================
-- ARMLET: получить лучший конфиг
-- Обычный Armlet отключается при наличии Sabatons.
-- =========================================================
local function GetArmletStats(ply)
    if not IsValid(ply) or not ply.Equipped then return nil end

    -- Sabatons полностью блокируют пассивку Armlet
    if GetSabatonsStats(ply) then
        return nil
    end

    local best = nil

    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]

        if def and def.armlet then
            local a = def.armlet

            if not best or (a.damage_bonus or 0) > (best.damage_bonus or 0) then
                best = a
            end
        end
    end

    return best
end
-- =========================================================
-- DAMAGE BLOCK (Vanguard / Crimson Guard)
--   Срабатывает у ЗАЩИЩАЮЩЕГОСЯ на каждый инстанс полученного урона.
--   Берём лучший блок (Vanguard: 50% / 8, Crimson Guard: 50% / 12).
-- =========================================================
local function GetDamageBlockStats(ply)
    if not IsValid(ply) or not ply.Equipped then return nil end
    local best = nil
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.damage_block then
            local b = def.damage_block
            if not best
                or (b.amount or 0) > (best.amount or 0)
                or ((b.amount or 0) == (best.amount or 0)
                    and (b.chance or 0) > (best.chance or 0))
            then
                best = b
            end
        end
    end
    return best
end
-- =========================================================
-- LIFESTEAL: суммарный процент, мин.урон (берём лучший)
-- =========================================================
local function GetLifestealStats(ply)
    if not IsValid(ply) or not ply.Equipped then return nil end
    local best = nil
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.lifesteal then
            local l = def.lifesteal
            if not best or (l.percent or 0) > (best.percent or 0) then
                best = l
            end
        end
    end
    local aura = ply._BookDotaVladmirAura
    if aura and (aura.lifesteal or 0) > 0 and (not best or aura.lifesteal > (best.percent or 0)) then
        best = { percent = aura.lifesteal, minDamage = 10 }
    end
    return best
end
-- =========================================================
-- SPELL LIFESTEAL: суммарный процент, мин.урон (берём лучший)
--   Работает только от НЕ-Artifacts урона (магия, книги).
-- =========================================================
local function GetSpellLifestealStats(ply)
    if not IsValid(ply) or not ply.Equipped then return nil end
    local best = nil
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.spell_lifesteal then
            local l = def.spell_lifesteal
            if not best or (l.percent or 0) > (best.percent or 0) then
                best = l
            end
        end
    end
    local aura = ply._BookDotaVladmirAura
    if aura and (aura.spell_lifesteal or 0) > 0 and (not best or aura.spell_lifesteal > (best.percent or 0)) then
        best = { percent = aura.spell_lifesteal, minDamage = 10 }
    end
    return best
end
-- =========================================================
-- QUELING / BATTLE FURY: суммарный бонус по крипам
-- =========================================================
local function GetCreepBonus(ply)
    if not IsValid(ply) or not ply.Equipped then return 0 end
    local total = 0
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.creep_bonus then
            total = total + def.creep_bonus
        end
    end
    return total
end
-- =========================================================
-- IMP CLAW: суммарный штраф к урону
-- =========================================================
local function GetDamagePenalty(ply)
    if not IsValid(ply) or not ply.Equipped then return 0 end
    local total = 0
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.damage_penalty then
            total = total + def.damage_penalty
        end
    end
    return total
end
-- =========================================================
-- PHILOSOPHER'S STONE: суммарный доход золота в секунду
-- =========================================================
local function GetGoldPerSecond(ply)
    if not IsValid(ply) or not ply.Equipped then return 0 end
    local total = 0
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.gold_per_second then
            total = total + def.gold_per_second
        end
    end
    return total
end
-- =========================================================
-- MANA REGEN (Ring of Basilius)
-- =========================================================
local function GetManaRegenPerSec(ply)
    if not IsValid(ply) then return 0 end
    local total = 0
    for _, classname in pairs(ply.Equipped or {}) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.mana_regen_per_sec then
            total = total + def.mana_regen_per_sec
        end
    end
    total = total + ((ply.EquipBuffs and ply.EquipBuffs.gemManaRegen) or 0)
    local aura = ply._BookDotaVladmirAura
    total = total + ((aura and aura.mana_regen_per_sec) or 0)
    return total
end
-- Является ли target крипом BookDota (или производным от base)?
local function IsCreepBookDota(ent)
    if not IsValid(ent) then return false end
    -- Основной признак — поле CreepClass, которое есть у ВСЕХ крипов BookDota
    if ent.CreepClass then return true end
    -- Резерв: проверка по таблице CREEPS
    if BOOK_DOTA and BOOK_DOTA.CREEPS and BOOK_DOTA.CREEPS[ent:GetClass()] then
        return true
    end
    return false
end
-- =========================================================
-- Вампиризм работает ТОЛЬКО по игрокам и крипам BookDota.
-- По постройкам (tower/fountain/avanpost), пропам (деревья,
-- камни), worldspawn и прочим энтити — не работает.
-- =========================================================
-- Вампиризм работает только по ВРАЖЕСКИМ целям: игрокам другой команды
-- и крипам другой команды. Свои крипы/союзники — не лечат.
local function CanLifestealFrom(target, attacker)
    if not IsValid(target) then return false end

    local atkTeam
    if IsValid(attacker) then
        if attacker:IsPlayer() then
            atkTeam = attacker:Team()
        elseif attacker.TeamIdAssign ~= nil then
            atkTeam = attacker.TeamIdAssign
        elseif attacker.GetTeamId then
            atkTeam = attacker:GetTeamId()
        end
    end

    -- Игроки — строгая проверка по командам 2/3
    if target:IsPlayer() then
        if not atkTeam or (atkTeam ~= 2 and atkTeam ~= 3) then return false end
        local t = target:Team()
        return (t == 2 or t == 3) and t ~= atkTeam
    end

    -- Крипы BookDota
    if target.CreepClass or IsCreepBookDota(target) then
        if not atkTeam or (atkTeam ~= 2 and atkTeam ~= 3) then return false end
        local t = target.TeamIdAssign
        if t == nil and target.GetTeamId then t = target:GetTeamId() end

        -- КРИТИЧНО: если у крипа команда не задана (0/nil) — считаем его
        -- врагом для игрока (иначе весь нейтральный лейн-крип становится
        -- невалидной целью для вампиризма).
        if t == nil or t == 0 then return true end

        return t ~= atkTeam
    end

    return false
end
-- BATTLE FURY: суммарный AoE-процент
--   Если надето несколько — берём ЛУЧШИЙ (не складываем).
-- =========================================================
local function GetCleaveStats(ply)
    if not IsValid(ply) or not ply.Equipped then return 0, 0, 0 end
    local bestPercent, bestRadius, bestTargets = 0, 0, 0
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.cleave then
            local p = def.cleave.percent or 0
            if p > bestPercent then
                bestPercent = p
                bestRadius  = def.cleave.radius or 250
                bestTargets = def.cleave.maxTargets or 5
            end
        end
    end
    return bestPercent, bestRadius, bestTargets
end
-- =========================================================
-- EVASION: суммарное уклонение игрока (в %)
-- =========================================================
local function GetEvasionStats(ply)
    if not IsValid(ply) or not ply.Equipped then return 0 end

    local total = 0   -- в долях (0..1)

    -- 1) Пассивка от предметов
    if ply.EquipBuffs and ply.EquipBuffs.evasion then
        total = math.max(total, ply.EquipBuffs.evasion / 100)
    end

    -- Amethyst evasion stacks multiplicatively with normal item evasion.
    if ply.EquipBuffs and ply.EquipBuffs.gemEvasion and ply.EquipBuffs.gemEvasion > 0 then
        total = 1 - (1 - total) * (1 - ply.EquipBuffs.gemEvasion / 100)
    end

    -- 2) Временные бонусы (Blast Rig proc)
    if ply._EvasionBonusUntil and CurTime() < ply._EvasionBonusUntil then
        local add = (ply._EvasionBonusPercent or 0) / 100
        total = 1 - (1 - total) * (1 - add)
    end

    return total * 100
end

-- =========================================================
-- TRUE STRIKE: шанс проигнорировать уклонение (в долях 0..1)
--   Берём ЛУЧШИЙ из надетых предметов.
-- =========================================================
local function GetTrueStrike(ply)
    if not IsValid(ply) or not ply.Equipped then return 0 end
    local best = 0
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.true_strike and def.true_strike > best then
            best = def.true_strike
        end
    end
    return best
end
-- =========================================================
-- LINKEN: проверка, есть ли у игрока сфера (и какая)
--   Возвращает конфиг linken (или nil).
-- =========================================================
local function GetLinkenStats(ply)
    if not IsValid(ply) or not ply.Equipped then return nil end
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.linken then
            return def.linken
        end
    end
    return nil
end

-- =========================================================
-- LINKEN: блокирует ли сфера активку врага?
--   Возвращает true, если блокировка сработала.
--   При срабатывании:
--     - у владельца уходит КД на 12с;
--     - эффект (slow, stun, soul burn и т.п.) НЕ применяется.
--   Вызывать ДО применения эффекта, но ПОСЛЕ проверки
--   «есть цель / есть мана / есть КД» у атакующего.
-- =========================================================
 function TryLinkenBlock(target, attacker)
    if not IsValid(target) or not target:IsPlayer() then return false end

    local cfg = GetLinkenStats(target)
    if not cfg then return false end

    -- Уже в КД?
    if target._LinkenCdEnd and CurTime() < target._LinkenCdEnd then
        return false
    end

    -- Ставим КД владельцу
    target._LinkenCdEnd = CurTime() + (cfg.cooldown or 12)

    -- Уведомляем обе стороны
  --  target:ChatPrint("[Linken] Blocked an enemy active item!")
    target:EmitSound(cfg.sound or "dota/Ui_magic_immune.ogg", 100, 100)

    if IsValid(attacker) and attacker:IsPlayer() then
      --  attacker:ChatPrint("[Linken] Your item was blocked by Linken Sphere.")
    end

    -- Визуал: бирюзовая сфера вокруг владельца
    local eff = EffectData()
    eff:SetOrigin(target:WorldSpaceCenter())
    eff:SetScale(2.5)
    eff:SetColor(100)
    util.Effect("cball_explode", eff, true, true)

    return true
end
-- =========================================================
-- Проверка «атака попала» с учётом уклонения цели
--   Возвращает true, если атака НЕ промахнулась.
-- =========================================================
local function RollHitWithEvasion(attacker, target)
    if not IsValid(target) or not target:IsPlayer() then return true end

    local evasion = GetEvasionStats(target)
    if evasion <= 0 then return true end

    -- True Strike: шанс полностью проигнорировать уклонение
    local ts = GetTrueStrike(attacker)
    if ts > 0 and math.Rand(0, 1) < ts then
        return true
    end

    -- Иначе — ролл на промах
    if math.Rand(0, 1) < (evasion / 100) then
        return false
    end

    return true
end
-- =========================================================
-- Снижение КД телепорта от ботинок (Boots of Travel)
-- =========================================================
function EQUIPMENT.GetTeleportCdReduction(ply)
    if not IsValid(ply) or not ply.Equipped then return 0 end
    local total = 0
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.teleport_cd_reduction then
            total = total + def.teleport_cd_reduction
        end
    end
    return total
end

function EQUIPMENT.GetTeleportCooldownPercentReduction(ply)
    if not IsValid(ply) or not ply.Equipped then return 0 end
    local total = 0
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        total = total + (def and def.teleport_cooldown_reduction_percent or 0)
    end
    return math.Clamp(total, 0, 0.75)
end

-- =========================================================
-- Tranquil Boots: активна ли пассивка (не получал урон 6 сек)
-- =========================================================
local TRANQUIL_NO_DAMAGE_WINDOW = 6

function EQUIPMENT.HasTranquil(ply)
    if not IsValid(ply) or not ply.Equipped then return false end
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.tranquil then
            local since = ply._LastDamageTaken or 0
            if CurTime() - since >= (def.tranquil.no_damage_window or TRANQUIL_NO_DAMAGE_WINDOW) then
                return def.tranquil
            end
        end
    end
    return nil
end
-- =========================================================
-- Активация активного предмета
-- =========================================================
-- =========================================================
-- BLINK DAGGER / EUL'S SCEPTER
-- Реализация встроена в штатный Equip_ActivateActive.
-- =========================================================
local function IsEquipmentControlLocked(ply, allowNormalRoot)
    if not IsValid(ply) or not ply:IsPlayer() then return true end
    local normalRootOnly = allowNormalRoot and ply._StunEnd
        and not ply._StunStrong and ply:GetNWBool("BookDota_Stunned", false)
    return ((ply.IsFrozen and ply:IsFrozen()) and not normalRootOnly)
        or ply:GetMoveType() == MOVETYPE_NONE
        or ply:GetNWBool("BookDota_ControlDisabled", false)
        or (ply:GetNWBool("BookDota_Stunned", false) and not normalRootOnly)
        or ply:GetNWBool("BookDota_Frozen", false)
        or ply:GetNWBool("BookDota_EulCycloned", false)
        or ply:GetNWBool("BookDota_CastingTeleport", false)
        or ply:InVehicle()
end

local function HasNullifierDebuff(ply)
    return IsValid(ply) and (ply._NullifierDebuffUntil or 0) > CurTime()
end

local function GetEquipmentCooldownReduction(ply)
    local reduction = LOTB_GEMS and LOTB_GEMS.GetCooldownReduction
        and LOTB_GEMS.GetCooldownReduction(ply) or 0
    for _, classname in pairs(ply and ply.Equipped or {}) do
        local def = EQUIPMENT.Definitions[classname]
        reduction = reduction + (def and def.cooldown_reduction or 0)
    end
    return math.Clamp(tonumber(reduction) or 0, 0, 0.75)
end

-- A blocked positive buff still spends its mana and starts its normal cooldown.
local function ConsumeNullifiedActive(ply, def, now)
    local active = def and def.active or {}
    local manaCost = tonumber(active.mana_cost) or 0
    if manaCost > 0 and not ply._BookDotaWTF then
        ply:SetAmmo(math.max(0, ply:GetAmmoCount("book_mana") - manaCost), "book_mana")
    end
    ply.EquipActiveCdEnd = now + (tonumber(active.cooldown) or 10)
        * (1 - GetEquipmentCooldownReduction(ply))
    ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
    SyncPlayer(ply)
end

local function HasEquippedBlinkDagger(ply)
    for _, classname in pairs(ply.Equipped or {}) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.active and def.active.blink_dagger then return true end
    end
    return false
end

local function GetBlinkDestination(ply, maxRange)
    maxRange = math.max(tonumber(maxRange) or 1200, 1)
    local eyePos = ply:EyePos()
    local aim = ply:GetAimVector()
    if not isvector(aim) or aim:LengthSqr() < 0.001 then return nil end
    aim:Normalize()

    local lookTrace = util.TraceLine({
        start = eyePos,
        endpos = eyePos + aim * maxRange,
        filter = ply,
        mask = MASK_SHOT
    })

    local candidate = lookTrace.HitPos
    if not lookTrace.Hit then
        candidate = eyePos + aim * maxRange
    else
        candidate = candidate - aim * 18
    end

    local groundTrace = util.TraceHull({
        start = candidate + Vector(0, 0, 256),
        endpos = candidate - Vector(0, 0, 768),
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        filter = ply,
        mask = MASK_PLAYERSOLID
    })

    if not groundTrace.Hit or groundTrace.HitSky
        or not groundTrace.HitNormal or groundTrace.HitNormal.z < 0.65 then
        return nil
    end

    local destination = groundTrace.HitPos + Vector(0, 0, 2)
    if ply:GetPos():DistToSqr(destination) > (maxRange * maxRange) then return nil end

    local clearTrace = util.TraceHull({
        start = destination,
        endpos = destination + Vector(0, 0, 1),
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        filter = ply,
        mask = MASK_PLAYERSOLID
    })
    if clearTrace.StartSolid or clearTrace.AllSolid then return nil end

    return destination
end

local ActiveEulsCyclones = {}

-- Для Wind Waker каждый тик определяем высоту поверхности прямо под игроком.
-- TraceHull использует габариты игрока, чтобы учитывать склоны и неровности.
local function GetWindWakerGroundPosition(target, fallbackZ)
    if not IsValid(target) then return nil end

    local pos = target:GetPos()
    local mins, maxs = target:GetHull()
    if not mins or not maxs then
        mins = Vector(-16, -16, 0)
        maxs = Vector(16, 16, 72)
    end

    local tr = util.TraceHull({
        start = pos + Vector(0, 0, 128),
        endpos = pos - Vector(0, 0, 2048),
        mins = mins,
        maxs = maxs,
        filter = target,
        mask = MASK_PLAYERSOLID
    })

    if tr.Hit and not tr.StartSolid and not tr.AllSolid then
        return Vector(pos.x, pos.y, tr.HitPos.z)
    end

    return Vector(pos.x, pos.y, fallbackZ or pos.z)
end

local function EndEulsCyclone(target, applyLandingDamage)
    local state = ActiveEulsCyclones[target]
    if not state then return end
    ActiveEulsCyclones[target] = nil

    if not IsValid(target) then return end
    target:SetNWBool("BookDota_EulCycloned", false)
    ClearEquipmentStatus(target, "euls_cyclone")
    target:SetNWFloat("BookDota_EulCycloneEnd", 0)

    if target:Alive() then
        target:SetVelocity(-target:GetVelocity())
        local landingPos = state.basePos
        if state.canMove then
            landingPos = GetWindWakerGroundPosition(target, state.basePos.z) or state.basePos
        end
        target:SetPos(landingPos)
        target:SetAngles(state.baseAngles)
        target:SetEyeAngles(state.baseAngles)
    end
    target._WindWakerCyclone = nil
    if target:Alive() and EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end

    local stillControlled = target:GetNWBool("BookDota_Stunned", false)
        or target:GetNWBool("BookDota_ControlDisabled", false)
        or target:GetNWBool("BookDota_Frozen", false)
        or target:GetNWBool("BookDota_CastingTeleport", false)

    if not state.wasFrozen and not stillControlled then
        target:Freeze(false)
    end

    if applyLandingDamage and state.isEnemy and target:Alive() then
        local attacker = IsValid(state.caster) and state.caster or game.GetWorld()
        local damage = DamageInfo()
        damage:SetDamage(15)
        damage:SetDamageType(DMG_GENERIC)
        BOOK_DOTA.SetDamageType(damage, BOOK_DOTA.DAMAGE_TYPES.MAGICAL)
        damage:SetAttacker(attacker)
        damage:SetInflictor(IsValid(state.caster) and state.caster or game.GetWorld())
        target:TakeDamageInfo(damage)
    end
end

local function StartEulsCyclone(caster, target, duration, canMove, soundPath)
    if not IsValid(caster) or not IsValid(target) or not target:IsPlayer()
        or not target:Alive() or ActiveEulsCyclones[target] then
        return false
    end

    if target ~= caster and target:Team() ~= caster:Team()
        and IsBlackKingBarActive(target) then
        RejectBlackKingBarTarget(caster, target)
        return false
    end
    if target ~= caster and IsEquipmentControlLocked(
        target, target:Team() == caster:Team()
    ) then
        caster:ChatPrint("That target cannot be cycloned right now.")
        return false
    end

    local now = CurTime()
    duration = math.max(tonumber(duration) or 2.5, 0.1)

    -- Eul/Wind Waker dispels self and allied targets before cycloning.
    if target == caster or target:Team() == caster:Team() then
        DispelNormalDebuffs(target)
    end

    ActiveEulsCyclones[target] = {
        caster = caster,
        endTime = now + duration,
        startTime = now,
        basePos = target:GetPos(),
        baseAngles = target:EyeAngles(),
        wasFrozen = target.IsFrozen and target:IsFrozen() or false,
        isEnemy = target ~= caster and target:Team() ~= caster:Team(),
        canMove = canMove == true
    }

    target:SetNWBool("BookDota_EulCycloned", true)
    SetEquipmentStatus(target, "euls_cyclone", canMove and "Wind Waker: Flight" or "Eul's: Cyclone", duration, Color(120, 190, 255, 255))
    target:SetNWFloat("BookDota_EulCycloneEnd", now + duration)
    target:SetVelocity(-target:GetVelocity())
    if canMove then
        target._WindWakerCyclone = true
        target:Freeze(false)
        if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end
    else
        target:Freeze(true)
    end
    target:EmitSound(soundPath or "dota/Items_rod_of_atos.ogg", 75, 110)

    local effect = EffectData()
    effect:SetOrigin(target:WorldSpaceCenter())
    effect:SetScale(1.25)
    effect:SetColor(160)
    util.Effect("cball_explode", effect, true, true)

    return true
end

-- =========================================================
-- NULLIFIER: strong anti-buff debuff and homing projectile.
-- It is intentionally not registered as a normal dispellable debuff.
-- =========================================================
local function ApplyNullifierDebuff(target, duration, hitSound)
    if not IsValid(target) or not target:IsPlayer() or not target:Alive() then return false end

    duration = math.max(tonumber(duration) or 4, 0.1)
    local now = CurTime()

    -- Remove the two positive effects that Nullifier can purge.
    if ActiveEulsCyclones[target] then
        EndEulsCyclone(target, false)
    end
    if (target._GhostScepterUntil or 0) > now then
        RestoreGhostScepter(target)
    end

    local token = {}
    target._NullifierDebuffToken = token
    target._NullifierDebuffUntil = now + duration
    target:SetNWBool("BookDota_NullifierVisual", true)
    SetEquipmentStatus(target, "nullifier", "Nullifier: Strong Debuff", duration, Color(180, 90, 255, 255))

    if hitSound and hitSound ~= "" then
        target:EmitSound(hitSound, 80, 100)
    end
    if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end

    timer.Simple(duration + 0.05, function()
        if not IsValid(target) or target._NullifierDebuffToken ~= token then return end
        target._NullifierDebuffToken = nil
        target._NullifierDebuffUntil = nil
        target:SetNWBool("BookDota_NullifierVisual", false)
        ClearEquipmentStatus(target, "nullifier")
        if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end
    end)
    return true
end

local function SpawnNullifierProjectile(owner, target, duration, speed, launchSound, hitSound)
    if not IsValid(owner) or not IsValid(target) or not target:IsPlayer() then return false end

    local projectile = ents.Create("book_dota_nullifier_projectile")
    if not IsValid(projectile) then return false end

    projectile:SetPos(owner:WorldSpaceCenter() + owner:GetAimVector() * 18)
    projectile.NullifierOwner = owner
    projectile.NullifierTarget = target
    projectile.NullifierSpeed = tonumber(speed) or 1450
    projectile.NullifierOnHit = function(proj, victim)
        if not IsValid(victim) or not victim:IsPlayer() or not victim:Alive() then return end
        -- Nullifier cannot affect a target protected by Black King Bar.
        if IsBlackKingBarActive(victim) then return end
        ApplyNullifierDebuff(victim, duration, hitSound)
    end
    projectile:Spawn()
    projectile:Activate()

    if launchSound and launchSound ~= "" then
        owner:EmitSound(launchSound, 75, 100)
    end

    return true
end

hook.Add("Think", "BookDota_EulsCycloneMotion", function()
    local now = CurTime()
    for target, state in pairs(ActiveEulsCyclones) do
        if not IsValid(target) or not target:Alive() then
            EndEulsCyclone(target, false)
            continue
        end

        local elapsed = now - state.startTime
        local yaw = state.baseAngles.y + elapsed * 720
        local riseDuration = 0.65
        local riseProgress = math.Clamp(elapsed / riseDuration, 0, 1)
        riseProgress = riseProgress * riseProgress * (3 - 2 * riseProgress)
        local hover = 200 * riseProgress + math.sin(elapsed * 8) * 9 * riseProgress

        if now >= state.endTime then
            if not state.descendStart then
                state.descendStart = now
                state.descendDuration = 0.5
                local groundPos = GetWindWakerGroundPosition(target, state.basePos.z)
                local groundZ = state.canMove and groundPos.z or state.basePos.z
                state.descendFromOffset = target:GetPos().z - groundZ
            end

            local descendProgress = math.Clamp(
                (now - state.descendStart) / state.descendDuration, 0, 1
            )
            local smoothDescend = descendProgress * descendProgress
                * (3 - 2 * descendProgress)
            local descendOffset = Lerp(
                smoothDescend, state.descendFromOffset, 0
            )

            local horizontalPos = state.basePos
            if state.canMove then
                horizontalPos = GetWindWakerGroundPosition(target, state.basePos.z) or state.basePos
            end
            target:SetPos(horizontalPos + Vector(0, 0, descendOffset))
            if not state.canMove then
                target:SetAngles(Angle(0, yaw, 0))
                target:SetEyeAngles(Angle(0, yaw, 0))
            end

            if descendProgress >= 1 then
                EndEulsCyclone(target, true)
            end
            continue
        end

        local hoverBase = state.basePos
        if state.canMove then
            hoverBase = GetWindWakerGroundPosition(target, state.basePos.z) or state.basePos
        end
        target:SetPos(hoverBase + Vector(0, 0, hover))
        if not state.canMove then
            target:SetAngles(Angle(0, yaw, 0))
            target:SetEyeAngles(Angle(0, yaw, 0))
        end
    end
end)

hook.Add("StartCommand", "BookDota_EulsCycloneControl", function(ply, cmd)
    if not ply:GetNWBool("BookDota_EulCycloned", false) then return end
    cmd:ClearButtons()
    local state = ActiveEulsCyclones[ply]
    if not (state and state.canMove) then cmd:ClearMovement() end
end)

hook.Add("PlayerBindPress", "BookDota_EulsCycloneBindBlock", function(ply, bind, pressed)
    if not IsValid(ply) or not ply:GetNWBool("BookDota_EulCycloned", false) then return end
    local state = ActiveEulsCyclones[ply]
    if state and state.canMove then return end
    return true
end)

hook.Add("PlayerSwitchWeapon", "BookDota_EulsCycloneWeaponBlock", function(ply)
    if IsValid(ply) and ply:GetNWBool("BookDota_EulCycloned", false) then
        return true
    end
end)

hook.Add("PlayerShouldTakeDamage", "BookDota_BlinkEulsInvulnerability", function(ply)
    if not IsValid(ply) then return end
    local now = CurTime()
    if now < (ply:GetNWFloat("BookDota_BlinkInvulnerableUntil", 0) or 0)
        or ply:GetNWBool("BookDota_EulCycloned", false) then
        return false
    end
end)

-- Backup damage guard: keeps Wind Waker/Eul targets invulnerable even if
-- another gamemode damage path bypasses PlayerShouldTakeDamage.
hook.Add("EntityTakeDamage", "BookDota_EulsCycloneInvulnerability", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if target:GetNWBool("BookDota_EulCycloned", false) then
        dmg:SetDamage(0)
        dmg:SetDamageForce(vector_origin)
        return true
    end
end)

hook.Add("EntityTakeDamage", "BookDota_SwiftBlinkDamage", function(target, dmg)
    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) or not attacker:IsPlayer() then return end
    if (attacker._SwiftBlinkDamageUntil or 0) <= CurTime() then return end
    dmg:SetDamage(dmg:GetDamage() + 10)
end)

hook.Add("PostEntityTakeDamage", "BookDota_BlinkDamageInterrupt", function(target, dmg, tookDamage)
    if tookDamage == false then return end
    if not IsValid(target) or not target:IsPlayer() or not HasEquippedBlinkDagger(target) then return end
    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) or not attacker:IsPlayer() or attacker == target then return end
    if dmg:GetDamage() <= 2 then return end

    target:SetNWBool("BookDota_BlinkSelecting", false)
    target:SetNWInt("BookDota_BlinkRange", 0)
    local minimumCooldown = CurTime() + 3
    target.EquipActiveCdEnd = math.max(target.EquipActiveCdEnd or 0, minimumCooldown)
    SyncPlayer(target)
end)

hook.Add("PlayerDeath", "BookDota_NullifierClearOnDeath", function(ply)
    if not IsValid(ply) then return end
    ply._NullifierDebuffToken = nil
    ply._NullifierDebuffUntil = nil
    ply:SetNWBool("BookDota_NullifierVisual", false)
    ClearEquipmentStatus(ply, "nullifier")
end)

hook.Add("PlayerDeath", "BookDota_GhostScepterRestore", function(ply)
    RestoreGhostScepter(ply)
    ply._BlackKingBarUntil = nil
    ClearEquipmentStatus(ply, "black_king_bar")
    ply:SetNWBool("BookDota_BlackKingBarActive", false)
    ply:SetNWFloat("BookDota_BlackKingBarEnd", 0)
end)

hook.Add("PlayerDeath", "BookDota_EulsCycloneDeath", function(ply)
    if ActiveEulsCyclones[ply] then EndEulsCyclone(ply, false) end
    ply:SetNWBool("BookDota_BlinkSelecting", false)
    ply:SetNWInt("BookDota_BlinkRange", 0)
end)

hook.Add("PlayerDisconnected", "BookDota_EulsCycloneDisconnect", function(ply)
    if ActiveEulsCyclones[ply] then EndEulsCyclone(ply, false) end
    timer.Remove("BookDota_BlackKingBar_" .. ply:SteamID64())
end)

net.Receive("Equip_ActivateActive", function(_, ply)
    if not IsValid(ply) then return end
    if not ply:Alive() then return end
    EnsureData(ply)

    local clientAim = net.ReadVector()

    local slot = ply.EquipActiveSlot
    if not slot then return end
    local classname = ply.Equipped and ply.Equipped[slot]
    if not classname then return end
    local def = EQUIPMENT.Definitions[classname]
    if not def or not def.active then return end
    -- Basic-dispel items must remain usable while the player is affected
    -- by a normal Root; they still cannot be used through a strong Bash.
    local canDispelNormalRoot = def.active.euls_cyclone == true
        or def.active.black_king_bar == true
        or def.name == "Satanic"
    if IsEquipmentControlLocked(ply, canDispelNormalRoot) then return end

    local now = CurTime()

    -- CHOP: Battle Fury / Quelling Blade instantly destroy the tree in front.
    if def.active.chop_tree then
        if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        local chopRange = tonumber(def.active.range) or 150
        local tr = util.TraceLine({
            start = ply:GetShootPos(),
            endpos = ply:GetShootPos() + ply:GetAimVector() * chopRange,
            filter = ply,
            mask = MASK_SHOT
        })
        local tree = tr.Entity
        if not IsValid(tree) or tree:GetClass() ~= "book_dota_tree"
            or not tree._alive or not tree._Destruct then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 70, 100)
            return
        end

        tree:EmitSound(def.active.sound or "physics/wood/wood_plank_impact_hard1.wav", 75, 100)
        tree:_Destruct()
        ply.EquipActiveCdEnd = now + (tonumber(def.active.cooldown) or 4)
            * (1 - GetEquipmentCooldownReduction(ply))
        SyncPlayer(ply)
        return
    end

    -- HAND OF MIDAS: only enemy or neutral normal creeps.
    if def.active.hand_of_midas then
        if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        local castRange = tonumber(def.active.range) or 550
        local tr = util.TraceLine({
            start = ply:GetShootPos(),
            endpos = ply:GetShootPos() + ply:GetAimVector() * castRange,
            filter = ply,
            mask = MASK_SHOT
        })
        local creep = tr.Entity
        if not IsValid(creep) or not creep.CreepClass
            or creep._dying or not creep.Die
            or creep:Health() <= 0 then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 70, 100)
            return
        end

        local creepClass = creep.CreepClass
        if creepClass == "book_dota_creep_boss"
            or creepClass == "book_dota_creep_miniboss"
            or creepClass == "book_dota_creep_roshan" then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 70, 100)
            ply:ChatPrint("Hand of Midas cannot target bosses, mini-bosses or Roshan.")
            return
        end

        local creepTeam = tonumber(creep.TeamIdAssign) or 0
        if creepTeam ~= 0 and creepTeam == ply:Team() then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 70, 100)
            return
        end

        -- The normal creep death routine handles kill bounty, kill credit and XP sharing.
        -- Temporarily boost its reward values before invoking that exact routine.
        creep.Bounty = (tonumber(creep.Bounty) or 0) * 3 + 15
        creep.Exp = (tonumber(creep.Exp) or 0) * 3

        local midasDamage = DamageInfo()
        midasDamage:SetDamage(9999999)
        midasDamage:SetDamageType(DMG_GENERIC)
        midasDamage:SetAttacker(ply)
        midasDamage:SetInflictor(ply:GetActiveWeapon() or ply)
        midasDamage:SetDamagePosition(creep:WorldSpaceCenter())

        local goldEffect = EffectData()
        goldEffect:SetOrigin(creep:WorldSpaceCenter())
        goldEffect:SetScale(1.2)
        goldEffect:SetColor(200)
        util.Effect("cball_explode", goldEffect, true, true)
        creep:EmitSound("dota/ui_coins.ogg", 80, 110)
        creep:Die(midasDamage)

        ply.EquipActiveCdEnd = now + (tonumber(def.active.cooldown) or 70)
            * (1 - GetEquipmentCooldownReduction(ply))
        ply:EmitSound(def.active.sound or "dota/ui_coins.ogg", 75, 100)
        SyncPlayer(ply)
        return
    end

    -- DAGON: instant magical beam. Creeps take double damage.
    if def.active.dagon then
        local active = def.active
        if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        local manaCost = tonumber(active.mana_cost) or 0
        if not ply._BookDotaWTF and ply:GetAmmoCount("book_mana") < manaCost then
            ply:EmitSound("dota/Ui_deny_mana.ogg", 75, 100)
            return
        end

        local castRange = tonumber(active.range) or 550
        local tr = util.TraceLine({
            start = ply:GetShootPos(),
            endpos = ply:GetShootPos() + ply:GetAimVector() * castRange,
            filter = ply,
            mask = MASK_SHOT
        })
        local target = tr.Entity
        if not IsValid(target) or target == ply then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        local isCreep = target.CreepClass ~= nil
        local isEnemyPlayer = target:IsPlayer() and target:Alive()
            and target:Team() ~= ply:Team()
        local isEnemyCreep = isCreep and not target._dying and target:Health() > 0
            and (tonumber(target.TeamIdAssign) or 0) ~= ply:Team()
        if not isEnemyPlayer and not isEnemyCreep then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        local beamStart = ply:GetShootPos()
        local beamEnd = target:WorldSpaceCenter()
        local dagonLevel = math.Clamp(
            math.floor(((tonumber(active.damage) or 50) - 50) / 15 + 1.5),
            1, 5
        )
        net.Start("BookDota_DagonBeam")
            net.WriteVector(beamStart)
            net.WriteVector(beamEnd)
            net.WriteUInt(dagonLevel, 3)
        net.Broadcast()

        local damageAmount = tonumber(active.damage) or 50
        if isCreep then damageAmount = damageAmount * 2 end

        local damage = DamageInfo()
        damage:SetDamage(damageAmount)
        damage:SetDamageType(DMG_GENERIC)
        damage:SetAttacker(ply)
        local weapon = ply:GetActiveWeapon()
        damage:SetInflictor(IsValid(weapon) and weapon or ply)
        damage:SetDamagePosition(beamEnd)
        damage:SetDamageForce((beamEnd - beamStart):GetNormalized() * damageAmount * 20)
        BOOK_DOTA.SetDamageType(damage, BOOK_DOTA.DAMAGE_TYPES.MAGICAL)
        target:TakeDamageInfo(damage)

        if not ply._BookDotaWTF then
            ply:SetAmmo(math.max(0, ply:GetAmmoCount("book_mana") - manaCost), "book_mana")
        end
        ply.EquipActiveCdEnd = now + (tonumber(active.cooldown) or 27)
            * (1 - GetEquipmentCooldownReduction(ply))
        local castSound = active.sound or "dota/dagon_cast.ogg"
        if castSound ~= "" then ply:EmitSound(castSound, 85, 100) end
        SyncPlayer(ply)
        return
    end

    -- NULLIFIER: launch a homing projectile at the selected enemy hero.
    if def.active.nullifier then
        if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        local castRange = tonumber(def.active.range) or 900
        local tr = util.TraceLine({
            start = ply:GetShootPos(),
            endpos = ply:GetShootPos() + ply:GetAimVector() * castRange,
            filter = ply,
            mask = MASK_SHOT
        })
        local target = tr.Entity
        if not IsValid(target) or not target:IsPlayer() or not target:Alive()
            or target == ply or target:Team() == ply:Team() then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        if not SpawnNullifierProjectile(
            ply, target, def.active.duration, def.active.projectile_speed,
            def.active.launch_sound, def.active.hit_sound
        ) then
            return
        end

        ply.EquipActiveCdEnd = now + (tonumber(def.active.cooldown) or 10)
            * (1 - GetEquipmentCooldownReduction(ply))
        SyncPlayer(ply)
        return
    end

    -- ETHEREAL BLADE: self-cast or launch a homing projectile at an ally/enemy.
    if def.active.ethereal_blade then
        if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end
        local manaCost = tonumber(def.active.mana_cost) or 10
        if not ply._BookDotaWTF and ply:GetAmmoCount("book_mana") < manaCost then
            ply:EmitSound("dota/Ui_deny_mana.ogg", 75, 100)
            return
        end

        local duration = tonumber(def.active.duration) or 4
        local tr = util.TraceLine({
            start = ply:GetShootPos(),
            endpos = ply:GetShootPos() + ply:GetAimVector() * (tonumber(def.active.range) or 600),
            filter = ply,
            mask = MASK_SHOT
        })
        local target = tr.Entity
        local isProjectileCast = IsValid(target) and target:IsPlayer() and target:Alive()
        if not isProjectileCast and HasNullifierDebuff(ply) then
            ConsumeNullifiedActive(ply, def, now)
            return
        end
        local success
        if isProjectileCast then
            success = SpawnEtherealProjectile(ply, target, duration, def.active.launch_sound, def.active.hit_sound)
        else
            success = ActivateGhostScepter(ply, duration)
        end
        if not success then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        if not ply._BookDotaWTF then
            ply:SetAmmo(math.max(0, ply:GetAmmoCount("book_mana") - manaCost), "book_mana")
        end
        ply.EquipActiveCdEnd = now + (tonumber(def.active.cooldown) or 20)
            * (1 - GetEquipmentCooldownReduction(ply))
        if not isProjectileCast then
            ply:EmitSound(def.active.sound or "dota/custom_ghost_scepter.ogg", 75, 100)
        end
        SyncPlayer(ply)
        return
    end

    -- GHOST SCEPTER: temporary green ghost form with selective damage immunity.
    if def.active.ghost_scepter then
        if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end
        if HasNullifierDebuff(ply) then
            ConsumeNullifiedActive(ply, def, now)
            return
        end
        local duration = tonumber(def.active.duration) or 4
        if not ActivateGhostScepter(ply, duration) then return end
        ply.EquipActiveCdEnd = now + (tonumber(def.active.cooldown) or 22)
            * (1 - GetEquipmentCooldownReduction(ply))
        ply:EmitSound(def.active.sound or "dota/Items_ghost_scepter.ogg", 75, 100)
        SyncPlayer(ply)
        return
    end

    -- BLACK KING BAR: temporary magical immunity.
    if def.active.black_king_bar then
        if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end
        local duration = tonumber(def.active.duration) or 9
        -- BKB activation applies a basic dispel before granting immunity.
        DispelNormalDebuffs(ply)
        ply._BlackKingBarUntil = now + duration
        SetEquipmentStatus(ply, "black_king_bar", "Black King Bar", duration, Color(245, 205, 70, 255))
        ply:SetNWBool("BookDota_BlackKingBarActive", true)
        ply:SetNWFloat("BookDota_BlackKingBarEnd", ply._BlackKingBarUntil)
        local timerName = "BookDota_BlackKingBar_" .. ply:SteamID64()
        timer.Remove(timerName)
        timer.Create(timerName, duration, 1, function()
            if not IsValid(ply) or (ply._BlackKingBarUntil or 0) > CurTime() then return end
            -- BKB also dispels again when its duration ends.
            DispelNormalDebuffs(ply)
            ply._BlackKingBarUntil = nil
            ClearEquipmentStatus(ply, "black_king_bar")
            ply:SetNWBool("BookDota_BlackKingBarActive", false)
            ply:SetNWFloat("BookDota_BlackKingBarEnd", 0)
        end)
        ply.EquipActiveCdEnd = now + (tonumber(def.active.cooldown) or 90)
            * (1 - GetEquipmentCooldownReduction(ply))
        ply:EmitSound(def.active.sound or "dota/ui_magic_immune.ogg", 90, 100)
        SyncPlayer(ply)
        return
    end

    -- BLINK DAGGER: first press enters selection mode; second press teleports.
    if def.active.blink_dagger then
        local blinkRange = tonumber(def.active.range) or 1200
        local blinkCooldown = tonumber(def.active.cooldown) or 12
        if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        if not ply:GetNWBool("BookDota_BlinkSelecting", false) then
            ply:SetNWBool("BookDota_BlinkSelecting", true)
            ply:SetNWInt("BookDota_BlinkRange", blinkRange)
            ply:EmitSound("dota/Ui_buttonrollover.ogg", 75, 100)
            return
        end

        local destination = GetBlinkDestination(ply, blinkRange)
        if not destination then return end

        ply:SetNWBool("BookDota_BlinkSelecting", false)
        ply:SetNWInt("BookDota_BlinkRange", 0)
        local departurePosition = ply:GetPos()
        ply:SetVelocity(-ply:GetVelocity())
        ply:SetPos(destination)
        if def.active.departure_sound and def.active.departure_sound ~= "" then
            sound.Play(def.active.departure_sound, departurePosition, 75, 100, 1)
        end
        ply:SetNWFloat("BookDota_BlinkInvulnerableUntil", now + 0.2)
        ply.EquipActiveCdEnd = now + blinkCooldown * (1 - GetEquipmentCooldownReduction(ply))

        if def.active.arcane_blink then
            local currentMana = ply:GetAmmoCount("book_mana")
            local maxMana = ply:GetNWInt("BookDota_MaxMana", currentMana + 4)
            ply:SetAmmo(math.min(currentMana + 4, maxMana), "book_mana")
            ply:SetHealth(math.min(ply:Health() + 15, ply:GetMaxHealth()))
        end

        if def.active.swift_blink then
            ply._SwiftBlinkUntil = now + 6
            SetEquipmentStatus(ply, "swift_blink", "Swift Blink: Haste", 6, Color(120, 210, 255, 255))
            ply._SwiftBlinkDamageUntil = now + 6
            if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(ply) end
        end

        if def.active.overwhelming_blink then
            for _, target in ipairs(ents.FindInSphere(destination, 350)) do
                if not IsValid(target) or target == ply then continue end
                local targetTeam
                if target:IsPlayer() then
                    targetTeam = target:Team()
                    -- Players must belong to one of the two opposing teams.
                    if targetTeam ~= 2 and targetTeam ~= 3 then continue end
                elseif target.CreepClass then
                    -- Lane and neutral creeps can have TeamIdAssign 0 (or another
                    -- neutral id). Only exclude creeps belonging to the caster.
                    targetTeam = tonumber(target.TeamIdAssign) or 0
                else
                    -- Do not damage towers, buildings, props or other entities.
                    continue
                end
                if targetTeam == ply:Team() then continue end

                local damage = DamageInfo()
                damage:SetDamage(25)
                damage:SetDamageType(DMG_GENERIC)
                BOOK_DOTA.SetDamageType(damage, BOOK_DOTA.DAMAGE_TYPES.MAGICAL)
                damage:SetAttacker(ply)
                damage:SetInflictor(ply)
                target:TakeDamageInfo(damage)
                if not IsValid(target) then continue end

                if target:IsPlayer() then
                    if IsNormalDebuffBlocked(target) then continue end
                    target._OverwhelmingBlinkSlowUntil = math.max(
                        target._OverwhelmingBlinkSlowUntil or 0, now + 5
                    )
                    target._OverwhelmingBlinkSlowPercent = 10
                    SetEquipmentStatus(target, "overwhelming_blink_slow", "Overwhelming Blink: Slow", 5, Color(180, 120, 255, 255))
                    RegisterNormalDebuff(target, "overwhelming_blink_slow", function()
                        if not IsValid(target) then return end
                        target._OverwhelmingBlinkSlowUntil = nil
                        target._OverwhelmingBlinkSlowPercent = nil
                        ClearEquipmentStatus(target, "overwhelming_blink_slow")
                        if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end
                    end)
                    if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end
                    timer.Simple(5.1, function()
                        if not IsValid(target) then return end
                        if CurTime() >= (target._OverwhelmingBlinkSlowUntil or 0) then
                            target._OverwhelmingBlinkSlowUntil = nil
                            target._OverwhelmingBlinkSlowPercent = nil
                            ClearEquipmentStatus(target, "overwhelming_blink_slow")
                            if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end
                        end
                    end)
                elseif target.CreepClass then
                    target._OverwhelmingBlinkSlowUntil = math.max(
                        target._OverwhelmingBlinkSlowUntil or 0, now + 5
                    )
                    target._OverwhelmingBlinkSlowMultiplier = 0.9
                end
            end
        end

        sound.Play(def.active.sound or "dota/Ui_buttonclick.ogg", destination, 75, 100, 1)
        SyncPlayer(ply)
        return
    end

    -- EUL'S SCEPTER: cyclone an enemy under the crosshair, otherwise self-cast.
    if def.active.euls_cyclone then
        if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
            ply:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
            return
        end

        local manaCost = tonumber(def.active.mana_cost) or 6
        if not ply._BookDotaWTF and ply:GetAmmoCount("book_mana") < manaCost then
            ply:ChatPrint("Not enough mana for Eul's Scepter.")
            ply:EmitSound("dota/Ui_deny_mana.ogg", 75, 100)
            return
        end

        local eyePos = ply:GetShootPos()
        local trace = util.TraceLine({
            start = eyePos,
            endpos = eyePos + ply:GetAimVector() * (def.active.range or 900),
            filter = ply,
            mask = MASK_SHOT
        })
        local target = trace.Entity
        local isEnemy = IsValid(target) and target:IsPlayer() and target ~= ply
            and target:Alive() and (target:Team() == 2 or target:Team() == 3)
            and target:Team() ~= ply:Team()
        local isAlly = def.active.wind_waker and IsValid(target)
            and target:IsPlayer() and target ~= ply and target:Alive()
            and target:Team() == ply:Team()

        if not isEnemy and not isAlly then target = ply end

        -- Eul/Wind Waker's positive self/ally cyclone is suppressed by Nullifier.
        -- Enemy-targeted cyclone remains a hostile spell and is not blocked.
        if not isEnemy and HasNullifierDebuff(target) then
            ConsumeNullifiedActive(ply, def, now)
            return
        end

        local success = false
        if isEnemy and IsBlackKingBarActive(target) then
            RejectBlackKingBarTarget(ply, target)
            return
        elseif isEnemy and TryLinkenBlock(target, ply) then
            success = true
        else
            success = StartEulsCyclone(
                ply, target, def.active.duration,
                target == ply and def.active.wind_waker == true,
                def.active.sound
            )
        end

        if not success then return end

        if not ply._BookDotaWTF then
            ply:SetAmmo(math.max(0, ply:GetAmmoCount("book_mana") - manaCost), "book_mana")
        end
        ply.EquipActiveCdEnd = now + (tonumber(def.active.cooldown) or 20)
            * (1 - GetEquipmentCooldownReduction(ply))
        SyncPlayer(ply)
        return
    end

    -- 1) Проверка КД
    if not ply._BookDotaWTF and now < (ply.EquipActiveCdEnd or 0) then
        ply:ChatPrint(string.format("Active item on cooldown: %.0fs",
            ply.EquipActiveCdEnd - now))
        ply:EmitSound("dota/Ui_deny_cooldown.ogg", 100, 100)
        return
    end

    -- 2) Проверка маны (без списания)
    local manaCost = def.active.mana_cost or 0
    if manaCost > 0 then
        local currentMana = ply:GetAmmoCount("book_mana")
        if not ply._BookDotaWTF and currentMana < manaCost then
            ply:ChatPrint(string.format("Not enough mana!", def.name, manaCost))
            ply:EmitSound("dota/Ui_deny_mana.ogg", 100, 100)
            return
        end
    end

    -- Force Staff and Hurricane Pike provide positive self-movement effects.
    -- Nullifier consumes their normal mana/cooldown but suppresses the effect.
    if HasNullifierDebuff(ply)
        and (classname == "force_staff" or classname == "hurricane_pike") then
        ConsumeNullifiedActive(ply, def, now)
        return
    end

    -- 3) Применяем эффект. Функция сама сообщит hit / miss.
    local success = ApplyActiveEffect(ply, def, clientAim)

    -- Gems and Octarine Core reduce the selected active equipment cooldown.
    local cooldownReduction = GetEquipmentCooldownReduction(ply)

    if success then
        -- Попал: списываем ману, полная перезарядка
        if manaCost > 0 and not ply._BookDotaWTF then
            ply:SetAmmo(ply:GetAmmoCount("book_mana") - manaCost, "book_mana")
        end
        local baseCooldown = def.active.cooldown or 30
        ply.EquipActiveCdEnd = now + baseCooldown * (1 - cooldownReduction)
    else
        -- Промах: сокращаемый штрафной КД 2 сек, мана НЕ тратится
        ply.EquipActiveCdEnd = now + 2 * (1 - cooldownReduction)
    end

    SyncPlayer(ply)
end)
-- ХУКИ
-- =========================================================
hook.Add("PlayerInitialSpawn", "Equip_Init", function(ply)
    EnsureData(ply)
    timer.Simple(0.5, function()
        if IsValid(ply) then SyncPlayer(ply) end
    end)
end)
hook.Add("PlayerSpawn", "Equip_SpawnApply", function(ply)
    EnsureData(ply)
    ply.EquipManaBonusApplied = 0
    ply._SpeedExternal = { walk = 0, run = 0 }
    ply._BookExternalSpeedSources = {}
    ply._BookExternalSpeedMultipliers = {}
    ply._SpeedExpected = { walk = 0, run = 0 }
    ply._NightSpeedBonus = 0
    timer.Simple(0.3, function()
        if not IsValid(ply) then return end

        EQUIPMENT.RestoreEquipmentOnSpawn(ply)

        ply.EquipSlotApplied = {}
        ply.EquipBuffs = { health = 0, armor = 0, speed = 0, damage = 0, mana = 0 }
        ApplyBuffs(ply)

        for slot, classname in pairs(ply.Equipped) do
            local def = EQUIPMENT.Definitions[classname]
            if def and def.buffs then
                ply.EquipSlotApplied[slot] = true
                if def.buffs.health and def.buffs.health > 0 and ply:Alive() then
                    ply:SetHealth(math.min(ply:Health() + def.buffs.health, ply:GetMaxHealth()))
                end
                if def.buffs.armor and def.buffs.armor > 0 then
                    ply:SetArmor(math.min(ply:Armor() + def.buffs.armor, ply:GetMaxArmor()))
                end
            end
        end

        SyncPlayer(ply)
    end)
end)

hook.Add("PlayerDeath", "Equip_StripOnDeath", function(ply)
    if not IsValid(ply) then return end
    EnsureData(ply)
    -- на следующем спавне скорость будет взята заново из роли
	 -- =========================================================
    -- DIVINE RAPIER: выпадение при смерти
    -- =========================================================
    local function DropRapier(classname)
        if classname ~= "divine_rapier" then return end
        local pos = ply:GetPos()
        local ent = ents.Create("ent_equipment_item")
        if not IsValid(ent) then return end
        ent:SetPos(pos + Vector(math.Rand(-48, 48), math.Rand(-48, 48), 32))
        ent:SetAngles(Angle(0, math.random(0, 360), 0))
        ent:SetEquipClass("divine_rapier")
        ent:Spawn()
        ent:Activate()
        ent:UpdateFromDefinition()

        -- Небольшой эффект при падении
        local eff = EffectData()
        eff:SetOrigin(ent:GetPos())
        eff:SetScale(2)
        util.Effect("cball_explode", eff, true, true)

        ply:ChatPrint("You dropped the Divine Rapier!")
    end

    -- Проверяем надетое оружие
    for slot, classname in pairs(ply.Equipped) do
        if classname == "divine_rapier" then
            DropRapier(classname)
            ply.Equipped[slot] = nil
        end
    end

    -- Проверяем инвентарь
    for i = #ply.EquipInventory, 1, -1 do
        if ply.EquipInventory[i] == "divine_rapier" then
            DropRapier("divine_rapier")
            table.remove(ply.EquipInventory, i)
        end    end
    ply.EquipBaseStats.walk = 0
    ply.EquipBaseStats.run  = 0
    ply.EquipSnapshot = {}
    ply._ArmletActive      = false
    ply._ArmletLastBigDamage = 0
    ply._ArmletLastDrain     = 0
	ply._SabatonsActive = false
ply._SabatonsLastDrain = 0
ply:SetNWBool("BookDota_SabatonsActive", false)
    ply._ArmletLastHp        = nil
    ply._SpeedExpected = { walk = 0, run = 0 }
    ply._SpeedExternal = { walk = 0, run = 0 }
    ply._BookExternalSpeedSources = {}
    ply._BookExternalSpeedMultipliers = {}
    ply._NightSpeedBonus = 0
    for slot, classname in pairs(ply.Equipped) do
        ply.EquipSnapshot[slot] = classname
        table.insert(ply.EquipInventory, classname)

        -- Move the exact socket/gem record together with this equipment instance.
        -- This is synchronous and happens before ply.Equipped is cleared.
        if LOTB_GEMS and LOTB_GEMS.TrackEquipmentDeathItem then
            LOTB_GEMS.TrackEquipmentDeathItem(ply, slot, classname, #ply.EquipInventory)
        end
    end

    ply.Equipped = {}
    ply.EquipSlotApplied = {}

    ApplyBuffs(ply)
    SyncPlayer(ply)
end)
-- =========================================================
-- SOUL BURN (Orchid / Bloodthorn)
--   Срабатывает на ЛЮБОЙ урон, полученный целью с дебаффом.
--   Должен идти ДО основного хука, чтобы урон успел сложиться.
-- =========================================================
hook.Add("EntityTakeDamage", "Equip_SoulBurnProc", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if not target._SoulBurnDebuffUntil then return end
    if CurTime() >= target._SoulBurnDebuffUntil then return end

    -- Защита от рекурсии
    if BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_SOULBURN) then return end

    local raw = dmg:GetDamage()
    if raw <= 0 then return end
    if raw <= (target._SoulBurnThreshold or 8) then return end

    local bonus = target._SoulBurnDamage or 4

    -- Soulburn не меняет тип и величину исходного попадания.
    -- Его бонус наносится отдельным магическим уроном.
    ApplyMagicalProcDamage(target, dmg, bonus, DMG_CUSTOM_SOULBURN)

    -- Тег на флоутер
    SendDamageTag(target, "SOULBURN!")

    -- Звук крита в высокой тональности для Soul Burn
    target:EmitSound("dota/Weapons_crit" .. math.random(1, 4) .. ".ogg", 125, 150)

    local eff = EffectData()
    eff:SetOrigin(target:WorldSpaceCenter())
    eff:SetScale(1)
    eff:SetColor(200)
    util.Effect("cball_explode", eff, true, true)
end)
-- =========================================================
-- Запоминаем время последнего урона по игроку (для Tranquil Boots)
-- =========================================================
hook.Add("EntityTakeDamage", "Equip_TranquilLastHit", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if dmg:GetDamage() <= 0 then return end
    -- Не считаем наш собственный Soul Burn/Reflect/Cleave, чтобы не ломать пассивку
    if BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_SOULBURN)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_REFLECT)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_CLEAVE)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_MAGIC_PROC) then return end
    target._LastDamageTaken = CurTime()
end)
-- =========================================================
-- ОСНОВНОЙ ХУК УРОНА (бонусы, криты, проки, мана-берн, клив)
-- =========================================================
hook.Add("EntityTakeDamage", "Equip_DamageBonus", function(target, dmg)
        local attacker = dmg:GetAttacker()

    -- Если attacker не игрок — попробуем достать владельца из инфликтора
    -- (пули, кастомные projectile'ы и т.п.)
    if not IsValid(attacker) or not attacker:IsPlayer() then
        local infl = dmg:GetInflictor()
        if IsValid(infl) then
            local owner = nil
            if infl.GetOwner then owner = infl:GetOwner() end
            if not IsValid(owner) and infl.Owner then owner = infl.Owner end
            if IsValid(owner) and owner:IsPlayer() then
                attacker = owner
            end
        end
    end

    if not IsValid(attacker) or not attacker:IsPlayer() then return end
    if not attacker.EquipBuffs then return end

    -- Пользовательские отдельные удары не должны повторно получать
    -- плоские бонусы, криты и проки. Но физический бонус предметов
    -- распространяется на любой физический урон владельца, включая Cleave/Reflect.
    local isCustomDamage =
        BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_SOULBURN)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_REFLECT)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_CLEAVE)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_MAGIC_PROC)

    if isCustomDamage then
        if BOOK_DOTA.GetDamageType(dmg) == BOOK_DOTA.DAMAGE_TYPES.PHYSICAL then
            local physicalBonus = GetPhysicalDamageBonus(attacker)
            if physicalBonus > 0 then
                dmg:SetDamage(dmg:GetDamage() * (1 + physicalBonus))
            end
        end
        return
    end

    local rawDamage = dmg:GetDamage()
    if rawDamage <= 0 then return end

    -- Бонусы к базовому урону от экипировки работают только
    -- на физическом уроне. Магический и чистый урон не усиливаются.
    local isPhysicalDamage =
        BOOK_DOTA.GetDamageType(dmg) == BOOK_DOTA.DAMAGE_TYPES.PHYSICAL
    -- Если это friendly fire по своим крипам — не считаем ничего.
    -- Дружественный урон по крипам отсекается в book_dota_creep_base,
    -- но наши бонусы/вампиризм не должны срабатывать даже частично.
    if target.CreepClass and IsValid(attacker) then
        local atkTeam = attacker:IsPlayer() and attacker:Team() or attacker.TeamIdAssign or 0
        local tgtTeam = target.TeamIdAssign or 0
        if atkTeam ~= 0 and atkTeam == tgtTeam then
            return
        end
    end
    -- ВАЖНО: крит и проки — это модификаторы, а не отдельные удары.
    -- Их нужно применять даже к маленькому не-bullet урону (melee по крипам).
    local chance, multi   = GetCritStats(attacker)
    local hasCrit         = chance > 0 and multi > 1
    local hasProc         = false
    if attacker.EquipBuffs and ((attacker.EquipBuffs.gemLifesteal or 0) > 0 or (attacker.EquipBuffs.gemSpellLifesteal or 0) > 0) then
        hasProc = true
    end
    if attacker.Equipped then
        for _, classname in pairs(attacker.Equipped) do
            local d = EQUIPMENT.Definitions[classname]
            if d and d.proc_chance then hasProc = true; break end
        end
    end

    -- Если у нас нет ни крита, ни прока — тогда старый строгий фильтр
    if not hasCrit and not hasProc then
        if rawDamage <= 10 and not dmg:IsBulletDamage() then return end
    end

    -- 1) Бонусы к базовому урону от экипировки — только для физического урона.
    local bonus = 0
    if isPhysicalDamage then
        bonus = attacker.EquipBuffs.damage or 0

        -- ARMLET: +damage пока Unholy Rage активна
        if attacker._ArmletActive then
            local arm = GetArmletStats(attacker)
            if arm and arm.damage_bonus then
                bonus = bonus + arm.damage_bonus
            end
        end

        -- SABATONS: +damage пока Unholy Rage активна
        if attacker._SabatonsActive then
            local sab = GetSabatonsStats(attacker)
            if sab and sab.damage_bonus then
                bonus = bonus + sab.damage_bonus
            end
        end
    end

    local finalDamage = rawDamage + bonus
    if isPhysicalDamage and attacker._BookDotaVladmirAura then
        finalDamage = finalDamage + (attacker._BookDotaVladmirAura.damage or 0)
    end

    -- Штраф Imp Claw и бонус против крипов — тоже модификаторы
    -- физического урона, поэтому магический/чистый урон их не учитывает.
    if isPhysicalDamage then
        local penalty = GetDamagePenalty(attacker)
        if penalty > 0 then
            finalDamage = math.max(1, finalDamage - penalty)
        end

        if IsCreepBookDota(target) then
            local creepBonus = GetCreepBonus(attacker)
            if creepBonus > 0 then
                finalDamage = finalDamage + creepBonus
            end
        end
    end
	 -- : Double Damage (Rune)
    if attacker._DoubleDamageUntil and CurTime() < attacker._DoubleDamageUntil then
        finalDamage = finalDamage * 2
    end

    -- 2) Крит
      -- 2) Крит
    local critHit = false
    local procHit = false
	    local bashHit = false
    -- local chance, multi = GetCritStats(attacker)  ← УДАЛИТЬ, уже выше
    if chance > 0 and multi > 1 then
        if math.Rand(0, 1) < chance then
            finalDamage = finalDamage * multi
            critHit = true
         --   attacker:EmitSound("dota/ui_last_hit.ogg", 75, 100)
         --   attacker:ChatPrint(string.format("[Crit] %.0f damage!", finalDamage))
            -- Жертва слышит крит
			
			            attacker:EmitSound("dota/Weapons_crit" .. math.random(1, 4) .. ".ogg", 75, 100)

            target:EmitSound("dota/Weapons_crit" .. math.random(1, 4) .. ".ogg", 100, 100)
        end
    end

    -- 3) SHADOW BLADE / SILVER EDGE: бонус из невидимости
    --    Работает с ЛЮБЫМ оружием — экипировка даёт невидимость,
    --    а бонус применяется к первому удару.
    if attacker._ShadowBladeUntil and not attacker._ShadowBladeBroken then
        local bonusDmg = attacker._ShadowBladeBonus or 0

        if bonusDmg > 0 then
            -- The ambush bonus is added only to physical damage.
            if isPhysicalDamage then
                finalDamage = finalDamage + bonusDmg
            end

            -- Any outgoing hit still breaks invisibility and consumes the bonus.
            attacker._ShadowBladeBonus = nil
            BreakShadowBlade(attacker, "ambush")

            target:EmitSound("dota/Items_silver_edge_target.ogg", 100, 100)
            attacker:EmitSound("dota/Items_silver_edge_target.ogg", 75, 100)
        end
    end

    -- 4) PHYSICAL DAMAGE BONUS: усиливает физический урон
    -- независимо от категории оружия и конкретного источника.
    local physicalBonus = GetPhysicalDamageBonus(attacker)
    if physicalBonus > 0
        and BOOK_DOTA.GetDamageType(dmg) == BOOK_DOTA.DAMAGE_TYPES.PHYSICAL then
        finalDamage = finalDamage * (1 + physicalBonus)

        target:EmitSound("dota/Items_deso_target.ogg", 100, 100)
        attacker:EmitSound("dota/Items_deso_target.ogg", 75, 100)
    end

    -- 5) Mana Burn (Diffusal / Disperser)
    if target:IsPlayer() and attacker.Equipped then
        for _, classname in pairs(attacker.Equipped) do
            local def = EQUIPMENT.Definitions[classname]
            if def and def.mana_burn and def.mana_burn > 0 then
                if finalDamage > 16 then -- урон больше 16
                    local manaToBurn = math.min(def.mana_burn, target:GetAmmoCount("book_mana"))
                    if manaToBurn > 0 then
                        target:SetAmmo(target:GetAmmoCount("book_mana") - manaToBurn, "book_mana")
                        finalDamage = finalDamage + (manaToBurn * def.mana_burn_dmg)
                        
                        -- Визуал (синий)
                        local eff = EffectData()
                        eff:SetOrigin(target:WorldSpaceCenter())
                        eff:SetScale(1)
                        eff:SetColor(100)
                        util.Effect("cball_explode", eff, true, true)
                    end
                end
            end
        end
    end

    -- 6) Javelin / Bloodthorn Proc
    -- Их бонус накапливается отдельно и не добавляется к основному удару.
    local magicalProcDamage = 0
    if attacker.Equipped then
        for _, classname in pairs(attacker.Equipped) do
            local def = EQUIPMENT.Definitions[classname]
            if def and def.proc_chance and finalDamage > (def.proc_min_damage or 10) then
                if math.Rand(0, 1) < def.proc_chance then
                    local procDamage = math.max(tonumber(def.proc_damage) or 0, 0)

                    if def.name == "Javelin" or def.name == "Bloodthorn" then
                        magicalProcDamage = magicalProcDamage + procDamage
                    else
                        -- Остальные предметы с proc_chance сохраняют прежнее поведение.
                        finalDamage = finalDamage + procDamage
                    end

                    procHit = true

               --     attacker:EmitSound("dota/ui_last_hit.ogg", 75, 100)
              --      attacker:ChatPrint(string.format("[%s] Proc! +%d damage.", def.name, def.proc_damage))

                    -- Звук крита для жертвы при проках Javelin / MKB / Bloodthorn
                    target:EmitSound("dota/Weapons_crit" .. math.random(1, 4) .. ".ogg", 100, 100)
                    attacker:EmitSound("dota/Weapons_crit" .. math.random(1, 4) .. ".ogg", 75, 100)
                end
            end
        end
    end

    -- 7) BLADE MAIL: Отражение урона и звук для владельца
    local bladeMail = nil
    if target:IsPlayer() and target.Equipped then
        for _, classname in pairs(target.Equipped) do
            local def = EQUIPMENT.Definitions[classname]
            if def and def.active and def.active.reflect and target._BladeMailActiveUntil and CurTime() < target._BladeMailActiveUntil then
                bladeMail = def
                -- Владелец слышит, что получил урон в активке
                target:EmitSound("dota/Items_blade_mail_damage.ogg", 100, 100)
				                attacker:EmitSound("dota/Items_blade_mail_damage.ogg", 75, 100)

                break
            end
        end
    end

    -- ЗАПИСЫВАЕМ ИТОГОВЫЙ УРОН В dmg (ФИНАЛ)
    -- ЗАПИСЫВАЕМ ИТОГОВЫЙ УРОН В dmg (ФИНАЛ)
    dmg:SetDamage(finalDamage)

    -- Отдельный магический прок. MAGIC_PROC защищает его от повторного
    -- применения критов, бонусов атаки, вампиризма и Cleave.
    if magicalProcDamage > 0 then
        ApplyMagicalProcDamage(target, dmg, magicalProcDamage, DMG_CUSTOM_MAGIC_PROC)
    end

    -- =========================================================
    -- АЧИВКА: Overpowered (150+ урона от Artifacts)
    -- =========================================================
    if IsValid(attacker) and attacker:IsPlayer() and BOOK_DOTA.UnlockAchievement then
        local inflictor = dmg:GetInflictor()
        if IsArtifactWeapon(inflictor) and finalDamage >= 250 then
            BOOK_DOTA:UnlockAchievement(attacker, "overpowered")
        end
    end
    -- 8) BLADE MAIL: Само отражение (после записи урона)
    if bladeMail then
        local reflectDmg = math.floor(finalDamage * bladeMail.active.reflect)
        if reflectDmg > 0 and attacker ~= target then
            local rDmg = DamageInfo()
            rDmg:SetDamage(reflectDmg)
            rDmg:SetAttacker(target)
            rDmg:SetInflictor(target)
            rDmg:SetDamageType(DMG_GENERIC)

            -- Отражение наследует пользовательский тип исходного урона.
            -- Если исходный урон ещё не был классифицирован, отражение
            -- также останется без типа до последующей классификации.
            local incomingDamageType = BOOK_DOTA.GetDamageType(dmg)
            if incomingDamageType then
                BOOK_DOTA.SetDamageType(rDmg, incomingDamageType)
            end

            BOOK_DOTA.AddDamageFlag(rDmg, DMG_CUSTOM_REFLECT)
            attacker:TakeDamageInfo(rDmg)
            
            -- Визуал
            local eff = EffectData()
            eff:SetOrigin(target:WorldSpaceCenter())
            eff:SetScale(1.5)
            util.Effect("cball_explode", eff, true, true)
        end
    end

-- 9) BASH (Skull Basher / Abyssal Blade)
    local bash = GetBashStats(attacker)
    if bash and target:IsPlayer() then
        local attackerData = BOOK_DOTA.State.players[attacker:SteamID64()]
        local targetTeam   = target:Team()
        if attackerData and attackerData.team and targetTeam ~= attackerData.team
            and (targetTeam == 2 or targetTeam == 3)
            and finalDamage > (bash.minDamage or 18)
        then
            if math.Rand(0, 1) < (bash.chance or 0.15) then
                StunPlayer(target, bash.duration or 1.2, nil, true)
          --      attacker:ChatPrint("[Bash] Stunned " .. target:Nick())
                bashHit = true
            end
        end
    end
	    -- Тег на флоутер (приоритет: CRIT > BASH > PIERCE)
    if critHit then
        SendDamageTag(target, "CRIT!")
    elseif bashHit then
        SendDamageTag(target, "BASH!")
    elseif procHit then
        SendDamageTag(target, "PIERCE!")
    end
    -- 10) PHYSICAL LIFESTEAL (Morbid Mask / Satanic)
    -- Ordinary lifesteal is determined by the actual damage type,
    -- not by whether the inflictor happens to be an Artifact weapon.
    local damageType = BOOK_DOTA.GetDamageType(dmg)
    local isPhysicalDamage = damageType == BOOK_DOTA.DAMAGE_TYPES.PHYSICAL
    local isMagicalDamage = damageType == BOOK_DOTA.DAMAGE_TYPES.MAGICAL
    -- Lifesteal is 50% less effective against every BookDota creep.
    -- This multiplier applies to item, aura, gem and active lifesteal sources.
    local creepLifestealMultiplier = IsCreepBookDota(target) and 0.5 or 1

    if isPhysicalDamage and CanLifestealFrom(target, attacker) then
        local ls = GetLifestealStats(attacker)
        local gemPercent = (attacker.EquipBuffs and attacker.EquipBuffs.gemLifesteal) or 0
        if (ls or gemPercent > 0) and finalDamage > 1 then
            local basePercent = ls and ls.percent or 0
            local multiplier = 1
            if attacker._SatanicActiveUntil and CurTime() < attacker._SatanicActiveUntil then
                multiplier = attacker._SatanicMultiplier or 4
            end
            local heal = math.floor(finalDamage * basePercent * multiplier * creepLifestealMultiplier)
            if gemPercent > 0 and attacker:Health() < attacker:GetMaxHealth() then
                attacker._GemPhysicalLifestealAccum = (attacker._GemPhysicalLifestealAccum or 0) + finalDamage * gemPercent * multiplier * creepLifestealMultiplier
                local gemHeal = math.floor(attacker._GemPhysicalLifestealAccum)
                attacker._GemPhysicalLifestealAccum = attacker._GemPhysicalLifestealAccum - gemHeal
                heal = heal + gemHeal
            elseif gemPercent > 0 then
                attacker._GemPhysicalLifestealAccum = 0
            end
            if heal > 0 then
                local maxHp = math.max(attacker:GetMaxHealth(), 1)
                local newHp = math.min(attacker:Health() + heal, maxHp)
                if newHp > attacker:Health() then
                    attacker:SetHealth(newHp)
                end
            end
        end

    end

    -- 10a) SANCTUM VAMPIRISM
    -- Sanctum grants both physical and magical lifesteal, but not pure lifesteal.
    if (isPhysicalDamage or isMagicalDamage)
        and CanLifestealFrom(target, attacker)
        and attacker:GetNWFloat("Sanctum_VampirismEnd", 0) > CurTime()
    then
        local heal = math.floor(finalDamage * 0.25 * creepLifestealMultiplier)
        if heal > 0 then
            local maxHp = math.max(attacker:GetMaxHealth(), 1)
            attacker:SetHealth(math.min(attacker:Health() + heal, maxHp))
        end
    end

    -- 10b) MAGICAL LIFESTEAL (Voodoo Mask / Bloodstone)
    if isMagicalDamage and CanLifestealFrom(target, attacker) then
        local sls = GetSpellLifestealStats(attacker)
        local gemPercent = (attacker.EquipBuffs and attacker.EquipBuffs.gemSpellLifesteal) or 0
        if (sls or gemPercent > 0) and finalDamage > 1 then
            local basePercent = sls and sls.percent or 0
            local multiplier = 1
            if attacker._BloodstoneActiveUntil and CurTime() < attacker._BloodstoneActiveUntil then
                multiplier = attacker._BloodstoneMultiplier or 4
            end

            local heal = math.floor(finalDamage * basePercent * multiplier * creepLifestealMultiplier)
            if gemPercent > 0 and attacker:Health() < attacker:GetMaxHealth() then
                attacker._GemSpellLifestealAccum = (attacker._GemSpellLifestealAccum or 0) + finalDamage * gemPercent * multiplier * creepLifestealMultiplier
                local gemHeal = math.floor(attacker._GemSpellLifestealAccum)
                attacker._GemSpellLifestealAccum = attacker._GemSpellLifestealAccum - gemHeal
                heal = heal + gemHeal
            elseif gemPercent > 0 then
                attacker._GemSpellLifestealAccum = 0
            end
            if heal > 0 then
                local maxHp = math.max(attacker:GetMaxHealth(), 1)
                local newHp = math.min(attacker:Health() + heal, maxHp)
                if newHp > attacker:Health() then
                    attacker:SetHealth(newHp)
                end
            end
        end
    end

    -- 11) BATTLE FURY: AoE-урон по соседям
    local cleavePct, cleaveRadius, cleaveMax = GetCleaveStats(attacker)
    if cleavePct > 0 and cleaveRadius > 0 then
        if not attacker._CleaveInProgress then
            attacker._CleaveInProgress = true
            local center = target:WorldSpaceCenter()
            local victims = {}

            -- Звук для ОСНОВНОЙ цели
            target:EmitSound("dota/Items_blade_fury.ogg", 100, 100)
			attacker:EmitSound("dota/Items_blade_fury.ogg", 100, 100)
            for _, ent in ipairs(ents.FindInSphere(center, cleaveRadius)) do
                if not IsValid(ent) then continue end
                if ent == target then continue end
                if ent == attacker then continue end
                if ent:IsWorld() then continue end
                if ent.Health and ent:Health() <= 0 then continue end
                if not (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() or ent.GetTeamId) then continue end

                local attackerData = BOOK_DOTA.State.players[attacker:SteamID64()]
                if attackerData and attackerData.team then
                    local entTeam = nil
                    if ent:IsPlayer() then
                        entTeam = ent:Team()
                    elseif ent.GetTeamId then
                        entTeam = ent:GetTeamId()
                    end
                    if entTeam and entTeam == attackerData.team then continue end
                end
                victims[#victims + 1] = { ent = ent, dist = ent:WorldSpaceCenter():DistToSqr(center) }
            end
            table.sort(victims, function(a, b) return a.dist < b.dist end)

            local cleaveDamage = math.floor(finalDamage * cleavePct)
            if cleaveDamage < 1 then cleaveDamage = 1 end

            local hitCount = 0
            for _, v in ipairs(victims) do
                if hitCount >= cleaveMax then break end
                hitCount = hitCount + 1
                v.ent._NoCleave = CurTime() + 0.05

                local cleaveDmg = DamageInfo()
                cleaveDmg:SetDamage(cleaveDamage)
                cleaveDmg:SetAttacker(attacker)
                cleaveDmg:SetInflictor(attacker:GetActiveWeapon() or attacker)
                cleaveDmg:SetDamageType(DMG_SLASH)
                BOOK_DOTA.SetDamageType(cleaveDmg, BOOK_DOTA.DAMAGE_TYPES.PHYSICAL)
                cleaveDmg:SetDamagePosition(v.ent:WorldSpaceCenter())
                BOOK_DOTA.AddDamageFlag(cleaveDmg, DMG_CUSTOM_CLEAVE)
                v.ent:TakeDamageInfo(cleaveDmg)

                if v.ent:IsPlayer() or v.ent:IsNPC() or v.ent:IsNextBot() then
                    local eff = EffectData()
                    eff:SetOrigin(v.ent:WorldSpaceCenter() + VectorRand() * 20)
                    eff:SetNormal(VectorRand():GetNormalized())
                    eff:SetScale(10)
                    util.Effect("BloodImpact", eff, true, true)
                end
            end
            attacker._CleaveInProgress = false
        end
    end
	
end)
net.Receive("Equip_RequestEquip", function(_, ply)
    local classname = net.ReadString()
    if not classname then return end
    EQUIPMENT.Equip(ply, classname)
end)

net.Receive("Equip_RequestUnequip", function(_, ply)
    local slot = net.ReadString()
    if not slot then return end
    EQUIPMENT.Unequip(ply, slot)
end)

-- =========================================================
-- КОМАНДЫ
-- =========================================================
-- equip_give has been replaced by target-selectable ULX commands.

concommand.Add("equip_spawn", function(ply, cmd, args)
    local classname = args[1]
    if not classname or not EQUIPMENT.Definitions[classname] then
        MsgC(Color(255, 100, 100), "[Equip] Usage: equip_spawn <classname>\n")
        return
    end
    if not IsValid(ply) then return end
    local tr = ply:GetEyeTrace()
    local ent = ents.Create("ent_equipment_item")
    if not IsValid(ent) then return end
    ent:SetPos(tr.HitPos + Vector(0, 0, 16))
    ent:SetEquipClass(classname)
    ent:Spawn()
    ent:UpdateFromDefinition()
    MsgC(Color(0, 255, 0), "[Equip] Spawned " .. classname .. "\n")
end)

-- =========================================================
-- РЕГЕНЕРАЦИЯ: Heart of Tarrasque / Force Boots / Tranquil Boots
--   - regen (процент от max HP) и regen_flat (плоский HP/сек)
--   - regen_armor_flat: восстановление брони до regen_armor_threshold
--   - aura_armor_regen: Assault Cuirass — союзникам +1 брони до 20
--   - Tranquil Boots: +2 HP/сек, если не получал урон 6 сек
-- =========================================================
timer.Create("Equip_HeartRegen", 1, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then continue end
        if not ply.Equipped then continue end

        -- ---------------------------------------------------------
        -- 1) Один проход по экипировке: броня, аура и HP-регенерация
        -- ---------------------------------------------------------
        local currentArmor = ply:Armor()
        local regenArmor = 0
        local threshold = 0
        local auraStats = ply._BookDotaVladmirAura
        local regenPercent = 0
        local regenFlat = 0

        for _, classname in pairs(ply.Equipped) do
            local def = EQUIPMENT.Definitions[classname]
            if not def then continue end

            if def.regen_armor_flat and def.regen_armor_threshold
                and currentArmor < def.regen_armor_threshold then
                regenArmor = regenArmor + def.regen_armor_flat
                threshold = math.max(threshold, def.regen_armor_threshold)
            end


            if def.regen and def.regen > 0 then
                regenPercent = regenPercent + def.regen
            end
            if def.regen_flat and def.regen_flat > 0 then
                regenFlat = regenFlat + def.regen_flat
            end
        end

        -- Assault Cuirass takes priority over Vladmir/Ristul armor regeneration.
        if auraStats and (auraStats.armor_regen or 0) > 0
            and not ply._BookDotaAssaultAuraActive then
            regenArmor = regenArmor + auraStats.armor_regen
            threshold = math.max(threshold, auraStats.armor_cap or 10)
        end
        if regenArmor > 0 and currentArmor < threshold then
            ply:SetArmor(math.min(currentArmor + regenArmor, threshold))
        end

        -- ---------------------------------------------------------
        -- 3) HP-регенерация (Heart / Force Boots / и т.п.)
        -- ---------------------------------------------------------

        local healedByEquip = false
        if regenPercent > 0 or regenFlat > 0 then
            local maxHp = math.max(ply:GetMaxHealth(), 1)
            local healAmount = math.floor(maxHp * regenPercent) + regenFlat
            healAmount = math.max(healAmount, 1)

            local newHp = math.min(ply:Health() + healAmount, maxHp)
            if newHp > ply:Health() then
                ply:SetHealth(newHp)
                healedByEquip = true
            end
        end

        -- ---------------------------------------------------------
        -- 4) Tranquil Boots: +2 HP/сек, если не получал урон 6 сек
        -- ---------------------------------------------------------
        local trq = EQUIPMENT.HasTranquil and EQUIPMENT.HasTranquil(ply)
        if trq then
            local maxHp = math.max(ply:GetMaxHealth(), 1)
            local heal = trq.regen_hp_per_sec or 2
            local newHp = math.min(ply:Health() + heal, maxHp)
            if newHp > ply:Health() then
                ply:SetHealth(newHp)
                healedByEquip = true
            end
        end
    end
end)
hook.Add("PlayerDisconnected", "Equip_TimedBuffs_Cleanup", function(ply)
    if not IsValid(ply) then return end
    ply._EquipTimedBuffs = nil
    local timerName = "Equip_PushMove_" .. ply:SteamID64()
    timer.Remove(timerName)
end)
-- =========================================================
-- Динамические бонусы скорости + «прозрачная» совместимость
-- с внешними баффами (Book of Haste, Blademaster Wind Walk и т.п.),
-- которые делают SetWalkSpeed напрямую.
--
-- Логика:
--   1) Считаем "наш" эталон: baseWalk * mult.
--   2) Смотрим ply:GetWalkSpeed(): если он не равен тому,
--      что мы выставили в прошлом тике, значит кто-то внешний
--      поменял скорость. Разницу сохраняем в _SpeedExternal.
--   3) Новое значение = baseWalk * mult + externalFlat.
--   4) Если кто-то вернул скорость к «нашей» — externalFlat
--      уменьшается/обнуляется сам.
-- =========================================================
-- =========================================================
-- Расчёт скорости: единая точка правды.
-- Используется и тикером, и ApplyBuffs/Unequip для мгновенного отклика.
-- =========================================================
local function RecomputeSpeed(ply)
    if not IsValid(ply) or not ply:Alive() then return end
    local now = CurTime()

    -- Базовые статы роли
    local roleSpeed = 1.0
    local S = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players
    if S and ply.SteamID64 then
        local d = S[ply:SteamID64()]
        if d and d.role and BOOK_DOTA.GetRoleStats then
            local rs = BOOK_DOTA.GetRoleStats(d.role)
            roleSpeed = (rs and rs.speed) or 1.0
        end
    end

    -- No walk mode: WalkSpeed and RunSpeed must always be identical.
    local baseMoveSpeed = 400 * roleSpeed

    -- Процентные бонусы от экипировки, транквила, фаз и т.д.
    local totalPct = 0
    if ply.EquipBuffs and ply.EquipBuffs.speed then
        totalPct = totalPct + ply.EquipBuffs.speed
    end
    local trq = EQUIPMENT.HasTranquil and EQUIPMENT.HasTranquil(ply)
    if trq and trq.bonus_speed_percent then
        totalPct = totalPct + trq.bonus_speed_percent
    end
    if ply._PhaseBootsActiveUntil and now < ply._PhaseBootsActiveUntil then
        totalPct = totalPct + (ply._PhaseBootsActiveBonus or 0)
    end
    if ply._ArmletActive then
        local arm = GetArmletStats and GetArmletStats(ply)
        if arm and arm.speed_bonus then
            totalPct = totalPct + arm.speed_bonus
        end
    end
	-- SABATONS: Unholy Rage
if ply._SabatonsActive then
    local sab = GetSabatonsStats(ply)

    if sab and sab.speed_bonus then
        totalPct = totalPct + sab.speed_bonus
    end
end
    -- HASTE Rune: +50% скорости, пока активна
    if ply._HasteUntil and now < ply._HasteUntil then
        totalPct = totalPct + 50
    end

    -- SPEED PAD: временный процентный бонус.
    -- Пад регистрирует его здесь, а не меняет WalkSpeed/RunSpeed напрямую,
    -- поэтому общий тикер больше не сбрасывает усиление.
    if ply._SpeedPadUntil and now < ply._SpeedPadUntil then
        totalPct = totalPct + (tonumber(ply._SpeedPadBonusPercent) or 0)
    elseif ply._SpeedPadUntil then
        ply._SpeedPadUntil = nil
        ply._SpeedPadBonusPercent = nil
    end

    if ply._SwiftBlinkUntil and now < ply._SwiftBlinkUntil then
        totalPct = totalPct + 10
    elseif ply._SwiftBlinkUntil then
        ply._SwiftBlinkUntil = nil
    end
    if ply._OverwhelmingBlinkSlowUntil and now < ply._OverwhelmingBlinkSlowUntil then
        totalPct = totalPct - (tonumber(ply._OverwhelmingBlinkSlowPercent) or 10)
    elseif ply._OverwhelmingBlinkSlowUntil then
        ply._OverwhelmingBlinkSlowUntil = nil
        ply._OverwhelmingBlinkSlowPercent = nil
    end

    local mult = 1 + totalPct / 100
    local moveSpeed = baseMoveSpeed * mult

    if BOOK_DOTA.IsNightForSpeed and BOOK_DOTA.IsNightForSpeed() then
        moveSpeed = moveSpeed + 30
    end

    -- External effects must update _SpeedExternal directly.
    -- Do not infer changes from current engine speeds: that could erase
    -- temporary slows and make WalkSpeed/RunSpeed diverge.
    ply._SpeedExternal = ply._SpeedExternal or { walk = 0, run = 0 }
    local ext = ply._SpeedExternal

    -- Legacy speed effects may have stored separate walk/run deltas.
    -- Collapse them into one shared delta so Shift can never change speed.
    local externalMoveBonus = ((ext.walk or 0) + (ext.run or 0)) * 0.5
    -- Named external bonuses are supplied by standalone Book SWEPs. Keep
    -- them separate from _SpeedExternal so the main tick never double-counts
    -- them or erases them when equipment speed is recalculated.
    local namedExternalBonus = 0
    for _, bonus in pairs(ply._BookExternalSpeedSources or {}) do
        namedExternalBonus = namedExternalBonus + (tonumber(bonus) or 0)
    end

    local namedExternalMultiplier = 1
    for _, multiplier in pairs(ply._BookExternalSpeedMultipliers or {}) do
        namedExternalMultiplier = namedExternalMultiplier * (tonumber(multiplier) or 1)
    end

    local finalMoveSpeed = math.max(1, (moveSpeed + externalMoveBonus + namedExternalBonus) * namedExternalMultiplier)
    if ply._WindWakerCyclone then finalMoveSpeed = 900 end
    if (ply._NullifierDebuffUntil or 0) > now then
        finalMoveSpeed = finalMoveSpeed * 0.8
    end

    ply:SetWalkSpeed(finalMoveSpeed)
    ply:SetRunSpeed(finalMoveSpeed)

    -- Both movement modes intentionally use the exact same speed.
    ply._SpeedExpected = { walk = finalMoveSpeed, run = finalMoveSpeed }
    ply._SpeedExternal = { walk = externalMoveBonus, run = externalMoveBonus }

    ply.EquipBaseStats.walk = baseMoveSpeed
    ply.EquipBaseStats.run  = baseMoveSpeed
	
end
EQUIPMENT.RecomputeSpeed = RecomputeSpeed

-- Public bridge for standalone Book SWEPs that grant temporary flat speed.
-- Each ability owns a separate key, so effects can overlap and expire safely.
function EQUIPMENT.SetExternalSpeedBonus(ply, sourceID, amount)
    if not IsValid(ply) or not sourceID then return end
    ply._BookExternalSpeedSources = ply._BookExternalSpeedSources or {}

    if amount == nil or tonumber(amount) == nil or tonumber(amount) == 0 then
        ply._BookExternalSpeedSources[sourceID] = nil
    else
        -- All flat speed bonuses from the standalone Book addon are 50% weaker in Dota.
        ply._BookExternalSpeedSources[sourceID] = tonumber(amount) * 0.5
    end

    RecomputeSpeed(ply)
end

-- Percentage/multiplicative speed effects from standalone Book SWEPs.
-- A 2.0x bonus becomes 1.5x; a 1.15x bonus becomes 1.075x.
-- Slow effects (multipliers <= 1) are preserved at full strength.
function EQUIPMENT.SetExternalSpeedMultiplier(ply, sourceID, multiplier)
    if not IsValid(ply) or not sourceID then return end
    ply._BookExternalSpeedMultipliers = ply._BookExternalSpeedMultipliers or {}

    local value = tonumber(multiplier)
    if value == nil or value <= 0 then
        ply._BookExternalSpeedMultipliers[sourceID] = nil
    elseif value == 1 then
        ply._BookExternalSpeedMultipliers[sourceID] = nil
    else
        local reduced = value > 1 and (1 + (value - 1) * 0.5) or value
        ply._BookExternalSpeedMultipliers[sourceID] = reduced
    end

    RecomputeSpeed(ply)
end

-- =========================================================
-- Тикер: только пересчитывает скорость. НЕ детектит "внешнее
-- вмешательство" — это ломало скорость при смене экипировки.
-- Внешние эффекты (Book of Haste, Wind Walk) должны сами
-- менять _SpeedExternal, либо использовать SetWalkSpeed/SetRunSpeed
-- через установку _SpeedExternal при необходимости.
-- =========================================================
timer.Create("Equip_DynamicSpeed", 0.25, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then continue end
        RecomputeSpeed(ply)
    end
end)

-- =========================================================
timer.Create("Equip_PhilosopherStoneGold", 1, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then continue end
        if not ply.Equipped then continue end

        local gps = GetGoldPerSecond(ply)
        if gps <= 0 then continue end

        local data = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players
            and BOOK_DOTA.State.players[ply:SteamID64()]
        if not data then continue end

        data.gold = (data.gold or 0) + gps
    end
end)
-- =========================================================
-- RADIANCE: AoE-урон по врагам каждые 1.5 сек
--   Игроки — по команде. Крипы — по имени класса (всегда).
-- =========================================================
local RADIANCE_CREEP_CLASSES = {
    ["book_dota_creep_melee"]  = true,
    ["book_dota_creep_ranged"] = true,
    ["book_dota_creep_roshan"] = true,
}

local function GetRadianceStats(ply)
    if not IsValid(ply) or not ply.Equipped then return nil end
    local best = nil
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.radiance then
            local r = def.radiance
            if not best or (r.damage or 0) > (best.damage or 0) then
                best = r
            end
        end
    end
    return best
end

timer.Create("Equip_RadianceAura", 0.5, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then continue end

        local r = GetRadianceStats(ply)
        if not r then continue end

        ply._nextRadianceTick = ply._nextRadianceTick or 0
        if CurTime() < ply._nextRadianceTick then continue end
        ply._nextRadianceTick = CurTime() + (r.interval or 1.5)

        local data = BOOK_DOTA.State.players[ply:SteamID64()]
        if not data or not data.team then continue end

        local center = ply:GetPos()
        local radius = r.radius or 200
        local r2 = radius * radius
        local dmgAmount = r.damage or 8

        for _, target in ipairs(ents.FindInSphere(center, radius)) do
            if not IsValid(target) then continue end
            if target == ply then continue end
            if target:IsWorld() then continue end

            local shouldHit = false

            if target:IsPlayer() then
                -- Игроков бьём, если они из вражеской команды
                local t = target:Team()
                if (t == 2 or t == 3) and t ~= data.team then
                    shouldHit = true
                end
            elseif RADIANCE_CREEP_CLASSES[target:GetClass()] then
                -- Крипов бьём всегда (они по определению враги в этой логике)
                shouldHit = true
            end

            if not shouldHit then continue end
            if target:GetPos():DistToSqr(center) > r2 then continue end
            if target.Health and target:Health() <= 0 then continue end

            -- Помечаем, чтобы аура не бустилась через Equip_DamageBonus
            target._NoCleave = CurTime() + 0.1

            local dmg = DamageInfo()
            dmg:SetDamage(dmgAmount)
            BOOK_DOTA.SetDamageType(dmg, BOOK_DOTA.DAMAGE_TYPES.MAGICAL)
            dmg:SetAttacker(ply)
            dmg:SetInflictor(ply:GetActiveWeapon() or ply)
            dmg:SetDamageType(DMG_BURN)
            dmg:SetDamagePosition(target:WorldSpaceCenter())
            target:TakeDamageInfo(dmg)

            -- Визуальный эффект (огонёк)
            local eff = EffectData()
            eff:SetOrigin(target:WorldSpaceCenter())
            eff:SetScale(1)
            eff:SetColor(255)
            util.Effect("cball_explode", eff, true, true)
        end
    end
end)
-- =========================================================
-- Стан: блокируем +attack / +attack2 / свап оружия
-- =========================================================
hook.Add("PlayerBindPress", "Equip_StunBlockAttack", function(ply, bind, pressed)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_Stunned", false) then return end

    if bind == "+attack" or bind == "+attack2" then
        return true  -- съедаем нажатие
    end
end)

hook.Add("PlayerSwitchWeapon", "Equip_StunBlockSwap", function(ply, old, new)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_Stunned", false) then return end
    return true  -- запрещаем свап
end)
-- =========================================================
-- SHADOW BLADE: снятие невидимости при атаке / reload
-- =========================================================
-- =========================================================
-- SHADOW BLADE / SILVER EDGE: снятие невидимости
--   при LMB/RMB/Reload ЛЮБЫМ ДРУГИМ оружием / активкой
-- =========================================================

-- Список свепов, которые НЕ снимают невидимость при нажатии:
-- сам shadow blade / silver edge (иначе активировал → сразу снял)
-- и «безобидные» (например, boots of travel menu — если это оружие)
local SHADOW_BLADE_SAFE_WEAPONS = {
    ["weapon_book_shadow_blade"] = true,
    ["weapon_book_silver_edge"]  = true,
}

-- Универсальная проверка: активное оружие — «безопасное»?
local function IsSafeShadowBladeWeapon(ply)
    if not IsValid(ply) then return true end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return true end
    return SHADOW_BLADE_SAFE_WEAPONS[wep:GetClass()] == true
end

-- LMB / RMB


-- Reload
hook.Add("PlayerButtonDown", "Equip_ShadowBladeBreakReloadBtn", function(ply, button)
    if not IsValid(ply) then return end
    if not ply._ShadowBladeUntil then return end
    if button ~= IN_RELOAD then return end
    if IsSafeShadowBladeWeapon(ply) then return end

    BreakShadowBlade(ply, "reloaded")
end)

-- Активация экипировки (Q-меню / active item) тоже ломает невидимость
hook.Add("Equip_ShadowBladeBreakActive", "Equip_ShadowBladeBreakActive", function(ply)
    if not IsValid(ply) then return end
    if not ply._ShadowBladeUntil then return end
    -- Любая активация предмета ломает невидимость — это стандарт Dota
    BreakShadowBlade(ply, "used item")
end)
-- =========================================================
-- ПРОДАЖА SWEP
-- =========================================================
net.Receive("Equip_SellWeapon", function(_, ply)
    if not IsValid(ply) then return end

    local classname = net.ReadString()
    if not classname or classname == "" then return end

    -- Нельзя продать базовый нож
    if classname == "weapon_book_throwing_kniver" then
        net.Start("Equip_SellResult")
            net.WriteBool(false)
            net.WriteString("You cannot sell your base weapon.")
        net.Send(ply)
        return
    end

    -- Оружие должно быть у игрока
    if not ply:HasWeapon(classname) then
        net.Start("Equip_SellResult")
            net.WriteBool(false)
            net.WriteString("You don't have this weapon.")
        net.Send(ply)
        return
    end

    -- Проверка фазы
    local phase = BOOK_DOTA.State.phase
    if phase ~= "waiting" and phase ~= "prep" and phase ~= "battle" then
        net.Start("Equip_SellResult")
            net.WriteBool(false)
            net.WriteString("Cannot sell right now.")
        net.Send(ply)
        return
    end

    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if not data then return end

    -- Цена
    local sellPrice = GetWeaponSellPrice(classname)
    if sellPrice <= 0 then
        net.Start("Equip_SellResult")
            net.WriteBool(false)
            net.WriteString("This weapon cannot be sold.")
        net.Send(ply)
        return
    end

    -- Название для сообщений
    local wepStored = weapons.GetStored(classname)
    local wepName = (wepStored and wepStored.PrintName) or classname

    -- Удаляем оружие
    local wep = ply:GetWeapon(classname)
    if IsValid(wep) then
        ply:StripWeapon(classname)
    end

    -- Убираем из data.savedWeapons (если есть)
    if data.savedWeapons then
        for i = #data.savedWeapons, 1, -1 do
            local entry = data.savedWeapons[i]
            local savedClass = entry.class or entry
            if savedClass == classname then
                table.remove(data.savedWeapons, i)
            end
        end
    end

    -- Начисляем золото
    data.gold = (data.gold or 0) + sellPrice
    if BOOK_DOTA and BOOK_DOTA.NotifyGoldGain then
        BOOK_DOTA:NotifyGoldGain(ply, sellPrice)
    end    ply:ChatPrint(string.format("Sold %s for %dg", wepName, sellPrice))
    ply:EmitSound("dota/ui_coins.ogg", 100, 100)

    if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
    if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end

    net.Start("Equip_SellResult")
        net.WriteBool(true)
        net.WriteString(string.format("Sold %s for %dg", wepName, sellPrice))
    net.Send(ply)
end)
-- =========================================================
-- ПРОДАЖА ЭКИПИРОВКИ
-- =========================================================
-- =========================================================
-- ПРОДАЖА ЭКИПИРОВКИ
--   Обычные предметы — за 60% цены.
--   Нейтральные — за 0 золота (просто удаляются из инвентаря).
-- =========================================================
net.Receive("Equip_SellEquipment", function(_, ply)
    if not IsValid(ply) then return end

    local classname = net.ReadString()
    if not classname or classname == "" then return end

    local def = EQUIPMENT.Definitions[classname]
    if not def then
        net.Start("Equip_SellResult")
            net.WriteBool(false)
            net.WriteString("Unknown item.")
        net.Send(ply)
        return
    end

    EnsureData(ply)

    -- Проверка фазы
    local phase = BOOK_DOTA.State.phase
    if phase ~= "waiting" and phase ~= "prep" and phase ~= "battle" then
        net.Start("Equip_SellResult")
            net.WriteBool(false)
            net.WriteString("Cannot sell right now.")
        net.Send(ply)
        return
    end

    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if not data then return end

    -- Нельзя продать надетый предмет — сначала снимите
    for slot, c in pairs(ply.Equipped) do
        if c == classname then
            net.Start("Equip_SellResult")
                net.WriteBool(false)
                net.WriteString("Unequip this item first before selling.")
            net.Send(ply)
            return
        end
    end
    -- DIVINE RAPIER: нельзя продать
    if def.no_sell then
        net.Start("Equip_SellResult")
            net.WriteBool(false)
            net.WriteString("This item cannot be sold.")
        net.Send(ply)
        return
    end
    -- Ищем в инвентаре
    local invIdx = nil
    for i, c in ipairs(ply.EquipInventory) do
        if c == classname then invIdx = i; break end
    end

    if not invIdx then
        net.Start("Equip_SellResult")
            net.WriteBool(false)
            net.WriteString("You don't have this item in your inventory.")
        net.Send(ply)
        return
    end

    -- Цена: нейтральные — 0, обычные — 60% от цены магазина
    local isNeutral = def.neutral == true
    local sellPrice = 0

    if not isNeutral then
        sellPrice = GetEquipmentSellPrice(classname)
        if sellPrice <= 0 then
            -- Не продаётся (нет цены) — на всякий случай разрешаем выкинуть за 0
            sellPrice = 0
        end
    end

    -- Удаляем из инвентаря
    table.remove(ply.EquipInventory, invIdx)

    -- Начисляем золото (0 для нейтралов — не ошибка, а намеренно)
    if sellPrice > 0 then
        data.gold = (data.gold or 0) + sellPrice
    end
    if sellPrice > 0 and BOOK_DOTA and BOOK_DOTA.NotifyGoldGain then
        BOOK_DOTA:NotifyGoldGain(ply, sellPrice)
    end
    local itemName = def.name or classname
    if isNeutral then
        ply:ChatPrint(string.format("Discarded %s (neutral, no refund)", itemName))
    else
        ply:ChatPrint(string.format("Sold %s for %dg", itemName, sellPrice))
        ply:EmitSound("dota/ui_coins.ogg", 100, 100)
    end

    if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
    if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end

    SyncPlayer(ply)

    net.Start("Equip_SellResult")
        net.WriteBool(true)
        if isNeutral then
            net.WriteString(string.format("Discarded %s (no refund)", itemName))
        else
            net.WriteString(string.format("Sold %s for %dg", itemName, sellPrice))
        end
    net.Send(ply)
end)
-- =========================================================
-- DAMAGE BLOCK (Vanguard / Crimson Guard)
--   Работает на ЛЮБОЙ входящий урон по игроку, у которого
--   надет Vanguard или Crimson Guard. Берём ЛУЧШИЙ блок.
-- =========================================================
hook.Add("EntityTakeDamage", "Equip_DamageBlock", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if not target:Alive() then return end

    -- =========================================================
    -- ЩИТ СВЯТИЛИЩА
    -- =========================================================
    local shieldEnd = target:GetNWFloat("Sanctum_ShieldEnd", 0)
    local shieldHP = target:GetNWInt("Sanctum_ShieldHP", 0)

    if CurTime() < shieldEnd and shieldHP > 0 then
        local dmgAmount = dmg:GetDamage()
        if dmgAmount > 0 then
            local absorb = math.min(shieldHP, dmgAmount)
            target:SetNWInt("Sanctum_ShieldHP", shieldHP - absorb)
            dmg:SetDamage(dmgAmount - absorb)
            
            -- Визуальный эффект при поглащении
            local eff = EffectData()
            eff:SetOrigin(target:WorldSpaceCenter())
            eff:SetScale(1)
            eff:SetColor(100)
            util.Effect("cball_explode", eff, true, true)
            
            if dmg:GetDamage() <= 0 then return end
        end
    end

    local raw = dmg:GetDamage()
    if raw <= 0 then return end

    -- Не режем наш собственный Soul Burn/Reflect/Cleave
    if BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_SOULBURN)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_REFLECT)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_CLEAVE) then
        return
    end

    local block = GetDamageBlockStats(target)
    if not block then return end

    if math.Rand(0, 1) >= (block.chance or 0) then return end

    local newDmg = math.max(0, raw - (block.amount or 0))
    if newDmg >= raw then return end

    dmg:SetDamage(newDmg)

    -- (опционально) визуальный фидбек — «clang» при блоке
    local eff = EffectData()
    eff:SetOrigin(target:WorldSpaceCenter())
    eff:SetScale(1)
    eff:SetColor(180)
    util.Effect("cball_explode", eff, true, true)
end)

-- Vladmir's Offering / Ristul's Devotion: strongest allied aura wins.
-- Assault Cuirass armor aura: multiple cuirasses never stack.
-- It also takes priority over Vladmir/Ristul armor regeneration only.
timer.Create("Equip_AssaultCuirassAura", 1, 0, function()
    local affected = {}
    for _, owner in ipairs(player.GetAll()) do
        if not IsValid(owner) or not owner:Alive() then continue end
        local hasCuirass = false
        for _, classname in pairs(owner.Equipped or {}) do
            local def = EQUIPMENT.Definitions[classname]
            if def and def.aura_armor_regen then
                hasCuirass = true
                break
            end
        end
        if not hasCuirass then continue end
        -- The wearer's personal Assault Cuirass armor regen also wins
        -- over a Vladmir/Ristul armor aura affecting the same player.
        affected[owner] = true

        for _, ally in ipairs(ents.FindInSphere(owner:GetPos(), 1200)) do
            if not IsValid(ally) or not ally:IsPlayer() or ally == owner or not ally:Alive() then continue end
            if ally:Team() ~= owner:Team() then continue end
            affected[ally] = true
        end
    end

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        ply._BookDotaAssaultAuraActive = affected[ply] or false
        if ply._BookDotaAssaultAuraActive and ply:Alive() and ply:Armor() < 20 then
            ply:SetArmor(math.min(ply:Armor() + 1, 20))
        end
    end
end)

-- Vladmir's Offering / Ristul's Devotion: strongest allied aura wins.
timer.Create("Equip_VladmirAuras", 0.25, 0, function()
    local players = player.GetAll()
    local bestFor = {}
    for _, owner in ipairs(players) do
        if not IsValid(owner) or not owner:Alive() then continue end
        local auraDef
        for _, classname in pairs(owner.Equipped or {}) do
            local def = EQUIPMENT.Definitions[classname]
            if def and def.aura and (not auraDef or (def.aura.tier or 0) > (auraDef.tier or 0)) then
                auraDef = def.aura
            end
        end
        if not auraDef then continue end
        for _, ally in ipairs(ents.FindInSphere(owner:GetPos(), auraDef.radius or 1200)) do
            if not IsValid(ally) or not ally:IsPlayer() or not ally:Alive() then continue end
            if ally:Team() ~= owner:Team() then continue end
            local current = bestFor[ally]
            if not current or (auraDef.tier or 0) > (current.tier or 0) then
                bestFor[ally] = auraDef
            end
        end
    end
    for _, ply in ipairs(players) do
        if IsValid(ply) then ply._BookDotaVladmirAura = bestFor[ply] end
    end
end)

-- Synchronize only the passive auras that currently affect each player.
-- Vladmir is omitted when Ristul fully replaces it; Assault Cuirass remains
-- visible alongside either aura because it only overrides armor regeneration.
local function GetActiveAuraList(ply, players)
    local active = {}
    if ply._BookDotaAssaultAuraActive then
        active.assault_cuirass = true
    end

    local vladmirAura = ply._BookDotaVladmirAura
    if vladmirAura then
        if (vladmirAura.tier or 0) >= 2 then
            active.ristuls_devotion = true
        else
            active.vladmirs_offering = true
        end
    end

    -- Fountain: allied players inside HealRadius receive HP and mana.
    local targetTeam = ply:Team()
    if targetTeam == 2 or targetTeam == 3 then
        for _, fountain in ipairs(ents.FindByClass("thaum_fountain")) do
            if not IsValid(fountain) or not fountain.GetTeamId then continue end
            if fountain:GetTeamId() ~= targetTeam then continue end
            if fountain.Health and fountain:Health() <= 0 then continue end
            local radius = tonumber(fountain.HealRadius) or 305
            if fountain:GetPos():DistToSqr(ply:GetPos()) <= radius * radius then
                active.fountain_regen = true
                break
            end
        end

        -- Captured outposts restore HP to their own team's nearby players.
        for _, outpost in ipairs(ents.FindByClass("thaum_avanpost")) do
            if not IsValid(outpost) or not outpost.GetTeamId then continue end
            if outpost:GetTeamId() ~= targetTeam then continue end
            if outpost.Health and outpost:Health() <= 0 then continue end
            local radius = tonumber(outpost.HealRadius) or 250
            if outpost:GetPos():DistToSqr(ply:GetPos()) <= radius * radius then
                active.outpost_regen = true
                break
            end
        end
    end

    -- Radiance is shown to an enemy hero only while inside an equipped
    -- enemy Radiance owner's actual damage radius.
    if targetTeam == 2 or targetTeam == 3 then
        for _, owner in ipairs(players) do
            if owner == ply or not IsValid(owner) or not owner:Alive() then continue end
            local ownerTeam = owner:Team()
            if (ownerTeam ~= 2 and ownerTeam ~= 3) or ownerTeam == targetTeam then continue end
            local radiance = GetRadianceStats(owner)
            if not radiance then continue end
            local radius = tonumber(radiance.radius) or 200
            if owner:GetPos():DistToSqr(ply:GetPos()) <= radius * radius then
                active.radiance = true
                break
            end
        end
    end

    return active
end

timer.Create("Equip_ActiveAuraHUDSync", 0.25, 0, function()
    local players = player.GetAll()
    for _, ply in ipairs(players) do
        if not IsValid(ply) then continue end
        local active = ply:Alive() and GetActiveAuraList(ply, players) or {}
        local keys = {}
        for id, enabled in pairs(active) do
            if enabled then keys[#keys + 1] = id end
        end
        table.sort(keys)
        local signature = table.concat(keys, "|")
        if signature == (ply._BookDotaActiveAuraSignature or "") then continue end
        ply._BookDotaActiveAuraSignature = signature

        net.Start("Equip_ActiveAuras")
            net.WriteTable(active)
        net.Send(ply)
    end
end)


-- =========================================================
-- Ring of Basilius / team auras: mana regeneration
-- =========================================================
timer.Create("Equip_ManaRegen", 1, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then continue end

        local rate = GetManaRegenPerSec(ply)
        if rate <= 0 then continue end

        ply._ManaRegenAccum = (ply._ManaRegenAccum or 0) + rate
        local add = math.floor(ply._ManaRegenAccum)
        if add <= 0 then continue end
        ply._ManaRegenAccum = ply._ManaRegenAccum - add

        local cur = ply:GetAmmoCount("book_mana")

        -- Cap = роль + mana из экипировки
        local base = GetRoleBase(ply)
        local cap = (base.manaAmmo or 0) + ((ply.EquipBuffs and ply.EquipBuffs.mana) or 0)
        if cap <= 0 then cap = cur + add end

        local newMana = math.min(cur + add, cap)
        if newMana > cur then
            ply:SetAmmo(newMana, "book_mana")
        end
    end
end)

-- =========================================================
-- GEM REGEN: HP / Armor
-- Common gems restore 1 point every 4 seconds.
-- =========================================================
timer.Create("LOTB_GemRegen", 1, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        if not ply:Alive() then
            ply._GemHealthRegenAccum = 0
            ply._GemArmorRegenAccum = 0
            continue
        end
        local buffs = ply.EquipBuffs or {}
        local hpRate = buffs.gemHealthRegen or 0
        if hpRate > 0 then
            ply._GemHealthRegenAccum = (ply._GemHealthRegenAccum or 0) + hpRate
            local add = math.floor(ply._GemHealthRegenAccum)
            if add > 0 then
                ply._GemHealthRegenAccum = ply._GemHealthRegenAccum - add
                ply:SetHealth(math.min(ply:Health() + add, ply:GetMaxHealth()))
            end
        else ply._GemHealthRegenAccum = 0 end
        local armorRate = buffs.gemArmorRegen or 0
        if armorRate > 0 then
            ply._GemArmorRegenAccum = (ply._GemArmorRegenAccum or 0) + armorRate
            local add = math.floor(ply._GemArmorRegenAccum)
            if add > 0 then
                ply._GemArmorRegenAccum = ply._GemArmorRegenAccum - add
                ply:SetArmor(math.min(ply:Armor() + add, ply:GetMaxArmor()))
            end
        else ply._GemArmorRegenAccum = 0 end
    end
end)

-- =========================================================
-- ARMLET: трекинг последнего крупного урона (> 8)
--   Считаем фактический HP-дифф раз в тик — так «−8 HP»
--   от Armlet'а не считается как «полученный урон».
-- =========================================================
timer.Create("Equip_ArmletDamageTick", 0.1, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then
            ply._ArmletLastHp = nil
            continue
        end

        local hp = ply:Health()
        local prev = ply._ArmletLastHp

        if prev and hp < prev then
            local dmg = prev - hp
            if dmg > 8 then
                -- Большой удар — обновляем метку
                ply._ArmletLastBigDamage = CurTime()
            end
        end

        ply._ArmletLastHp = hp
    end
end)

-- =========================================================
-- ARMLET OF MORDIGGIAN
--   Активируется, если за последние 5с был урон > 8.
--   Активна: −2 HP/сек, но пока HP > 10.
--   Если HP ≤ 10 — выключается, пока снова не получит > 8.
-- =========================================================
-- =========================================================
-- ARMLET / SABATONS OF MORDIGGIAN
-- =========================================================
timer.Create("Equip_ArmletTick", 0.25, 0, function()
    local now = CurTime()

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then
            ply._ArmletActive = false
            ply._SabatonsActive = false

            if IsValid(ply) then
                EQUIPMENT.RemovePhasedMovement(ply, "sabatons_of_mordiggian")
                ply:SetNWBool("BookDota_SabatonsActive", false)
            end

            continue
        end

        ------------------------------------------------------
        -- SABATONS OF MORDIGGIAN
        ------------------------------------------------------
        local sab = GetSabatonsStats(ply)

        if sab then
            -- Обычный Armlet при Sabatons полностью отключён
            ply._ArmletActive = false

            if ply._SabatonsActive then
                -- Проверка минимального здоровья
                if ply:Health() <= (sab.hp_min or 10) then
                    ply._SabatonsActive = false
                    EQUIPMENT.RemovePhasedMovement(ply, "sabatons_of_mordiggian")
                    ply:SetNWBool("BookDota_SabatonsActive", false)
                    ply._SabatonsLastDrain = 0
                else
                    -- Потеря HP раз в секунду
                    ply._SabatonsLastDrain = ply._SabatonsLastDrain or now

                    if now - ply._SabatonsLastDrain >= 1 then
                        ply._SabatonsLastDrain = now

                        local newHp = math.max(
                            ply:Health() - (sab.hp_drain_per_sec or 5),
                            1
                        )

                        ply:SetHealth(newHp)

                        -- Автоматическое выключение при низком HP
                        if newHp <= (sab.hp_min or 10) then
                            ply._SabatonsActive = false
                            EQUIPMENT.RemovePhasedMovement(ply, "sabatons_of_mordiggian")
                            ply:SetNWBool("BookDota_SabatonsActive", false)
                            ply._SabatonsLastDrain = 0
                        end
                    end
                end
            else
                ply._SabatonsLastDrain = 0
            end

            continue
        end

        ------------------------------------------------------
        -- ЕСЛИ SABATONS СНЯТЫ
        ------------------------------------------------------
        if ply._SabatonsActive then
            ply._SabatonsActive = false
            EQUIPMENT.RemovePhasedMovement(ply, "sabatons_of_mordiggian")
            ply:SetNWBool("BookDota_SabatonsActive", false)
        end

        ------------------------------------------------------
        -- ОБЫЧНЫЙ ARMLET OF MORDIGGIAN
        ------------------------------------------------------
        local arm = GetArmletStats(ply)

        if not arm then
            ply._ArmletActive = false
            continue
        end

        local window = arm.no_damage_window or 5
        local last = ply._ArmletLastBigDamage or 0

        local wantActive = (now - last <= window)

        if ply:Health() <= (arm.hp_min or 10) then
            ply._ArmletActive = false
            ply._ArmletLastBigDamage = 0
        else
            ply._ArmletActive = wantActive
        end

        if ply._ArmletActive then
            ply._ArmletLastDrain = ply._ArmletLastDrain or 0

            if now - ply._ArmletLastDrain >= 1 then
                ply._ArmletLastDrain = now

                local newHp = math.max(
                    ply:Health() - (arm.hp_drain_per_sec or 2),
                    1
                )

                ply:SetHealth(newHp)

                if newHp <= (arm.hp_min or 10) then
                    ply._ArmletActive = false
                    ply._ArmletLastBigDamage = 0
                end
            end
        else
            ply._ArmletLastDrain = 0
        end
    end
end)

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
--   • По защищённым постройкам (tower/fountain в режиме
--     неуязвимости) урон не применяется — проверяем HP-дифф
--     в следующем кадре и, если HP не изменился, отменяем пакет.
-- =========================================================
hook.Add("EntityTakeDamage", "BookDota_NotifyHit", function(target, dmg)
    if not IsValid(target) then return end

    -- Крипы, камни и башни отправляют собственные флоутеры.
    local targetClass = target:GetClass()
    if target.CreepClass or targetClass == "book_dota_rock" or targetClass == "thaum_tower" then return end

    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) then return end
    if attacker == target then return end

    -- Эхо-урон не показываем
    if BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_SOULBURN)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_REFLECT)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_CLEAVE)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_MAGIC_PROC) then return end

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
-- ORB OF FROST: раз в 6с атака >8 урона замедляет на 12% на 3с
-- =========================================================
hook.Add("EntityTakeDamage", "Equip_OrbOfFrost", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if IsNormalDebuffBlocked(target) then return end
    if BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_MAGIC_PROC) then return end
    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) or not attacker:IsPlayer() then return end
    if attacker == target then return end
    if not attacker.Equipped then return end

    local raw = dmg:GetDamage()
    if raw < 8 then return end

    -- Найти Orb of Frost
    local frost = nil
    for _, classname in pairs(attacker.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.frost_slow then
            frost = def.frost_slow
            break
        end
    end
    if not frost then return end

    attacker._nextFrostProc = attacker._nextFrostProc or 0
    if CurTime() < attacker._nextFrostProc then return end
    if raw < (frost.min_damage or 8) then return end

    attacker._nextFrostProc = CurTime() + (frost.interval or 6)

    local pct = (frost.slow_percent or 12) / 100
    local oldWalk = target:GetWalkSpeed()
    local oldRun  = target:GetRunSpeed()
    local mult = 1 - pct
    target:SetWalkSpeed(oldWalk * mult)
    target:SetRunSpeed(oldRun  * mult)

    -- Сохраняем в _SpeedExternal, чтобы таймер скорости не сбросил
    target._SpeedExternal = target._SpeedExternal or { walk = 0, run = 0 }
    target._SpeedExternal.walk = target._SpeedExternal.walk + (oldWalk * mult - oldWalk)
    target._SpeedExternal.run  = target._SpeedExternal.run  + (oldRun  * mult - oldRun)
    local frostToken = {}
    target._OrbFrostToken = frostToken
    local frostWalkDelta = oldWalk * mult - oldWalk
    local frostRunDelta = oldRun * mult - oldRun
    RegisterNormalDebuff(target, "orb_frost_slow", function()
        if not IsValid(target) or target._OrbFrostToken ~= frostToken then return end
        target._OrbFrostToken = nil
        target._SpeedExternal = target._SpeedExternal or { walk = 0, run = 0 }
        target._SpeedExternal.walk = target._SpeedExternal.walk - frostWalkDelta
        target._SpeedExternal.run = target._SpeedExternal.run - frostRunDelta
        if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end
    end)

    target:EmitSound(frost.sound or "dota/Items_item_diffusalblade.ogg", 100, 100)

    -- Визуал: голубой
    local eff = EffectData()
    eff:SetOrigin(target:WorldSpaceCenter())
    eff:SetScale(1)
    eff:SetColor(120)
    util.Effect("cball_explode", eff, true, true)

    timer.Simple(frost.duration or 3, function()
        if not IsValid(target) or target._OrbFrostToken ~= frostToken then return end
        target._OrbFrostToken = nil
        UnregisterNormalDebuff(target, "orb_frost_slow")
        target._SpeedExternal = target._SpeedExternal or { walk = 0, run = 0 }
        target._SpeedExternal.walk = target._SpeedExternal.walk - frostWalkDelta
        target._SpeedExternal.run = target._SpeedExternal.run - frostRunDelta
        if EQUIPMENT.RecomputeSpeed then EQUIPMENT.RecomputeSpeed(target) end
    end)
end)

-- =========================================================
-- ORB OF VENOM: раз в 6с атака >12 урона травит на 6 dmg/s × 4s
-- =========================================================
hook.Add("EntityTakeDamage", "Equip_OrbOfVenom", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if IsNormalDebuffBlocked(target) then return end
    if BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_MAGIC_PROC) then return end
    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) or not attacker:IsPlayer() then return end
    if attacker == target then return end
    if not attacker.Equipped then return end

    local raw = dmg:GetDamage()

    local venom = nil
    for _, classname in pairs(attacker.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.venom then
            venom = def.venom
            break
        end
    end
    if not venom then return end
    if raw < (venom.min_damage or 12) then return end

    attacker._nextVenomProc = attacker._nextVenomProc or 0
    if CurTime() < attacker._nextVenomProc then return end

    attacker._nextVenomProc = CurTime() + (venom.interval or 6)

    local dps = venom.damage_per_sec or 6
    local dur = venom.duration or 4
    local ticks = math.floor(dur)

    -- Не стакаем: если уже отравлен — продлеваем
    local timerName = "Equip_Venom_" .. target:SteamID64()
    timer.Remove(timerName)
    local venomToken = {}
    target._VenomToken = venomToken
    SetEquipmentStatus(target, "venom", "Orb of Venom: Poison", dur, Color(100, 220, 90, 255))
    RegisterNormalDebuff(target, "venom", function()
        if not IsValid(target) or target._VenomToken ~= venomToken then return end
        target._VenomToken = nil
        ClearEquipmentStatus(target, "venom")
        timer.Remove(timerName)
    end)

    local tickFn = function()
        if not IsValid(target) or not target:Alive() then
            timer.Remove(timerName)
            return
        end
        local dmgInfo = DamageInfo()
        dmgInfo:SetDamage(dps)
        dmgInfo:SetAttacker(attacker)
        dmgInfo:SetInflictor(attacker)
        dmgInfo:SetDamageType(DMG_POISON)
        BOOK_DOTA.SetDamageType(dmgInfo, BOOK_DOTA.DAMAGE_TYPES.MAGICAL)
        BOOK_DOTA.AddDamageFlag(dmgInfo, DMG_CUSTOM_SOULBURN)  -- чтобы не бустить
        target:TakeDamageInfo(dmgInfo)

        -- Визуал (зелёный)
        local eff = EffectData()
        eff:SetOrigin(target:WorldSpaceCenter() + VectorRand() * 10)
        eff:SetScale(0.5)
        eff:SetColor(60)
        util.Effect("cball_explode", eff, true, true)
    end

    timer.Create(timerName, 1, ticks, function()
        if not IsValid(target) or target._VenomToken ~= venomToken then
            timer.Remove(timerName)
            return
        end
        tickFn()
    end)
    timer.Simple(dur + 0.1, function()
        if not IsValid(target) or target._VenomToken ~= venomToken then return end
        target._VenomToken = nil
        ClearEquipmentStatus(target, "venom")
        UnregisterNormalDebuff(target, "venom")
    end)
    target:EmitSound(venom.sound or "dota/Items_item_diffusalblade.ogg", 100, 100)
end)

-- =========================================================
-- BLAST RIG: при получении урона даёт 100% evasion на 1с
-- =========================================================
hook.Add("EntityTakeDamage", "Equip_BlastRig", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if not target.Equipped then return end

    local br = nil
    for _, classname in pairs(target.Equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.blast_rig then
            br = def.blast_rig
            break
        end
    end
    if not br then return end

    if dmg:GetDamage() <= 0 then return end

    target._nextBlastRigProc = target._nextBlastRigProc or 0
    if CurTime() < target._nextBlastRigProc then return end

    target._nextBlastRigProc  = CurTime() + (br.cooldown or 6)
    target._EvasionBonusUntil = CurTime() + (br.duration or 1)
    target._EvasionBonusPercent = br.evasion_percent or 100

    target:EmitSound(br.sound or "dota/Ui_magic_immune.ogg", 100, 100)

    local eff = EffectData()
    eff:SetOrigin(target:WorldSpaceCenter())
    eff:SetScale(1.5)
    eff:SetColor(200)
    util.Effect("cball_explode", eff, true, true)
end)

-- =========================================================
-- WEIGHTED DICE: шанс +2g при получении >= 10g за раз
--   Перехватываем существующий NotifyGoldGain.
-- =========================================================
if BOOK_DOTA and BOOK_DOTA.NotifyGoldGain then
    local origNotifyGoldGain = BOOK_DOTA.NotifyGoldGain

    function BOOK_DOTA:NotifyGoldGain(ply, amount)
        if IsValid(ply) and ply:IsPlayer() then
            amount = math.floor(tonumber(amount) or 0)

            if amount >= 10 and ply.Equipped then
                local wd = nil
                for _, classname in pairs(ply.Equipped) do
                    local def = EQUIPMENT.Definitions[classname]
                    if def and def.weighted_dice then
                        wd = def.weighted_dice
                        break
                    end
                end

                if wd and math.Rand(0, 1) < (wd.chance or 0.5) then
                    local bonus = wd.bonus_gold or 2
                    local S = BOOK_DOTA.State and BOOK_DOTA.State.players
                    local data = S and S[ply:SteamID64()]
                    if data then
                        data.gold = (data.gold or 0) + bonus

                        -- Отдельный флоутер бонуса
                        net.Start("BookDota_GoldGain")
                            net.WriteUInt(bonus, 16)
                        net.Send(ply)
                        ply:EmitSound("dota/ui_coins.ogg", 75, 115)
                    end
                end
            end
        end

        -- Вызываем оригинал (флоутер основного золота)
        origNotifyGoldGain(self or BOOK_DOTA, ply, amount)
    end
end

-- =========================================================
-- EVASION: уклонение от ЛЮБОГО урона (башни, крипы, снаряды, способности)
-- Работает на любой EntityTakeDamage по игроку, у которого есть evasion.
-- True Strike атакующего-игрока (из предметов) игнорирует уклонение.
-- =========================================================
hook.Add("EntityTakeDamage", "Equip_EvasionProc", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if not target:Alive() then return end
    -- Bloodthorn не даёт уклоняться
    if target._BloodthornDebuffUntil and CurTime() < target._BloodthornDebuffUntil then
        return
    end
    -- Не обрабатываем "внутренний" урон, чтобы избежать бесконечной рекурсии
    if BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_SOULBURN)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_REFLECT)
        or BOOK_DOTA.HasDamageFlag(dmg, DMG_CUSTOM_CLEAVE) then return end

    -- Берём уклонение игрока (уже учитывает предметы + Blast Rig)
    local evasion = GetEvasionStats(target)
    if evasion <= 0 then return end

    -- Игнорируем урон, который не идёт от врага
    -- (свой урон по себе, friendly fire, world и т.п.)
    local attacker = dmg:GetAttacker()
    if IsValid(attacker) and attacker == target then return end

    -- Если атакующий — игрок, проверяем True Strike
    if IsValid(attacker) and attacker:IsPlayer() then
        local ts = GetTrueStrike(attacker)
        if ts > 0 and math.Rand(0, 1) < ts then
            return -- True Strike: уклонение не работает
        end
    end

    -- Ролл на уклонение
    if math.Rand(0, 1) < (evasion / 100) then
        -- Уклонение сработало
        dmg:SetDamage(0)
        dmg:SetDamageForce(Vector(0, 0, 0))

        SendDamageTag(target, "MISS!")

        -- Флоутер "MISS" для атакующего-игрока и для цели-игрока
        if IsValid(attacker) and attacker:IsPlayer() then
            net.Start("BookDota_DamageHit")
                net.WriteEntity(target)
                net.WriteEntity(attacker)
                net.WriteUInt(0, 16)
                net.WriteBool(false)
            net.Send(attacker)
        end

        net.Start("BookDota_DamageHit")
            net.WriteEntity(target)
            net.WriteEntity(IsValid(attacker) and attacker or target)
            net.WriteUInt(0, 16)
            net.WriteBool(true)
        net.Send(target)

        return true -- блокируем дальнейшую обработку урона
    end
end)

-- =========================================================
-- ЦЕННОСТЬ ИГРОКА: сумма цен проданного оружия (SWEP) +
-- проданной экипировки (EQUIPMENT.ShopPrices).
-- "Цена продажи" = 60% от цены магазина (как в GetWeaponSellPrice
-- / GetEquipmentSellPrice), чтобы ценность совпадала с тем, что
-- игрок реально мог бы получить обратно.
-- =========================================================
-- =========================================================
-- NETWORTH ИГРОКА: сумма цен оружия (SWEP) + цен экипировки
-- (надетой + в инвентаре) + золото на руках.
-- Цены — магазинные (а не sell), т.к. это "во что игрок вложился".
-- =========================================================
function EQUIPMENT.GetWeaponValueForPrice(classname)
    if not classname or classname == "" then return 0 end
    local base = nil
    if BOOK_DOTA and BOOK_DOTA.CUSTOM_PRICES and BOOK_DOTA.CUSTOM_PRICES[classname] then
        base = BOOK_DOTA.CUSTOM_PRICES[classname]
    end
    if not base then
        local stored = weapons.GetStored(classname)
        if stored and stored.Price and isnumber(stored.Price) and stored.Price > 0 then
            base = stored.Price
        end
    end
    if not base or base <= 0 then base = 100 end
    return base
end

function EQUIPMENT.GetEquipmentValueForPrice(classname)
    if not classname or classname == "" then return 0 end
    local base = EQUIPMENT.ShopPrices and EQUIPMENT.ShopPrices[classname]
    if not base or base <= 0 then return 0 end
    return base
end

-- Возвращает суммарный networth: оружие + экипировка + золото
function EQUIPMENT.GetPlayerNetworth(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return 0 end

    local total = 0

    -- 1) Оружие (SWEP в руках/рюкзаке)
    for _, wep in ipairs(ply:GetWeapons()) do
        if not IsValid(wep) then continue end
        local class = wep:GetClass()
        if class == "weapon_book_throwing_kniver" then continue end
        total = total + EQUIPMENT.GetWeaponValueForPrice(class)
    end

    -- 2) Надетая экипировка (нейтральные — 0g, не считаем)
    if ply.Equipped then
        for _, class in pairs(ply.Equipped) do
            local def = EQUIPMENT.Definitions[class]
            if not def then continue end
            if def.neutral then continue end
            total = total + EQUIPMENT.GetEquipmentValueForPrice(class)
        end
    end

    -- 3) Экипировка в инвентаре
    if ply.EquipInventory then
        for _, class in ipairs(ply.EquipInventory) do
            local def = EQUIPMENT.Definitions[class]
            if not def then continue end
            if def.neutral then continue end
            total = total + EQUIPMENT.GetEquipmentValueForPrice(class)
        end
    end

    -- 4) Золото на руках
    local data = BOOK_DOTA
        and BOOK_DOTA.State
        and BOOK_DOTA.State.players
        and BOOK_DOTA.State.players[ply:SteamID64()]
    if data and data.gold then
        total = total + data.gold
    end

    return total
end

-- =========================================================
-- SILENCE: Orchid / Bloodthorn запрещают применять книги
--   • Пока висит _SoulBurnDebuffUntil (Orchid) или
--     _BloodthornDebuffUntil (Bloodthorn) — игрок не может
--     использовать SWEP'ы на базе weapon_book_base.
--   • Блокируем LMB/RMB через SWEP:PrimaryAttack/SecondaryAttack
--     (перехват в PlayerBindPress ненадёжен: SWEP успевает
--     отработать до того, как мы «съедим» нажатие).
-- =========================================================

local SILENCE_SUBCATEGORIES = {
    Combat    = true,
    Support   = true,
    Agility   = true,
    Summoning = true,
    -- добавляй сюда новые подкатегории книг, которые должен
    -- блокировать Orchid/Bloodthorn
}

local function IsPlayerSilenced(ply)
    if not IsValid(ply) then return false end
    local now = CurTime()
    if ply._SoulBurnDebuffUntil and now < ply._SoulBurnDebuffUntil then
        return true, "Orchid Malevolence"
    end
    if ply._BloodthornDebuffUntil and now < ply._BloodthornDebuffUntil then
        return true, "Bloodthorn"
    end
    return false
end

-- Универсальный «глушитель» для книг
local function SilenceBook(ply, wep)
    if not IsValid(ply) or not IsValid(wep) then return false end
    if wep.Base ~= "weapon_book_base" then return false end
    if wep.SubCategory and not SILENCE_SUBCATEGORIES[wep.SubCategory] then
        return false -- эту подкатегорию не глушим
    end

    local silenced, source = IsPlayerSilenced(ply)
    if not silenced then return false end

    -- КД, чтобы не спамить звуком/чатом каждый кадр
    ply._nextSilenceMsg = ply._nextSilenceMsg or 0
    if CurTime() >= ply._nextSilenceMsg then
        ply._nextSilenceMsg = CurTime() + 1.0
        ply:ChatPrint(string.format("You are silenced — cannot cast books!", source))
        ply:EmitSound("dota/Ui_deny_mana.ogg", 100, 100)
    end
    return true
end

-- Перехватываем PrimaryAttack / SecondaryAttack у всех книг.
-- Делаем это хуком на SWEP-таблицу: у каждого экземпляра
-- есть метод, но проще всего обернуть через хук PlayerBindPress
-- + Think-проверку активного оружия.
--
-- Надёжный путь: SWEP:PrimaryAttack всё равно проверяет
-- self:GetNextPrimaryFire() и вызывает свой ApplyEffect.
-- Мы добавим глобальный хук, который «съедает» атаку, если
-- игрок под silence и в руках книга.
hook.Add("PlayerBindPress", "Equip_BookSilence", function(ply, bind, pressed)
    if not pressed then return end
    if bind ~= "+attack" and bind ~= "+attack2" then return end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return end
    if wep.Base ~= "weapon_book_base" then return end
    if wep.SubCategory and not SILENCE_SUBCATEGORIES[wep.SubCategory] then return end

    local silenced = IsPlayerSilenced(ply)
    if not silenced then return end

    ply._nextSilenceMsg = ply._nextSilenceMsg or 0
    if CurTime() >= ply._nextSilenceMsg then
        ply._nextSilenceMsg = CurTime() + 1.0
        local _, src = IsPlayerSilenced(ply)
        ply:ChatPrint(string.format("You are silenced — cannot cast books!", src or "Silence"))
        ply:EmitSound("dota/Ui_deny_mana.ogg", 100, 100)
    end

    return true -- съедаем нажатие, книга не активируется
end)

-- Дополнительно: некоторые книги используют Reload (открытие меню).
-- Оставляем Reload рабочим — это не «применение» способности,
-- но если хочешь глушить и его — раскомментируй:
-- hook.Add("PlayerBindPress", "Equip_BookSilenceReload", function(ply, bind, pressed)
--     if not pressed or bind ~= "+reload" then return end
--     local wep = ply:GetActiveWeapon()
--     if not IsValid(wep) or wep.Base ~= "weapon_book_base" then return end
--     if IsPlayerSilenced(ply) then return true end
-- end)

-- =========================================================
-- GHOST SCEPTER: cannot deal physical damage; takes physical immunity
-- and 30% increased magical/pure damage.
-- =========================================================
hook.Add("EntityTakeDamage", "BookDota_GhostScepterDamageFilter", function(target, dmg)
    local damageType = BOOK_DOTA.GetDamageType(dmg)

    -- Resolve the player responsible for the damage. This also covers
    -- owned projectiles and entities whose attacker is not set directly.
    local function FindDamagePlayer(...)
        local queue = { ... }
        local seen = {}

        while #queue > 0 do
            local ent = table.remove(queue, 1)
            if not IsValid(ent) or seen[ent] then continue end
            seen[ent] = true

            if ent:IsPlayer() then return ent end

            local owner
            if ent.GetOwner then owner = ent:GetOwner() end
            if IsValid(owner) and owner ~= ent then queue[#queue + 1] = owner end

            if IsValid(ent.Owner) and ent.Owner ~= ent then
                queue[#queue + 1] = ent.Owner
            end
            if ent.GetCreator then
                local creator = ent:GetCreator()
                if IsValid(creator) and creator ~= ent then
                    queue[#queue + 1] = creator
                end
            end
        end

        return nil
    end

    -- A player in Ghost Form cannot deal physical damage through
    -- melee, ranged weapons, projectiles, or other owned damage entities.
    if damageType == BOOK_DOTA.DAMAGE_TYPES.PHYSICAL then
        local attacker = FindDamagePlayer(dmg:GetAttacker(), dmg:GetInflictor())
        if IsValid(attacker) and (attacker._GhostScepterUntil or 0) > CurTime() then
            dmg:SetDamage(0)
            dmg:SetDamageForce(vector_origin)
            return true
        end
    end

    -- Incoming damage modifiers apply only while the victim is in Ghost Form.
    if not IsValid(target) or not target:IsPlayer() then return end
    if (target._GhostScepterUntil or 0) <= CurTime() then return end

    -- Physical damage is fully ignored.
    if damageType == BOOK_DOTA.DAMAGE_TYPES.PHYSICAL then
        dmg:SetDamage(0)
        dmg:SetDamageForce(vector_origin)
        return true
    end

    -- Magical and pure damage pass through with 30% increased damage.
    if damageType == BOOK_DOTA.DAMAGE_TYPES.MAGICAL
        or damageType == BOOK_DOTA.DAMAGE_TYPES.PURE then
        dmg:SetDamage(dmg:GetDamage() * 1.3)
    end
    -- Damage without an explicit mode type remains unchanged.
end)
