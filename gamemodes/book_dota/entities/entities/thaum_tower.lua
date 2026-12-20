AddCSLuaFile()

ENT.Type = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName = "Tower"
ENT.Author = "Vadicmoc"
ENT.Category = "Library of the Banished"
ENT.SubCategory = "Thaumaturgy"
ENT.Spawnable = false
ENT.AdminOnly = false

ENT.Model = "models/hunter/tubes/tube2x2x2.mdl"
ENT.WElements = {

	["RIB"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(-44.277, 22.138, -5.031), angle = Angle(-9.057, -65.66, 27.17), size = Vector(5, 5, 5), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["RIB+"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(28.617, 22.625, -9.516), angle = Angle(9.057, 27.17, 0), size = Vector(5, 5, 5), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["RIB++"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(29.227, -29.688, -20.174), angle = Angle(2.264, 140.377, 20.377), size = Vector(5, 5, 5), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["RIB+++"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(-40.252, -32.201, -20.174), angle = Angle(2.264, -117.736, 20.377), size = Vector(5, 5, 5), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["RING"] = { type = "Model", model = "models/hunter/tubes/tube2x2x025.mdl", bone = "static_prop", rel = "", pos = Vector(0, 0, -53.208), angle = Angle(0, 0, 0), size = Vector(2, 2, 2), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/alyx/emptool_glow", skin = 0, bodygroup = {} },
	["SKULL"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(15.913, 9.894, 24.545), angle = Angle(-52.075, -81.509, 0), size = Vector(4, 4, 4), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["SKULL+"] = { type = "Model", model = "models/props_rooftop/sign_letter02_e002.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(12.907, 20.509, -36.985), angle = Angle(11.321, -81.509, -11.321), size = Vector(0.5, 0.5, 0.5), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["SKULL++"] = { type = "Model", model = "models/props_rooftop/sign_letter02_k002.mdl", bone = "ValveBiped.Bip01_R_Hand", rel = "element_name+++", pos = Vector(30.189, 11.069, -18.113), angle = Angle(11.321, -70.189, 58.868), size = Vector(0.5, 0.5, 0.5), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(28.293, -25.13118, -53.703), angle = Angle(0, 0, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/cliffs/rocks_medium01.mdl", bone = "static_prop", rel = "", pos = Vector(-30.189, 32.201, -49.308), angle = Angle(0, -76.981, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name++"] = { type = "Model", model = "models/cliffs/rocks_small02.mdl", bone = "static_prop", rel = "", pos = Vector(-13.082, -45.283, -49.308), angle = Angle(0, -76.981, 0), size = Vector(2, 2, 2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+++"] = { type = "Model", model = "models/props_wasteland/rockcliff01b.mdl", bone = "static_prop", rel = "", pos = Vector(-9.057, 2.013, 31.195), angle = Angle(0, 4.528, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} }



}

ENT.WElementsJiggle = {
    ["Base"] = true,
}


-- =========================================================
-- HP: базовое + за каждого игрока в матче
-- =========================================================
ENT.BaseHealth          = 1750     -- всегда
ENT.HealthPerPlayer     = 250      -- за каждого игрока (команды 2/3)
-- (старое значение 2000 можно оставить как MaxHealth-дефолт, но оно перезапишется в Initialize)
ENT.AttackRadius    = 550
ENT.AttackInterval  = 1.1
ENT.BaseDamage      = 24
ENT.DamageStep      = 4
ENT.MaxDamage       = 48
ENT.IsBuilding = true
function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "TeamId")
    self:NetworkVar("Int", 1, "CurrentDamage")
    self:NetworkVar("String", 0, "LaneId")     -- "mid" / "easy" / "hard" / "fountain" / ""
    self:NetworkVar("Int", 2, "TowerTier")     -- 1, 2, 3... (0 = не задан)
    self:NetworkVar("Bool", 0, "Locked")       -- NW-флаг для клиентского HUD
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
    self._damageWindow = {}
    self._nextAlertTime = 0
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
        phys:EnableMotion(false)
    end

    -- Базовая инициализация (без lane/tier — они ещё не установлены).
    -- Реальные значения придут позже через RecalculateStats().
    self.MaxHealth = self.BaseHealth
    self:SetMaxHealth(self.MaxHealth)
    self:SetHealth(self.MaxHealth)
    self.BaseDamage = 24
    self.MaxDamage  = 48
    self.DamageStep = 4
    self:SetCurrentDamage(self.BaseDamage)

    self.NextAttack = CurTime() + self.AttackInterval
    self.Target = nil
end
-- Пересчёт статов по текущему Lane/Tier. Вызывается после SetLaneId/SetTowerTier.
function ENT:RecalculateStats()
    local playerCount = 0
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and (p:Team() == 2 or p:Team() == 3) then
            playerCount = playerCount + 1
        end
    end

    local baseHP = self.BaseHealth + self.HealthPerPlayer * playerCount
    local hpMult = self:GetTierHealthMult()
    self.MaxHealth = math.floor(baseHP * hpMult)

    local oldMax = self:GetMaxHealth() or 0
    local oldHP  = self:Health() or 0

    self:SetMaxHealth(self.MaxHealth)

    -- Если башня уже повреждена — сохраняем долю HP
    if oldMax > 0 and oldHP > 0 and oldHP < oldMax then
        self:SetHealth(math.max(1, math.floor(self.MaxHealth * (oldHP / oldMax))))
    else
        self:SetHealth(self.MaxHealth)
    end

    local dmgMult = self:GetTierDamageMult()
    self.BaseDamage = math.floor(24 * dmgMult)
    self.MaxDamage  = math.floor(48 * dmgMult)
    self.DamageStep = math.max(1, math.floor(4 * dmgMult))

    self:SetCurrentDamage(self.BaseDamage)

    print(string.format("[Tower] RecalculateStats: lane=%s tier=%d eff=%d → HP=%d dmg=%d/%d step=%d",
        tostring(self:GetLaneId()), self:GetTowerTier(), self:GetEffectiveTier(),
        self.MaxHealth, self.BaseDamage, self.MaxDamage, self.DamageStep))
end	
	-- Эффективный тир: фонтанные всегда тир 4, обычные — свой
function ENT:GetEffectiveTier()
    local lane = self:GetLaneId() or ""
    if lane == "fountain" or lane:sub(1, 9) == "fountain_" then
        return 4
    end
    local tier = self:GetTowerTier() or 0
    if tier < 1 then tier = 1 end
    return tier
end

-- Множитель HP по эффективному тиру
function ENT:GetTierHealthMult()
    local tier = self:GetEffectiveTier()
    return 1 + 0.15 * (tier - 1)
end

-- Множитель урона по эффективному тиру
function ENT:GetTierDamageMult()
    local tier = self:GetEffectiveTier()
    return 1 + 0.05 * (tier - 1)
end
-- Есть ли живой тауэр указанного lane+team (опционально — конкретного тира)
function ENT:IsTowerAliveInLane(laneId, teamId, tier)
    for _, tower in ipairs(ents.FindByClass("thaum_tower")) do
        if IsValid(tower) and tower ~= self
           and tower.GetLaneId and tower:GetLaneId() == laneId
           and tower:GetTeamId() == teamId then
            if not tier or (tower.GetTowerTier and tower:GetTowerTier() == tier) then
                if not tower.Health or tower:Health() > 0 then
                    return true
                end
            end
        end
    end
    return false
end

-- Линия снесена: в ней были ноды, и все её башни мертвы.
-- Если нод нет — линия не существует → return false (нельзя «зачесть» пустую линию).
-- Линия снесена: в ней были ноды, и все её башни мертвы.
-- Если нод нет — линия не существует → return false.
function ENT:IsLaneCleared(laneId, teamId)
    local hasNodes = false
    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if IsValid(node) and node:GetSpawnClass() == "thaum_tower" then
            local nodeTeam = node.GetTeamId and node:GetTeamId() or 0
            local nodeLane = node.GetSpawnLane and node:GetSpawnLane() or ""
            local laneName = nodeLane:match("^([^:]+)") or ""
            if nodeTeam == teamId and laneName == laneId then
                hasNodes = true
                break
            end
        end
    end
    if not hasNodes then return false end
    return not self:IsTowerAliveInLane(laneId, teamId)
end

-- Все обычные линии (кроме fountain), для которых есть spawn-ноды этой команды
-- Все обычные линии (кроме fountain_*), для которых есть spawn-ноды этой команды
function ENT:GetRegularLanes(teamId)
    local seen, list = {}, {}
    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if IsValid(node) and node:GetSpawnClass() == "thaum_tower" then
            local nodeTeam = node.GetTeamId and node:GetTeamId() or 0
            local nodeLane = node.GetSpawnLane and node:GetSpawnLane() or ""
            local laneName = nodeLane:match("^([^:]+)") or ""
            if nodeTeam == teamId
               and laneName ~= ""
               and laneName ~= "fountain"
               and laneName:sub(1, 9) ~= "fountain_"
               and not seen[laneName] then
                seen[laneName] = true
                list[#list + 1] = laneName
            end
        end
    end
    return list
end

-- Можно ли бить эту башню?
-- Можно ли бить эту башню?
function ENT:CanBeDestroyed()
    -- =========================================================
    -- DEFENSE: все башни разблокированы
    -- =========================================================
    if BOOK_DOTA and BOOK_DOTA.GAME_MODE == 4 then
        return true
    end

    local laneId = self:GetLaneId()
    if not laneId or laneId == "" then return true end  -- backward compat

    local myTeam = self:GetTeamId()
    local tier   = self:GetTowerTier() or 0

    -- Фонтанные башни (fountain / fountain_radiant / fountain_dire):
    -- нужна хотя бы одна полностью снесённая обычная линия
    if laneId == "fountain" or laneId:sub(1, 9) == "fountain_" then
        for _, lane in ipairs(self:GetRegularLanes(myTeam)) do
            if self:IsLaneCleared(lane, myTeam) then
                return true
            end
        end
        return false
    end

    -- Обычные башни: нужен снесённый предыдущий тир
    if tier > 1 and self:IsTowerAliveInLane(laneId, myTeam, tier - 1) then
        return false
    end
    return true
end
    -- Урон: только от чужой команды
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
    -- NEW: защита по лайну/тиру
    if not self:CanBeDestroyed() then
        local eff = EffectData()
        eff:SetOrigin(self:WorldSpaceCenter() + Vector(0, 0, 60))
        eff:SetScale(3)
        eff:SetColor(100)
        util.Effect("cball_explode", eff, true, true)
        self:EmitSound("dota/Items_lotus_orb_reflect.ogg", 75, 120)

        if IsValid(attacker) and attacker:IsPlayer()
           and CurTime() > (self._nextLockedNotify or 0) then
            self._nextLockedNotify = CurTime() + 3
            attacker:ChatPrint("[Tower] This tower is protected — destroy the previous tier first.")
            attacker:EmitSound("dota/Ui_deny_cooldown.ogg", 75, 100)
        end
        return 0
    end
local dmg = dmginfo:GetDamage()

-- =========================================================
-- МНОЖИТЕЛЬ УРОНА ПО СТРОЕНИЮ
--   • Крип/игрок → строение: 0.5 (в 2 раза меньше)
--   • Катапульта → строение: BuildingDamageMult (2.0)
--   • Прочие (NPC/NextBot без тэга) → 1.0
-- =========================================================
local attackerDmgMult = 1.0

if IsValid(attacker) then
    -- Катапульта: поле BuildingDamageMult присутствует
    if attacker.BuildingDamageMult then
        attackerDmgMult = attacker.BuildingDamageMult   -- 2.0
    else
        -- Любой другой атакующий (игрок, обычный крип, NPC)
        attackerDmgMult = 0.5                            -- строение танкует
    end
end

dmg = dmg * attackerDmgMult

        -- Damage floater должен получать урон уже после множителя башни.
        if IsValid(attacker) and attacker:IsPlayer() then
            local shownDamage = math.min(dmg, math.max(self:Health(), 0))
            local dmgInt = math.min(math.floor(shownDamage + 0.5), 65535)
            if dmgInt > 0 then
                net.Start("BookDota_DamageHit")
                    net.WriteEntity(self)
                    net.WriteEntity(attacker)
                    net.WriteUInt(dmgInt, 16)
                    net.WriteBool(false)
                net.Send(attacker)
            end
        end

        -- Звук попадания по башне; не чаще одного раза за 0.18 сек.
        if dmg > 0 and CurTime() >= (self._NextDamageSound or 0) then
            self._NextDamageSound = CurTime() + 0.18
            self:EmitSound("physics/concrete/concrete_impact_hard" .. math.random(1, 3) .. ".wav", 75, math.random(95, 105), 0.75)
        end

self:SetHealth(self:Health() - dmg)
	        -- Накопление урона для оповещения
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

        return 0   -- отменяем стандартное применение урона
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
    -- Смерть тавера
    ---------------------------------------------------------
  function ENT:Die(killer)
        local pos = self:WorldSpaceCenter()
        local myTeam = self:GetTeamId()

        -- =========================================================
        -- NEW: помечаем потерю постройки всем игрокам этой команды
        -- (для ачивки "Untouchable")
        -- =========================================================
        if BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players then
            for _, p in ipairs(player.GetAll()) do
                if IsValid(p) then
                    local pd = BOOK_DOTA.State.players[p:SteamID64()]
                    if pd and pd.team == myTeam then
                        pd.lostStructure = true
                    end
                end
            end
        end

        -- =========================================================
        -- ЭФФЕКТЫ
        -- =========================================================
        local eff = EffectData()
        eff:SetOrigin(pos)
        eff:SetScale(4)
        util.Effect("cball_explode", eff, true, true)

        local destroySound
        if myTeam == 2 then
            destroySound = "dota/Physics_damage_building_dire_tower_destruction_0" .. math.random(1, 3) .. ".ogg"
        else
            destroySound = "dota/Physics_damage_building_radiant_tower_destruction_0" .. math.random(1, 3) .. ".ogg"
        end
        self:EmitSound(destroySound, 140, 100)

        -- =========================================================
        -- ВЫПАДЕНИЕ САМОЦВЕТОВ ПРИ РАЗРУШЕНИИ БАШНИ
        -- 1–5 случайных самоцветов базовой редкости.
        -- =========================================================
        if LOTB_GEMS and LOTB_GEMS.Colors then
            local gemCount = math.random(1, 5)
            local gemColors = { "red", "blue", "green", "yellow" }

            for i = 1, gemCount do
                local gem = ents.Create("book_dota_gem_pickup")
                if IsValid(gem) then
                    gem.GemColor = gemColors[math.random(#gemColors)]
                    gem.GemRarity = math.random(1, 2) == 1 and "common" or "uncommon"

                    local offset = VectorRand()
                    offset.z = math.abs(offset.z) + 0.35
                    offset:Normalize()

                    gem:SetPos(pos + Vector(0, 0, 24) + offset * math.random(12, 42))
                    gem:Spawn()
                    gem:Activate()
                end
            end
        end

        -- =========================================================
        -- ОПРЕДЕЛЯЕМ КОМАНДУ-ПОБЕДИТЕЛЯ
        -- =========================================================
        local killerTeam = 0
        if IsValid(killer) and killer:IsPlayer() then
            killerTeam = killer:Team()
        elseif IsValid(killer) and killer.GetTeamId then
            killerTeam = killer:GetTeamId()
        end
        if killerTeam ~= 2 and killerTeam ~= 3 then
            killerTeam = nil
        end

        -- =========================================================
        -- ЗОЛОТО
        --   Команда: +50 всем живым членам команды (в матче)
        --   Игрок (last hit): +50 сверху
        -- =========================================================
        if killerTeam then
            local data = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players
            if data then
                for _, p in ipairs(player.GetAll()) do
                    if not IsValid(p) then continue end
                    local pd = data[p:SteamID64()]
                    if not pd or not pd.team then continue end
                    if pd.team ~= killerTeam then continue end

                    pd.gold = (pd.gold or 0) + 50
                end
            end

            -- Last hit bonus
            if IsValid(killer) and killer:IsPlayer() then
                local kd = data[killer:SteamID64()]
                if kd then
                    kd.gold = (kd.gold or 0) + 50
                    killer:ChatPrint("[Tower] +50g (team +50g each) — tower destroyed!")
                    killer:EmitSound("dota/ui_coins_big.ogg", 75, 100)
                end
            end

            -- =========================================================
            -- СОБЫТИЕ В KILLFEED HUD
            -- =========================================================
            net.Start("BookDota_BuildingEvent")
                net.WriteString("tower_destroyed")
                net.WriteUInt(killerTeam, 8)          -- команда-победитель
                net.WriteUInt(myTeam or 0, 8)         -- чья башня была
                net.WriteString(killer:Nick())
                net.WriteUInt(50, 16)                 -- gold team
                net.WriteUInt(50, 16)                 -- gold last hit
            net.Broadcast()
        else
            -- Никто не нанёс last hit (или команда не определилась) —
            -- событие без игрока, чтобы не терять HUD-строку
            net.Start("BookDota_BuildingEvent")
                net.WriteString("tower_destroyed")
                net.WriteUInt(0, 8)
                net.WriteUInt(myTeam or 0, 8)
                net.WriteString("")
                net.WriteUInt(0, 16)
                net.WriteUInt(0, 16)
            net.Broadcast()
        end

        self:Remove()
    end
    ---------------------------------------------------------
    -- Поиск ближайшей вражеской цели
    ---------------------------------------------------------
    function ENT:FindTarget()
        local myTeam = self:GetTeamId()
        local myPos = self:GetPos()
        local best = nil
        local bestDist = self.AttackRadius * self.AttackRadius

        -- Игроки
        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) then continue end
            if not ply:Alive() then continue end
            if ply:Team() == myTeam then continue end

            local d = ply:GetPos():DistToSqr(myPos)
            if d < bestDist then
                bestDist = d
                best = ply
            end
        end

        -- NPC / NextBot
    -- NPC / NextBot
    -- NPC / NextBot
for _, ent in ipairs(ents.FindInSphere(myPos, self.AttackRadius)) do
    if not IsValid(ent) then continue end
    if ent == self then continue end
    if ent:IsPlayer() then continue end
    if not ent:IsNPC() and not ent:IsNextBot() then continue end

    -- Повторная проверка: энтити могли удалить в этом же тике
    if not IsValid(ent) then continue end
    if not ent.Health or ent:Health() <= 0 then continue end

        -- =========================================================
        -- Определяем команду цели.
        --   1) Своя команда через GetTeamId / TeamIdAssign
        --   2) Если у цели есть OwnerPlayer (саммон) — берём
        --      команду владельца
        -- =========================================================
        local entTeam = nil
        if ent.GetTeamId then
            entTeam = ent:GetTeamId()
        elseif ent.TeamIdAssign ~= nil then
            entTeam = ent.TeamIdAssign
        elseif IsValid(ent.OwnerPlayer) then
            -- Саммон: наследуем команду владельца
            local owner = ent.OwnerPlayer
            if owner:IsPlayer() then
                entTeam = owner:Team()
            elseif owner.TeamIdAssign ~= nil then
                entTeam = owner.TeamIdAssign
            elseif owner.GetTeamId then
                entTeam = owner:GetTeamId()
            end
        end

        -- =========================================================
        -- Своих не бьём:
        --   • entTeam == myTeam — союзник
        --   • entTeam == nil или 0 — нейтрал (не бьём, чтобы
        --     не задеть пропы, деревья и т.п. — обычно они
        --     и так не попадают в FindInSphere как NPC/NextBot,
        --     но на всякий случай)
        -- =========================================================
        if entTeam == nil or entTeam == 0 then
            continue   -- ← БЫЛО: пропускали (било). СТАЛО: игнор.
        end
        if entTeam == myTeam then
            continue
        end

        local d = ent:GetPos():DistToSqr(myPos)
        if d < bestDist then
            bestDist = d
            best = ent
        end
    end
      
	  return best
    end

    ---------------------------------------------------------
    -- Выстрел самонаводящимся снарядом
    ---------------------------------------------------------
    function ENT:FireAt(target)
        if not IsValid(target) then return end

        local proj = ents.Create("proj_tower_bolt")
        if not IsValid(proj) then return end

        local spawnPos = self:WorldSpaceCenter() + Vector(0, 0, 60)

        proj:SetPos(spawnPos)
        proj:SetAngles((target:WorldSpaceCenter() - spawnPos):Angle())
        proj:SetOwner(self)
        proj:SetTeamId(self:GetTeamId())
        proj.Target = target
-- =========================================================
-- МНОЖИТЕЛЬ УРОНА БАШНИ ПО ЦЕЛИ
--   • Цель — осадная единица (катапульта): ×2
--   • Обычная цель: ×1
-- =========================================================
local baseDmg = self:GetCurrentDamage()
if target.IsSiegeUnit then
    baseDmg = math.floor(baseDmg * 2)
end
proj.Damage = baseDmg
        proj:Spawn()
        proj:Activate()

        -- Увеличиваем урон для следующего выстрела
        local nextDmg = math.min(self:GetCurrentDamage() + self.DamageStep, self.MaxDamage)
        self:SetCurrentDamage(nextDmg)

local myTeam = self:GetTeamId()
        local atkSound
        if myTeam == 2 then
            atkSound = "dota/Weapons_towers_attack_dire.ogg"
        else
            atkSound = "dota/Weapons_towers_attack_radiant.ogg"
        end
        self:EmitSound(atkSound, 100, 100)
		end

    ---------------------------------------------------------
    -- THINK
    ---------------------------------------------------------
    ---------------------------------------------------------
    -- THINK
    ---------------------------------------------------------
    function ENT:Think()
        -- =========================================================
        -- ОПТИМИЗАЦИЯ: башне не нужно думать каждый тик (125 раз/сек).
        -- Проверяем раз в 0.1 сек (10 раз/сек) — этого более чем
        -- достаточно для стрельбы раз в 1.1 сек.
        -- =========================================================
        local now = CurTime()
        if now < (self._nextTowerCheck or 0) then
            self:NextThink(self._nextTowerCheck)
            return true
        end
        self._nextTowerCheck = now + 0.1

        -- Проверка блокировки (снесён ли предыдущий тир)
        if now >= (self._nextLockCheck or 0) then
            self._nextLockCheck = now + 0.5
            self:SetLocked(not self:CanBeDestroyed())
        end

        -- =========================================================
        -- ОПОВЕЩЕНИЕ: башня под атакой
        -- =========================================================
        if now >= (self.NextAlertCheck or 0) then
            self.NextAlertCheck = now + 1 -- Проверяем раз в 1 секунду

            self._damageWindow = self._damageWindow or {}

            -- Чистим урон старше 5 секунд
            local newWindow = {}
            for _, entry in ipairs(self._damageWindow) do
                if now - entry.time <= 5 then
                    newWindow[#newWindow + 1] = entry
                end
            end
            self._damageWindow = newWindow

            -- Суммируем
            local total = 0
            for _, entry in ipairs(self._damageWindow) do
                total = total + entry.amount
            end

            -- Если > 50 и кулдаун (30 сек) прошёл — оповещаем
            if total > 50 and now >= (self._nextAlertTime or 0) then
                self._nextAlertTime = now + 30 -- Кулдаун оповещения 30 секунд

                local myTeam = self:GetTeamId()
                local msg = "Your tower is under attack!"

                for _, ply in ipairs(player.GetAll()) do
                    if IsValid(ply) and ply:Team() == myTeam then
                        net.Start("BookDota_FountainAlert")
                            net.WriteString(msg)
                        net.Send(ply)
                    end
                end
            end
        end

        -- Если ещё не время стрелять — выходим
        if now < self.NextAttack then
            self:NextThink(self._nextTowerCheck)
            return true
        end

        -- Поиск цели и стрельба
        local target = self:FindTarget()
        if IsValid(target) then
            self:FireAt(target)
            self.NextAttack = now + self.AttackInterval
        else
            -- Нет цели — сбрасываем накопленный урон
            self:SetCurrentDamage(self.BaseDamage)
            self.NextAttack = now + 0.5
        end

        self:NextThink(self._nextTowerCheck)
        return true
    end

end

-- =========================================================
-- КЛИЕНТ
-- =========================================================

if CLIENT then
    local NAMED_ELEMENTS = {
        "RIB", "RIB+", "RIB++", "RIB+++",
        "RING", "SKULL", "SKULL+", "SKULL++",
    }

    local TEAM_COLORS = {
        [2] = Color(255, 60, 60),
        [3] = Color(60, 255, 60),
    }

    function ENT:ApplyTeamColors()
        local team = self:GetTeamId()
        local col = TEAM_COLORS[team]
        if not col then return end

        if not self.WElements then return end

        for _, name in ipairs(NAMED_ELEMENTS) do
            local v = self.WElements[name]
            if v and v.color then
                v.color = Color(col.r, col.g, col.b, v.color.a or 255)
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
	
	    ---------------------------------------------------------
    -- HUD: HP тавера (если рядом)
    ---------------------------------------------------------
    hook.Add("HUDPaint", "ThaumTower_HP", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        for _, ent in ipairs(ents.FindByClass("thaum_tower")) do
            if not IsValid(ent) then continue end

            local dist = ply:EyePos():Distance(ent:WorldSpaceCenter())
            if dist > 800 then continue end

            local hp = ent:Health()
            local maxHp = ent:GetMaxHealth()
            if hp <= 0 then continue end

            -- Позиция над башней (повыше, т.к. модель высокая)
            local pos = ent:WorldSpaceCenter() + Vector(0, 0, 140)
            local screen = pos:ToScreen()
            if not screen.visible then continue end

            local w = 140
            local h = 10
            local x = screen.x - w / 2
            local y = screen.y

            -- Фон
            draw.RoundedBox(4, x - 2, y - 2, w + 4, h + 4, Color(0, 0, 0, 200))

            -- Полоска HP (цвет команды)
            local frac = math.Clamp(hp / maxHp, 0, 1)
            local locked = ent.GetLocked and ent:GetLocked() or false

            local teamCol
            if locked then
                teamCol = Color(90, 90, 100)
            else
                teamCol = BOOK_DOTA.CONFIG.TEAM_COLORS[ent:GetTeamId()] or Color(200, 50, 50)
            end

            draw.RoundedBox(4, x, y, w * frac, h, teamCol)

            if locked then
                draw.SimpleTextOutlined("[LOCKED]", "DermaDefaultBold",
                    screen.x, y - 16, Color(255, 200, 100),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, Color(0, 0, 0, 255))
            end

            -- Рамка
            surface.SetDrawColor(200, 200, 200, 255)
            surface.DrawOutlinedRect(x - 2, y - 2, w + 4, h + 4, 1)

            -- Текст
            draw.SimpleTextOutlined(
                math.ceil(hp) .. " / " .. math.ceil(maxHp),
                "DermaDefaultBold",
                screen.x, y + h + 4,
                color_white,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
                1, Color(0, 0, 0, 255)
            )
        end
    end)
end