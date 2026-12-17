BOOK_DOTA = BOOK_DOTA or {}

if not SERVER then return end

-- =========================================================
-- DEFENSE MODE: PvE против волн крипов Dire
-- =========================================================

local S = nil -- ленивая инициализация ниже (BOOK_DOTA.State создаётся в sv_main)

local function GetState()
    S = BOOK_DOTA.State
    return S
end

local function IsDefense()
    return BOOK_DOTA.GAME_MODE == 4
end

-- =========================================================
-- Состояние волн
-- =========================================================
local waveNumber   = 0
local nextWaveAt   = 0

function BOOK_DOTA:DefenseResetWaves()
    waveNumber = 0
    nextWaveAt = 0
end

function BOOK_DOTA:DefenseGetWaveNumber()
    return waveNumber
end

function BOOK_DOTA:DefenseGetNextWaveIn()
    if nextWaveAt <= 0 then return 0 end
    return math.max(0, nextWaveAt - CurTime())
end

-- =========================================================
-- Спавн одной волны
-- =========================================================
-- Собрать ноды Dire с lane-крипами (используется и волнами, и боссами)
-- =========================================================
local function GetDefenseNodes()
    local CREEPS = BOOK_DOTA.CREEPS or {}
    local nodes = {}
    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if not IsValid(node) then continue end
        local teamId = (node.GetTeamId and node:GetTeamId()) or 0
        if teamId ~= 2 then continue end

        local cls = node:GetSpawnClass() or ""
        if not CREEPS[cls] then continue end
        if not string.find(cls, "lane") then continue end

        nodes[#nodes + 1] = node
    end
    return nodes
end

-- =========================================================
-- Спавн одиночного босса/минибосса в случайной ноде
-- =========================================================
local function SpawnBoss(classname, waveIdx, label)
    local CREEPS = BOOK_DOTA.CREEPS or {}
    if not CREEPS[classname] then
        print("[Defense] Unknown boss class: " .. tostring(classname))
        return
    end

    local nodes = GetDefenseNodes()
    if #nodes == 0 then
        print("[Defense] No Dire lane creep nodes found for " .. label)
        return
    end

    -- Случайная нода
    local node = nodes[math.random(#nodes)]
    local nodePos  = node:GetPos()
    local nodeTeam = node:GetTeamId() or 0
-- Как в sv_main.lua: сначала NWString BookDota_Lane, потом GetSpawnLane
local laneId = (node.GetNWString and node:GetNWString("BookDota_Lane", "")) or ""
if laneId == "" and node.GetSpawnLane then
    local raw = node:GetSpawnLane() or ""
    if raw ~= "" then
        laneId = raw:match("^([^:]+)") or raw
    end
end
local laneName = laneId

    local spawnRadius = node:GetSpawnRadius() or 60

    local ent = ents.Create(classname)
    if not IsValid(ent) then
        print("[Defense] Failed to create " .. classname)
        return
    end

    local ang = math.Rand(0, math.pi * 2)
    local r   = math.Rand(0, spawnRadius)
    local pos = nodePos + Vector(math.cos(ang) * r, math.sin(ang) * r, 48)

    ent:SetPos(pos)
    ent:SetAngles(Angle(0, math.Rand(0, 360), 0))

    if laneName ~= "" then
        ent.LaneId = laneName
    end

    ent.HomeNodeIndex = node:EntIndex()
    ent.TeamIdAssign  = nodeTeam

    ent:Spawn()
    ent:Activate()

    if ent.SetTeamId then ent:SetTeamId(nodeTeam) end
    if ent.SetHomeNode then ent:SetHomeNode(node:EntIndex()) end

    node._spawnedEnts = node._spawnedEnts or {}
    node._spawnedEnts[#node._spawnedEnts + 1] = ent

    print(string.format("[Defense] Wave %d: spawned %s at node %d (lane=%s)",
        waveIdx, classname, node:EntIndex(), laneName ~= "" and laneName or "?"))

    -- Объявляем всем защитникам
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:Team() == BOOK_DOTA.CONFIG.TEAM_DEFENDER then
            ply:ChatPrint(string.format("[Defense] Wave %d: %s incoming!", waveIdx, label))
            ply:EmitSound("dota/ui_siren.ogg", 90, 100)
        end
    end
end

-- =========================================================
-- Спавн одной волны
-- =========================================================
local function SpawnWave(waveIdx)
    local cfg = BOOK_DOTA.DEFENSE or {}

    local nodes = GetDefenseNodes()
    if #nodes == 0 then
        print("[Defense] No Dire lane creep nodes found for wave " .. waveIdx)
        return
    end
    
    -- =========================================================
    -- ВЫДАЧА АЧИВОК ЗА DEFENSE
    -- =========================================================
    if BOOK_DOTA.UnlockAchievement then
        local achToGive = nil
        if waveIdx >= 101 then achToGive = "defense_100"
        elseif waveIdx >= 51 then achToGive = "defense_50"
        elseif waveIdx >= 26 then achToGive = "defense_25"
		elseif waveIdx >= 11 then achToGive = "defense_10"
		end

        if achToGive then
            for _, ply in ipairs(player.GetAll()) do
                if IsValid(ply) and ply:Team() == BOOK_DOTA.CONFIG.TEAM_DEFENDER then
                    BOOK_DOTA:UnlockAchievement(ply, achToGive)
                end
            end
        end
    end

    hook.Run("BookDota_DefenseWaveSpawned", waveNumber)
    -- Для каждой ноды спавним столько крипов, сколько задано
    -- в её Defense-конфиге (WAVE_BASE_COUNT + бонус от номера волны).
    for _, node in ipairs(nodes) do
        local cls      = node:GetSpawnClass()
        local cfgMode  = BOOK_DOTA.GetCreepCfg(cls, true)
        local baseCfg  = BOOK_DOTA.CREEPS[cls]
        if not cfgMode or not baseCfg then continue end

local baseCount   = cfgMode.WAVE_BASE_COUNT   or 4
local growthEvery = cfgMode.WAVE_GROWTH_EVERY or 3
local maxCount    = cfgMode.WAVE_MAX_COUNT    or 16

        local bonus        = math.floor(math.max(0, waveIdx - 1) / growthEvery)
        local countPerNode = math.min(baseCount + bonus, maxCount)

        local spawnRadius = node:GetSpawnRadius() or 60
        local nodePos     = node:GetPos()
        local nodeTeam    = node:GetTeamId() or 0
local laneId = (node.GetNWString and node:GetNWString("BookDota_Lane", "")) or ""
if laneId == "" and node.GetSpawnLane then
    local raw = node:GetSpawnLane() or ""
    if raw ~= "" then
        laneId = raw:match("^([^:]+)") or raw
    end
end
local laneName = laneId

        for i = 1, countPerNode do
            local ent = ents.Create(cls)
            if not IsValid(ent) then continue end

            local ang = math.Rand(0, math.pi * 2)
            local r   = math.Rand(0, spawnRadius)
            local pos = nodePos + Vector(math.cos(ang) * r, math.sin(ang) * r, 48)

            ent:SetPos(pos)
            ent:SetAngles(Angle(0, math.Rand(0, 360), 0))

            if laneName ~= "" then
                ent.LaneId = laneName
            end

            ent.HomeNodeIndex = node:EntIndex()
            ent.TeamIdAssign  = nodeTeam

            ent:Spawn()
            ent:Activate()

            if ent.SetTeamId then ent:SetTeamId(nodeTeam) end
            if ent.SetHomeNode then ent:SetHomeNode(node:EntIndex()) end
        end

        node._spawnedEnts = node._spawnedEnts or {}
        for _, e in ipairs(ents.FindInSphere(nodePos, spawnRadius + 100)) do
            if IsValid(e) and e.CreepClass and e.TeamIdAssign == nodeTeam then
                table.insert(node._spawnedEnts, e)
            end
        end

        print(string.format("[Defense] Wave %d: %s → %d creeps",
            waveIdx, cls, countPerNode))
    end

    -- Объявляем волну всем
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:Team() == BOOK_DOTA.CONFIG.TEAM_DEFENDER then
            ply:ChatPrint(string.format("[Defense] Wave %d incoming!", waveIdx))
            ply:EmitSound("dota/ui_siren.ogg", 80, 100)
        end
    end
end
-- =========================================================
-- Старт волн (вызывается из StartBattle)
-- =========================================================
function BOOK_DOTA:DefenseStart()
    if not IsDefense() then return end
    local cfg = BOOK_DOTA.DEFENSE or {}

    waveNumber = 0
    nextWaveAt = CurTime() + (cfg.FIRST_WAVE_DELAY or 10)

    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:Team() == BOOK_DOTA.CONFIG.TEAM_DEFENDER then
            ply:ChatPrint("[Defense] Waves incoming in " ..
                string.format("%.0f", cfg.FIRST_WAVE_DELAY or 10) .. "s!")
            ply:ChatPrint("[Defense] Protect your fountain! Survive as long as you can.")
        end
    end
end

-- =========================================================
-- Think: спавним волны по таймеру
-- =========================================================
hook.Add("Think", "BookDota_DefenseWaveSpawner", function()
    if not IsDefense() then return end
    local State = GetState()
    if not State or State.phase ~= "battle" then return end

    local now = CurTime()
    if nextWaveAt <= 0 then return end
    if now < nextWaveAt then return end

    waveNumber = waveNumber + 1

    local cfg = BOOK_DOTA.DEFENSE or {}
    local bossEvery     = cfg.BOSS_EVERY     or 10
    local minibossEvery = cfg.MINIBOSS_EVERY or 5

    local isBossWave     = (bossEvery > 0     and waveNumber % bossEvery == 0)
    local isMinibossWave = (minibossEvery > 0 and waveNumber % minibossEvery == 0)

    -- Спавн обычной волны lane-крипов
    SpawnWave(waveNumber)

    -- Босс / минибосс (на 10-х волнах — только босс, минибосс не спавнится).
    -- Спавним с задержкой 5с, чтобы не застрять в толпе обычных крипов.
    if isBossWave then
        local wv = waveNumber
        timer.Simple(5, function()
            SpawnBoss("book_dota_creep_boss", wv, "BOSS")
        end)
    elseif isMinibossWave then
        local wv = waveNumber
        timer.Simple(5, function()
            SpawnBoss("book_dota_creep_miniboss", wv, "Mini-Boss")
        end)
    end

    -- Каждые 2 волны — респавн защитников
    if waveNumber == 1 or (waveNumber % 2 == 0) then
        if BOOK_DOTA.SpawnGuards then
            BOOK_DOTA:SpawnGuards()
        end
    end

    nextWaveAt = now + (cfg.WAVE_INTERVAL or 60)
end)

-- =========================================================
-- API для HUD
-- =========================================================
util.AddNetworkString("BookDota_DefenseSync")

local nextSyncAt = 0

hook.Add("Think", "BookDota_DefenseHUD", function()
    if not IsDefense() then return end
    local State = GetState()
    if not State or State.phase ~= "battle" then return end

  local now = CurTime()
    if now < nextSyncAt then return end
    nextSyncAt = now + 1

    local elapsed = 0
    if State.matchStart and State.matchStart > 0 then
        elapsed = now - State.matchStart
    end

    net.Start("BookDota_DefenseSync")
        net.WriteUInt(math.min(waveNumber, 65535), 16)
        net.WriteFloat(elapsed)
        net.WriteFloat(math.max(0, (nextWaveAt or 0) - now))
    net.Broadcast()
end)

-- =========================================================
-- GUARDS: защитники у нод, респавн раз в 2 волны
-- =========================================================
function BOOK_DOTA:SpawnGuards()
    for _, node in ipairs(ents.FindByClass("ent_book_dota_guard_spawn")) do
        if not IsValid(node) then continue end

        local team   = node:GetTeamId() or 0
        local cls    = node:GetSpawnClass() or ""
        local count  = math.max(1, node:GetGuardCount() or 2)
        local radius = math.max(0, node:GetSpawnRadius() or 80)
        if not BOOK_DOTA.CREEPS[cls] then continue end

        -- Если уже есть живые крипы этой ноды — пропускаем
        node._guardEnts = node._guardEnts or {}
        local anyAlive = false
        local cleaned = {}
        for _, e in ipairs(node._guardEnts) do
            if IsValid(e) and e:Health() > 0 then
                anyAlive = true
            end
            if IsValid(e) then cleaned[#cleaned + 1] = e end
        end
        node._guardEnts = cleaned

        if anyAlive then continue end

        local nodePos = node:GetPos()

        for i = 1, count do
            local ent = ents.Create(cls)
            if not IsValid(ent) then continue end

            local ang = math.Rand(0, math.pi * 2)
            local r   = math.Rand(0, radius)
            local pos = nodePos + Vector(math.cos(ang) * r, math.sin(ang) * r, 48)

            ent:SetPos(pos)
            ent:SetAngles(Angle(0, math.Rand(0, 360), 0))

            -- Важно: НЕ ставим LaneId — крип будет как нейтрал
            ent.HomeNodeIndex = node:EntIndex()
            ent.TeamIdAssign  = team

            ent:Spawn()
            ent:Activate()

            if ent.SetTeamId then ent:SetTeamId(team) end
            if ent.SetHomeNode then ent:SetHomeNode(node:EntIndex()) end

            node._guardEnts[#node._guardEnts + 1] = ent
        end

        print(string.format("[Defense] Spawned %d guards (%s) at node %d (team %d)",
            count, cls, node:EntIndex(), team))
    end
end