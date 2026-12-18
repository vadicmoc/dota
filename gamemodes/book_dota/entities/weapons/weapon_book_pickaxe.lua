AddCSLuaFile()

SWEP.Base = "weapon_book_base_melee"
SWEP.PrintName = "'Prospector' Pickaxe"
SWEP.Category = "Library of the Banished"
SWEP.SubCategory = "Artifacts"

SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Price = 300

SWEP.HoldType = "melee"
SWEP.ViewModelFOV = 70
SWEP.ViewModelFlip = false
SWEP.ViewModel = "models/weapons/cstrike/c_knife_t.mdl"
SWEP.WorldModel = "models/weapons/w_knife_t.mdl"
SWEP.ShowViewModel = false
SWEP.ShowWorldModel = false
SWEP.UseHands = true

-- SCK elements intentionally left empty; the model/visuals can be added later.
SWEP.VElements = {}
SWEP.WElements = {}
SWEP.ViewModelBoneMods = {}

SWEP.Primary.Automatic = false
SWEP.Secondary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Secondary.Ammo = "none"
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

SWEP.PrimaryDamage = 28
SWEP.PrimaryRange = 100
SWEP.PrimaryDelay = 0.95

SWEP.Purpose = "A mining pickaxe that deals double damage to rocks and can find gems."
SWEP.Instructions = "LMB - Melee attack. Passive - chance to find gems from creep and player kills."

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
    if not self:IsDamageableEntity(tr.Entity) then return end

    -- Shared melee pipeline from weapon_book_base_melee.
    self:ApplyMeleeHit(tr, damage, 500, DMG_CLUB, true)

    local ent = tr.Entity
    if ent:IsPlayer() then
        ent:ViewPunch(Angle(math.Rand(-12, 12), math.Rand(-10, 10), math.Rand(-10, 10)))
    end
end

-- This artifact has no RMB or Reload ability.
function SWEP:SecondaryAttack() end
function SWEP:Reload() end

