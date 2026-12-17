if SERVER then
    AddCSLuaFile()
    include("weapon_book_base_melee.lua")
end

SWEP.Base = "weapon_book_base_melee"
SWEP.PrintName = "Repair Kit"

SWEP.Purpose      = "A portable toolkit for battlefield repairs. Slowly restores a friendly tower's structural integrity."
SWEP.Instructions = "LMB - repair the friendly tower you're looking at. 25 HP/s for 30s. Cannot stack. Does not work on fountains."

SWEP.Category = "Library of the Banished"
SWEP.SubCategory = "Special"

SWEP.Spawnable = true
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
	["ValveBiped.Bip01_L_Hand"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(38.802, -32.335, -66.826) },
	["ValveBiped.Bip01_R_Finger0"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(-32.335, -12.934, -28.024) },
	["ValveBiped.Bip01_R_Finger01"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(6.467, -19.401, 4.311) },
	["ValveBiped.Bip01_R_Finger02"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(-10.778, -32.335, 0) },
	["ValveBiped.Bip01_R_Finger1"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(0, 36.647, 0) },
	["ValveBiped.Bip01_R_Finger2"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(0, 25.868, 0) },
	["ValveBiped.Bip01_R_Finger3"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(0, 25.868, 0) },
	["ValveBiped.Bip01_R_Finger4"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(0, 21.557, 0) },
	["ValveBiped.Bip01_R_Hand"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(-4.311, -25.868, 71.138) },
	["ValveBiped.Bip01_R_UpperArm"] = { scale = Vector(1, 1, 1), pos = Vector(0, 0, 0), angle = Angle(0, 15.09, 12.934) }
}

SWEP.SCKMaterials = {}

SWEP.IronSightsPos = Vector(0, 0, 0)
SWEP.IronSightsAng = Vector(0, 0, 0)

SWEP.VElements = {
	["element_name"] = { type = "Model", model = "models/hunter/tubes/tube1x1x2.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.078, 2.127, 3.543), angle = Angle(180, 0, 0), size = Vector(0.05, 0.05, 0.17), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/gibs/woodgibs/woodgibs03", skin = 0, bodygroup = {} },
	["element_name1"] = { type = "Model", model = "models/hunter/blocks/cube025x05x025.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(0.126, -2.54, 10.418), angle = Angle(0, 90, 0), size = Vector(0.4, 0.4, 0.4), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/metalwall005b", skin = 0, bodygroup = {} },
	["element_name12"] = { type = "Model", model = "models/phxtended/bar1x45b.mdl", bone = "ValveBiped.Bip01_L_Hand", rel = "", pos = Vector(1.5, 4.933, -2.88), angle = Angle(-31.388, 38.761, 76.981), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["element_name12_c"] = { type = "Model", model = "models/phxtended/bar1x45b.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name12", pos = Vector(1.835, -0.854, -1.96), angle = Angle(180, 0, -36.226), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["element_name14"] = { type = "Model", model = "models/hunter/misc/platehole1x1d.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name12_c", pos = Vector(1.381, -12.771, -1.553), angle = Angle(-101.887, 90, 90), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["element_name14_c"] = { type = "Model", model = "models/hunter/misc/platehole1x1d.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name12_c", pos = Vector(0.492, -12.411, 6.213), angle = Angle(20.377, 90, 90), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} }
}

SWEP.WElements = {
	["element_name"] = { type = "Model", model = "models/hunter/tubes/tube1x1x2.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "", pos = Vector(3.99, 2.108, 4.936), angle = Angle(180, 0, 0), size = Vector(0.05, 0.05, 0.17), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/gibs/woodgibs/woodgibs03", skin = 0, bodygroup = {} },
	["element_name1"] = { type = "Model", model = "models/hunter/blocks/cube025x05x025.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name", pos = Vector(0.126, -2.54, 10.418), angle = Angle(0, 90, 0), size = Vector(0.4, 0.4, 0.4), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/metalwall005b", skin = 0, bodygroup = {} },
	["element_name12"] = { type = "Model", model = "models/phxtended/bar1x45b.mdl", bone = "ValveBiped.Bip01_L_Hand", rel = "", pos = Vector(1.5, 4.933, -2.88), angle = Angle(-31.388, 38.761, 76.981), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["element_name12_c"] = { type = "Model", model = "models/phxtended/bar1x45b.mdl", bone = "ValveBiped.Bip01_L_Hand", rel = "element_name12", pos = Vector(1.835, -0.854, -1.96), angle = Angle(180, 0, -36.226), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["element_name14"] = { type = "Model", model = "models/hunter/misc/platehole1x1d.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name12_c", pos = Vector(1.381, -12.771, -1.553), angle = Angle(-101.887, 90, 90), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} },
	["element_name14_c"] = { type = "Model", model = "models/hunter/misc/platehole1x1d.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name12_c", pos = Vector(0.492, -12.411, 6.213), angle = Angle(20.377, 90, 90), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_canal/canal_bridge_railing_01a", skin = 0, bodygroup = {} }
}



SWEP.Primary.ClipSize    = 1
SWEP.Primary.DefaultClip = 1
SWEP.Primary.Ammo        = "none"
SWEP.Primary.Automatic   = false
SWEP.Secondary.Ammo      = "none"
SWEP.DrawHUD = true
SWEP.RemoveWhenEmpty = true

SWEP.DrawAmmo = true
SWEP.DrawCrosshair = true

-- Настройки
SWEP.CastTime      = 0.5       -- задержка перед применением
SWEP.HealDuration  = 30.0      -- 30 секунд
SWEP.HealInterval  = 1.0       -- тик раз в секунду
SWEP.HealAmount    = 25        -- +25 HP за тик = 25 HP/сек
SWEP.Cooldown      = 5.0       -- кд между применениями
SWEP.MaxRange      = 400       -- дистанция до башни

-- =========================================================
-- ОБЩЕЕ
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
-- Валидация цели: своя башня, не фонтан, не на кулдауне
-- =========================================================
function SWEP:CanRepair(ply, ent)
    if not IsValid(ent) then return false, "No target" end
    if ent:GetClass() ~= "thaum_tower" then return false, "Not a tower" end
    if not ent.GetTeamId then return false, "Not a tower" end

    -- Своя команда
    if ent:GetTeamId() ~= ply:Team() then return false, "Not your tower" end

    -- Не фонтан
   local lane = ent.GetLaneId and ent:GetLaneId() or ""
    if lane == "fountain" then
        return false, "Cannot repair fountains"
    end

    if not ent:Health() or ent:Health() <= 0 then return false, "Tower is destroyed" end
    if ent:Health() >= ent:GetMaxHealth() then return false, "Tower is at full health" end

    -- Не стакается
    if ent.RepairKitHealing then return false, "Already being repaired" end

    return true
end

-- =========================================================
-- ЛКМ — применить на башню под прицелом
-- =========================================================
function SWEP:PrimaryAttack()
    local ply = self:GetOwner()
    if not IsValid(ply) then return end
 --   if not IsFirstTimePredicted() then return end

    if self:Clip1() <= 0 then
     --   ply:ChatPrint("[Repair Kit] No charges left.")
        ply:EmitSound("buttons/button10.wav", 70, 70)
        return
    end

    if CurTime() < self.NextUse then
        ply:EmitSound("buttons/button10.wav", 70, 70)
        return
    end

    -- Ищем башню под прицелом
    local tr = util.TraceLine({
        start  = ply:EyePos(),
        endpos = ply:EyePos() + ply:GetAimVector() * self.MaxRange,
        filter = ply,
        mask   = MASK_SOLID,
    })

    local target = tr.Entity

    -- Не попали напрямую — ищем ближайшую башню в радиусе от точки попадания
    if not IsValid(target) or target:GetClass() ~= "thaum_tower" then
        local best, bestDist = nil, 150 * 150
        for _, ent in ipairs(ents.FindByClass("thaum_tower")) do
            if not IsValid(ent) then continue end
            local d = ent:GetPos():DistToSqr(tr.HitPos)
            if d < bestDist then
                bestDist = d
                best = ent
            end
        end
        target = best
    end

    local ok, err = self:CanRepair(ply, target)
    if not ok then
     --   ply:ChatPrint("[Repair Kit] " .. err)
        ply:EmitSound("buttons/button10.wav", 70, 70)
        return
    end

    -- Тратим заряд
    self:SetClip1(self:Clip1() - 1)

    self:StartRepair(ply, target)
    self:SetNextPrimaryFire(CurTime() + self.Cooldown)
    self:SetNextSecondaryFire(CurTime() + self.Cooldown)

    self:CheckEmpty(ply)
end

-- ПКМ отключаем — только ЛКМ по башне
function SWEP:SecondaryAttack()
    local ply = self:GetOwner()
    if not IsValid(ply) then return end
  -- ply:ChatPrint("[Repair Kit] Aim at a friendly tower and press LMB.")
end

-- =========================================================
-- Запуск ремонта
-- =========================================================
function SWEP:StartRepair(ply, tower)
    self.NextUse = CurTime() + self.Cooldown

    ply:SetAnimation(PLAYER_ATTACK1)
    self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
    ply:EmitSound("items/smallmedkit1.wav", 75, 100)

    local owner      = ply
    local towerEnt   = tower
    local castTime   = self.CastTime
    local duration   = self.HealDuration
    local interval   = self.HealInterval
    local amount     = self.HealAmount

    timer.Simple(castTime, function()
        if not IsValid(owner) then return end
        if not IsValid(towerEnt) then return end
        if not towerEnt:Health() or towerEnt:Health() <= 0 then return end

        towerEnt.RepairKitHealing = true

        local eff = EffectData()
        eff:SetOrigin(towerEnt:WorldSpaceCenter())
        eff:SetScale(2)
        eff:SetColor(80)
        util.Effect("cball_explode", eff, true, true)

        towerEnt:EmitSound("ambient/energy/zap" .. math.random(1, 9) .. ".wav", 100, 100)

        local ticks = math.floor(duration / interval)
        local tick  = 0

        local function RepairTick()
            if not IsValid(towerEnt) then return end
            if not towerEnt.RepairKitHealing then return end
            if not towerEnt:Health() or towerEnt:Health() <= 0 then
                towerEnt.RepairKitHealing = nil
                return
            end

            local cur = towerEnt:Health()
            local mx  = towerEnt:GetMaxHealth() or cur
            towerEnt:SetHealth(math.min(cur + amount, mx))

            -- Визуал
            local eff2 = EffectData()
            eff2:SetOrigin(towerEnt:WorldSpaceCenter() + Vector(0, 0, 60) + VectorRand() * 20)
            eff2:SetScale(1)
            eff2:SetColor(80)
            util.Effect("cball_explode", eff2, true, true)

            tick = tick + 1
            if tick >= ticks then
                towerEnt.RepairKitHealing = nil
            else
                timer.Simple(interval, RepairTick)
            end
        end

        RepairTick()
    end)
end

-- =========================================================
-- Сброс флага при удалении башни
-- =========================================================
hook.Add("EntityRemoved", "RepairKit_TowerCleanup", function(ent)
    if IsValid(ent) and ent:GetClass() == "thaum_tower" then
        ent.RepairKitHealing = nil
    end
end)

-- =========================================================
-- THINK — idle animation
-- =========================================================
function SWEP:Think()
    local vm = IsValid(self.Owner) and self.Owner:GetViewModel()
    if IsValid(vm) then
        self.BaseClass.Think(self)
    end
end

-- =========================================================
-- КЛИЕНТ
-- =========================================================
if CLIENT then
    hook.Add("HUDPaint", "RepairKit_HUD", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local wep = ply:GetActiveWeapon()
        if not IsValid(wep) or wep:GetClass() ~= "weapon_book_repairkit" then return end

        local x = ScrW() * 0.5
        local y = ScrH() * 0.85

        local nextUse = wep.NextUse or 0
        if CurTime() < nextUse then
            local remaining = nextUse - CurTime()
            draw.SimpleText(
                "Repair cooldown: " .. string.format("%.1f", remaining) .. "s",
                "DermaDefaultBold",
                x, y,
                Color(200, 180, 120),
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
            )
        end
    end)

    -- Визуальный эффект ремонта на башне
    hook.Add("PostDrawTranslucentRenderables", "RepairKit_FX", function()
        for _, ent in ipairs(ents.FindByClass("thaum_tower")) do
            if not IsValid(ent) then continue end
            if not ent.RepairKitHealing then continue end

            local pos = ent:WorldSpaceCenter() + Vector(0, 0, 80)
            render.SetColorMaterial()
            render.DrawSphere(pos, 30 + math.sin(CurTime() * 3) * 5, 16, 16, Color(255, 200, 80, 40))
        end
    end)
end