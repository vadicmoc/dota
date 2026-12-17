AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName   = "Pusher"
ENT.Author      = "Vadicmoc"
ENT.Category    = "Library of the Banished"
ENT.SubCategory = "Dota Props"
ENT.Spawnable   = true
ENT.AdminOnly   = true

ENT.Model = "models/hunter/plates/plate075x075.mdl"

-- =========================================================
-- ПАРАМЕТРЫ (обычные поля)
--   PushForce     — сила толчка (юнитов/сек)
--   UpBoost       — вертикальная добавка
--   Cooldown      — антиспам
--   TriggerRadius — радиус срабатывания
-- =========================================================
ENT.PushForce     = 900
ENT.UpBoost       = 200
ENT.Cooldown      = 0.5
ENT.TriggerRadius = 110

-- =========================================================
-- ГЕТТЕРЫ / СЕТТЕРЫ
-- =========================================================
function ENT:GetPushForce()      return self.PushForce or 900 end
function ENT:SetPushForce(v)     self.PushForce = tonumber(v) or self.PushForce end

function ENT:GetUpBoost()        return self.UpBoost or 200 end
function ENT:SetUpBoost(v)       self.UpBoost = tonumber(v) or self.UpBoost end

function ENT:GetCooldown()       return self.Cooldown or 0.5 end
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
	["element_name+++++"] = { type = "Model", model = "models/hunter/misc/sphere025x025.mdl", bone = "static_prop", rel = "", pos = Vector(-5.085, 6.752, 3.233), angle = Angle(0, -24.906, 0), size = Vector(3, 3, 0.75), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = true, material = "models/props_combine/tprings_globe", skin = 0, bodygroup = {} },
	["element_name+++++++"] = { type = "Model", model = "models/hunter/misc/cone1x05.mdl", bone = "static_prop", rel = "", pos = Vector(-12.075, 0, 60), angle = Angle(-90, 0, 0), size = Vector(0.25, 0.25, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = true, material = "models/props_combine/tprings_globe", skin = 0, bodygroup = {} }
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

        local force = self:GetPushForce()
        local up = self:GetUpBoost()
        local cooldown = self:GetCooldown()

        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) or not ply:Alive() then continue end
            if ply:GetMoveType() == MOVETYPE_NOCLIP then continue end
            if ply:GetPos():DistToSqr(myPos) > r2 then continue end
            if now < (ply._NextPusherUse or 0) then continue end

            local aim = ply:GetAimVector()
            local flat = Vector(aim.x, aim.y, 0)
            if flat:LengthSqr() < 1e-4 then
                flat = ply:GetForward()
                flat.z = 0
            end
            flat:Normalize()

            ply:SetVelocity(flat * force + Vector(0, 0, up))
            ply:SetGroundEntity(NULL)

            ply._NextPusherUse = now + cooldown

            ply:EmitSound("ambient/machines/pump_loop1.wav", 100, 130)
            ply:ViewPunch(Angle(math.Rand(-6, 6), math.Rand(-6, 6), 0))

            local eff = EffectData()
            eff:SetOrigin(myPos)
            eff:SetScale(1.5)
            eff:SetColor(255)
            util.Effect("cball_explode", eff, true, true)
        end
    end
end