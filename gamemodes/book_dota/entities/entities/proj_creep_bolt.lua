AddCSLuaFile()

ENT.Type      = "anim"
ENT.Base      = "base_anim"
ENT.PrintName = "Creep Bolt"
ENT.Spawnable = false

ENT.Model = "models/hunter/misc/sphere025x025.mdl"

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "TeamId")
    -- ВНИМАНИЕ: self.Target — СЕРВЕРНОЕ поле (не NetworkVar).
    -- На клиенте оно всегда nil. Не обращайтесь к нему в
    -- Draw/DrawTranslucent — используйте только на сервере.
end

if SERVER then
function ENT:Initialize()
    self:SetModel(self.Model)
    self:PhysicsInit(SOLID_NONE)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_NONE)
    self:SetNotSolid(true)
    self:DrawShadow(false)
    self:SetRenderMode(RENDERMODE_TRANSALPHA)

    self.Speed     = self.Speed     or 900
    self.Damage    = self.Damage    or 21
    self.HitSound  = self.HitSound  or "physics/body/body_medium_impact_hard1.wav"
    self.StartTime = CurTime()
    self.Lifetime  = self.Lifetime  or 5

    -- Серверное поле цели (ставится снаружи через proj.Target = ent).
    -- Не NetworkVar — клиенту не нужно.
    self.Target = self.Target or nil
end

    function ENT:Think()
        if CurTime() - self.StartTime > self.Lifetime then
            self:Remove() return
        end

        local target = self.Target
        if not IsValid(target)       then self:Remove() return end
        if target._dying             then self:Remove() return end
        if target:IsPlayer() and not target:Alive() then self:Remove() return end
        if target.Health and target:Health() <= 0   then self:Remove() return end

        local myPos     = self:GetPos()
        local targetPos = target:WorldSpaceCenter()
        local dir       = (targetPos - myPos):GetNormalized()
        local newPos    = myPos + dir * self.Speed * engine.TickInterval()

        -- Попадание
        if myPos:DistToSqr(targetPos) < 30 * 30 then
            self:Hit(target)
            return
        end

        -- Стены
        local tr = util.TraceLine({
            start  = myPos,
            endpos = newPos,
            filter = { self, self:GetOwner() },
            mask   = MASK_SOLID_BRUSHONLY,
        })
        if tr.Hit then self:Remove() return end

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
        dmg:SetDamageType(DMG_SLASH)
        BOOK_DOTA.SetDamageType(dmg, BOOK_DOTA.DAMAGE_TYPES.PHYSICAL)
        dmg:SetDamagePosition(target:WorldSpaceCenter())
        target:TakeDamageInfo(dmg)

        local eff = EffectData()
        eff:SetOrigin(target:WorldSpaceCenter())
        eff:SetScale(1.5)
        util.Effect("cball_explode", eff, true, true)

        self:EmitSound(self.HitSound, 75, 100)
        self:Remove()
    end
end

if CLIENT then
    local TEAM_COLORS = {
        [2] = Color(255, 60, 60),
        [3] = Color(60, 255, 60),
    }

    function ENT:Draw()
        self:DrawModel()
    end

    function ENT:DrawTranslucent()
        local col = TEAM_COLORS[self:GetTeamId()] or Color(255, 180, 80)
        local pos = self:GetPos()

        render.SetColorMaterial()
        render.DrawSphere(pos, 8, 12, 12, Color(col.r, col.g, col.b, 180))
        render.DrawSphere(pos, 5, 12, 12, Color(255, 255, 255, 120))
        render.SetColorMaterial(false)

        local back = self:GetAngles():Forward() * -20
        render.SetColorMaterial()
        render.DrawBeam(pos, pos + back, 4, 0, 1, Color(col.r, col.g, col.b, 140))
        render.SetColorMaterial(false)

        local light = DynamicLight(self:EntIndex())
        if light then
            light.pos        = pos
            light.r          = col.r
            light.g          = col.g
            light.b          = col.b
            light.brightness = 2
            light.Decay      = 300
            light.Size       = 80
            light.DieTime    = CurTime() + 0.1
        end
    end
end