AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Tower Bolt"
ENT.Spawnable = false

ENT.Model = "models/hunter/misc/sphere025x025.mdl"

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "TeamId")
end

if SERVER then
    function ENT:Initialize()
        self:SetModel(self.Model)
        self:PhysicsInit(SOLID_NONE)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_NONE)
        self:SetNotSolid(true)
        self:DrawShadow(false)

        self.Speed = 1200
        self.Damage = self.Damage or 15
        self.StartTime = CurTime()
        self.Lifetime = 5
	self:SetRenderMode(RENDERMODE_TRANSALPHA)
    if CLIENT then
        util.PrecacheModel("effects/spark")
    end

  
  end

    function ENT:Think()
        if CurTime() - self.StartTime > self.Lifetime then
            self:Remove()
            return
        end

        local target = self.Target

        if not IsValid(target) then
            self:Remove()
            return
        end

        if target:IsPlayer() and not target:Alive() then
            self:Remove()
            return
        end

        local myPos = self:GetPos()
        local targetPos = target:WorldSpaceCenter()
        local dir = (targetPos - myPos):GetNormalized()

        local step = dir * self.Speed * engine.TickInterval()
        local newPos = myPos + step

        -- Проверка на попадание
        if myPos:DistToSqr(targetPos) < 40 * 40 then
            self:Hit(target)
            return
        end

        -- Трассировка на пути (стены)
        local tr = util.TraceLine({
            start = myPos,
            endpos = newPos,
            filter = { self, self:GetOwner() },
            mask = MASK_SOLID_BRUSHONLY,
        })

        if tr.Hit then
            self:Remove()
            return
        end

        self:SetPos(newPos)
        self:SetAngles(dir:Angle())

        self:NextThink(CurTime())
        return true
    end

    function ENT:Hit(target)
        if not IsValid(target) then return end

        local owner = self:GetOwner()

        local dmg = DamageInfo()
        dmg:SetDamage(self.Damage)
        dmg:SetAttacker(IsValid(owner) and owner or self)
        dmg:SetInflictor(self)
        dmg:SetDamageType(DMG_SHOCK)
        BOOK_DOTA.SetDamageType(dmg, BOOK_DOTA.DAMAGE_TYPES.PHYSICAL)
        dmg:SetDamagePosition(target:WorldSpaceCenter())
        target:TakeDamageInfo(dmg)

        -- Эффект попадания
        local eff = EffectData()
        eff:SetOrigin(target:WorldSpaceCenter())
        eff:SetScale(2)
        util.Effect("cball_explode", eff, true, true)

                -- Звук попадания (независимый от команды, 4 случайных вариации)
        self:EmitSound("dota/Physics_damage_player_tower_projectile0" .. math.random(1, 4) .. ".ogg", 100, 100)

        self:Remove()
    end

    function ENT:PhysicsCollide(data, phys) end
end

if CLIENT then
    local TEAM_COLORS = {
        [2] = Color(255, 60, 60),
        [3] = Color(60, 255, 60),
    }

    local function GetCol(ent)
        return TEAM_COLORS[ent:GetTeamId()] or Color(255, 100, 100)
    end

    function ENT:Draw()
        self:DrawModel()
    end

    function ENT:DrawTranslucent()
        local col = GetCol(self)
        local pos = self:GetPos()

        -- Сфера — сначала материал, потом рисуем
        render.SetColorMaterial()
        render.DrawSphere(pos, 10, 12, 12, Color(col.r, col.g, col.b, 180))
        render.DrawSphere(pos, 7,  12, 12, Color(255, 255, 255, 120))
        render.SetColorMaterial(false)   -- <-- важно: сбрасываем

        -- Трейл (луч назад)
        local back = self:GetAngles():Forward() * -30
        render.SetColorMaterial()
        render.DrawBeam(
            pos,
            pos + back,
            6, 0, 1,
            Color(col.r, col.g, col.b, 140)
        )
        render.SetColorMaterial(false)

        -- Динамический свет
        local light = DynamicLight(self:EntIndex())
        if light then
            light.pos        = pos
            light.r          = col.r
            light.g          = col.g
            light.b          = col.b
            light.brightness = 2
            light.Decay      = 300
            light.Size       = 120
            light.DieTime    = CurTime() + 0.1
        end
    end
end