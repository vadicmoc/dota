AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName   = "Jump Pad"
ENT.Author      = "Vadicmoc"
ENT.Category    = "Library of the Banished"
ENT.SubCategory = "Dota Props"
ENT.Spawnable   = true
ENT.AdminOnly   = true

ENT.Model = "models/hunter/plates/plate075x075.mdl"

-- =========================================================
-- ПАРАМЕТРЫ (обычные поля — как у thaum_tower)
--   JumpPower     — вертикальный импульс
--   HorizBoost    — множитель горизонтальной скорости
--   Cooldown      — антиспам, сек
--   TriggerRadius — радиус срабатывания
-- =========================================================
ENT.JumpPower     = 600
ENT.HorizBoost    = 1.5
ENT.Cooldown      = 0.6
ENT.TriggerRadius = 110

-- =========================================================
-- ГЕТТЕРЫ / СЕТТЕРЫ
-- =========================================================
function ENT:GetJumpPower()      return self.JumpPower or 600 end
function ENT:SetJumpPower(v)     self.JumpPower = tonumber(v) or self.JumpPower end

function ENT:GetHorizBoost()     return self.HorizBoost or 1.5 end
function ENT:SetHorizBoost(v)    self.HorizBoost = tonumber(v) or self.HorizBoost end

function ENT:GetCooldown()       return self.Cooldown or 0.6 end
function ENT:SetCooldown(v)      self.Cooldown = tonumber(v) or self.Cooldown end

function ENT:GetTriggerRadius()  return self.TriggerRadius or 110 end
function ENT:SetTriggerRadius(v) self.TriggerRadius = tonumber(v) or self.TriggerRadius end

-- =========================================================
-- ВИЗУАЛ (твой SCK)
-- =========================================================
ENT.WElements = {
	["element_name"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(8.186, -6.204, -1.437), angle = Angle(0, 0, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-14.398, -9.767, -2.365), angle = Angle(0, 76.981, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name++"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-21.741, 10.599, -2.955), angle = Angle(0, 147.17, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+++"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-8.871, 23.469, -3.479), angle = Angle(0, -110.943, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name++++"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(9.882, 17.989, -2.818), angle = Angle(0, -67.925, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+++++"] = { type = "Model", model = "models/hunter/misc/sphere025x025.mdl", bone = "static_prop", rel = "", pos = Vector(-5.085, 6.752, 3.233), angle = Angle(0, -67.925, 0), size = Vector(3, 3, 0.75), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = true, material = "models/props_lab/xencrystal_sheet", skin = 0, bodygroup = {} },
	["element_name++++++"] = { type = "Model", model = "models/hunter/misc/cone1x05.mdl", bone = "static_prop", rel = "", pos = Vector(-5.085, 6.752, 30), angle = Angle(0, -67.925, 0), size = Vector(0.25, 0.25, 0.5), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = true, material = "models/props_lab/xencrystal_sheet", skin = 0, bodygroup = {} },
	["element_name+++++++"] = { type = "Model", model = "models/hunter/misc/cone1x05.mdl", bone = "static_prop", rel = "", pos = Vector(-5.085, 6.752, 60), angle = Angle(0, -67.925, 0), size = Vector(0.25, 0.25, 0.5), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = true, material = "models/props_lab/xencrystal_sheet", skin = 0, bodygroup = {} },
	["element_name++++++++"] = { type = "Model", model = "models/hunter/misc/cone1x05.mdl", bone = "static_prop", rel = "", pos = Vector(-5.085, 6.752, 90), angle = Angle(0, -67.925, 0), size = Vector(0.25, 0.25, 0.5), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = true, material = "models/props_lab/xencrystal_sheet", skin = 0, bodygroup = {} }
}

-- =========================================================
-- СЕРВЕР
-- =========================================================
if SERVER then
    function ENT:Initialize()
        self.BaseClass.Initialize(self)
self:SetMaterial("Models/effects/vol_light001")
        self:SetSolid(SOLID_NONE)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
        self:DrawShadow(false)
        self:SetRenderMode(RENDERMODE_TRANSALPHA)
    end

    function ENT:ThinkExtend()
        local now = CurTime()
        local myPos = self:GetPos() + Vector(0, 0, 8)
        local radius = self:GetTriggerRadius()
        local r2 = radius * radius

        local boost = self:GetHorizBoost()
        local jumpPower = self:GetJumpPower()
        local cooldown = self:GetCooldown()

        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) or not ply:Alive() then continue end
            if ply:GetMoveType() == MOVETYPE_NOCLIP then continue end
            if ply:GetPos():DistToSqr(myPos) > r2 then continue end
            if now < (ply._NextJumpPadUse or 0) then continue end
            if not ply:OnGround() then continue end

            local vel = ply:GetVelocity()
            local horiz = Vector(vel.x, vel.y, 0)

            ply:SetVelocity(horiz * boost + Vector(0, 0, jumpPower))
            ply:SetGroundEntity(NULL)

            ply._NextJumpPadUse = now + cooldown

            ply:EmitSound("ambient/machines/teleport1.wav", 100, 120)
            ply:ViewPunch(Angle(0, 0, math.Rand(-4, 4)))

            local eff = EffectData()
            eff:SetOrigin(myPos)
            eff:SetScale(1.5)
            eff:SetColor(200)
            util.Effect("cball_explode", eff, true, true)
        end
    end
end