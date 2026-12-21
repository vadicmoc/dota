AddCSLuaFile()

ENT.Type = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName = "Sanctum"
ENT.IsBuilding = true
ENT.Author = "Vadicmoc"
ENT.Category = "Library of the Banished"
ENT.SubCategory = "Thaumaturgy"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.Model = "models/hunter/tubes/tube2x2x2.mdl"

ENT.WElements = {
	["element_name"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(14.913, -22.228, -51.656), angle = Angle(0, 0, 0), size = Vector(0.65, 0.65, 0.65), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/cliffs/rocks_medium01.mdl", bone = "static_prop", rel = "", pos = Vector(-12.615, 13.488, -46.783), angle = Angle(0, -76.981, 0), size = Vector(0.8, 0.8, 0.8), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name++"] = { type = "Model", model = "models/cliffs/rocks_small02.mdl", bone = "static_prop", rel = "", pos = Vector(-7.704, -42.11, -38.282), angle = Angle(0, -76.981, 0), size = Vector(1.6, 1.6, 1.6), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+++"] = { type = "Model", model = "models/props_wasteland/rockcliff01b.mdl", bone = "static_prop", rel = "", pos = Vector(-2.341, -13.057, 11.946), angle = Angle(0, 4.528, 0), size = Vector(0.6, 0.6, 0.6), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["glow"] = { type = "Model", model = "models/props_wasteland/rockcliff01b.mdl", bone = "static_prop", rel = "", pos = Vector(-2.341, -13.057, 11.946), angle = Angle(0, 4.528, 0), size = Vector(0.61, 0.61, 0.61), color = Color(208, 63, 0, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = false, material = "models/props_combine/stasisfield_beam", skin = 0, bodygroup = {} },
	["element_name1"] = { type = "Model", model = "models/Gibs/Antlion_gib_Large_2.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(24.549, -15.262, -4.965), angle = Angle(-65.029, 27.487, -4.426), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = false, material = "models/props_lab/xencrystal_sheet", skin = 0, bodygroup = {} },
	["rock"] = { type = "Model", model = "models/props_junk/rock001a.mdl", bone = "static_prop", rel = "", pos = Vector(21.697, 15.145, -9.747), angle = Angle(-20.767, -4.277, -7.094), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["rock+"] = { type = "Model", model = "models/props_junk/rock001a.mdl", bone = "static_prop", rel = "", pos = Vector(-3.484, 8.948, 0.516), angle = Angle(-34.868, 5.655, -29.656), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["rock++"] = { type = "Model", model = "models/props_junk/rock001a.mdl", bone = "static_prop", rel = "", pos = Vector(-21.737, 2.12, -2.379), angle = Angle(-40.901, -47.437, -45.735), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["rock+++"] = { type = "Model", model = "models/props_junk/rock001a.mdl", bone = "static_prop", rel = "", pos = Vector(-36.553, -25.065, 9.142), angle = Angle(-40.901, -47.437, -45.735), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["rock++++"] = { type = "Model", model = "models/props_junk/rock001a.mdl", bone = "static_prop", rel = "", pos = Vector(-18.465, -47.164, 1.381), angle = Angle(-35.245, -8.504, -31.385), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["rock+++++"] = { type = "Model", model = "models/props_junk/rock001a.mdl", bone = "static_prop", rel = "", pos = Vector(3.599, -54.894, 11.777), angle = Angle(-12.194, 21.859, -46.962), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["rock++++++"] = { type = "Model", model = "models/props_junk/rock001a.mdl", bone = "static_prop", rel = "", pos = Vector(23.798, -46.868, -2.993), angle = Angle(-38.303, -16.527, -37.232), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["rock+++++++"] = { type = "Model", model = "models/props_junk/rock001a.mdl", bone = "static_prop", rel = "", pos = Vector(36.357, -21.05, -5.178), angle = Angle(-64.977, -21.218, -29.985), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} }
}

ENT.WElementsJiggle = { ["Base"] = true }
ENT.BaseHealth = 99999
ENT.HealthPerPlayer = 0

function ENT:SetupDataTables()
    self:NetworkVar("Float", 0, "CooldownEnd")
end

if SERVER then
    util.AddNetworkString("BookDota_Sanctum_Buy")
    util.AddNetworkString("BookDota_Sanctum_Update")

    function ENT:Initialize()
        self:SetModel(self.Model)
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
        self:SetMaterial("Models/effects/vol_light001")
        self:SetColor(Color(255, 255, 255, 255))
        self:SetRenderMode(1)
        
        local phys = self:GetPhysicsObject()
        if IsValid(phys) then
            phys:Wake()
            phys:EnableMotion(false)
        end

        self:SetMaxHealth(self.BaseHealth)
        self:SetHealth(self.BaseHealth)
        self:SetCooldownEnd(0) -- ИНИЦИАЛИЗАЦИЯ
    end

    function ENT:OnTakeDamage(dmginfo)
        return 0
    end

    function ENT:Use(activator, caller)
        if not IsValid(activator) or not activator:IsPlayer() then return end
        if not activator:Alive() or activator:GetNWBool("InLobby", false) then return end

        activator._NextSanctumUse = activator._NextSanctumUse or 0
        if CurTime() < activator._NextSanctumUse then return end
        activator._NextSanctumUse = CurTime() + 0.5

        if CurTime() < self:GetCooldownEnd() then
            local left = math.ceil(self:GetCooldownEnd() - CurTime())
            activator:ChatPrint(" Sanctum is recharging. Wait " .. left .. "s.")
            activator:EmitSound("dota/ui_deny_cooldown.ogg", 75, 100)
            return
        end

        net.Start("BookDota_Sanctum_Update")
            net.WriteEntity(self)
            net.WriteFloat(self:GetCooldownEnd())
        net.Send(activator)
    end

    net.Receive("BookDota_Sanctum_Buy", function(_, ply)
        local ent = net.ReadEntity()
        local choice = net.ReadUInt(8)

        if not IsValid(ent) or not IsValid(ply) then return end
        if CurTime() < ent:GetCooldownEnd() then return end

        local data = BOOK_DOTA.State and BOOK_DOTA.State.players[ply:SteamID64()]
        if not data then return end

        if BOOK_DOTA:GetPlayerGold(ply) < 100 then
            ply:ChatPrint("Not enough gold!")
            ply:EmitSound("dota/ui_deny_cooldown.ogg", 75, 100)
            return
        end

        local spent = BOOK_DOTA:SpendPlayerGold(ply, 100)
        if not spent then return end
        ent:SetCooldownEnd(CurTime() + 125) -- УСТАНОВКА

        ply:EmitSound("dota/ui_buy.ogg", 75, 100)
        ent:EmitSound("dota/Weapons_towers_attack_radiant.ogg", 100, 150)

        local eff = EffectData()
        eff:SetOrigin(ent:WorldSpaceCenter())
        eff:SetScale(5)
        util.Effect("cball_explode", eff, true, true)

        if choice == 1 then
            ply:SetNWFloat("Sanctum_VampirismEnd", CurTime() + 90)
            ply:ChatPrint(" You received 25% Lifesteal for 90 seconds.")
            ApplyBookEffect(ply, "sanctum_vamp", "Sanctum Lifesteal", 90, Color(255, 50, 50))
            timer.Simple(90, function()
                if IsValid(ply) then RemoveBookEffect(ply, "sanctum_vamp") end
            end)
        elseif choice == 2 then
            ply:SetNWFloat("Sanctum_ShieldEnd", CurTime() + 60)
            ply:SetNWInt("Sanctum_ShieldHP", ply:GetMaxHealth())
            ply:ChatPrint(" You received a Shield equal to your Max HP for 60 seconds.")
            ApplyBookEffect(ply, "sanctum_shield", "Sanctum Shield", 60, Color(100, 200, 255))
            timer.Simple(60, function()
                if IsValid(ply) then
                    RemoveBookEffect(ply, "sanctum_shield")
                    ply:SetNWInt("Sanctum_ShieldHP", 0)
                end
            end)
        elseif choice == 3 then
            ply:ChatPrint(" Invested 100g. You will receive 175 in 120 seconds.")
            ApplyBookEffect(ply, "sanctum_invest", "Investment (175g)", 120, Color(255, 200, 50))
            timer.Simple(120, function()
                if IsValid(ply) then
                    RemoveBookEffect(ply, "sanctum_invest")
                    local d = BOOK_DOTA.State and BOOK_DOTA.State.players[ply:SteamID64()]
                    if d then
                        local reward = 175
                        BOOK_DOTA:AddPlayerGold(ply, reward)
                        ply:ChatPrint("Your investment has matured! +" .. reward .. " gold.")
                        ply:EmitSound("dota/ui_coins.ogg", 75, 100)

                        -- Флоутер золота
                        if BOOK_DOTA.NotifyGoldGain then
                            BOOK_DOTA:NotifyGoldGain(ply, reward)
                        end
                    end
                end
            end)
        end

        if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
        if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end
    end)
end

if CLIENT then
    local ORIGINAL_COLORS = nil
    local function CacheOriginalColors()
        if ORIGINAL_COLORS then return end
        ORIGINAL_COLORS = {}
        for name, v in pairs(scripted_ents.GetStored("thaum_sanctum").t.WElements or {}) do
            if v.color then ORIGINAL_COLORS[name] = v.color end
        end
    end

    function ENT:ApplyTeamColors()
        CacheOriginalColors()
        if not self.WElements then return end
        for name, v in pairs(self.WElements) do
            if v.color then
                local orig = ORIGINAL_COLORS[name] or v.color
                if orig.r == 255 and orig.g == 200 and orig.b == 0 then
                    v.color = Color(255, 200, 0, orig.a or 255)
                end
            end
        end
    end

    local ROCK_FLOAT_SPEED = 1.5
    local ROCK_FLOAT_AMPLITUDE = 8

    function ENT:UpdateRockFloating()
        if not self.WElements then return end
        self._rockBasePos = self._rockBasePos or {}
        self._rockFloatData = self._rockFloatData or {}

        for name, v in pairs(self.WElements) do
            if string.find(name, "rock") and v.type == "Model" then
                if not self._rockBasePos[name] then
                    self._rockBasePos[name] = Vector(v.pos.x, v.pos.y, v.pos.z)
                    self._rockFloatData[name] = {
                        phase = math.Rand(0, math.pi * 2),
                        speed = math.Rand(0.8, 1.2)
                    }
                end

                local basePos = self._rockBasePos[name]
                local data = self._rockFloatData[name]
                local offsetZ = math.sin(CurTime() * ROCK_FLOAT_SPEED * data.speed + data.phase) * ROCK_FLOAT_AMPLITUDE
                v.pos = Vector(basePos.x, basePos.y, basePos.z + offsetZ)
            end
        end
    end

    function ENT:UpdateStasisFieldAlpha()
        if not self.WElements then return end
        local isCooldown = self:GetCooldownEnd() > CurTime() -- ЧИТАЕМ ИЗ СЕТИ

        -- ПРОВЕРЯЕМ ЭЛЕМЕНТ ПО КЛЮЧУ "glow" (как ты его назвал)
        if self.WElements["glow"] then
            local v = self.WElements["glow"]
            local targetAlpha = isCooldown and 0 or 255
            local curAlpha = v.color.a or 255
            local newAlpha = math.Approach(curAlpha, targetAlpha, FrameTime() * 500)
            
            -- Меняем ТОЛЬКО альфу
            v.color = Color(v.color.r, v.color.g, v.color.b, newAlpha)
        end
    end

    function ENT:Draw()
        self:DrawModel()

        if not self._colorApplied then
            self._colorApplied = true
            self:ApplyTeamColors()
        end

        self:UpdateRockFloating()
        self:UpdateStasisFieldAlpha()
    end
end