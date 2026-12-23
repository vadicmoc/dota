AddCSLuaFile()

ENT.Type = "nextbot"
ENT.Base = "base_nextbot"
ENT.PrintName   = "Dota Creep Base"
ENT.Spawnable   = false
ENT.AdminOnly   = false

ENT.CreepClass       = nil
ENT.WalkSpeed        = 100
ENT.RunSpeed         = 140
ENT.AttackRange      = 80
ENT.AttackInterval   = 1.2
ENT.DetectRange      = 600
ENT.Damage           = 8
ENT.Bounty           = 15
ENT.Exp              = 5
ENT.AttackActivity   = ACT_GMOD_GESTURE_MELEE_SHOVE_1HAND
ENT.AttackSound      = "weapons/knife/knife_hit1.wav"
ENT.ProjectileClass    = nil
ENT.ProjectileHitSound = nil
ENT.LeashDelay    = 3
ENT.AggroDuration = 9
ENT.NextAttack       = 0
ENT.CurrentActivity  = ACT_HL2MP_IDLE
ENT.HomeNodeIndex    = nil
ENT.TeamIdAssign     = 0

ENT.LaneMode         = false
ENT.LaneId           = nil

ENT.Debug            = false
ENT.DebugNodes       = false

ENT.SepRadius        = 48
ENT.SepMaxPush       = 6
ENT.SepInterval      = 0.1
-- Бонды по умолчанию (для обычных крипов)
ENT.CollisionMins = Vector(-16, -16, 0)
ENT.CollisionMaxs = Vector( 16,  16, 72)
-- =========================================================
-- ПАРЕНИЕ НАД ПОЛОМ
--   При ручном движении SetPos принудительно ставит
--   бота на hitPos.z + HoverOffset.
-- =========================================================
ENT.HoverOffset         = 6
ENT.HoverCheckInterval  = 0.05

-- Anti-bug watchdog. Creeps that remain genuinely stuck are removed after
-- this timeout; stationary creeps that are actively attacking are exempt.
ENT.AntiBugCheckInterval = 2
ENT.AntiBugStuckTime = 60
ENT.AntiBugMoveThreshold = 24
ENT.AntiBugGroundGrace = 2
ENT.AntiBugMaxGroundDepth = 96

if SERVER then
    util.AddNetworkString("BookDota_CreepDeathFX")

    -- During the first 10 seconds after spawning, creeps pass through
    -- other creeps and Dota buildings. World collision remains unchanged.
    -- This gives a wave time to spread out before normal blocking resumes.
    local function IsDotaCreep(ent)
        return IsValid(ent) and ent.CreepClass ~= nil
    end

    local function IsDotaBuilding(ent)
        if not IsValid(ent) then return false end
        local class = ent:GetClass()
        return string.StartWith(class, "thaum_")
    end

    local function EnableBuildingCustomCollision(ent)
        if not IsValid(ent) or not IsDotaBuilding(ent) then return end
        ent:SetCustomCollisionCheck(true)
    end

    hook.Add("InitPostEntity", "BookDota_CreepBuildingCollisionSetup", function()
        for _, ent in ipairs(ents.GetAll()) do
            EnableBuildingCustomCollision(ent)
        end
    end)

    hook.Add("OnEntityCreated", "BookDota_CreepBuildingCollisionSetup", function(ent)
        timer.Simple(0, function()
            EnableBuildingCustomCollision(ent)
        end)
    end)

    hook.Add("ShouldCollide", "BookDota_CreepSpawnCollisionGrace", function(entA, entB)
        if not IsValid(entA) or not IsValid(entB) then return end

        local aCreep = IsDotaCreep(entA)
        local bCreep = IsDotaCreep(entB)
        local now = CurTime()

        if aCreep and bCreep then
            local aGrace = (entA._SpawnCollisionGraceUntil or 0) > now
            local bGrace = (entB._SpawnCollisionGraceUntil or 0) > now
            if aGrace or bGrace then return false end
            return
        end

        if aCreep and (entA._SpawnCollisionGraceUntil or 0) > now
            and IsDotaBuilding(entB) then
            return false
        end

        if bCreep and (entB._SpawnCollisionGraceUntil or 0) > now
            and IsDotaBuilding(entA) then
            return false
        end

        -- Keep the existing rule: allied creeps can pass through their own Ancient.
        local creep, ancient
        if aCreep and entB:GetClass() == "thaum_fountain" then
            creep, ancient = entA, entB
        elseif bCreep and entA:GetClass() == "thaum_fountain" then
            creep, ancient = entB, entA
        else
            return
        end

        local creepTeam = tonumber(creep.TeamIdAssign) or 0
        local ancientTeam = ancient.GetTeamId and ancient:GetTeamId() or 0
        if creepTeam ~= 0 and creepTeam == ancientTeam then
            return false
        end
    end)
end

-- =========================================================
-- Лог по нодам
-- =========================================================
function ENT:NodeLog(fmt, ...)
    if not self.DebugNodes then return end
    local msg = (select("#", ...) > 0) and string.format(fmt, ...) or fmt
    print(string.format("[CreepNode][%d][%s][lane=%s][wp=%s][node=%s] %s",
        self:EntIndex(),
        tostring(self.CreepClass),
        tostring(self.LaneId),
        tostring(self._wpIndex),
        tostring(self.HomeNodeIndex),
        msg))
end

function ENT:GetCreepScalingMult()
    return BOOK_DOTA.GetCreepScalingMult(self.CreepClass)
end

function ENT:ApplyHealth(newHP, newMax)
    newMax = math.max(1, math.floor(newMax or newHP))
    newHP  = math.max(1, math.floor(newHP))

    self.MaxHealth = newMax
    self:SetHealth(math.min(newHP, newMax))

    if self:Health() ~= math.min(newHP, newMax) then
        self:SetKeyValue("health", tostring(math.min(newHP, newMax)))
        self:SetHealth(math.min(newHP, newMax))
    end

    self:SyncHealth()
end

function ENT:SyncHealth()
    local hp = self:Health() or 0
    local mx = self.MaxHealth or hp
    if hp < 1 then hp = 1 end
    if mx < 1 then mx = hp end

    self:SetNWInt("BookDota_HP", hp)
    self:SetNWInt("BookDota_MaxHP", mx)
end

-- =========================================================
-- РУЧНОЕ ДВИЖЕНИЕ
-- =========================================================
function ENT:ManualMove(dir, speed)
    if not IsValid(self) or self._dying then return false end
    if not isvector(dir) or dir:LengthSqr() < 1e-6 then return false end

    dir = Vector(dir.x, dir.y, 0)
    dir:Normalize()

    speed = speed or self.RunSpeed or 140
    if self._OverwhelmingBlinkSlowUntil and CurTime() < self._OverwhelmingBlinkSlowUntil then
        speed = speed * (self._OverwhelmingBlinkSlowMultiplier or 0.9)
    elseif self._OverwhelmingBlinkSlowUntil then
        self._OverwhelmingBlinkSlowUntil = nil
        self._OverwhelmingBlinkSlowMultiplier = nil
    end

    -- Move on a fixed 30 Hz cadence. coroutine.wait() is not guaranteed
    -- to resume at exactly the requested interval on every server tick.
    -- A fixed step prevents multiple early resumes from multiplying speed.
    local now = CurTime()
    local moveInterval = 1 / 30
    local lastMove = self._lastManualMoveTime

    if lastMove and now - lastMove < moveInterval then
        return true
    end

    self._lastManualMoveTime = now

    local step = speed * moveInterval
    if step <= 0 then return false end

    local pos = self:GetPos()
    local target = pos + dir * step

    -- Проверка горизонтального перемещения
    local tr = util.TraceHull({
        start  = pos + Vector(0, 0, 2),
        endpos = target + Vector(0, 0, 2),
mins   = self.CollisionMins or Vector(-16, -16, 0),
maxs   = self.CollisionMaxs or Vector(16, 16, 72),
        filter = self,
        mask   = MASK_PLAYERSOLID_BRUSHONLY,
    })

    if tr.Hit then
        local normal = tr.HitNormal
        local slideDir = dir - normal * dir:Dot(normal)
        slideDir.z = 0
        if slideDir:LengthSqr() > 0.01 then
            slideDir:Normalize()
            target = pos + slideDir * step
            dir = slideDir   -- запомним реальное направление
        else
            self._movingSpeed = 0
            self._movingDir   = nil
            self:SetVelocity(Vector(0, 0, 0))
            return false
        end
    end

    -- Принудительное удержание над полом
    local hover = self.HoverOffset or 6
    local groundTr = util.TraceHull({
        start  = target + Vector(0, 0, 16),
        endpos = target - Vector(0, 0, 128),
        mins   = Vector(-16, -16, 0),
        maxs   = Vector(16, 16, 72),
        filter = self,
        -- Include displacement and other player-solid ground surfaces.
        mask   = MASK_PLAYERSOLID,
    })

    if not groundTr.Hit or groundTr.StartSolid then
        self._movingSpeed = 0
        self._movingDir   = nil
        self:SetVelocity(Vector(0, 0, 0))
        return false
    end

    local finalPos = Vector(target.x, target.y, groundTr.HitPos.z + hover)

    -- Сохраняем «намерение движения» для анимации
    self._movingDir   = dir
    self._movingSpeed = speed

    self:SetVelocity(Vector(dir.x * speed, dir.y * speed, 0))
    self:SetPos(finalPos)
    return true
end
-- =========================================================
-- SnapToGround: прижимаем, если провалились (страховка)
-- =========================================================
function ENT:SnapToGround()
    if not IsValid(self) then return end
    if self._dying then return end
    if self:GetMoveType() ~= MOVETYPE_STEP then return end

    local now = CurTime()
    if now < (self._nextHoverCheck or 0) then return end
    self._nextHoverCheck = now + (self.HoverCheckInterval or 0.05)

    local hover = self.HoverOffset or 6
    local mins  = self.CollisionMins or Vector(-16, -16, 0)
    local maxs  = self.CollisionMaxs or Vector(16, 16, 72)

    local pos = self:GetPos()

    -- Сначала пробуем вниз (нормальный случай)
    local tr = util.TraceHull({
        start  = pos + Vector(0, 0, 8),
        endpos = pos - Vector(0, 0, 256),   -- глубже — чтобы найти пол даже если провалились
        mins   = mins,
        maxs   = maxs,
        filter = self,
        mask   = MASK_PLAYERSOLID,          -- видит и браши, и дисплейсмент
    })

    -- Если пол найден и не StartSolid — прижимаем
    if tr.Hit and not tr.StartSolid then
        local targetZ = tr.HitPos.z + hover
        local deltaZ  = targetZ - pos.z
        -- Прижимаем и вниз, и вверх (вытаскиваем из-под земли)
        if math.abs(deltaZ) > 2 then
            self:SetPos(Vector(pos.x, pos.y, targetZ))
        end
    end
end
-- =========================================================
-- ANTI-BUG WATCHDOG
-- =========================================================
function ENT:CheckAntiBug()
    if not IsValid(self) or self._dying then return end

    -- Neutral creeps and Roshan are intentionally stationary at times.
    -- They must never be removed by the anti-bug watchdog.
    if self:GetClass() == "book_dota_creep_roshan"
        or (tonumber(self.TeamIdAssign) or 0) == 0 then
        self._antiBugStuckSince = nil
        self._antiBugGroundBadSince = nil
        self._antiBugLastPos = self:GetPos()
        self._antiBugLastCheck = CurTime()
        return
    end

    local now = CurTime()
    local pos = self:GetPos()

    -- Give freshly spawned creeps time to finish their initial placement.
    if now < (self._SpawnCollisionGraceUntil or 0) then
        self._antiBugLastPos = pos
        self._antiBugLastCheck = now
        self._antiBugStuckSince = nil
        self._antiBugGroundBadSince = nil
        return
    end

    -- Do not count time spent under hard control as AFK/stuck time.
    if self._StunEnd and self._StunEnd > now then
        self._antiBugLastPos = pos
        self._antiBugLastCheck = now
        self._antiBugStuckSince = nil
        return
    end

    -- Detect a creep that has fallen below the map or become embedded in
    -- world geometry. A short grace period avoids false positives on slopes.
    local groundTrace = util.TraceLine({
        start = pos + Vector(0, 0, 24),
        endpos = pos - Vector(0, 0, 4096),
        filter = self,
        mask = MASK_PLAYERSOLID,
    })

    local groundBad = groundTrace.StartSolid
        or not groundTrace.Hit
        or (groundTrace.HitPos.z - pos.z) > (self.AntiBugMaxGroundDepth or 96)

    if groundBad then
        self._antiBugGroundBadSince = self._antiBugGroundBadSince or now
        if now - self._antiBugGroundBadSince >= (self.AntiBugGroundGrace or 2) then
            self:NodeLog("anti-bug: removed; invalid ground position pos=%s", tostring(pos))
            self:Remove()
            return
        end
    else
        self._antiBugGroundBadSince = nil
    end

    local previousPos = self._antiBugLastPos
    self._antiBugLastPos = pos

    if not previousPos then
        self._antiBugStuckSince = now
        return
    end

    local moved = pos:DistToSqr(previousPos)
        >= (self.AntiBugMoveThreshold or 24) ^ 2

    if moved then
        self._antiBugStuckSince = nil
        return
    end

    -- A creep standing in attack range is not stuck: it is doing its job.
    local enemy = self:GetEnemy()
    if IsValid(enemy) and self:IsEnemyAlive(enemy) then
        local attackDistance = (self.AttackRange or 80) + 56
        if pos:DistToSqr(enemy:GetPos()) <= attackDistance * attackDistance then
            self._antiBugStuckSince = nil
            return
        end
    end

    self._antiBugStuckSince = self._antiBugStuckSince or now
    if now - self._antiBugStuckSince >= (self.AntiBugStuckTime or 60) then
        self:NodeLog("anti-bug: removed; no movement for %.1f seconds", now - self._antiBugStuckSince)
        self:Remove()
    end
end

-- =========================================================
-- Инициализация
-- =========================================================
function ENT:Initialize()
    local cfgForMode, baseCfg
    if self.CreepClass and BOOK_DOTA.GetCreepCfg then
        cfgForMode, baseCfg = BOOK_DOTA.GetCreepCfg(self.CreepClass)
    else
        local raw = BOOK_DOTA and BOOK_DOTA.CREEPS and BOOK_DOTA.CREEPS[self.CreepClass]
        cfgForMode = raw
        baseCfg    = raw
    end

    if cfgForMode then
        self.WalkSpeed      = cfgForMode.speed          or self.WalkSpeed
        self.RunSpeed       = (cfgForMode.speed or 100) * 1.4
        self.AttackRange    = cfgForMode.attackRange    or self.AttackRange
        self.AttackInterval = cfgForMode.attackInterval or self.AttackInterval
        self.DetectRange    = cfgForMode.detectRange    or self.DetectRange
        self.Damage         = cfgForMode.damage         or self.Damage
        self.Bounty         = cfgForMode.bounty         or self.Bounty
        self.Exp            = cfgForMode.exp            or self.Exp
        self.LeashDelay     = cfgForMode.leashDelay     or self.LeashDelay
        self.BuildingDamageMult = cfgForMode.BuildingDamageMult or self.BuildingDamageMult
        self.CreatureDamageMult = cfgForMode.CreatureDamageMult or self.CreatureDamageMult
    end

    if baseCfg and baseCfg.model then
        self:SetModel(baseCfg.model)
    end

    local baseHP = (cfgForMode and cfgForMode.health) or 80
    local hpMult = self:GetCreepScalingMult()

    self.BaseHealth     = math.max(1, math.floor(baseHP * (hpMult or 1)))
    self.BaseDamageBase = (cfgForMode and cfgForMode.damage) or self.Damage

    self.MaxHealth = self.BaseHealth
    self:SetHealth(self.MaxHealth)
    self:SyncHealth()

    timer.Simple(0.1, function()
        if IsValid(self) then
            self:SetHealth(self.MaxHealth)
            self:SyncHealth()
        end
    end)
    timer.Simple(0.5, function()
        if IsValid(self) then
            self:SetNWInt("BookDota_MaxHP", self.MaxHealth)
            self:SetNWInt("BookDota_HP", self:Health())
        end
    end)
    timer.Simple(1.5, function()
        if IsValid(self) then
            self:SetNWInt("BookDota_MaxHP", self.MaxHealth)
            self:SetNWInt("BookDota_HP", self:Health())
        end
    end)

    -- Первые 10 секунд после появления отключаем физическую solid-коллизию
    -- сущности. Ручное движение всё равно проверяет геометрию мира через
    -- TraceHull в ManualMove/SnapToGround, поэтому крипы могут разойтись,
    -- не блокируя друг друга и постройки.
    self._SpawnCollisionGraceUntil = CurTime() + 10
    self:SetNotSolid(true)

    timer.Simple(10, function()
        if not IsValid(self) or self._dying then return end
        self:SetNotSolid(false)
        self:SetSolid(SOLID_BBOX)
        self:SetCollisionGroup(COLLISION_GROUP_NPC)
        self:SetCustomCollisionCheck(true)
    end)

    -- Физика
self:SetCollisionBounds(
    self.CollisionMins or Vector(-16, -16, 0),
    self.CollisionMaxs or Vector(16, 16, 72)
)
    self:SetSolid(SOLID_BBOX)
    self:SetMoveType(MOVETYPE_STEP)
    self:SetCollisionGroup(COLLISION_GROUP_NPC)
    self:SetCustomCollisionCheck(true)

    local TEAM_COLORS = {
        [2] = Color(255, 80, 80),
        [3] = Color(80, 255, 80),
    }
    local col = TEAM_COLORS[self.TeamIdAssign]
    if col then
        self:SetColor(col)
        self:SetRenderMode(RENDERMODE_TRANSALPHA)
    end

    -- Локомотив: используем только для анимации.
    -- Движение — через ManualMove (SetPos).
    if self.loco then
        self.loco:SetDesiredSpeed(self.WalkSpeed)
        self.loco:SetMaxYawRate(180)
    end

    -- Внутреннее состояние
    self.NextAttack      = 0
    self.CurrentActivity = ACT_HL2MP_IDLE
    self.HomePos         = self:GetPos()
    self.ReturnRange     = 600
    self.ReturningHome   = false

    self._nextEnemyCheck  = 0
    self._cachedEnemy     = nil
    self._nextRepath      = 0
    self._lastEnemyPos    = Vector(0, 0, 0)
    self._lastPos         = self:GetPos()
    self._lastStuckCheck  = CurTime()
    self._stuckCount      = 0
    self._nextSeparation  = 0
    self._nextHoverCheck  = 0
    self._antiBugLastPos = self:GetPos()
    self._antiBugLastCheck = CurTime()
    self._antiBugStuckSince = nil
    self._antiBugGroundBadSince = nil

    self._leashOutsideSince = nil
    self._forcedEnemy       = nil
    self._forcedEnemyUntil  = 0

    self._lastWpReachedTime = 0

    -- Для анимации: куда и с какой скоростью мы двигаемся.
    -- BodyMoveXY читает velocity, которое обнуляется после SetPos.
    -- Поэтому храним его сами и переустанавливаем в BodyUpdate.
    self._movingDir   = nil
    self._movingSpeed = 0

    self:NodeLog("spawned at pos=%s team=%s",
        tostring(self:GetPos()), tostring(self.TeamIdAssign))

    -- Lane-режим
    if self.LaneMode then
        self._waypoints = nil
        self._wpIndex   = 1

        local wasAuto = false
        if (not self.LaneId or self.LaneId == "") then
            wasAuto = true
            self.LaneId = self:DetectLaneFromNearestWaypoint() or "mid"
        else
            local needsFix = false
            local mirrored
            if self.TeamIdAssign == 2 and self.LaneId:sub(-8) == "_radiant" then
                mirrored = self.LaneId:gsub("_radiant$", "_dire")
                needsFix = true
            elseif self.TeamIdAssign == 3 and self.LaneId:sub(-5) == "_dire" then
                mirrored = self.LaneId:gsub("_dire$", "_radiant")
                needsFix = true
            end
            if needsFix then
                for _, wp in ipairs(ents.FindByClass("ent_book_dota_waypoint")) do
                    if IsValid(wp) and wp.GetLaneId and wp:GetLaneId() == mirrored then
                        self:NodeLog("spawner lane fix: %s -> %s (team=%d)",
                            self.LaneId, mirrored, self.TeamIdAssign)
                        self.LaneId = mirrored
                        break
                    end
                end
            end
        end

        self:NodeLog("lane assigned: lane=%s (%s), waypoints=%d",
            tostring(self.LaneId),
            wasAuto and "auto from nearest START wp" or "from spawner",
            #self:GetWaypoints())
    end
end

-- =========================================================
-- Lane: определение по order=0 waypoint
-- =========================================================
function ENT:DetectLaneFromNearestWaypoint()
    local myPos = self:GetPos()
    local bestLane, bestDist, bestWp
    local allWpList = ents.FindByClass("ent_book_dota_waypoint")

    for _, wp in ipairs(allWpList) do
        if not IsValid(wp) or not wp.GetLaneId or not wp.GetOrder then continue end
        if wp:GetOrder() ~= 0 then continue end

        local d = myPos:DistToSqr(wp:GetPos())
        if not bestDist or d < bestDist then
            bestDist = d
            bestLane = wp:GetLaneId()
            bestWp   = wp
        end
    end

    if not bestLane then
        for _, wp in ipairs(allWpList) do
            if not IsValid(wp) or not wp.GetLaneId then continue end
            local d = myPos:DistToSqr(wp:GetPos())
            if not bestDist or d < bestDist then
                bestDist = d
                bestLane = wp:GetLaneId()
                bestWp   = wp
            end
        end
    end

    if bestLane then
        local needsFix = false
        local mirrored
        if self.TeamIdAssign == 2 and bestLane:sub(-8) == "_radiant" then
            mirrored = bestLane:gsub("_radiant$", "_dire")
            needsFix = true
        elseif self.TeamIdAssign == 3 and bestLane:sub(-5) == "_dire" then
            mirrored = bestLane:gsub("_dire$", "_radiant")
            needsFix = true
        end

        if needsFix then
            local hasMirror = false
            for _, wp in ipairs(allWpList) do
                if IsValid(wp) and wp.GetLaneId and wp:GetLaneId() == mirrored then
                    hasMirror = true
                    break
                end
            end
            if hasMirror then
                self:NodeLog("lane detect: team fix %s -> %s (team=%d)",
                    bestLane, mirrored, self.TeamIdAssign)
                bestLane = mirrored
            end
        end
    end

    return bestLane
end

-- =========================================================
-- Lane: waypoints (кэш)
-- =========================================================
function ENT:GetWaypoints()
    if self._waypoints then return self._waypoints end

    local myLane = self.LaneId or "mid"
    if myLane == "" then myLane = "mid" end

    local list = {}
    for _, wp in ipairs(ents.FindByClass("ent_book_dota_waypoint")) do
        if not IsValid(wp) then continue end
        if wp.GetLaneId and wp:GetLaneId() == myLane then
            list[#list + 1] = wp
        end
    end

    table.sort(list, function(a, b)
        return (a:GetOrder() or 0) < (b:GetOrder() or 0)
    end)

    self._waypoints = list
    return list
end

function ENT:GetCurrentWaypoint()
    local list = self:GetWaypoints()
    if not list or #list == 0 then return nil end
    return list[self._wpIndex]
end

function ENT:AdvanceWaypoint()
    local list = self:GetWaypoints()
    if not list then return end

    self._wpIndex = self._wpIndex + 1
    self._lastWpReachedTime = CurTime()

    if self._wpIndex > #list then
        self._wpIndex = nil
    end
end

-- =========================================================
-- Анимация ног
-- =========================================================
function ENT:BodyUpdate()
    local act = self.CurrentActivity
    if act == ACT_HL2MP_WALK or act == ACT_HL2MP_RUN
        or act == ACT_HL2MP_RUN_FAST or act == ACT_WALK or act == ACT_RUN
    then
        local mspeed = self._movingSpeed or 0
        local baseSpeed = self.WalkSpeed or 100
        local rate = math.Clamp(mspeed / baseSpeed, 0.1, 3.0)

        -- Замедляем: 0.35–0.5 — комфортные значения
        rate = rate * 0.4

        self:SetPlaybackRate(rate)

        self:SetPoseParameter("move_x", 1)
        self:SetPoseParameter("move_y", 0)
        self:FrameAdvance()
    else
        self:SetPlaybackRate(1)
        self:FrameAdvance()
    end
end

-- =========================================================
-- Separation (без телепортов)
-- =========================================================
function ENT:SeparateFromNearbyCreeps()
    if not self.CreepClass then return end
    if self._dying then return end

    local now = CurTime()
    if now < (self._nextSeparation or 0) then return end
    self._nextSeparation = now + (self.SepInterval or 0.15)

    local myPos      = self:GetPos()
    local sepRadius  = self.SepRadius  or 48
    local maxPush    = self.SepMaxPush or 4

    local push  = Vector(0, 0, 0)
    local count = 0

for _, ent in ipairs(ents.FindInSphere(myPos, sepRadius)) do
    if not IsValid(ent) or ent == self then continue end
    if not ent.CreepClass then continue end
    if ent._dying then continue end
    if ent.IsSiegeUnit then continue end 

        local diff = myPos - ent:GetPos()
        diff.z = 0
        local d = diff:Length()

        if d < 0.5 then
            local a = math.random() * math.pi * 2
            diff = Vector(math.cos(a), math.sin(a), 0)
            d = 1
        end
        diff:Normalize()

        local falloff = (sepRadius - d) / sepRadius
        if falloff < 0 then falloff = 0 end

        push = push + diff * falloff
        count = count + 1
    end

    if count == 0 then return end
    if push:LengthSqr() < 0.001 then return end

    push:Normalize()
    push = push * maxPush

    local newPos = myPos + push

    local tr = util.TraceHull({
        start  = myPos + Vector(0, 0, 2),
        endpos = newPos + Vector(0, 0, 2),
mins   = self.CollisionMins or Vector(-16, -16, 0),
maxs   = self.CollisionMaxs or Vector(16, 16, 72),
        filter = self,
        mask   = MASK_PLAYERSOLID_BRUSHONLY,
    })

    if not tr.Hit or tr.Fraction > 0.3 then
        self:SetPos(tr.Hit and (tr.HitPos + push * (1 - tr.Fraction)) or newPos)
    end
end

-- =========================================================
-- Anti-block на союзном игроке
-- =========================================================
ENT._nextPlayerBlockCheck = 0
ENT._playerBlockTicks     = 0

function ENT:CheckPlayerBlock()
    if self._dying then return end

    local now = CurTime()
    if now < (self._nextPlayerBlockCheck or 0) then return end
    self._nextPlayerBlockCheck = now + 0.5

    local myPos = self:GetPos()
    local myTeam = self.TeamIdAssign or 0

    local blockedBy = nil
    -- Query only entities close enough to block this creep instead of
    -- iterating over every player on the server for every creep.
    for _, ply in ipairs(ents.FindInSphere(myPos, 64)) do
        if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then continue end
        if ply:Team() ~= myTeam then continue end

        local d2 = myPos:DistToSqr(ply:GetPos())
        if d2 > 64 * 64 then continue end

        local tr = util.TraceHull({
            start  = myPos,
            endpos = myPos,
mins   = self.CollisionMins or Vector(-16, -16, 0),
maxs   = self.CollisionMaxs or Vector(16, 16, 72),
            filter = self,
            mask   = MASK_PLAYERSOLID,
        })
        if tr.StartSolid or (tr.Hit and IsValid(tr.Entity) and tr.Entity == ply) then
            blockedBy = ply
            break
        end
    end

    if not blockedBy then
        self._playerBlockTicks = 0
        return
    end

    self._playerBlockTicks = (self._playerBlockTicks or 0) + 1

    if self._playerBlockTicks >= 2 then
        self._playerBlockTicks = 0

        if not self._collisionDisabled then
            self._collisionDisabled = true
            self:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
            self:SetNotSolid(true)

            timer.Simple(1.0, function()
                if IsValid(self) and not self._dying then
                    self._collisionDisabled = false
                    self:SetNotSolid(false)
                    self:SetCollisionGroup(COLLISION_GROUP_NPC)
                end
            end)
        end

        local away = myPos - blockedBy:GetPos()
        away.z = 0
        if away:LengthSqr() < 1 then
            away = Vector(math.Rand(-1, 1), math.Rand(-1, 1), 0)
        end
        away:Normalize()

        local tryPos = myPos + away * 48
        local tr = util.TraceHull({
            start  = myPos + Vector(0, 0, 2),
            endpos = tryPos + Vector(0, 0, 2),
mins   = self.CollisionMins or Vector(-16, -16, 0),
maxs   = self.CollisionMaxs or Vector(16, 16, 72),
            filter = self,
            mask   = MASK_PLAYERSOLID_BRUSHONLY,
        })
        if not tr.Hit or tr.Fraction > 0.5 then
            self:SetPos(tr.Hit and (tr.HitPos + Vector(0, 0, 8)) or tryPos)
        end
    end
end

-- =========================================================
-- Урон
-- =========================================================
function ENT:OnTakeDamage(dmg) end

if SERVER then
hook.Add("EntityTakeDamage", "BookDota_CreepDamage", function(target, dmg)
    if not IsValid(target) then return end
    if target._dying then return true end
    if not target.CreepClass then return end

    local dmgAmount = math.max(dmg:GetDamage(), 0)
    if dmgAmount <= 0 then return end

    local attacker = dmg:GetAttacker()

    if IsValid(attacker) and attacker ~= target then
        local attackerTeam
        if attacker:IsPlayer() then
            attackerTeam = attacker:Team()
        elseif attacker.TeamIdAssign ~= nil then
            attackerTeam = attacker.TeamIdAssign
        elseif attacker.GetTeamId then
            attackerTeam = attacker:GetTeamId()
        end

        if attackerTeam ~= nil and attackerTeam == target.TeamIdAssign then
            dmg:SetDamage(0)
            dmg:SetDamageForce(Vector(0, 0, 0))
            return true
        end

        local isHostile = false
        if attacker:IsPlayer() then
            local at = attacker:Team()
            isHostile = (at == 2 or at == 3)
                    and at ~= target.TeamIdAssign
                    and attacker:Alive()
        elseif attacker:IsNPC() or (attacker.IsNextBot and attacker:IsNextBot()) then
            local at = target:GetEntityTeam(attacker)
            if (not at or at == 0) and attacker.CreepClass then
                isHostile = true
            else
                isHostile = at and at ~= 0 and at ~= target.TeamIdAssign
            end
        end

        if isHostile and target.SetForcedAggro then
            target:SetForcedAggro(attacker)
        end
    end

    if target.IsSiegeUnit then
        local isAttackerSiege = IsValid(attacker) and attacker.IsSiegeUnit == true
        if isAttackerSiege then
            dmgAmount = dmgAmount * 2.0
        else
            dmgAmount = dmgAmount * 0.5
        end
        if dmgAmount < 1 then dmgAmount = 1 end
    end

    -- Отправляем уже итоговый урон после множителя осадного юнита.
    if IsValid(attacker) and attacker:IsPlayer() then
        local dmgInt = math.min(math.floor(dmgAmount + 0.5), 65535)
        if dmgInt > 0 then
            net.Start("BookDota_DamageHit")
                net.WriteEntity(target)
                net.WriteEntity(attacker)
                net.WriteUInt(dmgInt, 16)
                net.WriteBool(false)
            net.Send(attacker)
        end
    end

    local newHP = target:Health() - dmgAmount

    if dmg:IsBulletDamage() then
        target:EmitSound("physics/body/body_medium_impact_hard1.wav", 75, 100)
    end

    dmg:SetDamage(0)
    dmg:SetDamageForce(Vector(0, 0, 0))

    if newHP <= 0 then
        target:SetHealth(1)
        target:SyncHealth()
        target:Die(dmg)
    else
        target:SetHealth(newHP)
        target:SyncHealth()
    end

    return true
end)
end

-- =========================================================
-- Смерть
-- =========================================================
function ENT:Die(dmg)
    if self._dying then return end
    self._dying = true

    local attacker = dmg and dmg:GetAttacker() or nil

    -- Notify addons about the final creep kill before this entity is removed.
    -- DotA creeps zero out engine damage in BookDota_CreepDamage and die via
    -- this custom method, so ordinary EntityTakeDamage kill checks miss them.
    hook.Run("LOTB_BingeCreepKilled", attacker, self, dmg)
    if IsValid(attacker) and attacker:IsPlayer() then
        if BOOK_DOTA and BOOK_DOTA.TryPickaxeCreepReward then
            BOOK_DOTA.TryPickaxeCreepReward(attacker, self)
        end

        local wep = attacker:GetActiveWeapon()
        if IsValid(wep) and wep:GetClass() == "weapon_book_frostmourne"
           and wep.GainSoul then
            local CREEP_SOUL_CHANCE = 0.25
            if math.Rand(0, 1) < CREEP_SOUL_CHANCE then
                wep:GainSoul(attacker)
            end
        end

        local data = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.players
            and BOOK_DOTA.State.players[attacker:SteamID64()]
        if data then
            data.round_creep_kills = (data.round_creep_kills or 0) + 1
            local bounty = self.Bounty or 0
            BOOK_DOTA:AddPlayerGold(attacker, bounty)

            if BOOK_DOTA.NotifyGoldGain then
                BOOK_DOTA:NotifyGoldGain(attacker, bounty)
            end

            attacker:EmitSound("dota/ui_coins.ogg", 75, 100)
            attacker:EmitSound("dota/ui_last_hit.ogg", 76, 101)
        end
    end

    if BOOK_DOTA.Levels and BOOK_DOTA.Levels.OnCreepKilled then
        BOOK_DOTA.Levels.OnCreepKilled(self, attacker)
    end

    local pos = self:WorldSpaceCenter()
    if EQUIPMENT and EQUIPMENT.TryCreepDrop then
        EQUIPMENT.TryCreepDrop(self, attacker)
    end

    -- Нейтральные обычные крипы имеют 10% шанс уронить Common самоцвет.
    -- Самоцвет выпадает физическим предметом на землю.
    local neutralCreepClasses = {
        book_dota_creep_melee = true,
        book_dota_creep_ranged = true,
    }
    if SERVER and self.TeamIdAssign == 0
        and neutralCreepClasses[self.CreepClass]
        and LOTB_GEMS and LOTB_GEMS.Colors
        and math.random(1, 100) <= 10 then

        local gemColors = { "red", "blue", "green", "yellow" }
        local pickup = ents.Create("book_dota_gem_pickup")
        if IsValid(pickup) then
            pickup:SetPos(pos + VectorRand() * 24 + Vector(0, 0, 18))
            pickup:SetAngles(Angle(0, math.random(0, 359), 0))
            pickup.GemColor = gemColors[math.random(#gemColors)]
            pickup.GemRarity = "common"
            pickup:Spawn()
            pickup:Activate()
        end
    end

    -- В режиме Defence боссы и мини-боссы дополнительно роняют самоцветы.
    -- Мини-босс: 1-2 самоцвета (Uncommon/Rare).
    -- Босс: 3-5 самоцветов (Rare/Epic/Legendary).
    if SERVER and BOOK_DOTA and BOOK_DOTA.GAME_MODE == 4
        and (self.CreepClass == "book_dota_creep_miniboss"
            or self.CreepClass == "book_dota_creep_boss")
        and LOTB_GEMS and LOTB_GEMS.Colors then

        local isBoss = self.CreepClass == "book_dota_creep_boss"
        local gemColors = { "red", "blue", "green", "yellow" }
        local rarityPool = isBoss and {
            { rarity = "rare", weight = 60 },
            { rarity = "epic", weight = 30 },
            { rarity = "legendary", weight = 10 },
        } or {
            { rarity = "uncommon", weight = 75 },
            { rarity = "rare", weight = 25 },
        }

        local totalWeight = 0
        for _, entry in ipairs(rarityPool) do
            totalWeight = totalWeight + entry.weight
        end

        local dropCount = isBoss and math.random(3, 5) or math.random(1, 2)
        for i = 1, dropCount do
            local roll = math.random(1, totalWeight)
            local rarity = rarityPool[1].rarity

            for _, entry in ipairs(rarityPool) do
                roll = roll - entry.weight
                if roll <= 0 then
                    rarity = entry.rarity
                    break
                end
            end

            local pickup = ents.Create("book_dota_gem_pickup")
            if IsValid(pickup) then
                pickup:SetPos(pos + VectorRand() * 32 + Vector(0, 0, 18))
                pickup:SetAngles(Angle(0, math.random(0, 359), 0))
                pickup.GemColor = gemColors[math.random(#gemColors)]
                pickup.GemRarity = rarity
                pickup:Spawn()
                pickup:Activate()
            end
        end
    end

    net.Start("BookDota_CreepDeathFX")
        net.WriteVector(pos)
    net.Broadcast()

    self:EmitSound("physics/body/body_medium_impact_hard" .. math.random(1, 3) .. ".wav", 75, 90)
    self:EmitSound("npc/zombie/zombie_die" .. math.random(1, 3) .. ".wav", 70, 100)

    if self.Health and self:Health() <= 0 then
        self:SetHealth(1)
    end

    self:SetNoDraw(true)
    self:SetNotSolid(true)
    self:SetMoveType(MOVETYPE_NONE)

    self:Remove()

    -- OnRemove already performs one nearby-ragdoll cleanup.
    -- Repeating the same spatial search ten more times per death was redundant.
end

-- =========================================================
-- Игнор-список
-- =========================================================
local IGNORE_CLASSES = {
    ["book_dota_rock"]       = true,
    ["book_dota_tree"]       = true,
    ["thaum_avanpost"]       = true,
    ["thaum_forge"]          = true,
    ["thaum_sanctum"]        = true,
    ["thaum_altar"]          = true,
    ["thaum_portal"]         = true,
    ["thaum_observer"]       = true,
    ["thaum_ward"]           = true,
    ["ent_book_dota_rune"]   = true,
    ["ent_equipment_item"]   = true,
    ["prop_ragdoll"]         = true,
}

local function IsIgnoredClass(ent)
    if not IsValid(ent) then return true end
    local cls = ent:GetClass()
    return IGNORE_CLASSES[cls] == true
end

-- =========================================================
-- Поиск врага
-- =========================================================
function ENT:FindEnemy()
    local origin = self:GetPos()
    local best, bestDist, bestPriority

    local function GetPriority(ent)
        local cls = ent:GetClass()
        if cls == "thaum_tower" or cls == "thaum_fountain" then
            return 3
        end
        if ent:IsPlayer() then return 2 end
        return 1
    end

    for _, ent in ipairs(ents.FindInSphere(origin, self.DetectRange)) do
        if not IsValid(ent) then continue end
        if ent == self then continue end
        if ent:IsWorld() then continue end
        if IsIgnoredClass(ent) then continue end

        if ent:IsPlayer() then
            local t = ent:Team()
            if t ~= 2 and t ~= 3 then continue end
            if t == self.TeamIdAssign then continue end
            if not ent:Alive() then continue end

        elseif ent:IsNextBot() or ent:IsNPC() then
            local entTeam = self:GetEntityTeam(ent)
            if not entTeam or entTeam == 0 then continue end
            if entTeam == self.TeamIdAssign then continue end
            if ent.Health and ent:Health() <= 0 then continue end

        else
            if ent.GetTeamId then
                local et = ent:GetTeamId()
                if not et or et == 0 or et == self.TeamIdAssign then continue end
            else
                continue
            end
        end

        local dist = origin:DistToSqr(ent:GetPos())
        local prio = GetPriority(ent)

        if not best
            or prio > bestPriority
            or (prio == bestPriority and dist < bestDist)
        then
            best         = ent
            bestDist     = dist
            bestPriority = prio
        end
    end

    return best
end

-- =========================================================
-- Leash / forced aggro
-- =========================================================
function ENT:ShouldReturnHome()
    if not self.HomePos then return false end

    local outside = self:GetPos():DistToSqr(self.HomePos)
        > (self.ReturnRange * self.ReturnRange)

    if outside then
        self._leashOutsideSince = self._leashOutsideSince or CurTime()
        return (CurTime() - self._leashOutsideSince) >= (self.LeashDelay or 5)
    end

    self._leashOutsideSince = nil
    return false
end

function ENT:SetForcedAggro(enemy)
    if not IsValid(enemy) then return end
    if not self:IsActuallyEnemy(enemy) then return end
    self._forcedEnemy      = enemy
    self._forcedEnemyUntil = CurTime() + (self.AggroDuration or 15)
end

function ENT:GetEnemy()
    if IsValid(self._forcedEnemy) then
        if self:IsEnemyAlive(self._forcedEnemy)
           and CurTime() < (self._forcedEnemyUntil or 0)
           and self:IsActuallyEnemy(self._forcedEnemy) then
            return self._forcedEnemy
        end
        if self._cachedEnemy == self._forcedEnemy then
            self._cachedEnemy = nil
        end
        self._forcedEnemy = nil
    end

    local now = CurTime()
    if now < self._nextEnemyCheck then
        if self._cachedEnemy and not self:IsActuallyEnemy(self._cachedEnemy) then
            self._cachedEnemy    = nil
            self._nextEnemyCheck = 0
        else
            return self._cachedEnemy
        end
    end
    self._nextEnemyCheck = now + 0.4
    self._cachedEnemy = self:FindEnemy()
    return self._cachedEnemy
end

function ENT:IsEnemyAlive(enemy)
    if not IsValid(enemy) then return false end
    if enemy:IsPlayer() then
        return enemy:Alive()
    end
    return not (enemy.Health and enemy:Health() <= 0)
end

function ENT:IsActuallyEnemy(ent)
    if not IsValid(ent) then return false end
    if ent == self then return false end
    if ent:IsWorld() then return false end

    if ent:IsPlayer() then
        local t = ent:Team()
        if t ~= 2 and t ~= 3 then return false end
        return t ~= self.TeamIdAssign
    end

    local entTeam = self:GetEntityTeam(ent)

    if (not entTeam or entTeam == 0) and ent.CreepClass then
        return true
    end

    if not entTeam or entTeam == 0 then return false end
    return entTeam ~= self.TeamIdAssign
end

function ENT:GetEntityTeam(ent)
    if not IsValid(ent) then return nil end

    if ent:IsPlayer() then
        local t = ent:Team()
        if t == 2 or t == 3 then return t end
        return nil
    end

    if ent.TeamIdAssign ~= nil and ent.TeamIdAssign ~= 0 then
        return ent.TeamIdAssign
    end

    if ent.GetTeamId then
        local t = ent:GetTeamId()
        if t and t ~= 0 then return t end
    end

    if IsValid(ent.OwnerPlayer) then
        return self:GetEntityTeam(ent.OwnerPlayer)
    end

    return nil
end

-- =========================================================
-- Атака
-- =========================================================
function ENT:DoAttack(ent)
    if CurTime() < self.NextAttack then return end
    if not IsValid(ent) then return end
    if not self:IsActuallyEnemy(ent) then return end
    self.NextAttack = CurTime() + self.AttackInterval

    if self.loco then
        self.loco:FaceTowards(ent:GetPos())
    end

    self:RestartGesture(self.AttackActivity)

    timer.Simple(0.2, function()
        if not IsValid(self) or not IsValid(ent) then return end
        if ent._dying then return end
        if not self:IsActuallyEnemy(ent) then return end
        if self:GetPos():Distance(ent:GetPos()) > (self.AttackRange + 40) then return end

        if self.ProjectileClass then
            self:FireProjectile(ent)
        else
            local _, dmgMult = self:GetCreepScalingMult()
            local dmgValue = math.floor(self.Damage * dmgMult)

            if ent.IsBuilding then
                dmgValue = math.floor(dmgValue * (self.BuildingDamageMult or 1.0))
            else
                dmgValue = math.floor(dmgValue * (self.CreatureDamageMult or 1.0))
            end
            if dmgValue < 1 then dmgValue = 1 end

            local dmg = DamageInfo()
            dmg:SetDamage(dmgValue)
            dmg:SetAttacker(self)
            dmg:SetInflictor(self)
            dmg:SetDamageType(DMG_SLASH)
            BOOK_DOTA.SetDamageType(dmg, BOOK_DOTA.DAMAGE_TYPES.PHYSICAL)
            dmg:SetDamagePosition(ent:WorldSpaceCenter())
            ent:TakeDamageInfo(dmg)

            local sounds = BOOK_DOTA.CREEP_HIT_SOUNDS and BOOK_DOTA.CREEP_HIT_SOUNDS.melee
            if sounds and #sounds > 0 then
                self:EmitSound(sounds[math.random(#sounds)], 75, math.random(95, 105))
            end
        end
    end)
end

-- =========================================================
-- Запуск снаряда
-- =========================================================
function ENT:FireProjectile(ent)
    if not self.ProjectileClass then return end

    local proj = ents.Create(self.ProjectileClass)
    if not IsValid(proj) then return end

    local spawnPos = self:WorldSpaceCenter() + Vector(0, 0, 10) + self:GetForward() * 15

    proj:SetPos(spawnPos)
    proj:SetAngles((ent:WorldSpaceCenter() - spawnPos):Angle())
    proj:SetOwner(self)
    proj.Target = ent

    local _, dmgMult = self:GetCreepScalingMult()
    local dmgValue = math.floor(self.Damage * dmgMult)

    if ent.IsBuilding then
        dmgValue = math.floor(dmgValue * (self.BuildingDamageMult or 1.0))
    else
        dmgValue = math.floor(dmgValue * (self.CreatureDamageMult or 1.0))
    end
    if dmgValue < 1 then dmgValue = 1 end

    proj.Damage = dmgValue

    local projSounds = BOOK_DOTA.CREEP_HIT_SOUNDS and BOOK_DOTA.CREEP_HIT_SOUNDS.projectile
    if projSounds and #projSounds > 0 then
        proj.HitSound = projSounds[math.random(#projSounds)]
    elseif self.ProjectileHitSound then
        proj.HitSound = self.ProjectileHitSound
    end

    proj:SetTeamId(self.TeamIdAssign or 0)
    proj:Spawn()
    proj:Activate()
end

-- =========================================================
-- Lane-поведение: РУЧНОЕ ДВИЖЕНИЕ
-- =========================================================
function ENT:LaneBehaviour()
    if not IsValid(self) then return end

    local list = self:GetWaypoints()
    if not list or #list == 0 then
        self:UpdateActivity(ACT_HL2MP_IDLE, 0)
        coroutine.wait(1)
        return
    end

    local wp = self:GetCurrentWaypoint()

    if not self._laneStarted then
        self._laneStarted = true
        self:UpdateActivity(ACT_HL2MP_IDLE, 0)
        coroutine.wait(1.5)
        wp = self:GetCurrentWaypoint()
    end

    if not IsValid(wp) then
        self:UpdateActivity(ACT_HL2MP_IDLE, 0)

        local enemy = self:GetEnemy()
        if IsValid(enemy) and self:IsEnemyAlive(enemy) then
            local dist = self:GetPos():Distance(enemy:GetPos())
            if dist <= self.AttackRange then
                self:DoAttack(enemy)
                if self.loco then
                    self.loco:FaceTowards(enemy:GetPos())
                end
            end
        end

        coroutine.wait(0.3)
        return
    end

    local wpPos = wp:GetPos()
    local stuckTimer = 0
    local lastStuckCheck = CurTime()

    while IsValid(self) and IsValid(wp) do
        local enemy = self:GetEnemy()

        if IsValid(enemy) and self:IsEnemyAlive(enemy) then
            local myPos    = self:GetPos()
            local enemyPos = enemy:GetPos()
            local dist     = myPos:Distance(enemyPos)

            if dist <= self.AttackRange then
                self:DoAttack(enemy)
                if self.loco then
                    self.loco:FaceTowards(enemyPos)
                end
                self:UpdateActivity(ACT_HL2MP_RUN_FAST, 0)
            else
                local dir = enemyPos - myPos
                dir.z = 0
                if self:ManualMove(dir, self.RunSpeed) then
                    if self.loco then
                        self.loco:FaceTowards(enemyPos)
                    end
                    self:UpdateActivity(ACT_HL2MP_RUN_FAST, self.RunSpeed)
                else
                    self:UpdateActivity(ACT_HL2MP_RUN_FAST, 0)
                end
            end

            stuckTimer = 0
            lastStuckCheck = CurTime()
            coroutine.wait(0.03)

        else
            local myPos = self:GetPos()
            local distToWp = myPos:Distance(wpPos)

            if distToWp < 48 then
                self:AdvanceWaypoint()
                wp = self:GetCurrentWaypoint()
                if not IsValid(wp) then
                    self:UpdateActivity(ACT_HL2MP_IDLE, 0)
                    break
                end
                wpPos = wp:GetPos()
                stuckTimer = 0
                lastStuckCheck = CurTime()
                coroutine.wait(0.03)
            else
                local dir = wpPos - myPos
                dir.z = 0

                if self:ManualMove(dir, self.RunSpeed) then
                    if self.loco then
                        self.loco:FaceTowards(wpPos)
                    end
                    self:UpdateActivity(ACT_HL2MP_RUN_FAST, self.RunSpeed)
                    stuckTimer = 0
                    lastStuckCheck = CurTime()
                else
                    local stuckNow = CurTime()
                    stuckTimer = stuckTimer + math.max(0, stuckNow - lastStuckCheck)
                    lastStuckCheck = stuckNow
                    self:UpdateActivity(ACT_HL2MP_RUN_FAST, 0)

                    if stuckTimer > 3 then
                        self:NodeLog("manual move stuck >3s, force advance wp[%d]", self._wpIndex or -1)
                        self:AdvanceWaypoint()
                        wp = self:GetCurrentWaypoint()
                        if not IsValid(wp) then
                            self:UpdateActivity(ACT_HL2MP_IDLE, 0)
                            break
                        end
                        wpPos = wp:GetPos()
                        stuckTimer = 0
                    end
                end

                coroutine.wait(0.03)
            end
        end
    end

    coroutine.yield()
end

-- =========================================================
-- Поведение (не-Lane): РУЧНОЕ ДВИЖЕНИЕ
-- =========================================================
function ENT:RunBehaviour()
    while true do
        if not IsValid(self) then return end

        if self.LaneMode then
            self:LaneBehaviour()
        else
            if self:ShouldReturnHome() then
                self.ReturningHome = true
            end

            -- Возврат домой
            if self.ReturningHome then
                self:UpdateActivity(ACT_HL2MP_WALK, self.WalkSpeed)

                local startTime = CurTime()

                while self.ReturningHome and IsValid(self) do
                    if self:GetPos():DistToSqr(self.HomePos) < 64 * 64 then
                        self.ReturningHome = false
                        break
                    end

                    local dir = self.HomePos - self:GetPos()
                    dir.z = 0
                    if self:ManualMove(dir, self.WalkSpeed) then
                        if self.loco then
                            self.loco:FaceTowards(self.HomePos)
                        end
                    end

                    if CurTime() - startTime > 10 then
                        self:SetPos(self.HomePos + Vector(0, 0, 10))
                        self.ReturningHome = false
                        break
                    end

                    coroutine.wait(0.03)
                end

                self._cachedEnemy       = nil
                self._nextEnemyCheck    = 0
                self._forcedEnemy       = nil
                self._leashOutsideSince = nil

                if IsValid(self) then
                    self:UpdateActivity(ACT_HL2MP_IDLE, 0)
                end

                coroutine.wait(0.5)
            end

            -- Бой
            if not self.ReturningHome then
                local enemy = self:GetEnemy()

                if IsValid(enemy) and not IsValid(self._forcedEnemy) then
                    local enemyDistToHome = enemy:GetPos():DistToSqr(self.HomePos)
                    if enemyDistToHome > (self.ReturnRange * self.ReturnRange) * 1.5 then
                        enemy = nil
                    end
                end

                if IsValid(enemy) then
                    self:UpdateActivity(ACT_HL2MP_RUN_FAST, self.RunSpeed)

                    while IsValid(self) and self:IsEnemyAlive(enemy) do
                        local myPos = self:GetPos()
                        local enemyPos = enemy:GetPos()
                        local dist = myPos:Distance(enemyPos)

                        if self:ShouldReturnHome() then
                            self.ReturningHome = true
                            self._cachedEnemy     = nil
                            self._forcedEnemy     = nil
                            self._nextEnemyCheck  = 0
                            break
                        end

                        if dist <= self.AttackRange then
                            self:DoAttack(enemy)
                            if self.loco then
                                self.loco:FaceTowards(enemyPos)
                            end
                            self:UpdateActivity(ACT_HL2MP_RUN_FAST, 0)
                        else
                            local dir = enemyPos - myPos
                            dir.z = 0
                            if self:ManualMove(dir, self.RunSpeed) then
                                if self.loco then
                                    self.loco:FaceTowards(enemyPos)
                                end
                                self:UpdateActivity(ACT_HL2MP_RUN_FAST, self.RunSpeed)
                            else
                                self:UpdateActivity(ACT_HL2MP_RUN_FAST, 0)
                            end
                        end

                        coroutine.wait(0.03)
                    end

                    self._cachedEnemy = nil
                    self._nextEnemyCheck = 0
                else
                    self:UpdateActivity(ACT_HL2MP_IDLE, 0)
                    coroutine.wait(0.5)
                end
            end
        end

        coroutine.yield()
    end
end

-- =========================================================
-- UpdateActivity + SnapToGround
-- =========================================================
function ENT:UpdateActivity(act, speed)
    if self.CurrentActivity ~= act then
        self.CurrentActivity = act
        self:StartActivity(act)
    end

    if self.loco then
        self.loco:SetDesiredSpeed(speed or 0)
    end

    -- Если стоим — обнуляем velocity (для idle-анимации)
    if (speed or 0) <= 0 then
        self._movingSpeed = 0
        self._movingDir   = nil
        self._lastManualMoveTime = nil
        self:SetVelocity(Vector(0, 0, 0))
    end

    -- Страховка от проваливания
    self:SnapToGround()
end

-- =========================================================
-- Запрет трупов/декалей
-- =========================================================
function ENT:CreateCorpse()           return nil  end
function ENT:BecomeRagdoll()          return nil  end
function ENT:BecomeRagdollOnClient()  return true end
function ENT:AllowDecals()            return false end
function ENT:CreateClientRagdoll()    return nil  end

function ENT:OnRemove()
    local pos   = self:GetPos()
    local model = self:GetModel()
    if not pos or not model then return end

    timer.Simple(0, function()
        for _, rag in ipairs(ents.FindInSphere(pos, 120)) do
            if IsValid(rag) and rag:GetClass() == "prop_ragdoll"
                and rag:GetModel() == model then
                rag:Remove()
            end
        end
    end)
end

-- =========================================================
-- CLIENT: партикли смерти
-- =========================================================
if CLIENT then
    local deathBursts = {}

    net.Receive("BookDota_CreepDeathFX", function()
        local pos = net.ReadVector()
        if not isvector(pos) then return end

        local emitter = ParticleEmitter(pos)
        if not emitter then return end

        local now = CurTime()
        table.insert(deathBursts, {
            pos      = pos,
            endTime  = now + 0.8,
            nextEmit = now,
            emitter  = emitter,
        })
    end)

    hook.Add("Think", "BookDota_CreepDeathFXThink", function()
        local now = CurTime()

        for i = #deathBursts, 1, -1 do
            local burst = deathBursts[i]

            -- Emit particles at 20 Hz instead of every client frame.
            if now < burst.endTime and now >= (burst.nextEmit or 0) then
                burst.nextEmit = now + 0.05

                for _ = 1, 2 do
                    local dir = VectorRand()
                    dir.z = math.abs(dir.z) + 0.3
                    dir:Normalize()

                    local speed  = math.Rand(80, 250)
                    local offset = dir * math.Rand(0, 20)

                    local p = burst.emitter:Add(
                        "particle/particle_smokegrenade",
                        burst.pos + offset
                    )
                    if not p then continue end

                    p:SetLifeTime(0)
                    p:SetDieTime(math.Rand(0.6, 1.2))
                    p:SetStartAlpha(math.Rand(180, 255))
                    p:SetEndAlpha(0)
                    p:SetStartSize(math.Rand(8, 18))
                    p:SetEndSize(math.Rand(20, 40))
                    p:SetVelocity(dir * speed + Vector(0, 0, 60))
                    p:SetAirResistance(80)
                    p:SetGravity(Vector(0, 0, -300))
                    p:SetColor(180, 20, 20)
                    p:SetLighting(false)
                    p:SetRoll(math.Rand(0, 360))
                    p:SetRollDelta(math.Rand(-0.3, 0.3))
                end
            end

            if CurTime() > burst.endTime + 2 then
                if burst.emitter then burst.emitter:Finish() end
                table.remove(deathBursts, i)
            end
        end
    end)
end

-- =========================================================
-- SERVER: fallback + separation
-- =========================================================
if SERVER then
    local CREEP_CLASSES = {
        "book_dota_creep_melee",
        "book_dota_creep_ranged",
        "book_dota_creep_roshan",
        "book_dota_creep_lane_melee",
        "book_dota_creep_lane_ranged",
        "book_dota_creep_miniboss",
        "book_dota_creep_boss",
        "book_dota_creep_lane_catapult",
    }

    -- A full class scan every server frame is unnecessary for death recovery.
    -- Check at 10 Hz; normal damage handling still kills creeps immediately.
    timer.Create("BookDota_CreepDeathFallback", 0.1, 0, function()
        for _, class in ipairs(CREEP_CLASSES) do
            for _, ent in ipairs(ents.FindByClass(class)) do
                if IsValid(ent) and not ent._dying and ent.Health and ent:Health() <= 0 then
                    ent:Die(nil)
                end
            end
        end
    end)

    timer.Create("BookDota_CreepSeparation", 0.3, 0, function()
        for _, class in ipairs(CREEP_CLASSES) do
            for _, ent in ipairs(ents.FindByClass(class)) do
                if IsValid(ent) and not ent._dying then
                    if ent.SeparateFromNearbyCreeps then
                        ent:SeparateFromNearbyCreeps()
                    end
                    if ent.CheckPlayerBlock then
                        ent:CheckPlayerBlock()
                    end
                end
            end
        end
    end)

    -- Run separately from the frequent separation pass to keep the watchdog cheap.
    timer.Create("BookDota_CreepAntiBug", 2, 0, function()
        for _, class in ipairs(CREEP_CLASSES) do
            for _, ent in ipairs(ents.FindByClass(class)) do
                if IsValid(ent) and not ent._dying and ent.CheckAntiBug then
                    ent:CheckAntiBug()
                end
            end
        end
    end)
end

-- =========================================================
-- BONUS PROJECTILE
-- =========================================================
function ENT:FindBonusProjectileTarget(range)
    if not IsValid(self) then return nil end

    local origin = self:GetPos()
    local r2 = range * range

    local function IsEnemyTeam(team)
        return team ~= nil and team ~= 0 and team ~= self.TeamIdAssign
    end

    local function GetEntTeam(ent)
        if not IsValid(ent) then return nil end
        if ent:IsPlayer() then return ent:Team() end
        if ent.TeamIdAssign ~= nil and ent.TeamIdAssign ~= 0 then
            return ent.TeamIdAssign
        end
        if ent.GetTeamId then return ent:GetTeamId() end
        return nil
    end

    local bestPlayer, bestPlayerDist
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then continue end
        local d = origin:DistToSqr(ply:GetPos())
        if d > r2 then continue end
        if not IsEnemyTeam(ply:Team()) then continue end
        if not bestPlayerDist or d < bestPlayerDist then
            bestPlayer = ply
            bestPlayerDist = d
        end
    end
    if IsValid(bestPlayer) then return bestPlayer end

    local BUILDING_CLASSES = {
        ["thaum_tower"]    = true,
        ["thaum_fountain"] = true,
        ["thaum_avanpost"] = true,
        ["thaum_forge"]    = true,
        ["thaum_sanctum"]  = true,
        ["thaum_altar"]    = true,
        ["thaum_portal"]   = true,
        ["thaum_observer"] = true,
    }

    local bestBuilding, bestBuildingDist
    for _, ent in ipairs(ents.FindInSphere(origin, range)) do
        if not IsValid(ent) then continue end
        if not BUILDING_CLASSES[ent:GetClass()] then continue end
        if ent.Health and ent:Health() <= 0 then continue end
        local entTeam = GetEntTeam(ent)
        if not IsEnemyTeam(entTeam) then continue end
        local d = origin:DistToSqr(ent:GetPos())
        if not bestBuildingDist or d < bestBuildingDist then
            bestBuilding = ent
            bestBuildingDist = d
        end
    end
    if IsValid(bestBuilding) then return bestBuilding end

    local bestCreep, bestCreepDist
    for _, ent in ipairs(ents.FindInSphere(origin, range)) do
        if not IsValid(ent) then continue end
        if not ent.CreepClass then continue end
        if ent == self then continue end
        if ent.Health and ent:Health() <= 0 then continue end
        local entTeam = GetEntTeam(ent)
        if not IsEnemyTeam(entTeam) then continue end
        local d = origin:DistToSqr(ent:GetPos())
        if not bestCreepDist or d < bestCreepDist then
            bestCreep = ent
            bestCreepDist = d
        end
    end
    return bestCreep
end

if SERVER then
function ENT:FireBonusProjectile(target, damage, projClass)
    if not IsValid(self) or not IsValid(target) then return end
    projClass = projClass or "proj_creep_bolt"

    if not scripted_ents.GetStored(projClass) then
        if not self._warnedMissingProj then
            self._warnedMissingProj = true
            print(("[BookDota] FireBonusProjectile: class '%s' not registered")
                :format(tostring(projClass)))
        end
        return
    end

    local proj = _G.ents.Create(projClass)
    if not IsValid(proj) then return end

    local spawnPos = self:WorldSpaceCenter() + Vector(0, 0, 20)
    spawnPos = spawnPos + Vector(math.Rand(-30, 30), math.Rand(-30, 30), 0)

    proj:SetPos(spawnPos)
    proj:SetAngles((target:WorldSpaceCenter() - spawnPos):Angle())
    proj:SetOwner(self)
    proj.Target = target
    proj.Damage = damage or 15

    if self.ProjectileHitSound then
        proj.HitSound = self.ProjectileHitSound
    else
        local projSounds = BOOK_DOTA.CREEP_HIT_SOUNDS and BOOK_DOTA.CREEP_HIT_SOUNDS.projectile
        if projSounds and #projSounds > 0 then
            proj.HitSound = projSounds[math.random(#projSounds)]
        end
    end

    proj:Spawn()
    proj:Activate()
    proj:SetTeamId(self.TeamIdAssign or 0)
end
end