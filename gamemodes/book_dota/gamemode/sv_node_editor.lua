BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_NodeEditor_Request")
util.AddNetworkString("BookDota_NodeEditor_Open")
util.AddNetworkString("BookDota_NodeEditor_Save")

local NODE_FIELDS = {
    ent_book_dota_spawn = {
        {"TeamId", "Team", "int"},
        {"RoleId", "Role", "string"},
        {"Priority", "Priority", "int"},
    },
    ent_book_dota_ent_spawn = {
        {"SpawnClass", "Spawn class", "string"},
        {"RespawnTime", "Respawn time", "float"},
        {"SpawnRadius", "Spawn radius", "float"},
        {"TeamId", "Team", "int"},
        {"SpawnLane", "Lane", "string"},
        {"PadJumpPower", "Pad jump power", "float"},
        {"PadHorizBoost", "Pad horizontal boost", "float"},
        {"PadPushForce", "Pad push force", "float"},
        {"PadUpBoost", "Pad up boost", "float"},
        {"PadSpeedPercent", "Pad speed percent", "float"},
        {"PadDuration", "Pad duration", "float"},
        {"PadCooldown", "Pad cooldown", "float"},
        {"PadTriggerRadius", "Pad trigger radius", "float"},
    },
    ent_book_dota_waypoint = {
        {"LaneId", "Lane ID", "string"},
        {"Order", "Order", "int"},
    },
    ent_book_dota_guard_spawn = {
        {"TeamId", "Team", "int"},
        {"SpawnClass", "Spawn class", "string"},
        {"GuardCount", "Guard count", "int"},
        {"SpawnRadius", "Spawn radius", "float"},
    },
}

local function IsAdmin(ply)
    return IsValid(ply) and ply:IsPlayer() and (ply:IsAdmin() or ply:IsSuperAdmin())
end

local function IsNode(ent)
    return IsValid(ent) and NODE_FIELDS[ent:GetClass()] ~= nil
end

local function GetNodeSnapshot(ent)
    if not IsNode(ent) then return nil end

    local fields = {
        { key = "Position", label = "Position (x y z)", kind = "vector", value = tostring(ent:GetPos()) },
        { key = "Angles", label = "Angles (p y r)", kind = "angle", value = tostring(ent:GetAngles()) },
    }

    for _, def in ipairs(NODE_FIELDS[ent:GetClass()]) do
        local getter = "Get" .. def[1]
        if isfunction(ent[getter]) then
            local value = ent[getter](ent)
            fields[#fields + 1] = {
                key = def[1],
                label = def[2],
                kind = def[3],
                value = tostring(value == nil and "" or value),
            }
        end
    end

    return {
        class = ent:GetClass(),
        index = ent:EntIndex(),
        fields = fields,
    }
end

local function ParseTriplet(value)
    local nums = {}
    for part in string.gmatch(tostring(value or ""), "[-+]?[%d%.]+") do
        nums[#nums + 1] = tonumber(part)
    end
    if #nums < 3 then return nil end
    return nums[1], nums[2], nums[3]
end

local function ApplyNodeValues(ent, values)
    if not IsNode(ent) or not istable(values) then return false end

    local class = ent:GetClass()
    local allowed = {}
    for _, def in ipairs(NODE_FIELDS[class]) do allowed[def[1]] = def end

    if values.Position ~= nil then
        local x, y, z = ParseTriplet(values.Position)
        if x and y and z then ent:SetPos(Vector(x, y, z)) end
    end
    if values.Angles ~= nil then
        local p, y, r = ParseTriplet(values.Angles)
        if p and y and r then ent:SetAngles(Angle(p, y, r)) end
    end

    for key, raw in pairs(values) do
        local def = allowed[key]
        if not def then continue end

        local setter = "Set" .. key
        if not isfunction(ent[setter]) then continue end

        local value
        if def[3] == "int" then
            value = tonumber(raw)
            if not value then continue end
            value = math.floor(value)
        elseif def[3] == "float" then
            value = tonumber(raw)
            if not value then continue end
        else
            value = tostring(raw or "")
            if #value > 128 then continue end
        end

        if key == "RespawnTime" or key == "SpawnRadius" or key == "GuardRadius"
            or key == "PadJumpPower" or key == "PadHorizBoost" or key == "PadPushForce"
            or key == "PadUpBoost" or key == "PadSpeedPercent" or key == "PadDuration"
            or key == "PadCooldown" or key == "PadTriggerRadius" then
            value = math.Clamp(value, 0, 100000)
        elseif key == "Priority" then
            value = math.Clamp(value, -128, 127)
        elseif key == "TeamId" then
            value = math.Clamp(value, 0, 3)
        elseif key == "Order" then
            value = math.Clamp(value, 0, 32767)
        elseif key == "GuardCount" then
            value = math.Clamp(value, 1, 64)
        end

        ent[setter](ent, value)
    end

    return true
end

local function PrintCreepNodeData(ply, creep)
    local lines = {
        "===== DOTA CREEP NODE DATA =====",
        "Entity: " .. tostring(creep:GetClass()) .. " #" .. creep:EntIndex(),
        "CreepClass: " .. tostring(creep.CreepClass or creep:GetClass()),
        "Team: " .. tostring(creep.TeamIdAssign),
        "LaneMode: " .. tostring(creep.LaneMode),
        "LaneId: " .. tostring(creep.LaneId),
        "HomeNodeIndex: " .. tostring(creep.HomeNodeIndex),
        "Waypoint index: " .. tostring(creep._wpIndex),
    }

    local waypoints = creep.GetWaypoints and creep:GetWaypoints() or {}
    lines[#lines + 1] = "Waypoints in lane: " .. tostring(#waypoints)

    local current = creep.GetCurrentWaypoint and creep:GetCurrentWaypoint() or nil
    if IsValid(current) then
        lines[#lines + 1] = string.format(
            "Current waypoint: #%d | lane=%s | order=%s | pos=%s",
            current:EntIndex(),
            tostring(current.GetLaneId and current:GetLaneId() or "?"),
            tostring(current.GetOrder and current:GetOrder() or "?"),
            tostring(current:GetPos())
        )
    else
        lines[#lines + 1] = "Current waypoint: none"
    end

    local homeNode
    local homeIndex = tonumber(creep.HomeNodeIndex) or 0
    if homeIndex > 0 then
        local candidate = Entity(homeIndex)
        if IsValid(candidate) and candidate:GetClass() == "ent_book_dota_ent_spawn" then
            homeNode = candidate
        end
    end

    if not IsValid(homeNode) then
        local bestDist
        for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
            if not IsValid(node) then continue end
            local nodeClass = node.GetSpawnClass and node:GetSpawnClass() or ""
            local nodeTeam = node.GetTeamId and node:GetTeamId() or 0
            local nodeLane = node.GetSpawnLane and node:GetSpawnLane() or ""
            if nodeClass ~= creep.CreepClass then continue end
            if nodeTeam ~= 0 and nodeTeam ~= (tonumber(creep.TeamIdAssign) or 0) then continue end
            if creep.LaneId and creep.LaneId ~= "" and nodeLane ~= "" and nodeLane ~= creep.LaneId then continue end

            local dist = node:GetPos():DistToSqr(creep:GetPos())
            if not bestDist or dist < bestDist then
                bestDist = dist
                homeNode = node
            end
        end
    end

    if IsValid(homeNode) then
        lines[#lines + 1] = "---- Spawn node ----"
        lines[#lines + 1] = "Node index: " .. homeNode:EntIndex()
        lines[#lines + 1] = "Spawn class: " .. tostring(homeNode:GetSpawnClass())
        lines[#lines + 1] = "Respawn time: " .. tostring(homeNode:GetRespawnTime())
        lines[#lines + 1] = "Spawn radius: " .. tostring(homeNode:GetSpawnRadius())
        lines[#lines + 1] = "Spawn team: " .. tostring(homeNode:GetTeamId())
        lines[#lines + 1] = "Spawn lane: " .. tostring(homeNode:GetSpawnLane())
        lines[#lines + 1] = "Spawn position: " .. tostring(homeNode:GetPos())
        lines[#lines + 1] = "Spawned entities tracked: " .. tostring(table.Count(homeNode._spawnedEnts or {}))
    else
        lines[#lines + 1] = "Spawn node: not found"
    end

    lines[#lines + 1] = "================================"
    local output = table.concat(lines, "\n")
    print(output)
    if IsValid(ply) then
        ply:PrintMessage(HUD_PRINTCONSOLE, output .. "\n")
        ply:ChatPrint("[Dota] Creep node data printed to chat and console.")
        for _, line in ipairs(lines) do
            ply:ChatPrint(line)
        end
    end
end

local function FindLookTarget(ply)
    local eyePos = ply:EyePos()
    local aim = ply:GetAimVector()
    local best, bestDist = nil, 450 * 450

    for _, ent in ipairs(ents.FindInSphere(eyePos, 450)) do
        if not IsValid(ent) then continue end

        local class = ent:GetClass()
        local isNode = NODE_FIELDS[class] ~= nil
        local isCreep = ent.CreepClass ~= nil or string.StartWith(class, "book_dota_creep_")
        if not isNode and not isCreep then continue end

        local delta = ent:WorldSpaceCenter() - eyePos
        local distSqr = delta:LengthSqr()
        if distSqr < 1 or distSqr >= bestDist then continue end
        if aim:Dot(delta:GetNormalized()) < 0.85 then continue end

        local wall = util.TraceLine({
            start = eyePos,
            endpos = ent:WorldSpaceCenter(),
            filter = ply,
            mask = MASK_SOLID_BRUSHONLY,
        })
        if wall.Hit then continue end

        best = ent
        bestDist = distSqr
    end

    return best
end

net.Receive("BookDota_NodeEditor_Request", function(_, ply)
    if not IsAdmin(ply) then return end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or wep:GetClass() ~= "weapon_book_dota_spawner" then return end

    local ent = FindLookTarget(ply)
    if not IsValid(ent) then
        ply:ChatPrint("[Dota] No editable node or creep under your crosshair.")
        return
    end

    if ent.CreepClass ~= nil or string.StartWith(ent:GetClass(), "book_dota_creep_") then
        PrintCreepNodeData(ply, ent)
        return
    end

    local snapshot = GetNodeSnapshot(ent)
    if not snapshot then
        ply:ChatPrint("[Dota] This entity is not a spawn node.")
        return
    end

    net.Start("BookDota_NodeEditor_Open")
        net.WriteEntity(ent)
        net.WriteTable(snapshot)
    net.Send(ply)
end)

net.Receive("BookDota_NodeEditor_Save", function(_, ply)
    if not IsAdmin(ply) then return end
    local ent = net.ReadEntity()
    local values = net.ReadTable()
    if not IsValid(ent) or ply:EyePos():DistToSqr(ent:WorldSpaceCenter()) > 1000 * 1000 then return end
    if not ApplyNodeValues(ent, values) then return end

    if ent:GetClass() == "ent_book_dota_ent_spawn" then
        timer.Remove("BookDota_NodeRespawn_" .. ent:EntIndex())
        for _, spawned in pairs(ent._spawnedEnts or {}) do
            if IsValid(spawned) then spawned:Remove() end
        end
        ent._spawnedEnts = {}
        timer.Simple(0.1, function()
            if IsValid(ent) and BOOK_DOTA.SpawnFromNode then
                BOOK_DOTA.SpawnFromNode(ent)
            end
        end)
    elseif ent:GetClass() == "ent_book_dota_waypoint" then
        for _, creep in ipairs(ents.GetAll()) do
            if IsValid(creep) and creep.CreepClass ~= nil then
                creep._waypoints = nil
            end
        end
    end

    if BOOK_DOTA.SaveSpawns then
        local count, path = BOOK_DOTA:SaveSpawns()
        ply:ChatPrint(string.format("[Dota] Node updated and saved (%d nodes): %s", count or 0, path or "?"))
    else
        ply:ChatPrint("[Dota] Node updated.")
    end
end)
