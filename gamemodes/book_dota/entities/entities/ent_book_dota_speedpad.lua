AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName   = "Speed Pad"
ENT.Author      = "Vadicmoc"
ENT.Category    = "Library of the Banished"
ENT.SubCategory = "Dota Props"
ENT.Spawnable   = true
ENT.AdminOnly   = true

ENT.Model = "models/hunter/plates/plate075x075.mdl"

-- =========================================================
-- ПАРАМЕТРЫ (обычные поля)
--   SpeedBonusPercent — +N% к скорости
--   Duration          — длительность баффа, сек
--   Cooldown          — антиспам
--   TriggerRadius     — радиус срабатывания
-- =========================================================
ENT.SpeedBonusPercent = 125
ENT.Duration          = 2.0
ENT.Cooldown          = 2.5
ENT.TriggerRadius     = 110

-- =========================================================
-- ГЕТТЕРЫ / СЕТТЕРЫ
-- =========================================================
function ENT:GetSpeedBonusPercent()  return self.SpeedBonusPercent or 50 end
function ENT:SetSpeedBonusPercent(v) self.SpeedBonusPercent = tonumber(v) or self.SpeedBonusPercent end

function ENT:GetDuration()           return self.Duration or 3.0 end
function ENT:SetDuration(v)          self.Duration = tonumber(v) or self.Duration end

function ENT:GetCooldown()           return self.Cooldown or 0.5 end
function ENT:SetCooldown(v)          self.Cooldown = tonumber(v) or self.Cooldown end

function ENT:GetTriggerRadius()      return self.TriggerRadius or 110 end
function ENT:SetTriggerRadius(v)     self.TriggerRadius = tonumber(v) or self.TriggerRadius end

-- =========================================================
-- ВИЗУАЛ (твой SCK)
-- =========================================================
ENT.WElements = {
	["element_name"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(8.186, -6.204, -1.437), angle = Angle(0, 0, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-14.398, -9.767, -2.365), angle = Angle(0, 76.981, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name++"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-21.741, 10.599, -2.955), angle = Angle(0, 147.17, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+++"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-8.871, 23.469, -3.479), angle = Angle(0, -110.943, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name++++"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(9.882, 17.989, -2.818), angle = Angle(0, -67.925, 0), size = Vector(0.2, 0.2, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+++++"] = { type = "Model", model = "models/hunter/misc/sphere025x025.mdl", bone = "static_prop", rel = "", pos = Vector(-5.085, 6.752, 3.233), angle = Angle(0, -24.906, 0), size = Vector(3, 3, 0.75), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = true, material = "models/props_combine/stasisshield_sheet", skin = 0, bodygroup = {} },
	["element_name+++++++"] = { type = "Model", model = "models/hunter/misc/cone1x05.mdl", bone = "static_prop", rel = "", pos = Vector(-5.085, 6.752, 60), angle = Angle(-90, 0, 0), size = Vector(0.25, 0.25, 0.5), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = true, material = "models/props_combine/stasisshield_sheet", skin = 0, bodygroup = {} }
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

    local pct = self:GetSpeedBonusPercent() / 100
    local dur = self:GetDuration()
    local cooldown = self:GetCooldown()

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then continue end
        if ply:GetMoveType() == MOVETYPE_NOCLIP then continue end
        if ply:GetPos():DistToSqr(myPos) > r2 then continue end
        if now < (ply._NextSpeedPadUse or 0) then continue end

        ply._NextSpeedPadUse = now + cooldown

        -- =========================================================
        -- Инициализация «базовой» скорости пада:
        --   при первом срабатывании берём текущую скорость
        --   минус любые прошлые баффы пада (если остались).
        -- =========================================================
        local padState = ply._SpeedPadState or {
            baseWalk = ply:GetWalkSpeed(),
            baseRun  = ply:GetRunSpeed(),
            endTime  = 0,
        }

        -- Если бафф ещё активен — обновляем baseWalk/baseRun
        -- только на разницу: чтобы не накапливать стаки.
        -- Точнее: baseWalk — это скорость БЕЗ баффа пада.
        -- Поэтому при повторном срабатывании НЕ трогаем baseWalk,
        -- а продлеваем только endTime.

        local newEndTime = now + dur
        if not padState.endTime or now >= padState.endTime then
    padState.endTime = newEndTime
end
        ply._SpeedPadState = padState

        -- Применяем бафф к базовой скорости
        local targetWalk = padState.baseWalk * (1 + pct)
        local targetRun  = padState.baseRun  * (1 + pct)

        ply:SetWalkSpeed(targetWalk)
        ply:SetRunSpeed(targetRun)

        ply:EmitSound("items/suitchargeok1.wav", 100, 140)
        ply:ViewPunch(Angle(0, 0, math.Rand(-3, 3)))

        local eff = EffectData()
        eff:SetOrigin(myPos)
        eff:SetScale(1.5)
        eff:SetColor(160)
        util.Effect("cball_explode", eff, true, true)
    end
end
end

if SERVER then
    timer.Create("BookDota_SpeedPadTick", 0.2, 0, function()
        local now = CurTime()
        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) then continue end
            local s = ply._SpeedPadState
            if not s then continue end

            if now >= (s.endTime or 0) then
                -- Бафф истёк — вернуть базовую скорость
                ply:SetWalkSpeed(s.baseWalk)
                ply:SetRunSpeed(s.baseRun)
                ply._SpeedPadState = nil
            end
        end
    end)
end