AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Ethereal Blade Projectile"
ENT.Spawnable = false
ENT.AdminOnly = true

if SERVER then
    function ENT:Initialize()
        self:SetModel("models/Items/combine_rifle_ammo01.mdl")
        self:SetModelScale(0.55, 0)
        self:SetMaterial("models/shiny")
        self:SetColor(Color(80, 255, 95, 255))
        self:SetRenderMode(RENDERMODE_TRANSALPHA)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_NONE)
        self:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)
        self.SpawnedAt = CurTime()
    end

    function ENT:Impact(target)
        if self.Impacted then return end
        self.Impacted = true
        if IsValid(target) and self.EtherealOnHit then
            self.EtherealOnHit(self, target)
        end
        self:Remove()
    end

    function ENT:Think()
        local owner = self.EtherealOwner
        local target = self.EtherealTarget
        if not IsValid(owner) or not IsValid(target) or not target:Alive() then
            self:Remove()
            return
        end

        if CurTime() - (self.SpawnedAt or CurTime()) > 4 then
            self:Remove()
            return
        end

        local currentPos = self:GetPos()
        local targetPos = target:WorldSpaceCenter()
        local delta = targetPos - currentPos
        local distance = delta:Length()
        if distance <= 18 then
            self:Impact(target)
            return
        end

        local direction = delta:GetNormalized()
        local step = math.min(distance, (self.EtherealSpeed or 2200) * math.min(engine.TickInterval(), 0.05))
        local nextPos = currentPos + direction * step

        local trace = util.TraceHull({
            start = currentPos,
            endpos = nextPos,
            mins = Vector(-7, -7, -7),
            maxs = Vector(7, 7, 7),
            filter = { self, owner },
            mask = MASK_SHOT
        })

        if trace.Hit then
            if trace.Entity == target then
                self:Impact(target)
            else
                self:Remove()
            end
            return
        end

        self:SetPos(nextPos)
        self:SetAngles(direction:Angle())
        self:NextThink(CurTime())
        return true
    end
else
    function ENT:Draw()
        self:DrawModel()
        local dlight = DynamicLight(self:EntIndex())
        if dlight then
            dlight.pos = self:GetPos()
            dlight.r = 65
            dlight.g = 255
            dlight.b = 85
            dlight.brightness = 2.5
            dlight.Decay = 900
            dlight.Size = 110
            dlight.DieTime = CurTime() + 0.1
        end
    end
end
