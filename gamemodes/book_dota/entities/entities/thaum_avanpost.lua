AddCSLuaFile()

ENT.Type = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName = "Outpost"
ENT.Author = "Vadicmoc"
ENT.Category = "Library of the Banished"
ENT.SubCategory = "Thaumaturgy"
ENT.Spawnable = false
ENT.AdminOnly = false

ENT.Model = "models/hunter/tubes/tube2x2x2.mdl"
ENT.WElements = {


	["SPHERE"] = { type = "Model", model = "models/maxofs2d/hover_rings.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, 120), angle = Angle(0, 0, 0), size = Vector(2.5, 2.5, 2.5), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["SPHERE+"] = { type = "Model", model = "models/maxofs2d/hover_basic.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, 120), angle = Angle(45, 45, 0), size = Vector(2, 2, 2), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(17.598, -24.284, -6.946), angle = Angle(0, 24.906, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/cliffs/rocks_large03_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-23.51, 39.691, -1.886), angle = Angle(0, 122.264, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name111"] = { type = "Model", model = "models/hunter/misc/cone1x1.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, 0), angle = Angle(0, 0, 0), size = Vector(1.5, 1.5, 2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_wasteland/quarryobjects01", skin = 0, bodygroup = {} },
	["element_name1111"] = { type = "Model", model = "models/hunter/tubes/tube2x2x025.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, 120), angle = Angle(38.491, 76.981, 29.434), size = Vector(0.65, 0.65, 0.65), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_wasteland/quarryobjects01", skin = 0, bodygroup = {} },
	["element_name1111+"] = { type = "Model", model = "models/hunter/tubes/tube2x2x025.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, 120), angle = Angle(56.604, -24.906, 29.434), size = Vector(0.65, 0.65, 0.65), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_wasteland/quarryobjects01", skin = 0, bodygroup = {} },
	["rib"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(-30.796, -4.671, 13.612), angle = Angle(18.113, -18.113, 0), size = Vector(6, 6, 6), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["rib+"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(17.503, 43.178, 14.911), angle = Angle(-4.528, 79.245, 0), size = Vector(6, 6, 6), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["rib++"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(17.503, -33.208, 14.911), angle = Angle(-4.528, 135.849, 0), size = Vector(6, 6, 6), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} }




}

ENT.WElementsJiggle = {
    ["Base"] = true,
}

ENT.BaseHealth        = 650     -- Базовое ХП
ENT.HealthPerPlayer   = 150      -- Доп. ХП за игрока

-- Регенерация союзников (Heal Aura)
ENT.HealRadius        = 250      -- Радиус ауры (чуть больше зоны захвата)
ENT.HealInterval      = 1      -- Как часто тикает
ENT.HealAmountPerTick = 2 -- 1.5 ХП в секунду (за тик 0.5 сек)

-- Захват
ENT.CaptureResetHP    = 1.0      -- Множитель ХП при захвате (1.0 = полное ХП)
ENT.CaptureAlertRange = 1000

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "TeamId")
    self:NetworkVar("Bool", 0, "IsNeutral")
end

-- =========================================================
-- СЕРВЕР
-- =========================================================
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

        -- Инициализация команды
        if not self.TeamIdAssign or self.TeamIdAssign == 0 then
            self:SetTeamId(0) -- Нейтральный
            self:SetIsNeutral(true)
        else
            self:SetTeamId(self.TeamIdAssign)
            self:SetIsNeutral(false)
        end

        local playerCount = 0
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) and (p:Team() == 2 or p:Team() == 3) then
                playerCount = playerCount + 1
            end
        end
        
        self.MaxHealth = self.BaseHealth + self.HealthPerPlayer * playerCount
        self:SetMaxHealth(self.MaxHealth)
        self:SetHealth(self.MaxHealth)
self._nextTeamXPTick = CurTime() + 60
        self.NextHeal = CurTime()
    end

    ---------------------------------------------------------
    -- Урон и Захват
    ---------------------------------------------------------
    function ENT:OnTakeDamage(dmginfo)
        local attacker = dmginfo:GetAttacker()
        if not IsValid(attacker) then return 0 end

        local attackerTeam = 0
        if attacker:IsPlayer() then
            attackerTeam = attacker:Team()
        elseif attacker.GetTeamId then
            attackerTeam = attacker:GetTeamId()
        elseif attacker.TeamIdAssign then
            attackerTeam = attacker.TeamIdAssign
        end

        -- Свои не могут ломать
        local myTeam = self:GetTeamId()
        if myTeam ~= 0 and attackerTeam == myTeam then
            return 0
        end

        local dmg = dmginfo:GetDamage()
        if dmg <= 0 then return 0 end

        -- Звук попадания по аванпосту.
        if CurTime() >= (self._NextDamageSound or 0) then
            self._NextDamageSound = CurTime() + 0.18
            self:EmitSound("physics/concrete/concrete_impact_hard" .. math.random(1, 3) .. ".wav", 70, math.random(95, 105), 0.75)
        end

        local newHP = self:Health() - dmg
        
        -- Визуальный эффект
        local eff = EffectData()
        eff:SetOrigin(self:WorldSpaceCenter() + VectorRand() * 30)
        eff:SetScale(1)
        util.Effect("cball_explode", eff, true, true)

        if newHP <= 0 then
            -- ЗАХВАТ
            self:Capture(attackerTeam, attacker)
        else
            self:SetHealth(newHP)
        end

        return 0
    end

    -- =========================================================
    -- ЛОГИКА ЗАХВАТА
    -- =========================================================
    function ENT:Capture(newTeam, attacker)
        if newTeam ~= 2 and newTeam ~= 3 then return end -- Игнорируем мусор

        local oldTeam = self:GetTeamId()

        -- 1. Меняем команду и восстанавливаем ХП
        self:SetTeamId(newTeam)
        self:SetIsNeutral(false)
        self:SetHealth(self.MaxHealth)
        self:SetMaterial("Models/effects/vol_light001") -- Сброс материала

        -- 2. Эффекты
        local pos = self:WorldSpaceCenter()
        local eff = EffectData()
        eff:SetOrigin(pos)
        eff:SetScale(6)
        util.Effect("cball_explode", eff, true, true)

        -- Звук захвата (можно поменять на свой)
        if newTeam == 2 then
            self:EmitSound("dota/Weapons_towers_attack_dire.ogg", 140, 80)
        else
            self:EmitSound("dota/Weapons_towers_attack_radiant.ogg", 140, 80)
        end

        -- 3. Оповещение всех
        local msg = ""
        if oldTeam == 0 then
            msg = "Outpost has been captured!"
        else
            msg = "Outpost has been captured from the enemy!"
        end

        for _, ply in ipairs(player.GetAll()) do
            if IsValid(ply) then
                net.Start("BookDota_FountainAlert") -- используем твой канал оповещения
                net.WriteString(msg)
                net.Send(ply)
            end
        end
        
        print(string.format("[Dota] Outpost captured by team %d (was %d) by %s", newTeam, oldTeam, IsValid(attacker) and attacker:Nick() or "Unknown"))
		        -- =========================================================
        -- СОБЫТИЕ В KILLFEED HUD
        -- =========================================================
        net.Start("BookDota_BuildingEvent")
            net.WriteString("outpost_captured")
            net.WriteUInt(newTeam, 8)             -- кто захватил
            net.WriteUInt(oldTeam or 0, 8)        -- у кого отобрали (0 = был нейтральный)
            net.WriteString(IsValid(attacker) and attacker:Nick() or "")
            net.WriteUInt(0, 16)
            net.WriteUInt(0, 16)
        net.Broadcast()
		        -- Новая команда начнёт получать командный XP через минуту.
        self._nextTeamXPTick = CurTime() + 60
    end

    -- =========================================================
    -- Регенерация союзников
    -- =========================================================
    function ENT:HealAllies()
        local myTeam = self:GetTeamId()
        if myTeam ~= 2 and myTeam ~= 3 then return end -- Нейтральный не лечит

        local myPos = self:GetPos()
        local radiusSqr = self.HealRadius * self.HealRadius

        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) or not ply:Alive() then continue end
            if ply:Team() ~= myTeam then continue end

            if ply:GetPos():DistToSqr(myPos) <= radiusSqr then
                local newHp = math.min(ply:Health() + self.HealAmountPerTick, ply:GetMaxHealth())
                ply:SetHealth(newHp)
            end
        end
    end
    -- =========================================================
    -- КОМАНДНЫЙ ОПЫТ: каждый аванпост раз в минуту выдаёт
    -- каждому игроку своей команды 10 XP за каждую минуту матча.
    -- Несколько аванпостов складываются.
    -- =========================================================
    ENT.XPInterval = 60

    function ENT:GiveTeamXP()
        local myTeam = self:GetTeamId()
        if myTeam ~= 2 and myTeam ~= 3 then return end
        if not BOOK_DOTA or not BOOK_DOTA.State or BOOK_DOTA.State.phase ~= "battle" then return end
        if not BOOK_DOTA.Levels or not BOOK_DOTA.Levels.AddXp then return end

        local matchStart = BOOK_DOTA.State.matchStart or GetGlobalFloat("bookdota_match_start", CurTime())
        local matchMinute = math.max(1, math.floor((CurTime() - matchStart) / 60))
        local xpPerPlayer = 10 * matchMinute
        local players = BOOK_DOTA.State.players
        if not players then return end

        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) or not ply:IsPlayer() then continue end
            if ply:Team() ~= myTeam then continue end

            local data = players[ply:SteamID64()]
            if not data or not data.team or not data.role then continue end
            if data.team ~= myTeam then continue end

            BOOK_DOTA.Levels.AddXp(ply, xpPerPlayer)
        end
    end
    ---------------------------------------------------------
    -- USE (нажатие E) — ТП
    ---------------------------------------------------------
    function ENT:Use(activator, caller)
        -- Temporarily disabled: building interaction is now handled by the minimap teleport selector.
        return
        if not IsValid(activator) or not activator:IsPlayer() then return end
        if not activator:Alive() or activator:GetNWBool("InLobby", false) then return end

        local myTeam = activator:Team()
        if myTeam ~= 2 and myTeam ~= 3 then return end

        -- ТП только если аванпост принадлежит игроку
        if self:GetTeamId() ~= myTeam then
            activator:ChatPrint("[Dota] This outpost does not belong to your team.")
            return
        end

        local list = {}
        -- Собираем список тауэров, фонтанов И аванпостов
        for _, class in ipairs({ "thaum_tower", "thaum_fountain", "thaum_avanpost" }) do
            for _, e in ipairs(ents.FindByClass(class)) do
                if not IsValid(e) or e == self then continue end
                if not e.GetTeamId then continue end
                
                -- Добавляем только свои и только живые
                if e:GetTeamId() == myTeam and (not e.Health or e:Health() > 0) then
                                       list[#list + 1] = {
                        idx   = e:EntIndex(),
                        class = e:GetClass(),
                        pos   = { e:GetPos():Unpack() },
                        label = e:GetNWString("BookDota_Label", ""),
                    }
                end
            end
        end

        net.Start("BookDota_BuildingTP_OpenMenu")
            net.WriteTable(list)
        net.Send(activator)
    end

    ---------------------------------------------------------
    -- THINK
    ---------------------------------------------------------
    ---------------------------------------------------------
    -- THINK
    ---------------------------------------------------------
    function ENT:Think()
        local now = CurTime()

        -- Лечим союзников, если мы не нейтральные
        if now >= self.NextHeal then
            self:HealAllies()
            self.NextHeal = now + self.HealInterval
        end

        -- =========================================================
        -- ПАССИВНЫЙ ОПЫТ команде: раз в минуту матча.
        -- =========================================================
        self._nextTeamXPTick = self._nextTeamXPTick or (now + 60)
        if now >= self._nextTeamXPTick then
            self._nextTeamXPTick = now + (self.XPInterval or 60)
            self:GiveTeamXP()
        end

        -- =========================================================
        -- ОПТИМИЗАЦИЯ: лечение раз в секунду, опыт раз в минуту.
        -- Проверяем раз в 0.5 сек, а не каждый тик.
        -- =========================================================
        self:NextThink(now + 0.5)
        return true
    end

end

-- =========================================================
-- КЛИЕНТ
-- =========================================================
if CLIENT then

    local TEAM_COLORS = {
        [0] = Color(200, 200, 200), -- Нейтральный (серый)
        [2] = Color(255, 60, 60),   -- Dire
        [3] = Color(60, 255, 60),   -- Radiant
    }

    -- Запоминаем изначальные цвета один раз
    local ORIGINAL_COLORS = nil
    local function CacheOriginalColors()
        if ORIGINAL_COLORS then return end
        ORIGINAL_COLORS = {}
        for name, v in pairs(scripted_ents.GetStored("thaum_avanpost").t.WElements or {}) do
            if v.color then
                ORIGINAL_COLORS[name] = v.color
            end
        end
    end

    function ENT:ApplyTeamColors()
        CacheOriginalColors()
        local team = self:GetTeamId()
        local col = TEAM_COLORS[team] or TEAM_COLORS[0]

        if not self.WElements then return end

        for name, v in pairs(self.WElements) do
            if v.color then
                local orig = ORIGINAL_COLORS[name] or v.color
                -- Если изначально был красный — перекрашиваем, иначе оставляем
                if orig.r == 255 and orig.g == 0 and orig.b == 0 then
                    v.color = Color(col.r, col.g, col.b, orig.a or 255)
                end
            end
        end
    end

    function ENT:Draw()
        self:DrawModel()

        local team = self:GetTeamId()
        if self._lastTeam ~= team then
            self._lastTeam = team
            self:ApplyTeamColors()
        end
    end
end