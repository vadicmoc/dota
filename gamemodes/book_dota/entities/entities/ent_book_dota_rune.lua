AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName   = "Rune"
ENT.Spawnable   = false
ENT.AdminOnly   = true

ENT.WElements = {

	["element_name"] = { type = "Model", model = "models/gibs/furniture_gibs/furniture_vanity01a_shard01.mdl", bone = "static_prop", rel = "", pos = Vector(-13.49, -1.4, -3.381), angle = Angle(15.849, -70.189, 88.302), size = Vector(10, 2, 15), color = Color(255, 255, 255, 178), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/shiny", skin = 0, bodygroup = {} },
	["element_name++"] = { type = "Model", model = "models/gibs/furniture_gibs/furniture_vanity01a_shard01.mdl", bone = "static_prop", rel = "", pos = Vector(8.419, 6.75, 5.84), angle = Angle(15.849, 76.981, 88.302), size = Vector(10, 2, 15), color = Color(255, 255, 255, 153), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/shiny", skin = 0, bodygroup = {} },
	["element_name+++"] = { type = "Model", model = "models/gibs/furniture_gibs/furniture_vanity01a_shard01.mdl", bone = "static_prop", rel = "", pos = Vector(0.827, -10.195, -15.66), angle = Angle(15.849, 174.34, 88.302), size = Vector(10, 2, 15), color = Color(255, 255, 255, 170), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/shiny", skin = 0, bodygroup = {} },
	["element_name++++"] = { type = "Model", model = "models/gibs/furniture_gibs/furniture_vanity01a_shard01.mdl", bone = "static_prop", rel = "", pos = Vector(12.56, -4.905, 3.705), angle = Angle(15.849, 115.472, 88.302), size = Vector(10, 2, 15), color = Color(255, 255, 255, 165), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/shiny", skin = 0, bodygroup = {} },
	["element_name+++++"] = { type = "Model", model = "models/gibs/furniture_gibs/furniture_vanity01a_shard01.mdl", bone = "static_prop", rel = "", pos = Vector(-4.384, 10.961, 4.134), angle = Angle(15.849, 6.792, 88.302), size = Vector(10, 2, 15), color = Color(255, 255, 255, 178), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/shiny", skin = 0, bodygroup = {} },
	["main"] = { type = "Model", model = "models/props_wasteland/wood_fence02a_shard01a.mdl", bone = "static_prop", rel = "", pos = Vector(-13.71, 4.921, -41.689), angle = Angle(15.849, 6.792, 0), size = Vector(10, 5, 2), color = Color(255, 255, 255, 119), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/shiny", skin = 0, bodygroup = {} },
--	["main+"] = { type = "Model", model = "models/props_wasteland/wood_fence02a_shard01a.mdl", bone = "static_prop", rel = "main", pos = Vector(-13.24, 4.952, -45.238), angle = Angle(15.849, 6.792, 0), size = Vector(10.2, 5.2, 2.2), color = Color(255, 255, 255, 106), surpresslightning = false, bonemerge = false, highrender = true, nocull = false, material = "models/alyx/emptool_glow", skin = 0, bodygroup = {} }
}

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "RuneType")
end

-- =========================================================
-- SERVER
-- =========================================================
if SERVER then
    local RUNE_HP = 150

    function ENT:Initialize()
        local id  = BOOK_DOTA.RuneTypeList[math.random(#BOOK_DOTA.RuneTypeList)]
        self:SetRuneType(id)

        local def = BOOK_DOTA.Runes.TYPES[id]
        if not def then
            self:Remove()
            return
        end

        self:SetModel(self.Model)
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
        self:SetMaterial("Models/effects/vol_light001")
        self:SetColor(def.color)
        self:SetRenderMode(RENDERMODE_TRANSALPHA)
        self:DrawShadow(false)

        -- Физика заморожена — руну нельзя толкать
        local phys = self:GetPhysicsObject()
        if IsValid(phys) then
            phys:EnableMotion(false)
            phys:Sleep()
        end

        -- HP: руну можно сломать
        self:SetHealth(RUNE_HP)
        self._dying = false

        -- Автоудаление через LIFETIME
        timer.Simple(BOOK_DOTA.Runes.LIFETIME, function()
            if IsValid(self) then self:Remove() end
        end)

        for _, ply in ipairs(player.GetAll()) do
            if IsValid(ply) then
         --       ply:ChatPrint("[Rune] " .. def.name .. " rune has spawned!")
            end
        end
    end

    -- =========================================================
    -- ПУТЬ 1: игрок коснулся — эффект применяется
    -- =========================================================
    function ENT:StartTouch(ent)
        if self._dying then return end
        if not IsValid(ent) or not ent:IsPlayer() then return end
        if not ent:Alive() then return end
        local t = ent:Team()
        if t ~= 2 and t ~= 3 then return end

        self._dying = true
        BOOK_DOTA:ApplyRune(ent, self:GetRuneType())
        self:Remove()
    end

    -- =========================================================
    -- ПУТЬ 2: руну сломали уроном — эффект никому не достаётся
    -- =========================================================
    function ENT:OnTakeDamage(dmg)
        if self._dying then return end

        local amt = dmg:GetDamage()
        if not amt or amt <= 0 then return end

        local newHp = self:Health() - amt
        if newHp <= 0 then
            self._dying = true
            -- Эффект НЕ применяется. Просто исчезает.
            self:Remove()
            return
        end

        self:SetHealth(newHp)
    end
end

-- =========================================================
-- CLIENT
-- =========================================================
if CLIENT then
    local glowMat = Material("sprites/light_glow02_add")

    hook.Add("PrePlayerDraw", "BookDota_Rune_InvisHide", function(ply)
        if ply ~= LocalPlayer() and ply:GetNWBool("BookDota_Invis", false) then
            return true
        end
    end)

    -- =========================================================
    -- SETUP: фазы левитации (один раз при создании)
    -- =========================================================
    function ENT:PostInit()
        for name, v in pairs(self.WElements) do
            if v.pos then
                v._origZ = v.pos.z
                v._phase = math.Rand(0, math.pi * 2)
                v._speed = math.Rand(1.2, 2.2)
                v._amp   = math.Rand(2, 5)
            end
        end

        -- main+ следует за main — не даём ему собственной анимации
   --     local mainPlusEl = self.WElements["main+"]
   --     if mainPlusEl then mainPlusEl._amp = 0 end
    end

    -- =========================================================
    -- PER-FRAME: перекраска по типу + левитация
    -- =========================================================
    function ENT:PreDrawWorldModel(alpha)
        local base = scripted_ents.GetStored("ent_book_sck_base")
        if base and base.PreDrawWorldModel then
            base.PreDrawWorldModel(self, alpha)
        end

        local id  = self:GetRuneType()
        local def = id and BOOK_DOTA.Runes.TYPES[id]
        if not def then return end

        local now = CurTime()
        for _, v in pairs(self.WElements) do
            -- RGB в цвет руны. Альфа уже проставлена parent'ом.
            if v.color then
                v.color.r = def.color.r
                v.color.g = def.color.g
                v.color.b = def.color.b
            end

            if v.pos and v._origZ and v._amp and v._amp > 0 then
                local off = math.sin(now * v._speed + v._phase) * v._amp
                v.pos.z = v._origZ + off
            end
        end
    end

    -- =========================================================
    -- Draw: спрайтовый glow
    -- =========================================================
    function ENT:Draw()
        local id  = self:GetRuneType()
        local def = id and BOOK_DOTA.Runes.TYPES[id]
        if not def then return end

        local basePos = self:GetPos()
        local bobZ    = math.sin(CurTime() * 2) * 6
        local pos     = basePos + Vector(0, 0, 20 + bobZ)

        render.SetMaterial(glowMat)
        render.DrawSprite(pos, 72, 72, def.color)
        render.DrawSprite(pos, 28, 28, Color(255, 255, 255, 220))
        render.DrawSprite(basePos + Vector(0, 0, 2), 40, 40,
            Color(def.color.r, def.color.g, def.color.b, 80))
    end
end