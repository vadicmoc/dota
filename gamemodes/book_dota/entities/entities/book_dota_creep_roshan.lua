AddCSLuaFile()

ENT.Base      = "book_dota_creep_base"
ENT.PrintName = "Roshan"
ENT.Spawnable = false

ENT.CreepClass     = "book_dota_creep_roshan"
ENT.AttackActivity = ACT_GMOD_GESTURE_MELEE_SHOVE_1HAND
ENT.AttackSound    = "dota/Physics_damage_player_melee0" .. math.random(1, 4) .. ".ogg"

-- Рошан — милишник, поэтому ProjectileClass не задаём

-- =========================================================
-- Накопление урона по одной цели
--   1-й удар: 20, 2-й: 23, 3-й: 26, ... кап 45
-- =========================================================
ENT.BaseDamage = 21
ENT.DamageStep = 3
ENT.MaxDamage  = 42

-- =========================================================
-- Стан
-- =========================================================
ENT.StunChance     = 0.15   -- 15%
ENT.StunDuration   = 1    -- физический стан (Freeze)
ENT.FreezeDuration = 1     -- «заморозка»: замедление + подсветка

-- =========================================================
-- Инициализация
-- =========================================================
-- Масштаб модели и хитбокса (1 = обычный, 2 = вдвое больше)
ENT.ModelScale = 2.1

function ENT:Initialize()
    self.BaseClass.Initialize(self)

    self._attackTarget = nil
    self._attackStacks = 0

    -- Реген
    self._lastDamageAt  = CurTime()
    self._nextRegenTick = 0

    -- Перехват SetHealth: уменьшение HP = получен урон
    local oldSetHealth = self.SetHealth
    self.SetHealth = function(ent, hp)
        local prev = ent:Health()
        oldSetHealth(ent, hp)
        if prev and hp < prev then
            ent._lastDamageAt = CurTime()
        end
    end

    -- =========================================================
    -- Увеличение модели + хитбокса
    -- =========================================================
    self:SetModelScale(self.ModelScale, 0)

    -- Пересчитываем коллизию под новый масштаб.
    -- SetHullSizeNormal работает только для базовой модели,
    -- поэтому задаём bounds вручную, умножая исходные на масштаб.
    local mins, maxs = self:GetCollisionBounds()
    -- GetCollisionBounds уже отдаёт текущие (масштабированные) значения
    -- после SetModelScale, но на всякий случай берём их заново:
    self:SetCollisionBounds(mins, maxs)

    -- Физический объект (если есть)
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableGravity(true)
        phys:Wake()
    end

    -- Обновим локомотив: скорость/шаг тоже стоит чуть поднять,
    -- чтобы Рошан не «зависал» на мелких уступах из-за крупного хитбокса
if self.loco then
    self.loco:SetStepHeight(80)
    self.loco:SetJumpHeight(220)
end
	
	if SERVER then
    timer.Create("BookDota_RoshanRegen", 1, 0, function()
        for _, ent in ipairs(ents.FindByClass("book_dota_creep_roshan")) do
            if not IsValid(ent) then continue end
            if ent._dying then continue end
            if not ent.Health or ent:Health() <= 0 then continue end

            local lastDmg = ent._lastDamageAt or 0
            if CurTime() - lastDmg < 5 then continue end

            local maxHP = ent.MaxHealth or ent:Health()
            local newHP = math.min(ent:Health() + 5, maxHP)
            if newHP > ent:Health() then
                ent:SetHealth(newHP)
                if ent.SyncHealth then ent:SyncHealth() end
            end
        end
    end)          -- ← закрывает function() внутри timer.Create
    end           -- ← НОВОЕ: закрывает if SERVER then
end               -- ← НОВОЕ: закрывает function ENT:Initialize()


-- =========================================================
-- Переопределяем DoAttack: считаем стаки и наносим урон
-- =========================================================
function ENT:DoAttack(ent)
    if CurTime() < self.NextAttack then return end
    if not IsValid(ent) then return end

    self.NextAttack = CurTime() + self.AttackInterval

    if IsValid(self.loco) then
        self.loco:FaceTowards(ent:GetPos())
    end

    -- Сброс стаков, если цель сменилась
    if self._attackTarget ~= ent then
        self._attackTarget = ent
        self._attackStacks = 0
    end

    -- Считаем урон: 20, 23, 26, ... cap 45
    self._attackStacks = (self._attackStacks or 0) + 1
    local dmgAmount = math.min(
        self.BaseDamage + (self._attackStacks - 1) * self.DamageStep,
        self.MaxDamage
    )

    self:RestartGesture(self.AttackActivity)
    self:EmitSound(self.AttackSound, 100, 80)

    -- Ролл стана (один раз на удар)
    local applyStun = math.Rand(0, 1) < self.StunChance

    timer.Simple(0.2, function()
        if not IsValid(self) or not IsValid(ent) then return end
        if ent._dying then return end
        if self:GetPos():Distance(ent:GetPos()) > (self.AttackRange + 40) then return end

        -- Урон
        local dmg = DamageInfo()
        dmg:SetDamage(dmgAmount)
        dmg:SetAttacker(self)
        dmg:SetInflictor(self)
        dmg:SetDamageType(DMG_SLASH)
        BOOK_DOTA.SetDamageType(dmg, BOOK_DOTA.DAMAGE_TYPES.PHYSICAL)
        dmg:SetDamagePosition(ent:WorldSpaceCenter())
        ent:TakeDamageInfo(dmg)

        -- Стан только по игрокам и только живым
        if applyStun and ent:IsPlayer() and ent:Alive() then
            self:ApplyRoshanStun(ent)
        end
    end)
end

-- =========================================================
-- Стан: 1.5 сек физический Freeze + 15 сек «заморозка»
-- =========================================================
function ENT:ApplyRoshanStun(ply)
    if not IsValid(ply) then return end

    -- Иммунитет: не накладываем повторно, пока действует текущий
    if ply._roshanStunned then return end
    ply._roshanStunned = true

    -- Сохраняем исходные скорости (чтобы вернуть именно их)
    if not ply._roshanOrigSpeeds then
        ply._roshanOrigSpeeds = {
            walk = ply:GetWalkSpeed(),
            run  = ply:GetRunSpeed(),
        }
    end

    -- === 1. Физический стан ===
    ply:Freeze(true)

    ply:EmitSound(
        "dota/Physics_damage_player_tower_projectile0" ..
        math.random(1, 4) .. ".ogg",
        90, 90
    )

    local eff = EffectData()
    eff:SetOrigin(ply:WorldSpaceCenter())
    eff:SetScale(1.5)
    util.Effect("cball_explode", eff, true, true)

    timer.Simple(self.StunDuration, function()
        if IsValid(ply) then
            ply:Freeze(false)
        end
    end)

    -- === 2. «Заморозка» на 15 сек: замедление + синяя подсветка ===
    ply:SetWalkSpeed(60)
    ply:SetRunSpeed(60)

 

    -- Снятие через 15 сек
    timer.Simple(self.FreezeDuration, function()
        if not IsValid(ply) then return end

        local orig = ply._roshanOrigSpeeds or { walk = 400, run = 400 }
        ply:SetWalkSpeed(orig.walk)
        ply:SetRunSpeed(orig.run)

      

        ply._roshanStunned = false
        ply._roshanOrigSpeeds = nil
    end)
end

-- =========================================================
-- Сброс стаков, если цель потеряна (на всякий случай)
-- =========================================================
function ENT:IsEnemyAlive(enemy)
    if self._attackTarget and enemy ~= self._attackTarget then
        -- цель сменилась вне DoAttack — сбросим при следующем ударе
    end
    return self.BaseClass.IsEnemyAlive(self, enemy)
end

-- =========================================================
-- Смерть: спавним Heart of Roshan + вызываем базовую смерть
-- =========================================================
function ENT:Die(dmg)
    if self._dying then return end

    local dropPos = self:WorldSpaceCenter()
    local dropAng = Angle(0, math.random(0, 360), 0)

    local heart = ents.Create("heart_of_roshan")
    if IsValid(heart) then
        heart:SetPos(dropPos)
        heart:SetAngles(dropAng)
        heart:Spawn()
        heart:Activate()
    end

    -- Roshan also drops 3-5 random gemstones.
    -- Common rarity is excluded: Uncommon, Rare, Epic or Legendary only.
    local gemColors = { "red", "blue", "green", "yellow" }
    local gemRarities = {
        { rarity = "uncommon", weight = 25 },
        { rarity = "rare", weight = 10 },
        { rarity = "epic", weight = 4 },
        { rarity = "legendary", weight = 1 },
    }

    local totalWeight = 0
    for _, entry in ipairs(gemRarities) do
        totalWeight = totalWeight + entry.weight
    end

    for i = 1, math.random(3, 5) do
        local roll = math.random(1, totalWeight)
        local selectedRarity = "uncommon"

        for _, entry in ipairs(gemRarities) do
            roll = roll - entry.weight
            if roll <= 0 then
                selectedRarity = entry.rarity
                break
            end
        end

        local pickup = ents.Create("book_dota_gem_pickup")
        if IsValid(pickup) then
            pickup:SetPos(dropPos + VectorRand() * 28 + Vector(0, 0, 16))
            pickup:SetAngles(Angle(0, math.random(0, 359), 0))
            pickup.GemColor = gemColors[math.random(#gemColors)]
            pickup.GemRarity = selectedRarity
            pickup:Spawn()
            pickup:Activate()
        end
    end

    self.BaseClass.Die(self, dmg)
end