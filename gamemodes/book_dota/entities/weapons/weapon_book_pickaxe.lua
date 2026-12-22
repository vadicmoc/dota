AddCSLuaFile()

SWEP.Base = "weapon_book_base_melee"
SWEP.PrintName = "'Prospector' Pickaxe"
SWEP.Category = "Library of the Banished"
SWEP.SubCategory = "Artifacts"

SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Price = 300

SWEP.HoldType = "melee2"
SWEP.ViewModelFOV = 70
SWEP.ViewModelFlip = false
SWEP.ViewModel = "models/weapons/c_crowbar.mdl"
SWEP.WorldModel = "models/weapons/w_knife_t.mdl"
SWEP.ShowViewModel = false
SWEP.ShowWorldModel = false
SWEP.UseHands = true
SWEP.ViewModelBoneMods = {
	["ValveBiped.Bip01_R_Hand"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, -0.719), angle = Angle(15.09, 4.311, 30.18) },
	["ValveBiped.Bip01_R_UpperArm"] = { scale = Vector(1, 1, 1), pos = Vector(5.749, 2.874, -2.156), angle = Angle(0, 0, 0) }
}

SWEP.SCKMaterials = {}

SWEP.IronSightsPos = Vector(-1.68, 0, 0.72)
SWEP.IronSightsAng = Vector(0, 0, 0)

SWEP.VElements = {
	["element_name"] = { type = "Model", model = "models/props_mining/pickaxe01.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(2.813, 1.782, 14.532), angle = Angle(177.59801, -28.53, -1.938), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} }
}

SWEP.WElements = {
	["element_name"] = { type = "Model", model = "models/props_mining/pickaxe01.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(2.813, 1.782, 14.532), angle = Angle(180, -13.585, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} }
}





SWEP.Primary.Automatic = false
SWEP.Secondary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Secondary.Ammo = "none"
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

SWEP.PrimaryDamage = 28
SWEP.PrimaryRange = 100
SWEP.PrimaryDelay = 0.95

SWEP.Purpose = "A mining pickaxe that can unleash socketed gems and consume them for a powerful reward."
SWEP.Instructions = "LMB - Melee attack. RMB - orbiting gem attack (20s cooldown). R - consume exactly three socketed gems for health, armor and gold (5s cooldown). Passive - chance to find gems from creep and player kills."

function SWEP:PrimaryAttack()
    if not IsFirstTimePredicted() then return end

    local ply = self:GetOwner()
    if not IsValid(ply) then return end

    self:SetNextPrimaryFire(CurTime() + self.PrimaryDelay)
    self:SetNextSecondaryFire(CurTime() + self.PrimaryDelay)

    ply:SetAnimation(PLAYER_ATTACK1)
    self:SendWeaponAnim(ACT_VM_MISSCENTER)

    self.Idle = 0
    local vm = ply:GetViewModel()
    if IsValid(vm) then
        self.IdleTimer = CurTime() + vm:SequenceDuration()
    end

    ply:EmitSound("weapons/iceaxe/iceaxe_swing1.wav", 100, 75)
    ply:ViewPunch(Angle(math.Rand(-8, 8), math.Rand(-4, 4), math.Rand(-4, 4)))

    if SERVER then
        self:DoPickaxeHit(self.PrimaryRange, self.PrimaryDamage)
    end
end

function SWEP:DoPickaxeHit(range, damage)
    local ply = self:GetOwner()
    if not IsValid(ply) then return end

    local tr = util.TraceHull({
        start = ply:GetShootPos(),
        endpos = ply:GetShootPos() + ply:GetAimVector() * range,
        filter = ply,
        mins = Vector(-10, -10, -10),
        maxs = Vector(10, 10, 10),
        mask = MASK_SHOT_HULL,
    })

    if not tr.Hit or not IsValid(tr.Entity) then return end

    local ent = tr.Entity

    -- Resource entities use their own OnTakeDamage health logic.
    -- Bypass the generic melee filter/pipeline: it may reject custom
    -- base_gmodentity entities or handle their damage differently.
    local class = ent:GetClass()
    if class == "book_dota_rock" or class == "book_dota_tree" then
        local dmgInfo = DamageInfo()
        dmgInfo:SetDamage(damage)
        dmgInfo:SetDamageType(DMG_CLUB)
        BOOK_DOTA.SetDamageType(dmgInfo, BOOK_DOTA.DAMAGE_TYPES.PHYSICAL)
        dmgInfo:SetAttacker(ply)
        dmgInfo:SetInflictor(self)
        dmgInfo:SetDamageForce(ply:GetAimVector() * 500)
        dmgInfo:SetDamagePosition(tr.HitPos)
        ent:TakeDamageInfo(dmgInfo)
        return
    end

    if not self:IsDamageableEntity(ent) then return end

    -- Shared melee pipeline for players/NPCs and other supported targets.
    ply._BookDotaPickaxeLMBUntil = CurTime() + 0.15
    self:ApplyMeleeHit(tr, damage, 500, DMG_CLUB, true)


    if ent:IsPlayer() then
        ent:ViewPunch(Angle(math.Rand(-12, 12), math.Rand(-10, 10), math.Rand(-10, 10)))
    end
end

function SWEP:SecondaryAttack()
    if not IsFirstTimePredicted() then return end
    if CurTime() < self:GetNextSecondaryFire() then return end
    if SERVER and BOOK_DOTA and BOOK_DOTA.PickaxeCastOrbit then
        BOOK_DOTA.PickaxeCastOrbit(self)
    end
end

function SWEP:Reload()
    if not IsFirstTimePredicted() then return end
    if CurTime() < (self._NextGemFeast or 0) then return end

    -- Start the full cooldown on every R attempt, even if the gem check fails.
    self._NextGemFeast = CurTime() + 5

    if SERVER and BOOK_DOTA and BOOK_DOTA.PickaxeConsumeGems then
        BOOK_DOTA.PickaxeConsumeGems(self)
    end
end



if SERVER then
    hook.Add("EntityTakeDamage", "BookDota_PickaxeLMBPhysical", function(target, dmg)
        local attacker = dmg:GetAttacker()
        if not IsValid(attacker) or not attacker:IsPlayer() then return end
        if (attacker._BookDotaPickaxeLMBUntil or 0) < CurTime() then return end

        local weapon = attacker:GetActiveWeapon()
        if not IsValid(weapon) or weapon:GetClass() ~= "weapon_book_pickaxe" then return end

        BOOK_DOTA.SetDamageType(dmg, BOOK_DOTA.DAMAGE_TYPES.PHYSICAL)
    end)
end
