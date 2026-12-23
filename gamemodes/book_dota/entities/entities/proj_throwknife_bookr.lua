AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "ent_book_sck_base"
ENT.PrintName = "Rusty Knife"
ENT.Author = "Vadicmoc"
ENT.Category = "Library of the Banished"
ENT.SubCategory = "Thaumaturgy"
ENT.Spawnable = false
ENT.AdminOnly = false

ENT.Model = "models/props_junk/GlassBottle01a.mdl"
ENT.WElements = {
    ["1415141"]        = { type = "Model", model = "models/hunter/triangles/025x025mirrored.mdl", bone = "static_prop", rel = "element_name_c", pos = Vector(0, 0.097, 4), angle = Angle(-90, 90, 0), size = Vector(0.6, 0.1, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
    ["element_name1_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "static_prop", rel = "element_name_c", pos = Vector(0.064, -0.772, -1.057), angle = Angle(90, 90, 0), size = Vector(0.05, 0.05, 0.02), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
    ["element_name_c"]  = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "static_prop", rel = "", pos = Vector(-0.09, 0, -3.968), angle = Angle(0, 0, 0), size = Vector(0.03, 0.03, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
}

ENT.WElementsJiggle = {
    ["Base"] = true,
}

function ENT:SetupDataTables()
    self:NetworkVar("Entity", 0, "OwnerPlayer")
    self:NetworkVar("Int", 0, "KnifeDamage")
end

-- =========================================================
-- СЕРВЕР
-- =========================================================
if SERVER then

function ENT:Initialize()
    self:SetModel(self.Model)

    self:PhysicsInit(SOLID_NONE)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_NONE)
    self:SetCollisionGroup(COLLISION_GROUP_NONE)
    self:SetNotSolid(true)
    self:DrawShadow(false)
self:SetMaterial("Models/effects/vol_light001")

    self.Damage = self.Damage or 35
    self.Speed = self.Speed or 2200
    self.Gravity = self.Gravity or 0.3
    self.HitOnce = false

    self.Direction = self.Direction or self:GetAngles():Forward()
	 local ang = self.Direction:Angle()
    ang:RotateAroundAxis(ang:Up(), 180)
    self:SetAngles(ang)
    self.StartTime = CurTime()
    self.FallSpeed = 0
    self.IgnoreOwnerUntil = CurTime() + 0.15

    -- ФИКС: горлышко вперёд уже на спавне
    local ang = self.Direction:Angle()
    ang:RotateAroundAxis(ang:Right(), 90)
    self:SetAngles(ang)

    self:SetKnifeDamage(self.Damage)

    timer.Simple(10, function()
        if IsValid(self) then
            self:Remove()
        end
    end)
end
    -- Единая точка урона
    ---------------------------------------------------------
    function ENT:DoHit(target, hitPos, hitNormal)
        if self.HitOnce then return end
        if not IsValid(target) then return end

        local owner = self:GetPhysicsAttacker()
        if not IsValid(owner) then owner = self:GetOwnerPlayer() end

        self.HitOnce = true

        local dmg = DamageInfo()
        dmg:SetDamage(self.Damage)
        dmg:SetAttacker(IsValid(owner) and owner or self)
        dmg:SetInflictor(self)
        dmg:SetDamageType(DMG_SLASH)
        BOOK_DOTA.SetDamageType(dmg, BOOK_DOTA.DAMAGE_TYPES.PHYSICAL)
        dmg:SetDamagePosition(hitPos or self:GetPos())
        dmg:SetDamageForce(self.Direction * self.Speed * 0.1)
        target:TakeDamageInfo(dmg)

        -- Кровь
        if target:IsPlayer() or target:IsNPC() or target:IsNextBot() then
            local eff = EffectData()
            eff:SetOrigin(hitPos or target:WorldSpaceCenter())
            eff:SetNormal(hitNormal or Vector(0, 0, 1))
            eff:SetScale(2)
            util.Effect("BloodImpact", eff, true, true)

            local eff2 = EffectData()
            eff2:SetOrigin(hitPos or target:WorldSpaceCenter())
            eff2:SetNormal(hitNormal or Vector(0, 0, 1))
            eff2:SetScale(1.5)
            util.Effect("bloodspray", eff2, true, true)
        end

        self:EmitSound("weapons/knife/knife_hit" .. math.random(1, 4) .. ".wav", 80, 100)
        -- Визуальный эффект попадания (fire a zero-damage bullet so the
        -- engine draws the correct impact decal / spray, as DoHitFx does in SWEP)
        if IsValid(owner) and owner.FireBullets then
            local src = self:GetPos()
            local dir = (hitPos or target:WorldSpaceCenter()) - src
            dir:Normalize()

            local bullet = {
                Num        = 1,
                Src        = src,
                Dir        = dir,
                Distance   = 200,
                Spread     = Vector(0, 0, 0),
                Tracer     = 0,
                Force      = 0,
                Damage     = 0,
                AmmoType   = "none",
                DamageType = DMG_SLASH,
            }
            owner:FireBullets(bullet)
        end
        timer.Simple(0.5, function()
            if IsValid(self) then
                self:Remove()
            end
        end)
    end

    ---------------------------------------------------------
    -- THINK — ручное движение
    ---------------------------------------------------------
function ENT:Think()
    if self.HitOnce then return end

    local owner = self:GetPhysicsAttacker()
    if not IsValid(owner) then owner = self:GetOwnerPlayer() end

    local dt = engine.TickInterval()

    local moveStep = self.Direction * (self.Speed * dt)

    self.FallSpeed = self.FallSpeed - (600 * self.Gravity * dt)
    local fallStep = Vector(0, 0, self.FallSpeed * dt)

    local newPos = self:GetPos() + moveStep + fallStep

    -- Трассировка: игнорируем владельца ВСЕГДА, плюс self
    local tr = util.TraceLine({
        start = self:GetPos(),
        endpos = newPos,
        filter = function(ent)
            if ent == self then return false end
            if IsValid(owner) and ent == owner then return false end
            return true
        end,
        mask = MASK_SHOT,
    })

    if tr.Hit then
        self:SetPos(tr.HitPos)

        if IsValid(tr.Entity) and tr.Entity ~= owner then
            self:DoHit(tr.Entity, tr.HitPos, tr.HitNormal)
            return
        end

       self.HitOnce = true
self:SetPos(tr.HitPos + tr.HitNormal * 2)

-- ФИКС: горлышко вперёд по нормали
local ang = tr.HitNormal:Angle()
ang:RotateAroundAxis(ang:Right(), 90)
self:SetAngles(ang)

        self:EmitSound("physics/metal/metal_solid_impact_hard" .. math.random(1, 3) .. ".wav", 70, 100)

        timer.Simple(3, function()
            if IsValid(self) then
                self:Remove()
            end
        end)
        return
    end

    self:SetPos(newPos)

   -- Ориентация по полёту: горлышко бутылки смотрит вперёд
local velDir = (moveStep + fallStep):GetNormalized()
if velDir:LengthSqr() > 0 then
    local ang = velDir:Angle()
    ang:RotateAroundAxis(ang:Right(), -90)  -- доворачиваем горлышко вперёд
    self:SetAngles(ang)
end

    -- Прямой контакт: не проверяем владельца и не проверяем первые 0.15 сек
    if CurTime() >= self.IgnoreOwnerUntil then
        for _, ent in ipairs(ents.FindInSphere(self:GetPos(), 10)) do
            if not IsValid(ent) then continue end
            if ent == self then continue end
            if IsValid(owner) and ent == owner then continue end
            if ent:IsWorld() then continue end
            if not (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot()) then continue end

            local dir = (ent:WorldSpaceCenter() - self:GetPos()):GetNormalized()
            self:DoHit(ent, self:GetPos(), -dir)
            return
        end
    end

    self:NextThink(CurTime())
    return true
end
end

-- =========================================================
-- КЛИЕНТ
-- =========================================================
if CLIENT then
    function ENT:Draw()
        self:DrawModel()
    end
end