BOOK_DOTA = BOOK_DOTA or {}

local SPAWN_DIR = "book_dota_spawns/"

-- =========================================================
-- AUTOGEN SETTINGS
-- =========================================================
local CFG = {
    Z_TRACE = 8192,
    NODE_Z_OFFSET = 20,

    -- Lane geometry
    DEFAULT_LANE_COUNT_NORMAL = 3,
    DEFAULT_LANE_COUNT_DEFENSE = 4,
    LANE_OFFSET_FACTOR = 0.18,
    LANE_OFFSET_MIN = 350,
    LANE_OFFSET_MAX = 900,
    WAYPOINT_SPACING = 420,
    MAX_WAYPOINT_Z_STEP = 180,
    MAX_ROUTE_Z_STEP = 150,
    NAV_SEARCH_LIMIT = 30000,

    -- Structure spacing
    STRUCTURE_MIN_DISTANCE = 260,
    SPAWN_MIN_DISTANCE = 110,
    NEUTRAL_MIN_DISTANCE = 520,

    TREE_COUNT = 30,
    TREE_MIN_DISTANCE = 90,
    ROCK_COUNT = 8,
    ROCK_MIN_DISTANCE = 260,

    -- Route towers, measured from each team's own base.
    -- Three lane towers stay on their owner's half of the route.
    -- The opposing team's route is reversed, so its towers occupy the other half.
    TOWER_FRACTIONS = { 0.16, 0.31, 0.46 },
    TOWER_MIN_DISTANCE = 180,
}

-- Expose the live settings table to the in-game Game Editor.
BOOK_DOTA.AUTOGEN_CONFIG = CFG
if BOOK_DOTA.ApplyAutogenEditorOverrides then
    BOOK_DOTA.ApplyAutogenEditorOverrides()
end

local function GetMapFile()
    local mapName = string.lower(game.GetMap())
    if BOOK_DOTA.GAME_MODE == 4 then
        return SPAWN_DIR .. mapName .. "_defense.txt"
    end
    return SPAWN_DIR .. mapName .. ".txt"
end

local function EnsureDir()
    if not file.IsDir(SPAWN_DIR, "DATA") then
        file.CreateDir(SPAWN_DIR)
    end
end

local function Clamp(value, minValue, maxValue)
    return math.max(minValue, math.min(maxValue, value))
end

local function MakeNode(class, pos, ang, extra)
    extra = extra or {}
    local data = {
        class = class,
        pos = { pos.x, pos.y, pos.z },
        ang = { ang and ang.p or 0, ang and ang.y or 0, ang and ang.r or 0 },
    }

    for key, value in pairs(extra) do
        data[key] = value
    end

    return data
end

local function AddEntityNode(nodes, class, pos, team, spawnClass, respawn, radius, lane)
    nodes[#nodes + 1] = MakeNode("ent_book_dota_ent_spawn", pos, Angle(0, 0, 0), {
        team = team or 0,
        spawnclass = spawnClass,
        radius = radius or 32,
        respawn = respawn or 0,
        lane = lane or "",
    })
end

local function AddWaypoint(nodes, lane, order, pos)
    nodes[#nodes + 1] = MakeNode("ent_book_dota_waypoint", pos, Angle(0, 0, 0), {
        lane = lane,
        order = order,
    })
end

-- =========================================================
-- WORLD / NAVMESH DATA
-- =========================================================
local function GetWorldBounds()
    local world = game.GetWorld()
    if IsValid(world) then
        local mins, maxs = world:WorldSpaceAABB()
        return mins, maxs
    end

    return Vector(-8192, -8192, -4096), Vector(8192, 8192, 4096)
end

local function GetNavAreas()
    if not navmesh or not navmesh.GetAllNavAreas then return {} end

    local ok, areas = pcall(navmesh.GetAllNavAreas)
    if not ok or not istable(areas) then return {} end

    local result = {}
    for _, area in ipairs(areas) do
        if area and area.GetCenter then
            local center = area:GetCenter()
            if isvector(center) then
                result[#result + 1] = {
                    area = area,
                    center = center,
                }
            end
        end
    end

    return result
end

local function GetMapGeometry(navAreas)
    local worldMins, worldMaxs = GetWorldBounds()

    if #navAreas > 0 then
        local mins = Vector(math.huge, math.huge, math.huge)
        local maxs = Vector(-math.huge, -math.huge, -math.huge)

        for _, info in ipairs(navAreas) do
            local p = info.center
            mins.x = math.min(mins.x, p.x)
            mins.y = math.min(mins.y, p.y)
            mins.z = math.min(mins.z, p.z)
            maxs.x = math.max(maxs.x, p.x)
            maxs.y = math.max(maxs.y, p.y)
            maxs.z = math.max(maxs.z, p.z)
        end

        local center = Vector(
            (mins.x + maxs.x) * 0.5,
            (mins.y + maxs.y) * 0.5,
            (mins.z + maxs.z) * 0.5
        )

        local radius = 0
        for _, info in ipairs(navAreas) do
            local p = info.center
            local dx, dy = p.x - center.x, p.y - center.y
            radius = math.max(radius, math.sqrt(dx * dx + dy * dy))
        end

        return center, math.max(radius, 1000), worldMins, worldMaxs
    end

    local center = (worldMins + worldMaxs) * 0.5
    local dx = (worldMaxs.x - worldMins.x) * 0.5
    local dy = (worldMaxs.y - worldMins.y) * 0.5
    return center, math.max(math.sqrt(dx * dx + dy * dy) * 0.75, 1000), worldMins, worldMaxs
end

local function GetAreaPoint(area, desired)
    if not area then return nil end

    if area.GetClosestPointOnArea then
        local ok, point = pcall(area.GetClosestPointOnArea, area, desired)
        if ok and isvector(point) then return point end
    end

    if area.GetCenter then
        local ok, point = pcall(area.GetCenter, area)
        if ok and isvector(point) then return point end
    end

    return nil
end

local function IsPositionClear(pos)
    local tr = util.TraceHull({
        start = pos + Vector(0, 0, 1),
        endpos = pos + Vector(0, 0, 1),
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        -- The Ancient is a friendly passage point for lane creeps.
        -- Ignore its entity collision while validating generated route
        -- points and spawn positions around the team's base.
        filter = function(ent)
            return IsValid(ent) and ent:GetClass() == "thaum_fountain"
        end,
        mask = MASK_PLAYERSOLID,
    })

    return not tr.StartSolid and not tr.AllSolid
end

local function FindNearestNavPoint(navAreas, x, y, zHint, maxXY, maxZ)
    local bestPoint
    local bestScore

    local desired = Vector(x, y, zHint or 0)
    local maxXYSqr = (maxXY or 900) ^ 2

    for _, info in ipairs(navAreas) do
        local area = info.area
        local point = GetAreaPoint(area, desired)
        if not point then continue end

        local dx = point.x - x
        local dy = point.y - y
        local xySqr = dx * dx + dy * dy
        if xySqr > maxXYSqr then continue end

        local zDiff = zHint and math.abs(point.z - zHint) or 0
        if maxZ and zDiff > maxZ then continue end

        local score = xySqr + zDiff * zDiff * 1.8
        if not bestScore or score < bestScore then
            bestScore = score
            bestPoint = point
        end
    end

    return bestPoint
end

-- Resolve a ground position while rejecting sudden height changes.
-- Navmesh is preferred; a brush trace is the fallback.
local function FindGroundPosition(navAreas, x, y, zHint, maxZDelta)
    local point = FindNearestNavPoint(
        navAreas,
        x,
        y,
        zHint,
        900,
        maxZDelta or (zHint and 420 or nil)
    )

    if point and IsPositionClear(point) then
        return point + Vector(0, 0, CFG.NODE_Z_OFFSET)
    end

    local worldMins, worldMaxs = GetWorldBounds()
    local topZ = math.max(worldMaxs.z + 512, (zHint or 0) + CFG.Z_TRACE)
    local bottomZ = math.min(worldMins.z - 512, (zHint or 0) - CFG.Z_TRACE)

    local tr = util.TraceLine({
        start = Vector(x, y, topZ),
        endpos = Vector(x, y, bottomZ),
        mask = MASK_PLAYERSOLID_BRUSHONLY,
    })

    if not tr.Hit or tr.HitSky then return nil end
    if zHint and maxZDelta and math.abs(tr.HitPos.z - zHint) > maxZDelta then
        return nil
    end

    local ground = tr.HitPos + Vector(0, 0, CFG.NODE_Z_OFFSET)
    if not IsPositionClear(ground) then return nil end
    return ground
end

-- =========================================================
-- SELECT TEAM BASE AREAS ON OPPOSITE SIDES OF THE MAP
-- =========================================================
local function SelectBaseAreas(navAreas, center, axis)
    if #navAreas < 2 then return nil, nil end

    local side = Vector(-axis.y, axis.x, 0)
    local minProjection = math.huge
    local maxProjection = -math.huge

    for _, info in ipairs(navAreas) do
        local relative = info.center - center
        local projection = relative:Dot(axis)
        minProjection = math.min(minProjection, projection)
        maxProjection = math.max(maxProjection, projection)
    end

    local span = maxProjection - minProjection
    if span < 1000 then return nil, nil end

    local direTarget = maxProjection - span * 0.08
    local radiantTarget = minProjection + span * 0.08

    local direInfo, radiantInfo
    local direScore, radiantScore

    for _, info in ipairs(navAreas) do
        local relative = info.center - center
        local projection = relative:Dot(axis)
        local lateral = math.abs(relative:Dot(side))

        local dScore = math.abs(projection - direTarget) + lateral * 0.20
        if not direScore or dScore < direScore then
            direScore = dScore
            direInfo = info
        end

        local rScore = math.abs(projection - radiantTarget) + lateral * 0.20
        if not radiantScore or rScore < radiantScore then
            radiantScore = rScore
            radiantInfo = info
        end
    end

    if not direInfo or not radiantInfo or direInfo.area == radiantInfo.area then
        return nil, nil
    end

    return direInfo, radiantInfo
end

-- =========================================================
-- A* NAVMESH ROUTING
-- =========================================================
local function HeapPush(heap, item)
    local index = #heap + 1
    while index > 1 do
        local parent = math.floor(index * 0.5)
        if heap[parent].score <= item.score then break end
        heap[index] = heap[parent]
        index = parent
    end
    heap[index] = item
end

local function HeapPop(heap)
    if #heap == 0 then return nil end

    local first = heap[1]
    local last = table.remove(heap)
    if #heap == 0 then return first end

    local index = 1
    while true do
        local left = index * 2
        local right = left + 1
        if left > #heap then break end

        local child = left
        if right <= #heap and heap[right].score < heap[left].score then
            child = right
        end

        if heap[child].score >= last.score then break end
        heap[index] = heap[child]
        index = child
    end

    heap[index] = last
    return first
end

local function FindNavPath(startArea, goalArea, startPos, goalPos, laneOffset, mapRadius)
    if not startArea or not goalArea then return nil end
    if startArea == goalArea then return { startArea } end

    local forward = goalPos - startPos
    forward.z = 0
    if forward:LengthSqr() < 1 then return nil end
    forward:Normalize()

    local side = Vector(-forward.y, forward.x, 0)
    local corridorWidth = math.max(300, mapRadius * 0.16)

    local function Heuristic(area)
        local p = area:GetCenter()
        local delta = goalPos - p
        return math.sqrt(delta.x * delta.x + delta.y * delta.y + delta.z * delta.z * 1.5)
    end

    local function CorridorPenalty(pos)
        local relative = pos - startPos
        local t = Clamp(relative:Dot(forward) / math.max(startPos:Distance(goalPos), 1), 0, 1)
        local desiredOffset = laneOffset * math.sin(math.pi * t)
        local lateral = relative:Dot(side) - desiredOffset
        local ratio = lateral / corridorWidth
        return ratio * ratio
    end

    local open = {}
    local cameFrom = {}
    local gScore = { [startArea] = 0 }
    local closed = {}

    HeapPush(open, {
        area = startArea,
        score = Heuristic(startArea),
        cost = 0,
    })

    local iterations = 0

    while #open > 0 and iterations < CFG.NAV_SEARCH_LIMIT do
        iterations = iterations + 1
        local currentEntry = HeapPop(open)
        local current = currentEntry.area

        if current == goalArea then
            local path = { current }
            while cameFrom[current] do
                current = cameFrom[current]
                table.insert(path, 1, current)
            end
            return path
        end

        if closed[current] then continue end
        closed[current] = true

        if not current.GetAdjacentAreas then continue end
        local ok, adjacent = pcall(current.GetAdjacentAreas, current)
        if not ok or not istable(adjacent) then continue end

        local currentPos = current:GetCenter()

        for _, neighbor in ipairs(adjacent) do
            if not neighbor or not neighbor.GetCenter or closed[neighbor] then continue end

            local neighborPos = neighbor:GetCenter()
            local dx = neighborPos.x - currentPos.x
            local dy = neighborPos.y - currentPos.y
            local dz = neighborPos.z - currentPos.z

            local horizontal = math.sqrt(dx * dx + dy * dy)
            local stepCost = horizontal + math.abs(dz) * 1.35
            stepCost = stepCost + CorridorPenalty(neighborPos) * math.max(horizontal, 100) * 0.65

            local tentative = (gScore[current] or math.huge) + stepCost
            if tentative < (gScore[neighbor] or math.huge) then
                cameFrom[neighbor] = current
                gScore[neighbor] = tentative
                HeapPush(open, {
                    area = neighbor,
                    cost = tentative,
                    score = tentative + Heuristic(neighbor),
                })
            end
        end
    end

    return nil
end

-- Convert an area path into evenly spaced, ground-checked points.
local function DensifyAreaPath(navAreas, areaPath)
    if not areaPath or #areaPath < 2 then return nil end

    local raw = {}
    for _, area in ipairs(areaPath) do
        local center = area:GetCenter()
        if not isvector(center) then return nil end
        raw[#raw + 1] = center
    end

    local route = {}
    local first = FindGroundPosition(navAreas, raw[1].x, raw[1].y, raw[1].z, 220)
    if not first then return nil end
    route[#route + 1] = first

    for i = 1, #raw - 1 do
        local a = raw[i]
        local b = raw[i + 1]
        local dx, dy = b.x - a.x, b.y - a.y
        local horizontal = math.sqrt(dx * dx + dy * dy)
        local dz = b.z - a.z

        if math.abs(dz) > CFG.MAX_WAYPOINT_Z_STEP then
            return nil
        end

        local steps = math.max(
            1,
            math.ceil(horizontal / CFG.WAYPOINT_SPACING),
            math.ceil(math.abs(dz) / CFG.MAX_ROUTE_Z_STEP)
        )

        for step = 1, steps do
            local t = step / steps
            local x = a.x + dx * t
            local y = a.y + dy * t
            local z = a.z + dz * t

            local point
            if step == steps then
                point = FindGroundPosition(navAreas, b.x, b.y, z, CFG.MAX_WAYPOINT_Z_STEP)
            else
                point = FindGroundPosition(navAreas, x, y, z, CFG.MAX_WAYPOINT_Z_STEP)
            end

            if not point then return nil end

            local previous = route[#route]
            if math.abs(point.z - previous.z) > CFG.MAX_WAYPOINT_Z_STEP then
                return nil
            end

            if previous:DistToSqr(point) > 90 * 90 then
                route[#route + 1] = point
            end
        end
    end

    return #route >= 2 and route or nil
end

-- Fallback for maps without a usable navmesh. It follows the same corridor
-- but refuses to jump between floors or large height differences.
local function BuildTraceRoute(navAreas, startPos, goalPos, laneOffset)
    local forward = goalPos - startPos
    forward.z = 0
    local length = forward:Length()
    if length < 500 then return nil end
    forward:Normalize()

    local side = Vector(-forward.y, forward.x, 0)
    local route = {}

    local steps = math.max(8, math.ceil(length / CFG.WAYPOINT_SPACING))
    local previousZ = startPos.z

    for i = 0, steps do
        local t = i / steps
        local offset = laneOffset * math.sin(math.pi * t)
        local x = startPos.x + (goalPos.x - startPos.x) * t + side.x * offset
        local y = startPos.y + (goalPos.y - startPos.y) * t + side.y * offset
        local zHint = previousZ

        local point = FindGroundPosition(
            navAreas,
            x,
            y,
            zHint,
            CFG.MAX_WAYPOINT_Z_STEP
        )

        if not point then return nil end
        if #route > 0 and math.abs(point.z - route[#route].z) > CFG.MAX_WAYPOINT_Z_STEP then
            return nil
        end

        route[#route + 1] = point
        previousZ = point.z
    end

    return route
end

-- If the navmesh cannot produce a separate top/bot corridor, derive
-- a parallel route from the already validated mid lane and ground-snap
-- every point. Height jumps are still rejected.
local function BuildParallelRoute(navAreas, sourceRoute, laneOffset)
    if not sourceRoute or #sourceRoute < 2 then return nil end

    local route = {}
    local count = #sourceRoute
    local fallbackPoints = 0
    local offsetScales = { 1, 0.85, 0.70, 0.55, 0.40, 0.25, 0.10, 0 }

    for i, sourcePoint in ipairs(sourceRoute) do
        local previous = sourceRoute[math.max(1, i - 1)]
        local following = sourceRoute[math.min(count, i + 1)]
        local tangent = following - previous
        tangent.z = 0

        if tangent:LengthSqr() < 1 then
            tangent = Vector(1, 0, 0)
        else
            tangent:Normalize()
        end

        local localSide = Vector(-tangent.y, tangent.x, 0)
        local fraction = (i - 1) / math.max(count - 1, 1)
        local desiredOffset = laneOffset * math.sin(math.pi * fraction)
        local point

        -- A single failed ground snap must not invalidate an entire lane.
        -- Reduce the lateral offset until a walkable point is found.
        for _, scale in ipairs(offsetScales) do
            local offset = desiredOffset * scale
            local candidate = FindGroundPosition(
                navAreas,
                sourcePoint.x + localSide.x * offset,
                sourcePoint.y + localSide.y * offset,
                sourcePoint.z,
                CFG.MAX_WAYPOINT_Z_STEP
            )

            if not candidate then continue end

            local previousPoint = route[#route]
            if previousPoint
                and math.abs(candidate.z - previousPoint.z) > CFG.MAX_WAYPOINT_Z_STEP then
                continue
            end

            if previousPoint and candidate:DistToSqr(previousPoint) > (CFG.WAYPOINT_SPACING * 2.5) ^ 2 then
                continue
            end

            point = candidate
            break
        end

        -- The source route is already ground-checked. It is the safe
        -- fallback that guarantees this team/lane still receives waypoints.
        if not point then
            point = sourcePoint
            fallbackPoints = fallbackPoints + 1
        end

        local previousPoint = route[#route]
        if previousPoint and math.abs(point.z - previousPoint.z) > CFG.MAX_WAYPOINT_Z_STEP then
            -- Preserve continuity rather than dropping the whole lane.
            point = sourcePoint
        end

        route[#route + 1] = point
    end

    print(string.format(
        "[BookDota] Autogen: parallel route points=%d fallback=%d offset=%.0f",
        #route,
        fallbackPoints,
        laneOffset
    ))

    return #route >= 2 and route or nil
end

local function ReverseRoute(route)
    local result = {}
    for i = #route, 1, -1 do
        result[#result + 1] = route[i]
    end
    return result
end

local function GetRoutePoint(route, fraction)
    if not route or #route == 0 then return nil end
    if #route == 1 then return route[1] end

    local lengths = {}
    local total = 0

    for i = 1, #route - 1 do
        local length = route[i]:Distance(route[i + 1])
        lengths[i] = length
        total = total + length
    end

    if total <= 0 then return route[1] end

    local target = total * Clamp(fraction, 0, 1)
    local passed = 0

    for i = 1, #lengths do
        local segment = lengths[i]
        if passed + segment >= target then
            local t = segment > 0 and (target - passed) / segment or 0
            return LerpVector(t, route[i], route[i + 1])
        end
        passed = passed + segment
    end

    return route[#route]
end

local function GetRouteLength(route)
    local total = 0
    for i = 1, #route - 1 do
        total = total + route[i]:Distance(route[i + 1])
    end
    return total
end

-- =========================================================
-- PLACEMENT HELPERS
-- =========================================================
local function IsFarEnough(pos, occupied, minDistance)
    local minSqr = minDistance * minDistance
    for _, other in ipairs(occupied) do
        if pos:DistToSqr(other) < minSqr then
            return false
        end
    end
    return true
end

local function FindPlacement(navAreas, center, angle, radius, occupied, minDistance, zHint)
    local radians = math.rad(angle)
    local baseX = center.x + math.cos(radians) * radius
    local baseY = center.y + math.sin(radians) * radius

    local angleOffsets = { 0, 45, -45, 90, -90, 135, -135, 180 }
    local radiusOffsets = { 0, 160, -160, 320, -320, 480, -480 }

    for _, angleOffset in ipairs(angleOffsets) do
        local candidateAngle = math.rad(angle + angleOffset)
        for _, radiusOffset in ipairs(radiusOffsets) do
            local candidateRadius = math.max(100, radius + radiusOffset)
            local x = center.x + math.cos(candidateAngle) * candidateRadius
            local y = center.y + math.sin(candidateAngle) * candidateRadius
            local pos = FindGroundPosition(navAreas, x, y, zHint, zHint and 260 or nil)

            if pos and IsFarEnough(pos, occupied, minDistance) then
                occupied[#occupied + 1] = pos
                return pos
            end
        end
    end

    return nil
end

local function PlaceRandomNodes(nodes, navAreas, center, mapRadius, occupied, class, count, minRadius, maxRadius, minDistance, zCompensation)
    local placed = 0
    local attempts = 0
    local maxAttempts = count * 30

    while placed < count and attempts < maxAttempts do
        attempts = attempts + 1

        local angle = math.Rand(0, 360)
        local radius = math.Rand(minRadius, maxRadius)
        local radians = math.rad(angle)
        local x = center.x + math.cos(radians) * radius
        local y = center.y + math.sin(radians) * radius

        local pos = FindGroundPosition(navAreas, x, y, nil, nil)
        if not pos or not IsFarEnough(pos, occupied, minDistance) then continue end

        local nodePos = pos + Vector(0, 0, zCompensation or 0)
        occupied[#occupied + 1] = nodePos
        AddEntityNode(nodes, class, nodePos, 0, class, 0, 0, "")
        placed = placed + 1
    end

    if placed < count then
        print(string.format("[BookDota] Autogen: placed %d/%d %s nodes", placed, count, class))
    end

    return placed
end

-- =========================================================
-- MAIN GENERATOR
-- =========================================================
local function BuildLaneDefinitions(isDefense, lineCount, laneOffset)
    local layouts

    if isDefense then
        layouts = {
            [1] = {
                { id = "mid", offset = 0 },
            },
            [2] = {
                { id = "easy", offset = 0.5 },
                { id = "hard", offset = -0.5 },
            },
            [3] = {
                { id = "easy", offset = 1 },
                { id = "mid", offset = 0 },
                { id = "hard", offset = -1 },
            },
            [4] = {
                { id = "easy", offset = 1.5 },
                { id = "mid", offset = 0.5 },
                { id = "hard", offset = -0.5 },
                { id = "fountain", offset = -1.5 },
            },
        }
    else
        layouts = {
            [1] = {
                { id = "mid", offset = 0 },
            },
            [2] = {
                { id = "top", offset = 0.5 },
                { id = "bot", offset = -0.5 },
            },
            [3] = {
                { id = "top", offset = 1 },
                { id = "mid", offset = 0 },
                { id = "bot", offset = -1 },
            },
        }
    end

    local source = layouts[lineCount]
    if not source then return nil end

    local result = {}
    for _, lane in ipairs(source) do
        result[#result + 1] = {
            id = lane.id,
            offset = lane.offset * laneOffset,
        }
    end

    return result
end

function BOOK_DOTA:BuildFallbackSpawns(requestedLineCount)
    local isDefense = BOOK_DOTA.GAME_MODE == 4
    local maxLineCount = isDefense and 4 or 3
    local defaultLineCount = isDefense
        and CFG.DEFAULT_LANE_COUNT_DEFENSE
        or CFG.DEFAULT_LANE_COUNT_NORMAL
    local lineCount = math.floor(tonumber(requestedLineCount) or defaultLineCount)
    lineCount = Clamp(lineCount, 1, maxLineCount)

    local nodes = {}
    local navAreas = GetNavAreas()
    local center, mapRadius = GetMapGeometry(navAreas)

    local axis = Vector(math.cos(math.rad(135)), math.sin(math.rad(135)), 0)
    axis:Normalize()

    local direInfo, radiantInfo = SelectBaseAreas(navAreas, center, axis)

    local direBase
    local radiantBase

    if direInfo and radiantInfo then
        direBase = FindGroundPosition(
            navAreas,
            direInfo.center.x,
            direInfo.center.y,
            direInfo.center.z,
            240
        )
        radiantBase = FindGroundPosition(
            navAreas,
            radiantInfo.center.x,
            radiantInfo.center.y,
            radiantInfo.center.z,
            240
        )
    end

    -- Fallback base anchors for maps without navmesh.
    if not direBase or not radiantBase then
        local baseRadius = math.min(mapRadius * 0.72, 4500)
        direBase = FindGroundPosition(
            navAreas,
            center.x + axis.x * baseRadius,
            center.y + axis.y * baseRadius,
            nil,
            nil
        )
        radiantBase = FindGroundPosition(
            navAreas,
            center.x - axis.x * baseRadius,
            center.y - axis.y * baseRadius,
            nil,
            nil
        )
        direInfo = nil
        radiantInfo = nil
    end

    if not direBase or not radiantBase then
        print("[BookDota] Autogen: could not find safe ground for both team bases")
        return nodes
    end

    local forward = radiantBase - direBase
    forward.z = 0
    if forward:LengthSqr() < 1 then
        print("[BookDota] Autogen: team base positions are too close")
        return nodes
    end
    forward:Normalize()

    local side = Vector(-forward.y, forward.x, 0)
    local laneOffset = Clamp(mapRadius * CFG.LANE_OFFSET_FACTOR, CFG.LANE_OFFSET_MIN, CFG.LANE_OFFSET_MAX)

    print(string.format(
        "[BookDota] Autogen: navAreas=%d center=%s radius=%.0f dire=%s radiant=%s laneOffset=%.0f",
        #navAreas,
        tostring(center),
        mapRadius,
        tostring(direBase),
        tostring(radiantBase),
        laneOffset
    ))

    local occupied = {}
    local function Reserve(pos)
        occupied[#occupied + 1] = pos
    end

    Reserve(direBase)
    Reserve(radiantBase)

    local teams = {
        { id = 2, suffix = "dire", base = direBase, enemyBase = radiantBase, direction = forward },
        { id = 3, suffix = "radiant", base = radiantBase, enemyBase = direBase, direction = -forward },
    }

    -- =====================================================
    -- BUILD THE REQUESTED NUMBER OF CONNECTED LANES
    -- Normal: top / mid / bot.
    -- Defense: easy / mid / hard / fountain.
    -- =====================================================
    local laneDefs = BuildLaneDefinitions(isDefense, lineCount, laneOffset)
    if not laneDefs or #laneDefs ~= lineCount then
        print("[BookDota] Autogen: invalid lane layout")
        return nodes
    end

    print(string.format(
        "[BookDota] Autogen: generating %d lane(s), mode=%s",
        lineCount,
        isDefense and "defense" or "normal"
    ))

    local routes = {}

    for _, laneDef in ipairs(laneDefs) do
        local route

        if direInfo and radiantInfo then
            local areaPath = FindNavPath(
                direInfo.area,
                radiantInfo.area,
                direBase,
                radiantBase,
                laneDef.offset,
                mapRadius
            )
            route = DensifyAreaPath(navAreas, areaPath)
        end

        if not route then
            route = BuildTraceRoute(navAreas, direBase, radiantBase, laneDef.offset)
        end

        if route and #route >= 2 then
            routes[laneDef.id] = route
            print(string.format(
                "[BookDota] Autogen: lane %s route points=%d length=%.0f height=%.0f",
                laneDef.id,
                #route,
                GetRouteLength(route),
                math.abs(route[#route].z - route[1].z)
            ))
        else
            print("[BookDota] Autogen: FAILED to build lane route " .. laneDef.id)
        end
    end

    -- The central route is also used as a geometric reference when the
    -- selected layout has no lane named "mid" (for example, a 2-lane map).
    if not routes.mid then
        local centerPath

        if direInfo and radiantInfo then
            local areaPath = FindNavPath(
                direInfo.area,
                radiantInfo.area,
                direBase,
                radiantBase,
                0,
                mapRadius
            )
            centerPath = DensifyAreaPath(navAreas, areaPath)
        end

        routes.mid = centerPath or BuildTraceRoute(navAreas, direBase, radiantBase, 0)
    end

    if not routes.mid or #routes.mid < 2 then
        print("[BookDota] Autogen: central reference route is mandatory; generation aborted")
        return {}
    end

    -- If a requested lane could not be traced, derive it from the central
    -- route using its own lateral offset. As a final safety net, keep an
    -- independent waypoint chain for every selected lane.
    for _, laneDef in ipairs(laneDefs) do
        if routes[laneDef.id] then continue end

        local derivedRoute
        if math.abs(laneDef.offset) > 1 then
            derivedRoute = BuildParallelRoute(navAreas, routes.mid, laneDef.offset)
        end

        if derivedRoute then
            routes[laneDef.id] = derivedRoute
            print("[BookDota] Autogen: " .. laneDef.id .. " lane derived from mid route")
        else
            routes[laneDef.id] = table.Copy(routes.mid)
            print("[BookDota] Autogen WARNING: " .. laneDef.id .. " uses mid-route geometry")
        end
    end

    -- =====================================================
    -- TEAM BASES: FOUNTAIN, PLAYER SPAWN, FORGE, FOUNTAIN TOWER
    -- =====================================================
    local towerPositions = {}

    for _, team in ipairs(teams) do
        local basePos = team.base
        local baseDirection = team.direction
        local baseSide = Vector(-baseDirection.y, baseDirection.x, 0)

        AddEntityNode(nodes, "thaum_fountain", basePos, team.id, "thaum_fountain", 0, 32, "")
        Reserve(basePos)

        local playerPos = FindGroundPosition(
            navAreas,
            basePos.x + baseSide.x * 125,
            basePos.y + baseSide.y * 125,
            basePos.z,
            180
        ) or (basePos + baseSide * 125)

        nodes[#nodes + 1] = MakeNode("ent_book_dota_spawn", playerPos, Angle(0, baseDirection:Angle().y, 0), {
            team = team.id,
            role = "any",
            priority = 0,
        })
        Reserve(playerPos)

        local forgePos = FindGroundPosition(
            navAreas,
            basePos.x - baseSide.x * 210,
            basePos.y - baseSide.y * 210,
            basePos.z,
            220
        )

        if forgePos then
            AddEntityNode(nodes, "thaum_forge", forgePos, team.id, "thaum_forge", 0, 32, "")
            Reserve(forgePos)
        else
            print("[BookDota] Autogen: no safe forge position for team " .. team.id)
        end

        local fountainTowerPos = FindGroundPosition(
            navAreas,
            basePos.x + baseDirection.x * 260,
            basePos.y + baseDirection.y * 260,
            basePos.z,
            220
        )

        if fountainTowerPos then
            AddEntityNode(
                nodes,
                "thaum_tower",
                fountainTowerPos,
                team.id,
                "thaum_tower",
                0,
                32,
                "fountain_" .. team.suffix .. ":1"
            )
            Reserve(fountainTowerPos)
            towerPositions[#towerPositions + 1] = fountainTowerPos
        end
    end

    -- =====================================================
    -- LANE WAYPOINTS, CREEP SPAWNS AND THREE TOWER TIERS
    -- Each team's path is ordered from its own throne to enemy throne.
    -- =====================================================
    local laneWaypointCounts = {}

    for _, laneDef in ipairs(laneDefs) do
        local route = routes[laneDef.id]
        if not route then continue end

        for _, team in ipairs(teams) do
            local directedRoute = team.id == 2 and route or ReverseRoute(route)
            local laneId = laneDef.id .. "_" .. team.suffix
            local teamSide = Vector(-team.direction.y, team.direction.x, 0)
            local totalLength = GetRouteLength(directedRoute)

            -- Keep waypoint spacing regular. Route points are already
            -- ground-checked and adjacent points have bounded Z changes.
            local waypointCount = math.max(2, math.ceil(totalLength / CFG.WAYPOINT_SPACING))
            local lastWaypoint

            for order = 0, waypointCount do
                local fraction = order / waypointCount
                local point = GetRoutePoint(directedRoute, fraction)
                if point then
                    if not lastWaypoint or lastWaypoint:DistToSqr(point) > 110 * 110 then
                        AddWaypoint(nodes, laneId, order, point)
                        laneWaypointCounts[laneId] = (laneWaypointCounts[laneId] or 0) + 1
                        Reserve(point)
                        lastWaypoint = point
                    end
                end
            end

            -- Two independent lane creep spawn nodes per team and lane.
            local spawnCenter = GetRoutePoint(directedRoute, 0.035) or team.base
            local meleePos = FindGroundPosition(
                navAreas,
                spawnCenter.x + teamSide.x * 70,
                spawnCenter.y + teamSide.y * 70,
                spawnCenter.z,
                180
            ) or (spawnCenter + teamSide * 70)
            local rangedPos = FindGroundPosition(
                navAreas,
                spawnCenter.x - teamSide.x * 70,
                spawnCenter.y - teamSide.y * 70,
                spawnCenter.z,
                180
            ) or (spawnCenter - teamSide * 70)

            if meleePos then
                AddEntityNode(nodes, "book_dota_creep_lane_melee", meleePos, team.id,
                    "book_dota_creep_lane_melee", 30, 60, laneId)
                Reserve(meleePos)
            end

            if rangedPos then
                AddEntityNode(nodes, "book_dota_creep_lane_ranged", rangedPos, team.id,
                    "book_dota_creep_lane_ranged", 30, 60, laneId)
                Reserve(rangedPos)
            end

            -- Place three towers from this team's base toward the
            -- middle of the map. Fractions never cross the center line:
            -- Dire uses 0.16/0.31/0.46, Radiant's reversed route uses
            -- the mirrored half of the same lane.
            for tier, fraction in ipairs(CFG.TOWER_FRACTIONS) do
                local centerPoint = GetRoutePoint(directedRoute, fraction)
                if not centerPoint then
                    print(string.format(
                        "[BookDota] Autogen ERROR: missing route point for %s tier %d",
                        laneId,
                        tier
                    ))
                    continue
                end

                local beforePoint = GetRoutePoint(directedRoute, math.max(0, fraction - 0.01))
                local afterPoint = GetRoutePoint(directedRoute, math.min(1, fraction + 0.01))
                local tangent = (afterPoint or centerPoint) - (beforePoint or centerPoint)
                tangent.z = 0

                if tangent:LengthSqr() < 1 then
                    tangent = team.direction
                else
                    tangent:Normalize()
                end

                local laneSide = Vector(-tangent.y, tangent.x, 0)
                local towerPos

                -- Try the route point first, then small lateral/longitudinal
                -- offsets. Unlike the old 260-500 unit offsets, these keep
                -- towers close to their lane and on the correct side.
                local candidates = {
                    { 0, 0 },
                    { 120, 0 }, { -120, 0 },
                    { 0, 120 }, { 0, -120 },
                    { 200, 0 }, { -200, 0 },
                    { 0, 200 }, { 0, -200 },
                    { 280, 0 }, { -280, 0 },
                    { 0, 280 }, { 0, -280 },
                }

                for _, offset in ipairs(candidates) do
                    local x = centerPoint.x + laneSide.x * offset[1] + tangent.x * offset[2]
                    local y = centerPoint.y + laneSide.y * offset[1] + tangent.y * offset[2]
                    local candidate = FindGroundPosition(
                        navAreas,
                        x,
                        y,
                        centerPoint.z,
                        180
                    )

                    if not candidate then continue end

                    local separated = true
                    for _, existing in ipairs(towerPositions) do
                        if candidate:DistToSqr(existing) < CFG.TOWER_MIN_DISTANCE ^ 2 then
                            separated = false
                            break
                        end
                    end

                    if separated then
                        towerPos = candidate
                        break
                    end
                end

                -- Route points themselves were ground-checked during route
                -- construction. Use one as the final fallback so a lane
                -- never silently loses one of its three required towers.
                if not towerPos then
                    local separated = true
                    for _, existing in ipairs(towerPositions) do
                        if centerPoint:DistToSqr(existing) < CFG.TOWER_MIN_DISTANCE ^ 2 then
                            separated = false
                            break
                        end
                    end

                    if separated then
                        towerPos = centerPoint
                    end
                end

                if towerPos then
                    AddEntityNode(
                        nodes,
                        "thaum_tower",
                        towerPos,
                        team.id,
                        "thaum_tower",
                        0,
                        32,
                        laneId .. ":" .. tier
                    )
                    Reserve(towerPos)
                    towerPositions[#towerPositions + 1] = towerPos

                    print(string.format(
                        "[BookDota] Autogen: placed tower %s tier=%d at %s",
                        laneId,
                        tier,
                        tostring(towerPos)
                    ))

                    -- Defense mode uses guard spawn nodes to place allied
                    -- defenders around the Radiant side's outer lane towers.
                    if team.id == 3 and tier == 1 then
                        local guardPos = FindGroundPosition(
                            navAreas,
                            towerPos.x + side.x * 190,
                            towerPos.y + side.y * 190,
                            towerPos.z,
                            180
                        )

                        if guardPos then
                            nodes[#nodes + 1] = MakeNode(
                                "ent_book_dota_guard_spawn",
                                guardPos,
                                Angle(0, 0, 0),
                                {
                                    team = 3,
                                    spawnclass = "book_dota_creep_lane_melee",
                                    guard_count = 2,
                                    radius = 100,
                                }
                            )
                            Reserve(guardPos)
                        end
                    end
                else
                    print(string.format(
                        "[BookDota] Autogen ERROR: unable to place required tower %s tier %d without overlap",
                        laneId,
                        tier
                    ))
                end
            end
        end
    end

    -- Verify all six independent team/lane waypoint chains.
    for _, laneDef in ipairs(laneDefs) do
        for _, team in ipairs(teams) do
            local laneId = laneDef.id .. "_" .. team.suffix
            local count = laneWaypointCounts[laneId] or 0
            print(string.format(
                "[BookDota] Autogen: waypoint chain %-14s team=%d points=%d",
                laneId,
                team.id,
                count
            ))
        end
    end

    -- =====================================================
    -- RUNES: two points around the middle of the central lane
    -- =====================================================
    do
        local midRoute = routes.mid
        local midPoint = GetRoutePoint(midRoute, 0.5)
        if midPoint then
            for index, sign in ipairs({ -1, 1 }) do
                local pos = FindGroundPosition(
                    navAreas,
                    midPoint.x + side.x * 300 * sign,
                    midPoint.y + side.y * 300 * sign,
                    midPoint.z,
                    200
                )

                if pos then
                    -- Keep the rune's elevated spawn origin used by the
                    -- entity spawner's additional +35 unit placement offset.
                    local runeNodePos = pos + Vector(0, 0, 35)
                    AddEntityNode(nodes, "ent_book_dota_rune", runeNodePos, 0,
                        "ent_book_dota_rune", 120, 60, "")
                    Reserve(runeNodePos)
                end
            end
        end
    end

    -- =====================================================
    -- ROSHAN: central neutral area, away from the lane itself
    -- =====================================================
    do
        local midPoint = GetRoutePoint(routes.mid, 0.5)
        if midPoint then
            local roshanPos = FindPlacement(
                navAreas,
                midPoint,
                90,
                math.max(500, mapRadius * 0.20),
                occupied,
                650,
                midPoint.z
            )

            if roshanPos then
                AddEntityNode(nodes, "book_dota_creep_roshan", roshanPos, 0,
                    "book_dota_creep_roshan", 300, 300, "")
            end
        end
    end

    -- =====================================================
    -- NEUTRAL CAMPS
    -- =====================================================
    local neutralAngles = { -30, 30, 90, 150, 210, 270 }
    local neutralClasses = {
        "book_dota_creep_melee",
        "book_dota_creep_melee",
        "book_dota_creep_ranged",
        "book_dota_creep_melee",
        "book_dota_creep_ranged",
        "book_dota_creep_melee",
    }

    local neutralCampPositions = {}
    local neutralCampPositionSet = {}

    for index, angle in ipairs(neutralAngles) do
        local pos = FindPlacement(
            navAreas,
            center,
            angle,
            mapRadius * 0.43,
            occupied,
            CFG.NEUTRAL_MIN_DISTANCE,
            nil
        )

        if pos then
            local class = neutralClasses[index]
            AddEntityNode(nodes, class, pos, 0, class, 60, 60, "")
            neutralCampPositions[#neutralCampPositions + 1] = pos
            neutralCampPositionSet[pos] = true
        end
    end

    -- =====================================================
    -- NEUTRAL OBJECTIVES / UTILITY STRUCTURES
    -- Place them on nearby valid ground, not at arbitrary Z coordinates.
    -- =====================================================
    local function PlaceStructure(class, angle, radius, minDistance)
        local pos = FindPlacement(
            navAreas,
            center,
            angle,
            radius,
            occupied,
            minDistance or CFG.STRUCTURE_MIN_DISTANCE,
            nil
        )

        if not pos then
            print("[BookDota] Autogen: no safe position for " .. class)
            return nil
        end

        AddEntityNode(nodes, class, pos, 0, class, 0, 32, "")
        return pos
    end

    -- Paired portals, altars and sanctuaries.
    PlaceStructure("thaum_portal", 45, mapRadius * 0.48, 420)
    PlaceStructure("thaum_portal", 225, mapRadius * 0.48, 420)

    PlaceStructure("thaum_altar", 0, mapRadius * 0.34, 360)
    PlaceStructure("thaum_altar", 180, mapRadius * 0.34, 360)

    PlaceStructure("thaum_sanctum", 90, mapRadius * 0.40, 360)
    PlaceStructure("thaum_sanctum", 270, mapRadius * 0.40, 360)

    -- Watchers and outposts around the central battlefield.
    for _, angle in ipairs({ -35, 35, 145, 215 }) do
        PlaceStructure("thaum_observer", angle, mapRadius * 0.30, 300)
    end

    -- Outposts belong in the two jungle sectors opposite the team bases.
    -- The base-to-base axis separates the lanes; its perpendicular points
    -- toward the two opposite corners (e.g. top-left and bottom-right).
    -- Prefer valid ground close to a neutral camp, but do not place the
    -- outpost directly on the camp or on another gameplay structure.
    local outpostRadius = mapRadius * 0.52
    local outpostTargets = {
        center + side * outpostRadius,
        center - side * outpostRadius,
    }

    local function FindOutpostPosition(target)
        local bestPos
        local bestScore

        local occupiedWithoutCamps = {}
        for _, other in ipairs(occupied) do
            if not neutralCampPositionSet[other] then
                occupiedWithoutCamps[#occupiedWithoutCamps + 1] = other
            end
        end

        local rings = { 0, 220, 420, 620, 820 }
        local angles = { 0, 45, 90, 135, 180, 225, 270, 315 }

        for _, ring in ipairs(rings) do
            for _, angle in ipairs(angles) do
                local radians = math.rad(angle)
                local x = target.x + math.cos(radians) * ring
                local y = target.y + math.sin(radians) * ring
                local candidate = FindGroundPosition(navAreas, x, y, target.z, 320)

                if not candidate then continue end
                if not IsFarEnough(candidate, occupiedWithoutCamps, 300) then continue end

                local nearestCampDistance
                for _, campPos in ipairs(neutralCampPositions) do
                    local distance = candidate:Distance(campPos)
                    if not nearestCampDistance or distance < nearestCampDistance then
                        nearestCampDistance = distance
                    end
                end

                -- A nearby neutral camp is a strong signal that this is a
                -- jungle location. Keep enough room for both entities.
                if not nearestCampDistance or nearestCampDistance < 280 or nearestCampDistance > 1150 then
                    continue
                end

                local score = candidate:Distance(target)
                    + math.abs(nearestCampDistance - 650) * 0.55

                if not bestScore or score < bestScore then
                    bestScore = score
                    bestPos = candidate
                end
            end
        end

        if bestPos then
            occupied[#occupied + 1] = bestPos
        end

        return bestPos
    end

    for _, target in ipairs(outpostTargets) do
        local pos = FindOutpostPosition(target)

        if pos then
            AddEntityNode(nodes, "thaum_avanpost", pos, 0, "thaum_avanpost", 0, 32, "")
            print(string.format(
                "[BookDota] Autogen: outpost placed at %s near neutral camp",
                tostring(pos)
            ))
        else
            print("[BookDota] Autogen: no valid jungle position for outpost near " .. tostring(target))
        end
    end

    -- =====================================================
    -- TREES AND ROCKS: last, so they cannot occupy gameplay positions.
    -- =====================================================
    PlaceRandomNodes(
        nodes, navAreas, center, mapRadius, occupied,
        "book_dota_tree",
        CFG.TREE_COUNT,
        mapRadius * 0.16,
        mapRadius * 0.82,
        CFG.TREE_MIN_DISTANCE,
        35
    )

    PlaceRandomNodes(
        nodes, navAreas, center, mapRadius, occupied,
        "book_dota_rock",
        CFG.ROCK_COUNT,
        mapRadius * 0.24,
        mapRadius * 0.86,
        CFG.ROCK_MIN_DISTANCE,
        10
    )

    print(string.format(
        "[BookDota] Autogen complete: %d nodes, %d nav areas, lanes=%d",
        #nodes,
        #navAreas,
        table.Count(routes)
    ))

    return nodes
end

-- =========================================================
-- ENSURE / AUTO-GENERATE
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
        game.GetMap(),
        #nodes
    ))

    return true
end

hook.Add("InitPostEntity", "BookDota_ZZAutogenSpawns", function()
    timer.Simple(0, function()
        if BOOK_DOTA._spawnsAlreadyLoaded then return end
        if file.Exists(GetMapFile(), "DATA") then return end
        BOOK_DOTA:EnsureMapSpawns()
    end)
end)

-- =========================================================
-- ADMIN REGEN COMMAND
-- =========================================================
concommand.Add("bookdota_regen_spawns", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only.")
        return
    end

    local isDefense = BOOK_DOTA.GAME_MODE == 4
    local maxLineCount = isDefense and 4 or 3
    local defaultLineCount = isDefense
        and CFG.DEFAULT_LANE_COUNT_DEFENSE
        or CFG.DEFAULT_LANE_COUNT_NORMAL
    local requestedLineCount
    local force = false

    -- Syntax accepts both:
    -- bookdota_regen_spawns force 2
    -- bookdota_regen_spawns 2 force
    for _, argument in ipairs(args or {}) do
        local value = string.lower(tostring(argument))
        if value == "force" then
            force = true
        elseif tonumber(value) then
            if requestedLineCount then
                local message = "[Dota] Specify only one lane count (1-" .. maxLineCount .. ")."
                if IsValid(ply) then ply:ChatPrint(message) else print(message) end
                return
            end

            requestedLineCount = tonumber(value)
        else
            local message = string.format(
                "[Dota] Usage: bookdota_regen_spawns [force] [1-%d]",
                maxLineCount
            )
            if IsValid(ply) then ply:ChatPrint(message) else print(message) end
            return
        end
    end

    if requestedLineCount then
        if requestedLineCount ~= math.floor(requestedLineCount)
            or requestedLineCount < 1
            or requestedLineCount > maxLineCount then
            local message = string.format(
                "[Dota] Invalid lane count. Current mode allows 1-%d lane(s).",
                maxLineCount
            )
            if IsValid(ply) then ply:ChatPrint(message) else print(message) end
            return
        end
    else
        requestedLineCount = defaultLineCount
    end

    EnsureDir()

    local path = GetMapFile()

    if file.Exists(path, "DATA") and not force then
        local message = string.format(
            "[Dota] Spawn file already exists. Use 'bookdota_regen_spawns force %d' to overwrite it.",
            requestedLineCount
        )
        if IsValid(ply) then ply:ChatPrint(message) else print(message) end
        return
    end

    local nodes = BOOK_DOTA:BuildFallbackSpawns(requestedLineCount)
    if #nodes == 0 then
        local message = "[Dota] Autogen failed: no valid route or ground found."
        if IsValid(ply) then ply:ChatPrint(message) else print(message) end
        return
    end

    file.Write(path, util.TableToJSON(nodes, true))

    -- Remove entities created by the previous spawn nodes before replacing
    -- those nodes. This prevents old towers/creeps/structures from remaining
    -- beside the newly generated layout.
    local function RemoveNodeSpawns(node)
        if not IsValid(node) then return end

        for _, spawned in ipairs(node._spawnedEnts or {}) do
            if IsValid(spawned) then spawned:Remove() end
        end

        for _, spawned in ipairs(node._guardEnts or {}) do
            if IsValid(spawned) then spawned:Remove() end
        end

        local nodeIndex = node:EntIndex()
        for _, ent in ipairs(ents.GetAll()) do
            if IsValid(ent) and ent.HomeNodeIndex == nodeIndex then
                ent:Remove()
            end
        end
    end

    for _, class in ipairs({
        "ent_book_dota_ent_spawn",
        "ent_book_dota_guard_spawn",
    }) do
        for _, node in ipairs(ents.FindByClass(class)) do
            RemoveNodeSpawns(node)
        end
    end

    if BOOK_DOTA.ClearSpawnNodes then BOOK_DOTA:ClearSpawnNodes() end

    local loaded = BOOK_DOTA.LoadSpawns and BOOK_DOTA:LoadSpawns() or 0

    -- InitPostEntity has already fired by the time an admin runs this
    -- command, so explicitly activate the new entity spawn nodes.
    timer.Simple(0, function()
        if not BOOK_DOTA.SpawnFromNode then return end
        for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
            if IsValid(node) then
                BOOK_DOTA.SpawnFromNode(node)
            end
        end
    end)

    local message = string.format(
        "[Dota] Generated %d nodes for '%s' (%d loaded, preset=%s, lanes=%d)",
        #nodes,
        game.GetMap(),
        loaded,
        BOOK_DOTA.GAME_MODE == 4 and "defense" or "normal",
        requestedLineCount
    )
    if IsValid(ply) then ply:ChatPrint(message) else print(message) end
end)
