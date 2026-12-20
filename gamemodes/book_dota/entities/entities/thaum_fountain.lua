AddCSLuaFile()

ENT.Type = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName = "Ancient"
ENT.Author = "Vadicmoc"
ENT.Category = "Library of the Banished"
ENT.SubCategory = "Thaumaturgy"
ENT.Spawnable = false
ENT.AdminOnly = false

ENT.Model = "models/hunter/blocks/cube4x4x4.mdl"
ENT.WElements = {
	["1515element_name"] = { type = "Model", model = "models/props_c17/fountain_01.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, -80), angle = Angle(0, 0, 0), size = Vector(0.75, 0.75, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_wasteland/rockcliff04a", skin = 0, bodygroup = {} },
	["CIRCLE"] = { type = "Model", model = "models/hunter/tubes/circle4x4.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, -40.755), angle = Angle(0, 0, 0), size = Vector(1.1, 1.1, 5), color = Color(0, 255, 2, 76), surpresslightning = false, bonemerge = false, highrender = true, nocull = false, material = "models/props_combine/stasisfield_beam", skin = 0, bodygroup = {} },
	["CIRCLE+"] = { type = "Model", model = "models/hunter/tubes/circle4x4.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, -48.302), angle = Angle(0, 0, 0), size = Vector(1.1, 1.1, 5), color = Color(0, 255, 2, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_combine/com_shield001a", skin = 0, bodygroup = {} },
	["SPHERE"] = { type = "Model", model = "models/hunter/misc/sphere025x025.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, 120), angle = Angle(0, 0, 0), size = Vector(11, 11, 11), color = Color(0, 255, 2, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = false, material = "models/props_combine/stasisfield_beam", skin = 0, bodygroup = {} },
	["SPHERE1"] = { type = "Model", model = "models/hunter/misc/sphere025x025.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, 120), angle = Angle(0, 0, 0), size = Vector(9, 9, 9), color = Color(0, 255, 17, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_lab/cornerunit_cloud", skin = 0, bodygroup = {} },
	["element_name"] = { type = "Model", model = "models/props_wasteland/rockcliff07e.mdl", bone = "static_prop", rel = "", pos = Vector(79.761, -81.023, 1.006), angle = Angle(0, 131.321, -15.849), size = Vector(0.5, 0.5, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/props_wasteland/rockcliff07e.mdl", bone = "static_prop", rel = "", pos = Vector(-81.063, 82.174, 0.925), angle = Angle(0, -15.849, -15.849), size = Vector(0.5, 0.5, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name++"] = { type = "Model", model = "models/props_wasteland/rockcliff07e.mdl", bone = "static_prop", rel = "", pos = Vector(-82.316, -87.637, 0.055), angle = Angle(0, -138.11301, -15.849), size = Vector(0.5, 0.5, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+++"] = { type = "Model", model = "models/props_wasteland/rockcliff07e.mdl", bone = "static_prop", rel = "", pos = Vector(80, 80, 0.055), angle = Angle(0, 47.547, -15.849), size = Vector(0.5, 0.5, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1111"] = { type = "Model", model = "models/cliffs/rocks_large03.mdl", bone = "static_prop", rel = "", pos = Vector(81.509, -120, -108.679), angle = Angle(0, 0, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1111+"] = { type = "Model", model = "models/cliffs/rocks_large03.mdl", bone = "static_prop", rel = "", pos = Vector(-40.755, -120, -108.679), angle = Angle(0, -67.925, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1111++"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(93.585, -15.094, -108.679), angle = Angle(0, -47.547, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1111+++"] = { type = "Model", model = "models/cliffs/rocks_large01_veg.mdl", bone = "static_prop", rel = "", pos = Vector(16.604, 110.189, -108.679), angle = Angle(0, -72.453, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1111++++"] = { type = "Model", model = "models/cliffs/rocks_large01_veg.mdl", bone = "static_prop", rel = "", pos = Vector(113.208, 27.17, -108.679), angle = Angle(0, 13.585, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1111+++++"] = { type = "Model", model = "models/cliffs/rocks_small01_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-46.792, 90.566, -108.679), angle = Angle(0, 38.491, 0), size = Vector(3, 3, 3), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1111++++++"] = { type = "Model", model = "models/cliffs/rocks_small01_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-105.66, -42.264, -108.679), angle = Angle(0, -65.66, 0), size = Vector(3, 3, 3), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name1111+++++++"] = { type = "Model", model = "models/cliffs/rocks_medium02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(-120, 36.226, -108.679), angle = Angle(0, 144.90601, 0), size = Vector(1.5, 1.5, 1.5), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["models/cliffs/rocks_large02_veg.mdl"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(13.585, -120, -108.679), angle = Angle(0, 83.774, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["models/props/de_inferno/fountain.mdl"] = { type = "Model", model = "models/props/de_inferno/fountain.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, -93.585), angle = Angle(0, 0, 0), size = Vector(2, 2, 2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_wasteland/rockcliff04a", skin = 0, bodygroup = {} }
}

ENT.WElementsJiggle = {
    ["Base"] = true,
}

-- =========================================================
-- НАСТРОЙКИ
-- =========================================================
-- HP: базовое + за каждого игрока в матче
-- =========================================================
ENT.BaseHealth          = 2500     -- всегда
ENT.HealthPerPlayer     = 350      -- за каждого игрока (команды 2/3)
ENT.HealRadius          = 305        -- радиус лечения союзников
ENT.HealInterval        = 0.1        -- как часто лечим (сек)
ENT.HealHealthPerTick   = 4          -- HP союзнику за тик
ENT.HealManaPerTick     = 1          -- мана союзнику за тик
ENT.SelfRegenInterval   = 3        -- реген фонтана (сек)
ENT.SelfRegenAmount     = 10         -- HP фонтана за тик
ENT.DamageCooldown      = 15       -- сек без урона до начала лечения
ENT.IsBuilding = true
function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "TeamId")
    self:NetworkVar("Bool", 0, "Invulnerable")
    self:NetworkVar("Float", 0, "LastDamageTime")
end
if SERVER then
    util.AddNetworkString("BookDota_FountainAlert")
end
-- =========================================================
-- СЕРВЕР
-- =========================================================
if SERVER then

    function ENT:Initialize()
        self:SetModel(self.Model)
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_VPHYSICS)
        self:SetMaterial("Models/effects/vol_light001")
        self:SetColor(Color(255, 255, 255, 255))
        self:SetRenderMode(1)
        self:DrawShadow(false)   -- убираем тень
		        self._damageWindow = {}
        self._nextAlertTime = 0
        local phys = self:GetPhysicsObject()
        if IsValid(phys) then
            phys:Wake()
            phys:EnableMotion(false)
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
        self:SetInvulnerable(true)
        self:SetLastDamageTime(0)

        self.NextHeal = CurTime() + self.HealInterval
        self.NextRegen = CurTime() + self.SelfRegenInterval
        self.NextInvulnCheck = CurTime() + 1
    end
-- Есть ли у команды живые фонтанные тауэры (thaum_tower с lane="fountain")
-- Есть ли у команды живые фонтанные тауэры (lane = fountain / fountain_radiant / fountain_dire)
function ENT:TeamHasFountainTowers()
    local myTeam = self:GetTeamId()
    for _, tower in ipairs(ents.FindByClass("thaum_tower")) do
        if IsValid(tower) and tower.GetLaneId and tower:GetTeamId() == myTeam then
            local lane = tower:GetLaneId() or ""
            if lane == "fountain" or lane:sub(1, 9) == "fountain_" then
                if not tower.Health or tower:Health() > 0 then
                    return true
                end
            end
        end
    end
    return false
end

-- Использует ли карта фонтанные башни вообще (по spawn-нодам)
-- Использует ли карта фонтанные башни вообще (по spawn-нодам)
function ENT:MapUsesFountainTowers()
    local myTeam = self:GetTeamId()
    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if IsValid(node) and node:GetSpawnClass() == "thaum_tower" then
            local nodeTeam = node.GetTeamId and node:GetTeamId() or 0
            local nodeLane = node.GetSpawnLane and node:GetSpawnLane() or ""
            local laneName = nodeLane:match("^([^:]+)") or ""
            if nodeTeam == myTeam
               and (laneName == "fountain" or laneName:sub(1, 9) == "fountain_") then
                return true
            end
        end
    end
    return false
end
    ---------------------------------------------------------
    -- Проверка: есть ли живые башни команды
    ---------------------------------------------------------
    function ENT:TeamHasTowers()
        local myTeam = self:GetTeamId()
        for _, ent in ipairs(ents.FindByClass("thaum_tower")) do
            if IsValid(ent) and ent.GetTeamId and ent:GetTeamId() == myTeam then
                return true
            end
        end
        return false
    end
	    -- =========================================================
    -- USE (нажатие E) — открыть GUI телепорта к союзной постройке
    -- =========================================================
    function ENT:Use(activator, caller)
        -- Temporarily disabled: building interaction is now handled by the minimap teleport selector.
        return
        if not IsValid(activator) or not activator:IsPlayer() then return end
        if activator:GetNWBool("InLobby", false) then return end
        if not activator:Alive() then return end

        local myTeam = activator:Team()
        if myTeam ~= 2 and myTeam ~= 3 then return end

        local cls = self:GetClass()
        if cls ~= "thaum_tower" and cls ~= "thaum_fountain" then return end

        if not self.GetTeamId then return end
        if self:GetTeamId() ~= myTeam then return end

              local list = {}
        for _, class in ipairs({ "thaum_tower", "thaum_fountain", "thaum_avanpost" }) do
            for _, e in ipairs(ents.FindByClass(class)) do
                if not IsValid(e) then continue end
                if e == self then continue end
                if not e.GetTeamId then continue end
                if e:GetTeamId() ~= myTeam then continue end
                if e.Health and e:Health() <= 0 then continue end

                               list[#list + 1] = {
                    idx   = e:EntIndex(),
                    class = e:GetClass(),
                    pos   = { e:GetPos():Unpack() },
                    label = e:GetNWString("BookDota_Label", ""),
                }
            end
        end

        net.Start("BookDota_BuildingTP_OpenMenu")
            net.WriteTable(list)
        net.Send(activator)
    end
    ---------------------------------------------------------
    -- Урон: только от чужой команды, только если нет башен
    ---------------------------------------------------------
    function ENT:OnTakeDamage(dmginfo)
        local attacker = dmginfo:GetAttacker()

        -- Дружественный огонь запрещён
        if IsValid(attacker) and attacker:IsPlayer() then
            if attacker:Team() == self:GetTeamId() then
                return 0
            end
        elseif IsValid(attacker) and attacker.GetTeamId then
            if attacker:GetTeamId() == self:GetTeamId() then
                return 0
            end
        end

        -- Новый режим: трон защищён только фонтанными башнями
        if self:MapUsesFountainTowers() then
            if self:TeamHasFountainTowers() then
                return 0
            end
        else
            -- Fallback (старая карта без тегов): все башни
            if self:TeamHasTowers() then
                return 0
            end
        end

local dmg = dmginfo:GetDamage()

-- =========================================================
-- МНОЖИТЕЛЬ УРОНА ПО СТРОЕНИЮ (аналогично башне)
-- =========================================================
local attackerDmgMult = 1.0
if IsValid(attacker) then
    if attacker.BuildingDamageMult then
        attackerDmgMult = attacker.BuildingDamageMult
    else
        attackerDmgMult = 0.5
    end
end
dmg = dmg * attackerDmgMult

        -- Звук попадания по фонтану/трону.
        if dmg > 0 and CurTime() >= (self._NextDamageSound or 0) then
            self._NextDamageSound = CurTime() + 0.18
            self:EmitSound("physics/concrete/concrete_impact_hard" .. math.random(1, 3) .. ".wav", 75, math.random(95, 105), 0.75)
        end

self:SetHealth(self:Health() - dmg)
self:SetLastDamageTime(CurTime())

		        self._damageWindow = self._damageWindow or {}
        table.insert(self._damageWindow, { time = CurTime(), amount = dmg })
        -- Визуальный эффект урона
        local eff = EffectData()
        eff:SetOrigin(self:WorldSpaceCenter() + VectorRand() * 30)
        eff:SetScale(1)
        util.Effect("cball_explode", eff, true, true)

        if self:Health() <= 0 then
            self:Die(attacker)
        end

        return 0
    end

    ---------------------------------------------------------
    -- Смерть фонтана = поражение команды
    ---------------------------------------------------------
        ---------------------------------------------------------
    -- Смерть фонтана = поражение команды
    ---------------------------------------------------------
    function ENT:Die(killer)
        local pos = self:WorldSpaceCenter()

        -- Эффект взрыва
        local eff = EffectData()
        eff:SetOrigin(pos)
        eff:SetScale(8)
        util.Effect("cball_explode", eff, true, true)

        -- Дополнительные взрывы вокруг
        for i = 1, 12 do
            local ang = (i / 12) * math.pi * 2
            local offset = Vector(math.cos(ang), math.sin(ang), 0) * math.random(50, 200)

            local eff2 = EffectData()
            eff2:SetOrigin(pos + offset + Vector(0, 0, math.random(-50, 100)))
            eff2:SetScale(math.random(2, 4))
            eff2:SetNormal(Vector(0, 0, 1))
            util.Effect("cball_explode", eff2, true, true)
        end

        local myTeam = self:GetTeamId()
        if myTeam == 2 then
            self:EmitSound("dota/Physics_damage_building_dire_ancient_destruction_lose.ogg", 140, 100)
        else
            self:EmitSound("dota/Physics_damage_building_radiant_ancient_destruction_lose.ogg", 140, 100)
        end		
        -- =========================================================
        -- ОТБРАСЫВАНИЕ ВСЕХ В РАДИУСЕ
        -- =========================================================
        local BLAST_RADIUS = 500        -- радиус отбрасывания
        local BLAST_POWER  = 2500       -- базовая сила (на границе радиуса)

        for _, ent in ipairs(ents.FindInSphere(pos, BLAST_RADIUS)) do
            if not IsValid(ent) then continue end
            if ent == self then continue end

            -- Игроки и NPC
            if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
                local entPos = ent:WorldSpaceCenter()
                local dist = pos:Distance(entPos)

                if dist < 1 then dist = 1 end

                -- Направление от центра
                local dir = (entPos - pos):GetNormalized()

                -- Сила: чем ближе — тем сильнее (линейно)
                local frac = math.Clamp(1 - dist / BLAST_RADIUS, 0, 1)
                local power = BLAST_POWER * frac

                -- Вектор отбрасывания (вверх + от центра)
                local push = dir * power
                push.z = push.z + power * 0.6   -- подкидываем вверх

                if ent:IsPlayer() then
                    -- Игроки: SetVelocity + ViewPunch
                    ent:SetVelocity(push)
                    ent:ViewPunch(Angle(
                        math.Rand(-25, 25),
                        math.Rand(-25, 25),
                        math.Rand(-25, 25)
                    ))
                    ent:EmitSound("ambient/explosions/explode_" .. math.random(1, 4) .. ".wav", 90, 120)

                    -- Эффект "оглушения" — короткий серый экран
                    if ent:IsPlayer() then
                        local eff3 = EffectData()
                        eff3:SetOrigin(ent:EyePos())
                        eff3:SetScale(2)
                        util.Effect("cball_explode", eff3, true, true)
                    end
                else
                    -- NPC: физический толчок
                    local phys = ent:GetPhysicsObject()
                    if IsValid(phys) then
                        phys:Wake()
                        phys:ApplyForceCenter(push * 100)
                    else
                        ent:SetVelocity(push)
                    end

                    ent:EmitSound("ambient/explosions/explode_" .. math.random(1, 4) .. ".wav", 90, 130)
                end
            end
        end

        local myTeam = self:GetTeamId()

    --    print("[Dota] Fountain of team " .. myTeam .. " destroyed!")

        -- Поражение команды
if BOOK_DOTA and BOOK_DOTA.EndMatch then
    if BOOK_DOTA.GAME_MODE == 4 then
        -- Defense: любой разрушенный фонтан = конец
        BOOK_DOTA:EndMatch(nil)
    else
        local winner = (myTeam == 2) and 3 or 2
        BOOK_DOTA:EndMatch(winner)
    end
end

        self:Remove()
    end

    ---------------------------------------------------------
    -- Лечение союзников
    ---------------------------------------------------------
    function ENT:HealAllies()
        local myTeam = self:GetTeamId()
        local myPos = self:GetPos()

        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) then continue end
            if not ply:Alive() then continue end
            if ply:Team() ~= myTeam then continue end

            if ply:GetPos():DistToSqr(myPos) > self.HealRadius * self.HealRadius then
                continue
            end

            -- HP
            local newHp = math.min(ply:Health() + self.HealHealthPerTick, ply:GetMaxHealth())
            ply:SetHealth(newHp)

            -- Мана (book_mana)
-- Мана (book_mana): максимум = роль + экипировка + уровень
local currentMana = ply:GetAmmoCount("book_mana")

-- 1) базовый лимит роли
local baseMana = 0
if BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players then
    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if data and data.role and BOOK_DOTA.GetRoleStats then
        local stats = BOOK_DOTA.GetRoleStats(data.role)
        baseMana = (stats and stats.manaAmmo) or 0
    end
end

-- 2) бонус маны от экипировки + уровня (уже слиты в EquipBuffs.mana)
local equipMana = (ply.EquipBuffs and ply.EquipBuffs.mana) or 0

local maxMana = baseMana + equipMana

if maxMana > 0 and currentMana < maxMana then
    ply:SetAmmo(math.min(currentMana + self.HealManaPerTick, maxMana), "book_mana")
end

            -- Визуальный эффект

        end
    end

    ---------------------------------------------------------
    -- THINK
    ---------------------------------------------------------
    function ENT:Think()
        local now = CurTime()
		        -- =========================================================
        -- ОПОВЕЩЕНИЕ: фонтан под атакой
        -- =========================================================
        if CurTime() >= (self.NextAlertCheck or 0) then
            self.NextAlertCheck = CurTime() + 1

            self._damageWindow = self._damageWindow or {}

            local now = CurTime()
            local newWindow = {}
            for _, entry in ipairs(self._damageWindow) do
                if now - entry.time <= 5 then
                    newWindow[#newWindow + 1] = entry
                end
            end
            self._damageWindow = newWindow

            local total = 0
            for _, entry in ipairs(self._damageWindow) do
                total = total + entry.amount
            end

            if total > 50 and CurTime() >= (self._nextAlertTime or 0) then
                self._nextAlertTime = CurTime() + 30

                local myTeam = self:GetTeamId()
                local msg = "Your Ancient is under attack!"

                             for _, ply in ipairs(player.GetAll()) do
                    if IsValid(ply) and ply:Team() == myTeam then
                        net.Start("BookDota_FountainAlert")
                            net.WriteString(msg)
                        net.Send(ply)
                    end
                end
			end
        end
        if now >= self.NextInvulnCheck then
            if self:MapUsesFountainTowers() then
                self:SetInvulnerable(self:TeamHasFountainTowers())
            else
                self:SetInvulnerable(self:TeamHasTowers())
            end
            self.NextInvulnCheck = now + 1
        end

        -- Лечение союзников (если не было урона последние N секунд)
        if now >= self.NextHeal then
            local lastDamage = self:GetLastDamageTime()
            if lastDamage == 0 or (now - lastDamage) >= self.DamageCooldown then
                self:HealAllies()
            end
            self.NextHeal = now + self.HealInterval
        end

        -- Саморегенерация
        if now >= self.NextRegen then
            if self:Health() < self.MaxHealth then
                self:SetHealth(math.min(self:Health() + self.SelfRegenAmount, self.MaxHealth))
            end
            self.NextRegen = now + self.SelfRegenInterval
        end

        -- =========================================================
        -- ОПТИМИЗАЦИЯ: нет нужды думать каждый тик (125 раз/сек).
        -- Лечение раз в 1с, реген раз в 3с — 0.25с более чем достаточно.
        -- =========================================================
        self:NextThink(now + 0.25)
        return true
    end

end

-- =========================================================
-- КЛИЕНТ
-- =========================================================
if CLIENT then

    local TEAM_COLORS = {
        [2] = Color(255, 60, 60),
        [3] = Color(60, 255, 60),
    }

    function ENT:Draw()
        self:DrawModel()

        local team = self:GetTeamId()
        local col = TEAM_COLORS[team]
        if not col then return end

        -- Подсветка сферы цветом команды (если не неуязвим — пульсирует)
        if self.WElements then
            local sphere = self.WElements["SPHERE"]
            if sphere and sphere.color then
                sphere.color = Color(col.r, col.g, col.b, sphere.color.a or 255)
            end

            local circle = self.WElements["CIRCLE"]
            if circle and circle.color then
                circle.color = Color(col.r, col.g, col.b, circle.color.a or 76)
            end
			local circle1 = self.WElements["CIRCLE+"]
            if circle1 and circle1.color then
                circle1.color = Color(col.r, col.g, col.b, circle1.color.a or 76)
            end
			local circle2 = self.WElements["SPHERE1"]
            if circle2 and circle2.color then
                circle2.color = Color(col.r, col.g, col.b, circle2.color.a or 76)
            end
        end
    end

    ---------------------------------------------------------
    -- HUD: HP фонтана (если рядом)
    ---------------------------------------------------------
    hook.Add("HUDPaint", "ThaumFountain_HP", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        for _, ent in ipairs(ents.FindByClass("thaum_fountain")) do
            if not IsValid(ent) then continue end

            local dist = ply:EyePos():Distance(ent:WorldSpaceCenter())
            if dist > 800 then continue end

            local hp = ent:Health()
            local maxHp = ent:GetMaxHealth()
            if hp <= 0 then continue end

            local pos = ent:WorldSpaceCenter() + Vector(0, 0, 180)
            local screen = pos:ToScreen()
            if not screen.visible then continue end

            -- Фон
            local w = 160
            local h = 12
            local x = screen.x - w / 2
            local y = screen.y

            draw.RoundedBox(4, x - 2, y - 2, w + 4, h + 4, Color(0, 0, 0, 200))

            -- Полоска HP
            local frac = math.Clamp(hp / maxHp, 0, 1)
            local col = ent:GetInvulnerable() and Color(150, 150, 150) or Color(200, 50, 50)
            draw.RoundedBox(4, x, y, w * frac, h, col)

            -- Рамка
            surface.SetDrawColor(200, 200, 200, 255)
            surface.DrawOutlinedRect(x - 2, y - 2, w + 4, h + 4, 1)

            -- Текст
            draw.SimpleTextOutlined(
                math.ceil(hp) .. " / " .. math.ceil(maxHp) .. (ent:GetInvulnerable() and " [INVULNERABLE]" or ""),
                "DermaDefaultBold",
                screen.x, y + h + 4,
                color_white,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
                1, Color(0, 0, 0, 255)
            )
        end
    end)

end