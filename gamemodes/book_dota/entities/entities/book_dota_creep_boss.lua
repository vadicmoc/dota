AddCSLuaFile()

ENT.Base = "book_dota_creep_base"
ENT.PrintName = "Boss (placeholder)"
ENT.Spawnable = false

ENT.CreepClass     = "book_dota_creep_boss"
ENT.AttackActivity = ACT_GMOD_GESTURE_MELEE_SHOVE_1HAND

ENT.ModelScale = 2.0
-- book_dota_creep_boss.lua
ENT.LaneMode = true
function ENT:Initialize()
    self.BaseClass.Initialize(self)
    self:SetModelScale(self.ModelScale or 2.0, 0)
    local mins, maxs = self:GetCollisionBounds()
    self:SetCollisionBounds(mins, maxs)

    -- Дополнительная стрельба (залп)
    self._nextBonusVolley = CurTime() + 3
end

function ENT:FireVolley()
    if not IsValid(self) or self._dying then return end

    local target = self:FindBonusProjectileTarget(800)
    if not IsValid(target) then return end

    self:EmitSound("dota/Physics_damage_player_projectile0" .. math.random(1, 4) .. ".ogg", 100, 80)

    -- 3 снаряда с интервалом 0.33 сек
    for i = 1, 3 do
        timer.Simple((i - 1) * 0.33, function()
            if not IsValid(self) or self._dying then return end
            if not IsValid(target) then return end
					if SERVER then

            self:FireBonusProjectile(target, 30)
			end
        end)
    end
end

function ENT:Think()
    if not self._dying and CurTime() >= (self._nextBonusVolley or 0) then
        self._nextBonusVolley = CurTime() + 3
        self:FireVolley()
    end

    self:NextThink(CurTime() + 0.1)
    return true
end