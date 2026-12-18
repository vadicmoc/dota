AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Gemstone"
ENT.Category = "Book Dota"
ENT.Spawnable = false
ENT.AdminOnly = false

local GEM_MODELS = {
    red = "models/props_junk/rock001a.mdl",
    blue = "models/props_junk/rock001a.mdl",
    green = "models/props_junk/rock001a.mdl",
    yellow = "models/props_junk/rock001a.mdl",
}

local GEM_COLORS = {
    red = Color(235, 65, 65),
    blue = Color(75, 145, 255),
    green = Color(75, 205, 105),
    yellow = Color(245, 205, 65),
}

function ENT:Initialize()
    if not SERVER then return end

    self.GemColor = GEM_COLORS[self.GemColor] and self.GemColor or "red"
    self.GemRarity = self.GemRarity or "common"

    self:SetModel(GEM_MODELS[self.GemColor])
    self:SetModelScale(0.45, 0)
    self:SetColor(GEM_COLORS[self.GemColor])
    self:SetMaterial("models/shiny")
    self:SetRenderMode(RENDERMODE_TRANSCOLOR)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetCollisionGroup(COLLISION_GROUP_DEBRIS_TRIGGER)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
        phys:SetVelocity(VectorRand() * 90 + Vector(0, 0, 100))
    end

    self:SetUseType(SIMPLE_USE)
    self.DieTime = CurTime() + 120
end

function ENT:Touch(ent)
    if not IsValid(ent) or not ent:IsPlayer() or self._PickedUp then return end
    if not LOTB_GEMS or not LOTB_GEMS.GiveGem then return end

    self._PickedUp = true
    if LOTB_GEMS.GiveGem(ent, self.GemColor, self.GemRarity) then
        ent:EmitSound("items/ammo_pickup.wav", 65, 115)
        self:Remove()
    else
        self._PickedUp = false
    end
end

function ENT:Use(activator)
    self:Touch(activator)
end

function ENT:Think()
    if self.DieTime and CurTime() >= self.DieTime then
        self:Remove()
        return
    end
    self:NextThink(CurTime() + 1)
    return true
end
