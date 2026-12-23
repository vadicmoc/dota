if SERVER then
    AddCSLuaFile()
    include("weapon_book_base_melee.lua")
end

SWEP.Base = "weapon_book_base_melee"
SWEP.PrintName = "Rusty Knives"

SWEP.Purpose      = "A pair of ritual daggers: one heavy blade for melee attacks, three lighter knives for throwing."
SWEP.Instructions = "LMB - Slash with the main blade. RMB - Throw a knife (0.33s between throws, 1.5s to recover one knife)."

SWEP.Category = "Library of the Banished"
SWEP.SubCategory = "Artifacts"

SWEP.Spawnable = false
SWEP.AdminOnly = false

SWEP.HoldType = "knife"
SWEP.ViewModelFOV = 70
SWEP.ViewModelFlip = false
SWEP.ViewModel = "models/weapons/cstrike/c_knife_t.mdl"
SWEP.WorldModel = "models/weapons/w_pistol.mdl"
SWEP.ShowViewModel = false
SWEP.ShowWorldModel = false
SWEP.UseHands = true
SWEP.ViewModelBoneMods = {
	["ValveBiped.Bip01_L_Forearm"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(8.623, 15.09, 56.048) },
	["ValveBiped.Bip01_L_Hand"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(17.246, -34.491, -68.982) },
	["ValveBiped.Bip01_R_Hand"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(-28.024, -10.778, -21.557) }
}

SWEP.SCKMaterials = {}

SWEP.IronSightsPos = Vector(0, 0, 0)
SWEP.IronSightsAng = Vector(0, 0, 0)

SWEP.VElements = {
	["1415"] = { type = "ClipPlane", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name11", pos = Vector(1.662, 0.673, 4.305), angle = Angle(-34.491, 28.024, 0)},
	["1415141"] = { type = "Model", model = "models/hunter/triangles/025x025mirrored.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c", pos = Vector(-0.027, -0.035, 4.674), angle = Angle(-90, 90, 0), size = Vector(0.6, 0.1, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["1415141_c"] = { type = "Model", model = "models/hunter/triangles/025x025mirrored.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c_c", pos = Vector(0.017, -0.499, 4.7), angle = Angle(-90, 90, 0), size = Vector(0.6, 0.1, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["1415141_c_c"] = { type = "Model", model = "models/hunter/triangles/025x025mirrored.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c_c_c", pos = Vector(-0.143, -0.019, 4.595), angle = Angle(-90, 90, 0), size = Vector(0.6, 0.1, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["element_name"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.27, 1.344, -3.457), angle = Angle(0, 0, 0), size = Vector(0.03, 0.03, 0.15), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name1"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-0.042, -0.528, -1.036), angle = Angle(90, 90, 0), size = Vector(0.05, 0.05, 0.02), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name11"] = { type = "Model", model = "models/weapons/w_knife_ct.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-3.54, 1.659, 3.035), angle = Angle(18.961, 24.965, 1.663), size = Vector(1, 2, 2), color = Color(150, 150, 150, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01b", skin = 0, bodygroup = {} },
	["element_name1_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c", pos = Vector(0.064, -0.772, -1.057), angle = Angle(90, 90, 0), size = Vector(0.05, 0.05, 0.02), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name1_c_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c_c", pos = Vector(0.064, -0.772, -1.057), angle = Angle(90, 90, 0), size = Vector(0.05, 0.05, 0.02), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name1_c_c_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c_c_c", pos = Vector(0.064, -0.772, -1.057), angle = Angle(90, 90, 0), size = Vector(0.05, 0.05, 0.02), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_L_Hand", rel = "", pos = Vector(3.241, 1.995, -0.296), angle = Angle(180, -58.868, -142.642), size = Vector(0.03, 0.03, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name_c_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_L_Hand", rel = "", pos = Vector(3.118, 1.99, 0.005), angle = Angle(168.369, -61.132, -143.71001), size = Vector(0.03, 0.03, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name_c_c_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_L_Hand", rel = "", pos = Vector(2.367, 1.541, -0.069), angle = Angle(168.369, -90.566, -143.71001), size = Vector(0.03, 0.03, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} }
}

SWEP.WElements = {
	["1415"] = { type = "ClipPlane", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name11", pos = Vector(1.662, 0.673, 4.305), angle = Angle(-34.491, 28.024, 0)},
	["1415141"] = { type = "Model", model = "models/hunter/triangles/025x025mirrored.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c", pos = Vector(0, 0.097, 4), angle = Angle(-90, 90, 0), size = Vector(0.6, 0.1, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["1415141_c"] = { type = "Model", model = "models/hunter/triangles/025x025mirrored.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c_c", pos = Vector(0, 0.097, 4), angle = Angle(-90, 90, 0), size = Vector(0.6, 0.1, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["1415141_c_c"] = { type = "Model", model = "models/hunter/triangles/025x025mirrored.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c_c_c", pos = Vector(0, 0.097, 4), angle = Angle(-90, 90, 0), size = Vector(0.6, 0.1, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["element_name"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.27, 1.344, -3.457), angle = Angle(0, 0, 0), size = Vector(0.03, 0.03, 0.15), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name1"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(0.064, -0.772, -1.057), angle = Angle(90, 90, 0), size = Vector(0.05, 0.05, 0.02), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name11"] = { type = "Model", model = "models/weapons/w_knife_ct.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(-3.54, 1.659, 3.035), angle = Angle(18.961, 24.965, 1.663), size = Vector(1, 2, 2), color = Color(150, 150, 150, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["element_name1_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c", pos = Vector(0.064, -0.772, -1.057), angle = Angle(90, 90, 0), size = Vector(0.05, 0.05, 0.02), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name1_c_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c_c", pos = Vector(0.064, -0.772, -1.057), angle = Angle(90, 90, 0), size = Vector(0.05, 0.05, 0.02), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name1_c_c_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name_c_c_c", pos = Vector(0.064, -0.772, -1.057), angle = Angle(90, 90, 0), size = Vector(0.05, 0.05, 0.02), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_L_Hand", rel = "", pos = Vector(3.272, 1.786, -0.047), angle = Angle(168.369, -35.841, -143.71001), size = Vector(0.03, 0.03, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name_c_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_L_Hand", rel = "", pos = Vector(3.272, 1.786, -0.047), angle = Angle(168.369, -61.132, -143.71001), size = Vector(0.03, 0.03, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
	["element_name_c_c_c"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_L_Hand", rel = "", pos = Vector(3.272, 1.786, -0.047), angle = Angle(168.369, -86.038, -143.71001), size = Vector(0.03, 0.03, 0.1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_animated_breakable/smokestack/brickwall002a", skin = 0, bodygroup = {} },
}





SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.Primary.Automatic = true
SWEP.Primary.Delay = 0.6
SWEP.Primary.Damage = 24
SWEP.Primary.Range = 65

SWEP.Secondary.Automatic = true
SWEP.Secondary.Delay = 0.33
SWEP.Secondary.Damage = 21
SWEP.Secondary.Speed = 2100
SWEP.Secondary.Gravity = 2

SWEP.MaxKnives = 3
SWEP.KnivesLeft = 3
SWEP.ReloadTime = 2
SWEP.NextReload = 0
SWEP.SlotPos = 999
SWEP.ProjectileClass = "proj_throwknife_bookr"

-- =========================================================
-- ОБЩЕЕ
-- =========================================================

function SWEP:GetKnives()
    return self:GetNWInt("KnivesLeftR", self.MaxKnives)
end

function SWEP:SetKnives(n)
    n = math.Clamp(n, 0, self.MaxKnives)
    self:SetNWInt("KnivesLeftR", n)
    if SERVER then
        self.KnivesLeft = n
    end
end

function SWEP:GetNextReload()
    return self:GetNWFloat("NextReloadR", 0)
end

function SWEP:SetNextReload(t)
    self:SetNWFloat("NextReloadR", t)
    if SERVER then
        self.NextReload = t
    end
end

-- =========================================================
-- ИНИЦИАЛИЗАЦИЯ / ДЕПЛОЙ
-- =========================================================

function SWEP:Initialize()
    self.BaseClass.Initialize(self)
    self.KnivesLeft = self.MaxKnives
    self.NextReload = 0
    self._lastKnifeCount = -1
    self:SetKnives(self.MaxKnives)
    self:SetNextReload(0)
end

function SWEP:Deploy()
    local ret = self.BaseClass.Deploy(self)
    self:SetKnives(self.KnivesLeft)
    self:SetNextReload(self.NextReload)
    return ret
end

-- =========================================================
-- ЛКМ — удар основным ножом (эффекты как у Dark Arts)
-- =========================================================

function SWEP:PrimaryAttack()
    local ply = self:GetOwner()
    if not IsValid(ply) then return end

    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    self:SetNextSecondaryFire(CurTime() + self.Primary.Delay * 0.5)

    -- Анимация и звук замаха
    ply:SetAnimation(PLAYER_ATTACK1)
    ply:EmitSound("weapons/iceaxe/iceaxe_swing1.wav", 90, 70)
    ply:ViewPunch(Angle(
        math.Rand(-5, 5),
        math.Rand(-5, 5),
        math.Rand(-5, 5)
    ))

    -- Лаг-компенсация для точного попадания
    ply:LagCompensation(true)

    local tr = util.TraceLine({
        start  = ply:EyePos(),
        endpos = ply:EyePos() + ply:GetAimVector() * self.Primary.Range,
        filter = ply,
        mask   = MASK_SHOT,
    })

    ply:LagCompensation(false)

    -- Анимация оружия: попадание или промах
    if tr.Hit and IsValid(tr.Entity) and not tr.Entity:IsWorld() then
        self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
    else
        self:SendWeaponAnim(ACT_VM_MISSCENTER)
    end

    self.Idle = 0
    if IsValid(ply:GetViewModel()) then
        self.IdleTimer = CurTime() + ply:GetViewModel():SequenceDuration()
    end

    -- Урон и эффекты
    if SERVER and tr.Hit and IsValid(tr.Entity) then
        local dmg = DamageInfo()
        dmg:SetDamage(self.Primary.Damage)
        dmg:SetAttacker(ply)
        dmg:SetInflictor(self)
        dmg:SetDamageType(DMG_SLASH)
        BOOK_DOTA.SetDamageType(dmg, BOOK_DOTA.DAMAGE_TYPES.PHYSICAL)
        dmg:SetDamagePosition(tr.HitPos)
        dmg:SetDamageForce(ply:GetAimVector() * 600)
        tr.Entity:TakeDamageInfo(dmg)
		self:DoHitFx(tr.Entity, self.Primary.Damage, tr, DMG_SLASH)
    end

    -- Кровавые эффекты и звук удара (как в Dark Arts)
    if tr.Hit then
        if IsValid(tr.Entity) and (tr.Entity:IsPlayer() or tr.Entity:IsNPC() or tr.Entity:IsNextBot()) then
            -- Основной кровавый выброс
            local eff1 = EffectData()
            eff1:SetOrigin(tr.HitPos)
            eff1:SetNormal(tr.HitNormal)
            eff1:SetScale(1.5)
            util.Effect("BloodImpact", eff1, true, true)

            local eff2 = EffectData()
            eff2:SetOrigin(tr.HitPos)
            eff2:SetNormal(tr.HitNormal)
            eff2:SetScale(1)
            util.Effect("bloodspray", eff2, true, true)

            -- 4 брызги вокруг
            for i = 1, 4 do
                timer.Simple(i * 0.03, function()
                    if not IsValid(tr.Entity) then return end
                    local ed = EffectData()
                    ed:SetOrigin(tr.Entity:WorldSpaceCenter() + VectorRand() * 20)
                    ed:SetNormal(VectorRand():GetNormalized())
                    ed:SetScale(12)
                    util.Effect("BloodImpact", ed, true, true)
                end)
            end

            -- Звук удара на цели
            tr.Entity:EmitSound("weapons/knife/knife_hit1.wav", 90, 70)

            -- Тряска камеры жертвы
            if tr.Entity:IsPlayer() then
                tr.Entity:ViewPunch(Angle(
                    math.Rand(-10, 10),
                    math.Rand(-15, 15),
                    math.Rand(-10, 10)
                ))
            end
        elseif not tr.HitSky then
            -- Попали в мир — искры
            local eff = EffectData()
            eff:SetOrigin(tr.HitPos)
            eff:SetNormal(tr.HitNormal)
            util.Effect("GlassImpact", eff, true, true)
        end
    end
end

-- =========================================================
-- ПКМ — метательный нож
-- =========================================================

function SWEP:SecondaryAttack()
    local ply = self:GetOwner()
    if not IsValid(ply) then return end
    if not IsFirstTimePredicted() then return end

    if CurTime() < self:GetNextSecondaryFire() then return end
    self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)

    if self:GetKnives() <= 0 then
        if CurTime() >= self:GetNextReload() then
            self:SetNextReload(CurTime() + self.ReloadTime)
    ply:EmitSound("weapons/iceaxe/iceaxe_swing1.wav", 90, 200)
        end
        return
    end

    self:SetKnives(self:GetKnives() - 1)

    if self:GetKnives() < self.MaxKnives and self:GetNextReload() <= 0 then
        self:SetNextReload(CurTime() + self.ReloadTime)
    end

    self:SendWeaponAnim(ACT_VM_DRAW)
    ply:SetAnimation(PLAYER_ATTACK1)
    self.Idle = 0
    if IsValid(ply:GetViewModel()) then
        self.IdleTimer = CurTime() + ply:GetViewModel():SequenceDuration()
    end
    ply:EmitSound("weapons/iceaxe/iceaxe_swing1.wav", 90, 150)

    if SERVER then
        if not scripted_ents.GetStored(self.ProjectileClass) then
            ply:ChatPrint("[Knives] Projectile '" .. self.ProjectileClass .. "' not found.")
            return
        end

        local proj = ents.Create(self.ProjectileClass)
        if not IsValid(proj) then return end

        local aim = ply:GetAimVector()
        local spawnPos = ply:EyePos() + aim * 24 + Vector(0, 0, -4)

        proj:SetPos(spawnPos)
        proj:SetAngles(aim:Angle())
        proj:SetOwner(ply)
        proj:SetPhysicsAttacker(ply)
        proj:SetOwnerPlayer(ply)

        proj.Damage = self.Secondary.Damage
        proj.Speed = self.Secondary.Speed
        proj.Gravity = self.Secondary.Gravity
        proj.Direction = aim

        proj:Spawn()
        proj:Activate()

        local phys = proj:GetPhysicsObject()
        if IsValid(phys) then
            phys:AddAngleVelocity(Vector(math.random(-300, 300), math.random(-300, 300), math.random(-300, 300)))
        end
    end
end

-- =========================================================
-- THINK — таймер восстановления ножей
-- =========================================================

function SWEP:Think()
    local vm = IsValid(self.Owner) and self.Owner:GetViewModel()
    if IsValid(vm) then
        self.BaseClass.Think(self)
    end

    local ply = self:GetOwner()
    if not IsValid(ply) then return end
    if not ply:Alive() then return end

    local knives = self:GetKnives()

    if CLIENT then
        if knives ~= self._lastKnifeCount then
            self._lastKnifeCount = knives
            ApplyKnifeVisibility(self, knives)
        end
    end

    if knives < self.MaxKnives then
        local nextReload = self:GetNextReload()
        if nextReload > 0 and CurTime() >= nextReload then
            self:SetKnives(knives + 1)
    ply:EmitSound("weapons/iceaxe/iceaxe_swing1.wav", 90, 200)

            if self:GetKnives() < self.MaxKnives then
                self:SetNextReload(CurTime() + self.ReloadTime)
            else
                self:SetNextReload(0)
            end
        end
    else
        self:SetNextReload(0)
    end
end

-- =========================================================
-- ХОЛСТЕР / УДАЛЕНИЕ
-- =========================================================

function SWEP:Holster()
    return self.BaseClass.Holster(self)
end

function SWEP:OnRemove()
    self.BaseClass.OnRemove(self)
end
if CLIENT then
    function SWEP:DrawWorldModel()
        -- Синхронизируем видимость 3D-элементов по NWInt
        if ApplyKnifeVisibility then
            ApplyKnifeVisibility(self, self:GetKnives())
        end

        -- Отрисовка базовым классом (рисует self:DrawModel() + WElements)
        self.BaseClass.DrawWorldModel(self)
    end
end
-- =========================================================
-- КЛИЕНТ: видимость ножей
-- =========================================================
if CLIENT then

    local KNIFE_HIDE_LAYERS = {
        {
            "element_name_c_c_c",
            "1415141_c_c",
            "1415141_c_c+",
            "element_name1_c_c_c",
        },
        {
            "element_name_c_c",
            "1415141_c",
            "1415141_c+",
            "element_name1_c_c",
        },
        {
            "element_name_c",
            "1415141",
            "1415141+",
            "element_name1_c",
        },
    }

    function ApplyKnifeVisibility(wep, knives)
        if not IsValid(wep) then return end
        if wep._lastAppliedKnives == knives then return end
        wep._lastAppliedKnives = knives

        local hideCount = math.Clamp(wep.MaxKnives - knives, 0, #KNIFE_HIDE_LAYERS)

        for level, names in ipairs(KNIFE_HIDE_LAYERS) do
            local hide = (level <= hideCount)

            for _, name in ipairs(names) do
                if wep.VElements and wep.VElements[name] then
                    wep.VElements[name].hide = hide
                end
                if wep.WElements and wep.WElements[name] then
                    wep.WElements[name].hide = hide
                end
            end
        end

        wep.vRenderOrder = nil
        wep.wRenderOrder = nil
    end
end