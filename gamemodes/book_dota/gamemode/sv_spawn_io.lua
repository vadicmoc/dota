BOOK_DOTA = BOOK_DOTA or {}

local SPAWN_DIR = "book_dota_spawns/"
local PLAYER_CLASS   = "ent_book_dota_spawn"
local ENTITY_CLASS   = "ent_book_dota_ent_spawn"
local WAYPOINT_CLASS = "ent_book_dota_waypoint"
local GUARD_CLASS    = "ent_book_dota_guard_spawn"

-- Классы падов: параметры хранятся на ноде, а не как отдельная сущность
local PAD_CLASSES = {
    ["ent_book_dota_jumppad"]  = true,
    ["ent_book_dota_pusher"]   = true,
    ["ent_book_dota_speedpad"] = true,
}

local PAD_FIELDS = {
    "PadJumpPower",
    "PadHorizBoost",
    "PadPushForce",
    "PadUpBoost",
    "PadSpeedPercent",
    "PadDuration",
    "PadCooldown",
    "PadTriggerRadius",
}

local function EnsureDir()
    if not file.IsDir(SPAWN_DIR, "DATA") then
        file.CreateDir(SPAWN_DIR)
    end
end

local function GetMapFile()
    return SPAWN_DIR .. string.lower(game.GetMap()) .. ".txt"
end

-- preset: "normal" | "defense" | nil
local function GetMapFileForPreset(preset)
    local mapName = string.lower(game.GetMap())
    if preset == "defense" then
        return SPAWN_DIR .. mapName .. "_defense.txt"
    elseif preset == "normal" then
        return SPAWN_DIR .. mapName .. ".txt"
    end
    if BOOK_DOTA.GAME_MODE == 4 then
        return SPAWN_DIR .. mapName .. "_defense.txt"
    end
    return SPAWN_DIR .. mapName .. ".txt"
end

-- =========================================================
-- СЕРИАЛИЗАЦИЯ ОДНОЙ НОДЫ
-- =========================================================
local PAD_CLASSES = {
    ["ent_book_dota_jumppad"]  = true,
    ["ent_book_dota_pusher"]   = true,
    ["ent_book_dota_speedpad"] = true,
}

local function SerializeNode(ent)
    if not IsValid(ent) then return nil end

    local cls = ent:GetClass()

    -- Пады сохраняются ТОЛЬКО как ноды ent_book_dota_ent_spawn,
    -- отдельными сущностями — никогда.
    if PAD_CLASSES[cls] then return nil end

    local data = {
        class = cls,
        pos = { ent:GetPos():Unpack() },
        ang = { ent:GetAngles():Unpack() },
    }

    if cls == PLAYER_CLASS then
        data.team     = ent:GetTeamId()
        data.role     = ent:GetRoleId()
        data.priority = ent:GetPriority()

    elseif cls == ENTITY_CLASS then
        data.spawnclass = ent:GetSpawnClass()
        data.respawn    = ent:GetRespawnTime()
        data.radius     = ent:GetSpawnRadius()

        if ent.GetTeamId then
            data.team = ent:GetTeamId() or 0
        end

        if ent.GetSpawnLane then
            data.lane = ent:GetSpawnLane()
        end

        -- Пады: сохраняем параметры, если spawnclass — пад
        if PAD_CLASSES[data.spawnclass] then
            data.pad_params = {}
            for _, field in ipairs(PAD_FIELDS) do
                local getter = "Get" .. field
                if ent[getter] then
                    data.pad_params[field] = ent[getter](ent)
                end
            end
        end

    elseif cls == GUARD_CLASS then
        data.team        = ent:GetTeamId() or 0
        data.spawnclass  = ent:GetSpawnClass() or "book_dota_creep_melee"
        data.guard_count = ent:GetGuardCount() or 2
        data.radius      = ent:GetSpawnRadius() or 80

    elseif cls == WAYPOINT_CLASS then
        data.lane  = ent:GetLaneId() or "mid"
        data.order = ent:GetOrder() or 0
    end

    return data
end

-- =========================================================
-- СОХРАНЕНИЕ
-- =========================================================
function BOOK_DOTA:SaveSpawns(preset)
    EnsureDir()

    local nodes = {}

    for _, ent in ipairs(ents.FindByClass(PLAYER_CLASS)) do
        local d = SerializeNode(ent)
        if d then nodes[#nodes + 1] = d end
    end

    for _, ent in ipairs(ents.FindByClass(ENTITY_CLASS)) do
        local d = SerializeNode(ent)
        if d then nodes[#nodes + 1] = d end
    end

    for _, ent in ipairs(ents.FindByClass(GUARD_CLASS)) do
        local d = SerializeNode(ent)
        if d then nodes[#nodes + 1] = d end
    end

    for _, ent in ipairs(ents.FindByClass(WAYPOINT_CLASS)) do
        local d = SerializeNode(ent)
        if d then nodes[#nodes + 1] = d end
    end

    -- ПРИМЕЧАНИЕ: пады больше не сохраняются отдельными сущностями.
    -- Они спавнятся из ноды ENTITY_CLASS с spawnclass = "ent_book_dota_*",
    -- и их параметры хранятся в data.pad_params у ноды.

    local path = GetMapFileForPreset(preset)
    local str = util.TableToJSON(nodes, true)
    file.Write(path, str)

    print("[BookDota] Saved " .. #nodes .. " spawn nodes to " .. path)
    return #nodes, path
end

-- =========================================================
-- ОЧИСТКА
-- =========================================================
function BOOK_DOTA:ClearSpawnNodes()
    for _, ent in ipairs(ents.FindByClass(PLAYER_CLASS)) do
        if IsValid(ent) then ent:Remove() end
    end
    for _, ent in ipairs(ents.FindByClass(ENTITY_CLASS)) do
        if IsValid(ent) then ent:Remove() end
    end
    for _, ent in ipairs(ents.FindByClass(GUARD_CLASS)) do
        if IsValid(ent) then ent:Remove() end
    end
    for _, ent in ipairs(ents.FindByClass(WAYPOINT_CLASS)) do
        if IsValid(ent) then ent:Remove() end
    end
end

-- =========================================================
-- ЗАГРУЗКА
-- =========================================================
function BOOK_DOTA:LoadSpawns()
    EnsureDir()

    local path = GetMapFileForPreset(nil)
    if not file.Exists(path, "DATA") then
        print("[BookDota] No spawn file for map " .. game.GetMap()
            .. " (mode " .. tostring(BOOK_DOTA.GAME_MODE) .. ")")
        return 0
    end

    local str = file.Read(path, "DATA")
    if not str or str == "" then return 0 end

    local nodes = util.JSONToTable(str)
    if not nodes then return 0 end

    -- =========================================================
    -- ОЧИСТКА СТАРЫХ ПАДОВ БЕЗ HomeNodeIndex
    --   Пады, созданные до фикса HomeNodeIndex, «живут вечно»,
    --   потому что их не удаляет RespawnAllMapEntities (он чистит
    --   _spawnedEnts только у новых нод). Удаляем их при загрузке.
    -- =========================================================
    local PAD_CLASSES = {
        ["ent_book_dota_jumppad"]  = true,
        ["ent_book_dota_pusher"]   = true,
        ["ent_book_dota_speedpad"] = true,
    }
    for class in pairs(PAD_CLASSES) do
        for _, e in ipairs(ents.FindByClass(class)) do
            if IsValid(e) and (not e.HomeNodeIndex or e.HomeNodeIndex == 0) then
                e:Remove()
            end
        end
    end

    local count = 0
    for _, data in ipairs(nodes) do
        -- Пропускаем пады, сохранённые как отдельные сущности (старый формат JSON)
        if PAD_CLASSES[data.class] then continue end

        local ent = ents.Create(data.class)
        if not IsValid(ent) then continue end

        ent:SetPos(Vector(data.pos[1], data.pos[2], data.pos[3]))
        ent:SetAngles(Angle(data.ang[1], data.ang[2], data.ang[3]))

        if data.class == PLAYER_CLASS then
            ent:SetTeamId(data.team or 2)
            ent:SetRoleId(data.role or "any")
            ent:SetPriority(data.priority or 0)

        elseif data.class == ENTITY_CLASS then
            ent:SetSpawnClass(data.spawnclass or "item_healthkit")
            ent:SetRespawnTime(data.respawn or 0)
            ent:SetSpawnRadius(data.radius or 32)

            if ent.SetTeamId then
                ent:SetTeamId(data.team or 0)
            end

            if ent.SetSpawnLane and data.lane and data.lane ~= "" then
                ent:SetSpawnLane(data.lane)
            end

            -- Пады: восстанавливаем параметры на ноде
            if data.pad_params and PAD_CLASSES[data.spawnclass] then
                for _, field in ipairs(PAD_FIELDS) do
                    local setter = "Set" .. field
                    if ent[setter] and data.pad_params[field] ~= nil then
                        ent[setter](ent, data.pad_params[field])
                    end
                end
            end

        elseif data.class == GUARD_CLASS then
            ent:SetTeamId(data.team or 3)
            ent:SetSpawnClass(data.spawnclass or "book_dota_creep_melee")
            ent:SetGuardCount(data.guard_count or 2)
            ent:SetSpawnRadius(data.radius or 80)

        elseif data.class == WAYPOINT_CLASS then
            ent:SetLaneId(data.lane or "mid")
            ent:SetOrder(data.order or 0)
        end

        ent:Spawn()
        ent:Activate()
        count = count + 1
    end

    print("[BookDota] Loaded " .. count .. " spawn nodes from " .. path)
    return count
end
-- =========================================================
-- АВТОЗАГРУЗКА
-- =========================================================
hook.Add("InitPostEntity", "BookDota_ZZLoadSpawns", function()
    timer.Simple(0.1, function()
        if BOOK_DOTA._spawnsAlreadyLoaded then
            print("[BookDota] LoadSpawns skipped (already loaded by preset)")
            return
        end
        BOOK_DOTA:LoadSpawns()
    end)
end)