if SERVER then
    AddCSLuaFile()
    include("weapon_book_base_melee.lua")
end

SWEP.Base = "weapon_book_base_melee"
SWEP.PrintName = "Observing Ward"

SWEP.Purpose      = "Bunch of undying souls in skeletal amalgamate. Spots nearby enemies."
SWEP.Instructions = "LMB - Place Ward."

SWEP.Category = "Library of the Banished"
SWEP.SubCategory = "Special"

SWEP.Spawnable = false
SWEP.AdminOnly = false

SWEP.HoldType = "slam"
SWEP.ViewModelFOV = 70
SWEP.ViewModelFlip = false
SWEP.ViewModel = "models/weapons/c_crowbar.mdl"
SWEP.WorldModel = "models/weapons/w_pistol.mdl"
SWEP.ShowViewModel = false
SWEP.ShowWorldModel = false
SWEP.UseHands = true
SWEP.ViewModelBoneMods = {
	["ValveBiped.Bip01_R_Hand"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(-4.311, 0, 4.311) }
}

SWEP.SCKMaterials = {}

SWEP.IronSightsPos = Vector(0, 0, 0)
SWEP.IronSightsAng = Vector(0, 0, 0)

SWEP.VElements = {
	["element_name"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.205, 0.27, -13.007), angle = Angle(0, 0, 0), size = Vector(2, 1, 2), color = Color(255, 254, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.349, 2.34, -5.73), angle = Angle(0, 0, 0), size = Vector(1.4, 0.5, 3), color = Color(255, 254, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(0.948, 2.741, 5.525), angle = Angle(138.11301, 99.623, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(2.557, 0.061, 1.45), angle = Angle(138.11301, 180, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-1.594, 1.317, 3.568), angle = Angle(138.11301, -11.321, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(4.207, 3.21, -3.027), angle = Angle(138.11301, 110.943, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(3.939, -2.475, -3.572), angle = Angle(165.283, -142.642, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-1.868, -2.822, -1.599), angle = Angle(120, -47.547, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-1.94, 4.443, -0.705), angle = Angle(120, 40.755, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-4.227, 0.99, -5.131), angle = Angle(180, 40.755, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(1.541, 2.787, -7.578), angle = Angle(180, 106.415, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+++++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(3.534, -1.315, -7.047), angle = Angle(180, 180, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++++++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-0.96, -1.263, -7.607), angle = Angle(180, -33.962, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} }
}

SWEP.WElements = {
	["element_name"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.205, 0.27, -13.007), angle = Angle(0, 0, 0), size = Vector(2, 1, 2), color = Color(255, 254, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.349, 2.34, -5.73), angle = Angle(0, 0, 0), size = Vector(1.4, 0.5, 3), color = Color(255, 254, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(0.948, 2.741, 5.525), angle = Angle(138.11301, 99.623, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(2.557, 0.061, 1.45), angle = Angle(138.11301, 180, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-1.594, 1.317, 3.568), angle = Angle(138.11301, -11.321, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(4.207, 3.21, -3.027), angle = Angle(138.11301, 110.943, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(3.939, -2.475, -3.572), angle = Angle(165.283, -142.642, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-1.868, -2.822, -1.599), angle = Angle(120, -47.547, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-1.94, 4.443, -0.705), angle = Angle(120, 40.755, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-4.227, 0.99, -5.131), angle = Angle(180, 40.755, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(1.541, 2.787, -7.578), angle = Angle(180, 106.415, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1+++++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(3.534, -1.315, -7.047), angle = Angle(180, 180, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1++++++++++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-0.96, -1.263, -7.607), angle = Angle(180, -33.962, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} }
}



SWEP.Primary.ClipSize    = 5
SWEP.Primary.DefaultClip = 1
SWEP.Primary.Ammo        = "none"
SWEP.Primary.Automatic   = false
SWEP.Secondary.Ammo      = "none"
SWEP.DrawHUD = true
SWEP.RemoveWhenEmpty = true
SWEP.DrawAmmo     = true
SWEP.DrawCrosshair = true

-- Настройки
SWEP.CastTime      = 0.35
SWEP.Cooldown      = 1.5
SWEP.PlaceRange    = 400
SWEP.WardLifetime  = 5 * 60      -- 5 минут
SWEP.WardHealth    = 50

-- =========================================================
-- Общие сетевые переменные
-- =========================================================
function SWEP:Initialize()
    self.BaseClass.Initialize(self)
    self.NextUse = 0
end

function SWEP:Deploy()
    local ret = self.BaseClass.Deploy(self)
    if self:Clip1() <= 0 and self.Primary and self.Primary.DefaultClip > 0 then
        self:SetClip1(self.Primary.DefaultClip)
    end
    return ret
end

function SWEP:Equip(ply)
    if not SERVER then return end
    if not IsValid(ply) then return end
    if self:Clip1() <= 0 and self.Primary and self.Primary.DefaultClip > 0 then
        self:SetClip1(self.Primary.DefaultClip)
    end
end

function SWEP:CheckEmpty(ply)
    if self:Clip1() > 0 then return end
    if not self.RemoveWhenEmpty then return end

    timer.Simple(0.1, function()
        if not IsValid(ply) then return end
        if not IsValid(self) then return end
        if self:Clip1() > 0 then return end
        if SERVER then
            ply:StripWeapon(self:GetClass())
        end
    end)
end

-- =========================================================
-- ЛКМ — поставить вард
-- =========================================================
function SWEP:PrimaryAttack()
    local ply = self:GetOwner()
    if not IsValid(ply) then return end
    if not IsFirstTimePredicted() then return end
    if not SERVER then return end

    if self:Clip1() <= 0 then
        ply:ChatPrint("[Ward] No charges left.")
        ply:EmitSound("buttons/button10.wav", 70, 70)
        return
    end

    if CurTime() < self.NextUse then
        ply:EmitSound("buttons/button10.wav", 70, 70)
        return
    end

    -- Фаза: только prep / battle
    local phase = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.phase
    if phase ~= "prep" and phase ~= "battle" then
        ply:ChatPrint("[Ward] Can only place during match.")
        return
    end

    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if not data or not data.team then
        ply:ChatPrint("[Ward] No team.")
        return
    end

    -- Рейкаст
    local tr = util.TraceLine({
        start  = ply:EyePos(),
        endpos = ply:EyePos() + ply:GetAimVector() * self.PlaceRange,
        filter = ply,
        mask   = MASK_SOLID_BRUSHONLY,
    })

    if not tr.Hit then
        ply:ChatPrint("[Ward] Need a surface.")
        return
    end

    -- Минимум отдаления — не под ноги
    if tr.HitPos:DistToSqr(ply:GetPos()) < 40 * 40 then
        ply:ChatPrint("[Ward] Too close.")
        return
    end

    local ward = ents.Create("thaum_ward")
    if not IsValid(ward) then return end

    ward:SetPos(tr.HitPos + tr.HitNormal * 2 + Vector(0,0,25))
    ward:SetAngles(Angle(0, ply:EyeAngles().y, 0))
    ward:SetTeamId(data.team)
    ward:SetWardOwner(ply)
    ward:SetWardExpireAt(CurTime() + self.WardLifetime)
    ward:SetMaxHealth(self.WardHealth)
    ward:SetHealth(self.WardHealth)
    ward:Spawn()
    ward:Activate()

    -- Тратим патрон
    self:SetClip1(self:Clip1() - 1)
    self:SetNextPrimaryFire(CurTime() + self.Cooldown)
    self.NextUse = CurTime() + self.Cooldown

    ply:SetAnimation(PLAYER_ATTACK1)
    self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
    ply:EmitSound("ambient/energy/spark4.wav", 70, 100)

    self:CheckEmpty(ply)
end

-- ЛКМ не должен спамиться правой кнопкой
function SWEP:SecondaryAttack() end

function SWEP:Think()
    self.BaseClass.Think(self)
end