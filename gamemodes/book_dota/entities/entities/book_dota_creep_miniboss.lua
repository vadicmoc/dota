AddCSLuaFile()

ENT.Base = "book_dota_creep_base"
ENT.PrintName = "Mini-Boss (placeholder)"
ENT.Spawnable = false

ENT.CreepClass     = "book_dota_creep_miniboss"
ENT.AttackActivity = ACT_GMOD_GESTURE_MELEE_SHOVE_1HAND

ENT.ModelScale = 1.5
-- book_dota_creep_boss.lua
ENT.LaneMode = true
function ENT:Initialize()
    self.BaseClass.Initialize(self)
    self:SetModelScale(self.ModelScale or 1.5, 0)
    local mins, maxs = self:GetCollisionBounds()
    self:SetCollisionBounds(mins, maxs)

    -- Дополнительная стрельба
    self._nextBonusShot = CurTime() + 2
end

function ENT:Think()
    if not self._dying and CurTime() >= (self._nextBonusShot or 0) then
        self._nextBonusShot = CurTime() + 2

        local target = self:FindBonusProjectileTarget(600)
        if IsValid(target) then
		if SERVER then
            self:FireBonusProjectile(target, 25)
			end
            self:EmitSound("dota/Physics_damage_player_projectile0" .. math.random(1, 4) .. ".ogg", 75, 100)
        end
    end

    self:NextThink(CurTime() + 0.1)
    return true
end