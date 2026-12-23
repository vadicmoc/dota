AddCSLuaFile()

ENT.Type = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName   = "Forge"
ENT.IsBuilding = true
ENT.Author      = "BookDota"
ENT.Category    = "Library of the Banished"
ENT.SubCategory = "Thaumaturgy"
ENT.Spawnable   = false
ENT.AdminOnly   = false

ENT.Model = "models/hunter/tubes/tube2x2x2.mdl"
ENT.WElements = {

	["element_name"] = { type = "Model", model = "models/cliffs/rocks_large03_veg.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, -43.774), angle = Angle(0, -126.792, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1"] = { type = "Model", model = "models/props_forest/furnace01.mdl", bone = "static_prop", rel = "element_name", pos = Vector(-17.183, 1.054, 0.68), angle = Angle(0, 90.566, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name11"] = { type = "Model", model = "models/props_canal/mattpipe.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name1", pos = Vector(-10.566, 30.189, 111.698), angle = Angle(0, 95.094, 0), size = Vector(3, 3, 3), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name11+"] = { type = "Model", model = "models/props_canal/mattpipe.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name1", pos = Vector(3.019, 30.189, 98.113), angle = Angle(0, 95.094, 0), size = Vector(3, 3, 3), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name111"] = { type = "Model", model = "models/props_c17/gravestone004a.mdl", bone = "static_prop", rel = "element_name", pos = Vector(-11.938, -22.726, 22.222), angle = Angle(101.887, -92.83, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_vents/borealis_vent001c", skin = 0, bodygroup = {} },
	["element_name1111"] = { type = "Model", model = "models/hunter/blocks/cube025x05x025.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name111", pos = Vector(10.669, 6.358, -0.221), angle = Angle(-33.962, 43.019, 0), size = Vector(0.5, 0.5, 0.5), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_combine/metal_combinebridge001", skin = 0, bodygroup = {} },
	["element_name11111"] = { type = "Model", model = "models/hunter/tubes/tube1x1x1.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name1111", pos = Vector(-2.75, -0.128, 2.889), angle = Angle(-90.566, 0, 0), size = Vector(0.05, 0.05, 0.5), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_foliage/oak_tree01", skin = 0, bodygroup = {} }
}

ENT.WElementsJiggle = {
    ["Base"] = true,
}



function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "TeamId")
end

if SERVER then
    function ENT:Initialize()
        self:SetModel(self.Model)
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
        self:SetUseType(SIMPLE_USE)
        self:SetMaterial("Models/effects/vol_light001")
        self:SetColor(Color(255, 255, 255, 255))
        self:SetRenderMode(1)
        
        -- Задаем точку, откуда будет идти свет (чуть выше центра модели)
        self.LightPos = self:GetPos() + Vector(0, 0, 40) 

        local phys = self:GetPhysicsObject()
        if IsValid(phys) then
            phys:Wake()
            phys:EnableMotion(false)
        end
    end
    function ENT:OnTakeDamage(dmg)
        return 0
    end

    function ENT:Use(activator)
        if not IsValid(activator) or not activator:IsPlayer() then return end
        if activator:GetNWBool("InLobby", false) then return end
        if not activator:Alive() then return end

        local myTeam = activator:Team()
        if myTeam ~= 2 and myTeam ~= 3 then return end

        if self:GetTeamId() ~= 0 and self:GetTeamId() ~= myTeam then
            activator:ChatPrint("[Dota] This is not your forge.")
            return
        end

        if not (EQUIPMENT and EQUIPMENT.BuildForgeData) then
            print("[Forge] EQUIPMENT.BuildForgeData not found")
            return
        end

        local data = EQUIPMENT.BuildForgeData(activator)
        net.Start("BookDota_Forge_Data")
            net.WriteTable(data)
        net.Send(activator)

        print(string.format("[Forge] Sent data to %s: %d recipes",
            activator:Nick(), #(data.recipes or {})))
    end
end

if CLIENT then
    -- =========================================================
    -- Троттлинг света и партиклов.
    -- DynamicLight/ParticleEmitter в ENT:Draw — дорого: Draw
    -- вызывается каждый кадр для каждой кузни.
    -- Выносим в клиентский Think с обновлением ~10 раз/сек.
    -- =========================================================
    local FORGE_FX_INTERVAL = 0.1   -- сек между обновлениями эффектов

    function ENT:Think()
        local now = CurTime()
        if now < (self._nextForgeFX or 0) then
            self:NextThink(now + 0.05)
            return true
        end
        self._nextForgeFX = now + FORGE_FX_INTERVAL

        local t = CurTime()

        -- Мерцание
        local flicker = math.sin(t * 10) * 0.1 + math.cos(t * 23) * 0.05
        local brightness = 2.5 + flicker

        -- Позиции света
        local lightPos    = self:GetPos() + Vector(0, 0, 35)
        local lightPosLow = self:GetPos() + Vector(0, 0, 15)

        -- Теплый оранжево-жёлтый цвет
        local r, g, b = 255, 140, 40

        -- 1. Основной свет
        DynamicLight(lightPos.x, lightPos.y, lightPos.z, 200, r, g, b, brightness, 0)

        -- 2. Свет из топки пониже
        DynamicLight(lightPosLow.x, lightPosLow.y, lightPosLow.z, 120, 255, 80, 0, 1.5, 0)

        -- 3. Искры (редко)
        if math.random(1, 15) == 1 then
            local emitter = ParticleEmitter(self:GetPos())
            if emitter then
                local p = emitter:Add("particle/fire", lightPos + VectorRand() * 20)
                if p then
                    p:SetDieTime(0.6)
                    p:SetStartSize(15)
                    p:SetEndSize(1)
                    p:SetStartAlpha(255)
                    p:SetEndAlpha(0)
                    p:SetColor(255, 100, 20)
                    p:SetVelocity(Vector(0, 0, math.random(20, 40)))
                    p:SetGravity(Vector(0, 0, 50))
                end
                emitter:Finish()
            end
        end

        self:NextThink(now + 0.05)
        return true
    end

    function ENT:Draw()
        self:DrawModel()
        -- Вся логика света/партиклов теперь в Think
    end
end