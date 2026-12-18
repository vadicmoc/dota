AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Gem Merchant"
ENT.Category = "Book Dota"
ENT.Spawnable = false
ENT.AdminOnly = true

function ENT:Initialize()
    if not SERVER then return end

    self:SetModel("models/Humans/Group03/male_07.mdl")
    self:SetModelScale(1, 0)
    self:SetSolid(SOLID_BBOX)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetCollisionBounds(Vector(-16, -16, 0), Vector(16, 16, 72))
    self:SetCollisionGroup(COLLISION_GROUP_NPC)
    self:SetUseType(SIMPLE_USE)
    self:SetHealth(2147483647)
    self:SetMaxHealth(2147483647)

    local sequence = self:LookupSequence("idle_all_01")
    if sequence < 0 then sequence = self:LookupSequence("idle_subtle") end
    if sequence >= 0 then
        self:ResetSequence(sequence)
        self:SetPlaybackRate(1)
    end
end

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() then return end
    if LOTB_GEM_MERCHANT and LOTB_GEM_MERCHANT.Open then
        LOTB_GEM_MERCHANT.Open(activator)
    end
end

-- Торговец бессмертен: не принимает урон и не меняет здоровье.
function ENT:OnTakeDamage()
    return 0
end

function ENT:TakeDamage()
    return 0
end

function ENT:Think()
    self:FrameAdvance()
    self:NextThink(CurTime())
    return true
end
