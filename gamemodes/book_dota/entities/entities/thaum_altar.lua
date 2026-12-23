AddCSLuaFile()

ENT.Type = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName = "Altar of Restoration"
ENT.IsBuilding = true
ENT.Author = "Vadicmoc"
ENT.Category = "Library of the Banished"
ENT.SubCategory = "Thaumaturgy"
ENT.Spawnable = true -- Разрешаем спавнить админам
ENT.AdminOnly = true

ENT.Model = "models/hunter/tubes/tube2x2x2.mdl"

-- Модельки аванпоста с зелёным оттенком (под цвет лечения)
ENT.WElements = {

	["element_name"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(42.547, -39.331, -53.265), angle = Angle(0, 0, 0), size = Vector(0.7, 0.7, 0.7), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/cliffs/rocks_medium01.mdl", bone = "static_prop", rel = "", pos = Vector(-30.047, 41.917, -50.775), angle = Angle(0, -117.736, 0), size = Vector(0.7, 0.7, 0.7), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name++"] = { type = "Model", model = "models/cliffs/rocks_small02.mdl", bone = "static_prop", rel = "", pos = Vector(-26.595, -64.78, -36.969), angle = Angle(0, -76.981, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+++"] = { type = "Model", model = "models/props_wasteland/rockcliff01b.mdl", bone = "static_prop", rel = "", pos = Vector(-2.055, -10.869, 20.287), angle = Angle(0, 4.528, 0), size = Vector(0.4, 0.4, 0.6), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_wasteland/rockcliff04a", skin = 0, bodygroup = {} },
	["element_name66"] = { type = "Model", model = "models/props/de_inferno/fountain.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(1.097, -3.463, -58.934), angle = Angle(0, 0, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_wasteland/rockcliff04a", skin = 0, bodygroup = {} },
	["element_name6611"] = { type = "Model", model = "models/props_c17/lamp001a.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(8.283, 3.486, 32.496), angle = Angle(20.377, -86.038, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name6611+"] = { type = "Model", model = "models/props_c17/lamp001a.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(19.604, -6.583, 31.568), angle = Angle(20.377, -15.849, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name6611++"] = { type = "Model", model = "models/props_c17/lamp001a.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(6.027, -15.19, 31.291), angle = Angle(20.377, 72.453, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name6611+++"] = { type = "Model", model = "models/props_c17/lamp001a.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(-7.236, -4.987, 30.489), angle = Angle(20.377, 144.90601, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name66111"] = { type = "Model", model = "models/props_hive/nest_med_flat.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(56.046, 7.727, -55.068), angle = Angle(-34.032, 17.922, 41.494), size = Vector(0.3, 0.3, 0.3), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name66111+"] = { type = "Model", model = "models/props_hive/nest_med_flat.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(8.198, 48.37, -54.515), angle = Angle(-35.132, 8.193, 47.105), size = Vector(0.3, 0.3, 0.3), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name66111++"] = { type = "Model", model = "models/props_hive/nest_med_flat.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(-48.959, 12.015, -54.302), angle = Angle(21.087, -71.179, 51.642), size = Vector(0.3, 0.3, 0.3), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name66111+++"] = { type = "Model", model = "models/props_hive/nest_med_flat.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(-4.983, -54.314, -54.405), angle = Angle(35.966, -152.388, 41.608), size = Vector(0.3, 0.3, 0.3), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name661111"] = { type = "Model", model = "models/phxtended/bar1x.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(4.957, -9.654, 71.183), angle = Angle(180, 79.245, 90.566), size = Vector(0.7, 0.7, 0.7), color = Color(255, 255, 255, 0), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["sphere"] = { type = "Model", model = "models/Combine_Helicopter/helicopter_bomb01.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name661111", pos = Vector(2.587, 0.153, 1.828), angle = Angle(0, 0, -90), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = false, material = "models/props_combine/stasisshield_sheet", skin = 0, bodygroup = {} },
	["water"] = { type = "Model", model = "models/hunter/tubes/circle2x2.mdl", bone = "static_prop", rel = "element_name66", pos = Vector(0, 0, 15.094), angle = Angle(0, 0, 0), size = Vector(1, 1, 10), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = false, material = "models/props_combine/stasisshield_sheet", skin = 0, bodygroup = {} }


}

ENT.WElementsJiggle = { ["Base"] = true }
ENT.BaseHealth = 99999
ENT.HealthPerPlayer = 0
function ENT:SetupDataTables()
    self:NetworkVar("Float", 0, "CooldownEnd")
end
if SERVER then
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
        self:SetCooldownEnd(0)
    end

    function ENT:OnTakeDamage(dmginfo)
        return 0 -- Неуязвим
    end

    function ENT:Use(activator, caller)
        if not IsValid(activator) or not activator:IsPlayer() then return end
        if not activator:Alive() or activator:GetNWBool("InLobby", false) then return end

        -- Защита от спама E
        activator._NextAltarUse = activator._NextAltarUse or 0
        if CurTime() < activator._NextAltarUse then return end
        activator._NextAltarUse = CurTime() + 0.5

        -- Кулдаун алтаря
        if CurTime() < self:GetCooldownEnd() then
            local left = math.ceil(self:GetCooldownEnd() - CurTime())
            activator:ChatPrint("Altar is recharging. Wait " .. left .. "s.")
            activator:EmitSound("dota/ui_deny_cooldown.ogg", 75, 100)
            return
        end

        -- Запуск лечения
        self:StartHealing(activator)
    end

    function ENT:StartHealing(activator)
 self:SetCooldownEnd(CurTime() + 90)

        self:EmitSound("dota/Sanctuary_cast.ogg", 100, 100)
        activator:EmitSound("dota/Sanctuary_cast.ogg", 100, 100)

        local center = self:GetPos()
        local radius = 150
        local duration = 6
        local tickInterval = 0.5
        local ticks = duration / tickInterval

        -- Визуал активации
        local eff = EffectData()
        eff:SetOrigin(center)
        eff:SetScale(5)
        eff:SetColor(120) -- Зелёный
        util.Effect("cball_explode", eff, true, true)

        -- Создаём таймер на лечение
        local timerName = "AltarHealing_" .. self:EntIndex()
        timer.Remove(timerName)

        local currentTick = 0

        timer.Create(timerName, tickInterval, ticks, function()
            if not IsValid(self) then
                timer.Remove(timerName)
                return
            end

            currentTick = currentTick + 1

            -- Находим всех игроков в радиусе
            for _, p in ipairs(player.GetAll()) do
                if not IsValid(p) or not p:Alive() then continue end
                if p:GetNWBool("InLobby", false) then continue end
                if p:GetPos():DistToSqr(center) <= (radius * radius) then
                    
                    -- Лечим 5% HP
                    local maxHp = p:GetMaxHealth()
                    local healAmt = math.ceil(maxHp * 0.05)
                    p:SetHealth(math.min(p:Health() + healAmt, maxHp))

                    -- Даём 5% маны
-- Даём 5% маны: максимум = роль + экипировка + уровень
local baseMana = 0
local data = BOOK_DOTA.State and BOOK_DOTA.State.players and BOOK_DOTA.State.players[p:SteamID64()]
if data and data.role and BOOK_DOTA.GetRoleStats then
    local stats = BOOK_DOTA.GetRoleStats(data.role)
    baseMana = (stats and stats.manaAmmo) or 0
end
local equipMana = (p.EquipBuffs and p.EquipBuffs.mana) or 0
local maxMana = baseMana + equipMana

if maxMana > 0 then
    local manaAmt = math.ceil(maxMana * 0.05)
    local curMana = p:GetAmmoCount("book_mana")
    p:SetAmmo(math.min(curMana + manaAmt, maxMana), "book_mana")
end



                --    p:EmitSound("items/smallmedkit1.wav", 60, 110)
                end
            end

            -- Эффект на самом алтаре каждый тик
            local eff3 = EffectData()
            eff3:SetOrigin(center + Vector(0, 0, 40))
            eff3:SetScale(2)
            eff3:SetColor(120)
            util.Effect("cball_explode", eff3, true, true)
        end)
    end
end

if CLIENT then
    function ENT:Draw()
        self:DrawModel()

        -- Проверяем, на кулдауне ли алтарь
        local onCooldown = self:GetCooldownEnd() > CurTime()

        if self.WElements then
            -- Скрываем элементы воды и сферы, если на КД
            if self.WElements["water"] then
                self.WElements["water"].hide = onCooldown
            end
            if self.WElements["sphere"] then
                self.WElements["sphere"].hide = onCooldown
            end
        end
    end
end