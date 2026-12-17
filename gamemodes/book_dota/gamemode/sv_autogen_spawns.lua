BOOK_DOTA = BOOK_DOTA or {}

local SPAWN_DIR          = "book_dota_spawns/"
local AUTOGEN_RADIUS     = 4500
local AUTOGEN_Z_TRACE    = 4096
local AUTOGEN_MIN_HEIGHT = 20
local AUTOGEN_SPIRAL_STEP  = 150
local AUTOGEN_SPIRAL_RANGE = 2000
local AUTOGEN_NAV_SEARCH   = 1024

-- Параметры деревьев/камней
local AUTOGEN_TREE_COUNT    = 30    -- почаще
local AUTOGEN_TREE_MIN_DIST = 80    -- покучнее
local AUTOGEN_ROCK_COUNT    = 8     -- пореже
local AUTOGEN_ROCK_MIN_DIST = 250   -- дальше друг от друга

-- =========================================================
-- Путь к файлу
-- =========================================================
local function GetMapFile()
    return SPAWN_DIR .. string.lower(game.GetMap()) .. ".txt"
end

local function EnsureDir()
    if not file.IsDir(SPAWN_DIR, "DATA") then
        file.CreateDir(SPAWN_DIR)
    end
end

-- =========================================================
-- Полярная точка (ОБЪЯВЛЕНА ДО FindPosSpiral)
-- =========================================================
local function PolarPoint(center, angleDeg, radius)
    local rad = math.rad(angleDeg)
    return center.x + math.cos(rad) * radius,
           center.y + math.sin(rad) * radius
end

-- =========================================================
-- Безопасная проверка navmesh
-- =========================================================
local function IsNavmeshReady()
    if not navmesh then return false end
    if not navmesh.GetNearestNavArea then return false end
    if navmesh.IsGenerating and navmesh.IsGenerating() then return false end
    return true
end

local function GetNavAreaSafe(pos)
    if not IsNavmeshReady() then return nil end
    local ok, area = pcall(navmesh.GetNearestNavArea, pos)
    if ok and area and area.GetCenter then
        return area
    end
    return nil
end

-- =========================================================
-- Поиск валидной позиции: navmesh (приоритет), затем TraceHull
-- =========================================================
local function FindValidPos(x, y, zHint)
    local testPos = Vector(x, y, zHint or 0)

    local area = GetNavAreaSafe(testPos)
    if area then
        local c = area:GetCenter()
        if c and c:DistToSqr(testPos) <= AUTOGEN_NAV_SEARCH * AUTOGEN_NAV_SEARCH then
            return Vector(c.x, c.y, c.z + 5)
        end
    end

    local startPos = Vector(x, y, (zHint or 0) + AUTOGEN_Z_TRACE)
    local tr = util.TraceHull({
        start  = startPos,
        endpos = startPos + Vector(0, 0, -AUTOGEN_Z_TRACE * 2),
        mins   = Vector(-16, -16, 0),
        maxs   = Vector(16, 16, 72),
        mask   = MASK_PLAYERSOLID,
    })
    if tr.Hit and not tr.StartSolid then
        return tr.HitPos + Vector(0, 0, AUTOGEN_MIN_HEIGHT)
    end
    return nil
end

-- =========================================================
-- Спиральный поиск
-- =========================================================
local function FindPosSpiral(center, angleDeg, baseRadius, zHint)
    local range = math.max(AUTOGEN_SPIRAL_RANGE, baseRadius * 2)

    local candidates = {0}
    for offset = AUTOGEN_SPIRAL_STEP, range, AUTOGEN_SPIRAL_STEP do
        table.insert(candidates, offset)
        table.insert(candidates, -offset)
    end

    for _, offset in ipairs(candidates) do
        local radius = baseRadius + offset
        if radius > 150 then
            local x, y = PolarPoint(center, angleDeg, radius)
            local pos = FindValidPos(x, y, zHint)
            if pos then return pos end
        end
    end
    return nil
end

-- =========================================================
-- Центр и радиус карты
-- =========================================================
local function GetMapCenter()
    if navmesh and navmesh.GetAllNavAreas then
        local ok, areas = pcall(navmesh.GetAllNavAreas)
        if ok and areas and #areas > 0 then
            local mins = Vector(1e9, 1e9, 1e9)
            local maxs = Vector(-1e9, -1e9, -1e9)
            for _, area in ipairs(areas) do
                if area.GetCenter then
                    local pos = area:GetCenter()
                    mins.x = math.min(mins.x, pos.x)
                    mins.y = math.min(mins.y, pos.y)
                    mins.z = math.min(mins.z, pos.z)
                    maxs.x = math.max(maxs.x, pos.x)
                    maxs.y = math.max(maxs.y, pos.y)
                    maxs.z = math.max(maxs.z, pos.z)
                end
            end
            return (mins + maxs) / 2
        end
    end

    local wm = Worldspawn and Worldspawn() or game.GetWorld()
    if not IsValid(wm) then return Vector(0, 0, 0) end
    local mins, maxs = wm:WorldSpaceAABB()
    return (mins + maxs) / 2
end

local function GetNavmeshRadius(center)
    if navmesh and navmesh.GetAllNavAreas then
        local ok, areas = pcall(navmesh.GetAllNavAreas)
        if ok and areas and #areas > 0 then
            local maxDist = 0
            for _, area in ipairs(areas) do
                if area.GetCenter then
                    local d = area:GetCenter():DistToSqr(center)
                    if d > maxDist then maxDist = d end
                end
            end
            return math.sqrt(maxDist) * 0.9
        end
    end
    return AUTOGEN_RADIUS
end

-- =========================================================
-- MakeNode
-- =========================================================
local function MakeNode(class, pos, ang, extra)
    extra = extra or {}
    local data = {
        class = class,
        pos   = { pos.x, pos.y, pos.z },
        ang   = { ang and ang.p or 0, ang and ang.y or 0, ang and ang.r or 0 },
    }
    for k, v in pairs(extra) do
        data[k] = v
    end
    return data
end

-- =========================================================
-- Сборка fallback
-- =========================================================
function BOOK_DOTA:BuildFallbackSpawns()
    local center = GetMapCenter()
    local nodes = {}
    local mapRadius  = GetNavmeshRadius(center)
    local baseRadius = math.min(mapRadius * 0.75, AUTOGEN_RADIUS * 0.85)

    print(string.format(
        "[BookDota] Autogen: center=%s mapRadius=%.0f baseRadius=%.0f",
        tostring(center), mapRadius, baseRadius))

    local direAngle    = 135
    local radiantAngle = -45

    local teams = {
        { id = 2, angle = direAngle,    suffix = "dire" },
        { id = 3, angle = radiantAngle, suffix = "radiant" },
    }

    -- =========================================================
    -- БАЗЫ КОМАНД: фонтан, спавн, forge, башни, крипы
    -- =========================================================
    for _, team in ipairs(teams) do
        local fountainPos = FindPosSpiral(center, team.angle, baseRadius, center.z)
        if not fountainPos then
            print(string.format(
                "[BookDota] Autogen: NO GROUND for team %d fountain (angle=%d, r=%.0f)",
                team.id, team.angle, baseRadius))
        else
            nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", fountainPos,
                { y = team.angle + 180 }, {
                    team = team.id,
                    spawnclass = "thaum_fountain",
                    radius = 32, respawn = 0, lane = "",
                })

            local spawnPos = FindPosSpiral(center, team.angle, baseRadius - 200, fountainPos.z)
            if spawnPos then
                nodes[#nodes + 1] = MakeNode("ent_book_dota_spawn", spawnPos,
                    { y = team.angle + 180 }, {
                        team = team.id, role = "any", priority = 0,
                    })
            end

            -- FORGE у фонтана
            local forgePos = FindPosSpiral(center, team.angle + 15, baseRadius - 120, fountainPos.z)
            if forgePos then
                nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", forgePos, {}, {
                    team = team.id,
                    spawnclass = "thaum_forge",
                    radius = 32, respawn = 0, lane = "",
                })
            else
                print(string.format(
                    "[BookDota] Autogen: no ground for team %d forge", team.id))
            end

            local ftPos = FindPosSpiral(center, team.angle, baseRadius - 350, fountainPos.z)
            if ftPos then
                nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", ftPos,
                    { y = team.angle + 180 }, {
                        team = team.id,
                        spawnclass = "thaum_tower",
                        radius = 32, respawn = 0,
                        lane = "fountain_" .. team.suffix .. ":1",
                    })
            end

            local tPos = FindPosSpiral(center, team.angle, baseRadius - 900, fountainPos.z)
            if tPos then
                nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", tPos,
                    { y = team.angle + 180 }, {
                        team = team.id,
                        spawnclass = "thaum_tower",
                        radius = 32, respawn = 0,
                        lane = "mid_" .. team.suffix .. ":1",
                    })
            end

            local cPos = FindPosSpiral(center, team.angle, baseRadius - 150, fountainPos.z)
            if cPos then
                nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", cPos,
                    { y = team.angle + 180 }, {
                        team = team.id,
                        spawnclass = "book_dota_creep_lane_melee",
                        radius = 60, respawn = 30,
                        lane = "mid_" .. team.suffix,
                    })

                local cPos2 = FindPosSpiral(center, team.angle + 5, baseRadius - 150, fountainPos.z)
                if cPos2 then
                    nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", cPos2,
                        { y = team.angle + 180 }, {
                            team = team.id,
                            spawnclass = "book_dota_creep_lane_ranged",
                            radius = 60, respawn = 30,
                            lane = "mid_" .. team.suffix,
                        })
                end
            end
        end
    end

    -- =========================================================
    -- WAYPOINTS (mid)
    -- =========================================================
    for team = 2, 3 do
        local laneName = "mid_" .. (team == 2 and "dire" or "radiant")
        local fromAngle = (team == 2) and direAngle or radiantAngle
        local toAngle   = (team == 2) and radiantAngle or direAngle

        for i = 0, 6 do
            local t = i / 6
            local ang = fromAngle + (toAngle - fromAngle) * t
            local radius = baseRadius - (baseRadius * 0.3) * t

            local wPos = FindPosSpiral(center, ang, radius, center.z)
            if wPos then
                wPos.z = wPos.z + 25
                nodes[#nodes + 1] = MakeNode("ent_book_dota_waypoint", wPos, {}, {
                    lane = laneName, order = i,
                })
            end
        end
    end

    -- =========================================================
    -- РУНЫ
    -- =========================================================
    local function spawnRune(angle, radius)
        local rPos = FindPosSpiral(center, angle, radius, center.z)
        if rPos then
            nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn",
                rPos + Vector(0, 0, 35), {}, {
                    team = 0, spawnclass = "ent_book_dota_rune",
                    radius = 60, respawn = 120, lane = "",
                })
        end
    end
    spawnRune(0, 600)
    spawnRune(180, 600)

    -- =========================================================
    -- РОШАН
    -- =========================================================
    do
        local rPos = FindPosSpiral(center, direAngle + 30, 800, center.z)
        if rPos then
            nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", rPos, {}, {
                team = 0, spawnclass = "book_dota_creep_roshan",
                radius = 300, respawn = 300, lane = "",
            })
        end
    end

    -- =========================================================
    -- НЕЙТРАЛЬНЫЕ КРИПЫ
    -- =========================================================
    local neutralClasses = {
        "book_dota_creep_melee",
        "book_dota_creep_melee",
        "book_dota_creep_ranged",
    }
    local neutralAngles = {
        direAngle - 30, direAngle + 60, direAngle + 120,
        radiantAngle - 30, radiantAngle + 60, radiantAngle + 120,
    }
    for i, ang in ipairs(neutralAngles) do
        local nPos = FindPosSpiral(center, ang,
            math.min(mapRadius * 0.55, AUTOGEN_RADIUS * 0.55), center.z)
        if nPos then
            local cls = neutralClasses[((i - 1) % #neutralClasses) + 1]
            nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", nPos, {}, {
                team = 0, spawnclass = cls,
                radius = 60, respawn = 60, lane = "",
            })
        end
    end

    -- =========================================================
    -- НЕЙТРАЛЬНЫЕ СТРУКТУРЫ
    -- =========================================================
    local function placeStructure(class, angle, radius)
        local pos = FindPosSpiral(center, angle, radius, center.z)
        if not pos then
            print(string.format(
                "[BookDota] Autogen: no ground for %s (angle=%d, r=%.0f)",
                class, angle, radius))
            return nil
        end
        nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", pos, {}, {
            team = 0, spawnclass = class,
            radius = 32, respawn = 0, lane = "",
        })
        return pos
    end

    -- SANCTUM x2
    placeStructure("thaum_sanctum",   45, math.max(600, mapRadius * 0.45))
    placeStructure("thaum_sanctum", -135, math.max(600, mapRadius * 0.45))

    -- ALTAR x2
    placeStructure("thaum_altar",    0, math.max(500, mapRadius * 0.35))
    placeStructure("thaum_altar",  180, math.max(500, mapRadius * 0.35))

    -- PORTAL x2 (парные)
    placeStructure("thaum_portal",  90, math.max(700, mapRadius * 0.5))
    placeStructure("thaum_portal", -90, math.max(700, mapRadius * 0.5))

    -- OBSERVER x4
    for _, ang in ipairs({ -30, 30, 150, -150 }) do
        placeStructure("thaum_observer", ang, math.max(600, mapRadius * 0.4))
    end

    -- AVANPOST x3
    for _, ang in ipairs({ 0, 120, -120 }) do
        placeStructure("thaum_avanpost", ang, math.max(800, mapRadius * 0.55))
    end

    -- =========================================================
    -- ДЕРЕВЬЯ И КАМНИ
    --   Последними — чтобы не мешать структурам.
    --   Компенсируем отрицательный zOffset из RawSpawnFromNode
    --   (деревья: -35, камни: -10).
    -- =========================================================

    -- 1. Собираем занятые позиции
    local placedPositions = {}
    for _, node in ipairs(nodes) do
        if node.pos then
            placedPositions[#placedPositions + 1] =
                Vector(node.pos[1], node.pos[2], node.pos[3])
        end
    end

    -- 2. Проверка: не ближе minDist к уже размещённым
    local function IsPosFree(pos, minDist)
        local minSqr = minDist * minDist
        for _, other in ipairs(placedPositions) do
            if pos:DistToSqr(other) < minSqr then return false end
        end
        return true
    end

    -- 3. Спавн N случайных нод в кольце
    local function PlaceRandom(cls, count, rMin, rMax, minDist, zComp)
        local placed = 0
        local tries  = 0
        local maxTries = count * 8

        while placed < count and tries < maxTries do
            tries = tries + 1

            local ang = math.Rand(0, 360)
            local rad = math.Rand(rMin, rMax)
            local x, y = PolarPoint(center, ang, rad)
            local pos = FindValidPos(x, y, center.z)
            if not pos then continue end
            if not IsPosFree(pos, minDist) then continue end

            pos = pos + Vector(0, 0, zComp or 0)
            placedPositions[#placedPositions + 1] = pos

            nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", pos, {}, {
                team = 0,
                spawnclass = cls,
                radius = 0,
                respawn = 0,
                lane = "",
            })
            placed = placed + 1
        end

        if placed < count then
            print(string.format(
                "[BookDota] Autogen: placed %d/%d %s (tries=%d)",
                placed, count, cls, tries))
        end
        return placed
    end

    -- ДЕРЕВЬЯ: 30 штук, кольцо 15%–85%, min dist 80, zComp +35
    PlaceRandom(
        "book_dota_tree",
        AUTOGEN_TREE_COUNT,
        math.max(300, mapRadius * 0.15),
        math.max(800, mapRadius * 0.85),
        AUTOGEN_TREE_MIN_DIST,
        35
    )

    -- КАМНИ: 8 штук, кольцо 30%–90%, min dist 250, zComp +10
    PlaceRandom(
        "book_dota_rock",
        AUTOGEN_ROCK_COUNT,
        math.max(500, mapRadius * 0.3),
        math.max(1000, mapRadius * 0.9),
        AUTOGEN_ROCK_MIN_DIST,
        10
    )

    return nodes
end

-- =========================================================
-- Ensure
-- =========================================================
function BOOK_DOTA:EnsureMapSpawns()
    EnsureDir()
    local path = GetMapFile()

    if file.Exists(path, "DATA") then
        return false
    end

    local nodes = self:BuildFallbackSpawns()
    if #nodes == 0 then
        print("[BookDota] Autogen: could not place any spawns")
        return false
    end

    file.Write(path, util.TableToJSON(nodes, true))
    print(string.format(
        "[BookDota] Autogen: created fallback spawns for '%s' (%d nodes)",
        game.GetMap(), #nodes))
    return true
end

-- =========================================================
-- Hook
-- =========================================================
hook.Add("InitPostEntity", "BookDota_ZZAutogenSpawns", function()
    timer.Simple(0, function()
        if BOOK_DOTA._spawnsAlreadyLoaded then return end
        if file.Exists(GetMapFile(), "DATA") then return end
        BOOK_DOTA:EnsureMapSpawns()
    end)
end)

-- =========================================================
-- Команда
-- =========================================================
concommand.Add("bookdota_regen_spawns", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only.")
        return
    end

    EnsureDir()
    local path  = GetMapFile()
    local force = (args[1] or ""):lower() == "force"

    if file.Exists(path, "DATA") and not force then
        local msg = "[Dota] Spawn file already exists. Use 'bookdota_regen_spawns force' to overwrite."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local nodes = BOOK_DOTA:BuildFallbackSpawns()
    if #nodes == 0 then
        local msg = "[Dota] Autogen failed: no ground found."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    file.Write(path, util.TableToJSON(nodes, true))
    local msg = string.format("[Dota] Generated %d nodes for '%s'",
        #nodes, game.GetMap())
    if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end

    if BOOK_DOTA.ClearSpawnNodes then BOOK_DOTA:ClearSpawnNodes() end
    if BOOK_DOTA.LoadSpawns then BOOK_DOTA:LoadSpawns() end
end)