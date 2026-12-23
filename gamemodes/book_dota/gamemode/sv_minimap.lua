-- =========================================================
-- BOOK DOTA MINIMAP - server snapshots
-- Sends map-wide markers so clients are not limited by PVS.
-- =========================================================

if not SERVER then return end

util.AddNetworkString("BookDota_Minimap_Update")

local NET_NAME = "BookDota_Minimap_Update"
local SEND_INTERVAL = 0.25
local STATIC_REFRESH = 5

local MARKER = {
    FOUNTAIN = 1,
    TOWER = 2,
    OUTPOST = 3,
    PORTAL = 4,
    ALTAR = 5,
    SANCTUM = 6,
    ROSHAN = 7,
    PLAYER = 8,
    CREEP = 9,
    WARD = 10,
    NEUTRAL_CAMP = 11,
    TREE = 12,
    ROCK = 13,
    WATCHER = 15,
    SPEED_PAD = 16,
    JUMP_PAD = 17,
    PUSHER_PAD = 18
}

local STATIC_CLASSES = {
    thaum_fountain = MARKER.FOUNTAIN,
    thaum_tower = MARKER.TOWER,
    thaum_avanpost = MARKER.OUTPOST,
    thaum_portal = MARKER.PORTAL,
    thaum_altar = MARKER.ALTAR,
    thaum_sanctum = MARKER.SANCTUM,
    thaum_throne = MARKER.TOWER,
    ent_book_dota_speedpad = MARKER.SPEED_PAD,
    ent_book_dota_jumppad = MARKER.JUMP_PAD,
    ent_book_dota_pusher = MARKER.PUSHER_PAD
}

local BOUNDS_CLASSES = {
    "thaum_fountain",
    "thaum_tower",
    "thaum_avanpost",
    "thaum_forge",
    "thaum_sanctum",
    "thaum_altar",
    "thaum_portal",
    "thaum_observer",
    "ent_book_dota_spawn",
    "ent_book_dota_ent_spawn",
    "ent_book_dota_waypoint",
    "ent_book_dota_speedpad",
    "ent_book_dota_jumppad"
}

local CREEP_CLASSES = {
    "book_dota_creep_lane_melee",
    "book_dota_creep_lane_ranged",
    "book_dota_creep_lane_catapult"
}

-- Neutral camps are map spawn nodes, not the creeps currently alive there.
local NEUTRAL_CAMP_CLASSES = {
    book_dota_creep_melee = true,
    book_dota_creep_ranged = true
}

local NEUTRAL_VISIT_RADIUS = 500
local neutralVisits = setmetatable({}, { __mode = "k" })

local staticMarkers = {}
local mapBounds = nil
local nextStaticRefresh = 0

local function GetEntityTeam(ent)
    if not IsValid(ent) then return 0 end

    if ent.GetTeamId then
        local team = tonumber(ent:GetTeamId()) or 0
        if team == 2 or team == 3 then return team end
    end

    local assigned = tonumber(ent.TeamIdAssign) or 0
    if assigned == 2 or assigned == 3 then return assigned end

    return 0
end

local function GetMarkerName(ent, fallback)
    if IsValid(ent) then
        local label = ent:GetNWString("BookDota_Label", "")
        if label ~= "" then return label end
        if ent:IsPlayer() then return ent:Nick() end
        if ent.PrintName and ent.PrintName ~= "" then return ent.PrintName end
    end
    return fallback or "Unknown"
end

local function BuildMapBounds()
    local minX, maxX = math.huge, -math.huge
    local minY, maxY = math.huge, -math.huge

    for _, class in ipairs(BOUNDS_CLASSES) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if not IsValid(ent) then continue end

            local pos = ent:GetPos()
            minX = math.min(minX, pos.x)
            maxX = math.max(maxX, pos.x)
            minY = math.min(minY, pos.y)
            maxY = math.max(maxY, pos.y)
        end
    end

    -- The playable area is defined by the same anchor radius as the
    -- boundary system, so the radar includes the whole allowed zone.
    local padding = 1600
    if BOOK_DOTA and BOOK_DOTA.CONFIG then
        padding = tonumber(BOOK_DOTA.CONFIG.BOUNDARY_MAX_DISTANCE) or padding
    end
    padding = math.max(padding, 300)

    if minX == math.huge then
        local world = game.GetWorld()
        if IsValid(world) then
            local ok, mins, maxs = pcall(world.GetModelBounds, world)
            if ok and isvector(mins) and isvector(maxs) then
                minX, minY = mins.x, mins.y
                maxX, maxY = maxs.x, maxs.y
            end
        end
    end

    if minX == math.huge then
        minX, minY = -8192, -8192
        maxX, maxY = 8192, 8192
        padding = 0
    end

    minX = minX - padding
    maxX = maxX + padding
    minY = minY - padding
    maxY = maxY + padding

    if maxX - minX < 1000 then
        local center = (maxX + minX) * 0.5
        minX, maxX = center - 500, center + 500
    end
    if maxY - minY < 1000 then
        local center = (maxY + minY) * 0.5
        minY, maxY = center - 500, center + 500
    end

    return {
        minX = minX,
        maxX = maxX,
        minY = minY,
        maxY = maxY
    }
end

local function BuildStaticMarkers()
    local result = {}

    for class, markerType in pairs(STATIC_CLASSES) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if not IsValid(ent) then continue end

            result[#result + 1] = {
                type = markerType,
                team = GetEntityTeam(ent),
                pos = ent:GetPos(),
                angle = 0,
                entityIndex = ent:EntIndex(),
                name = GetMarkerName(ent, ({
                    thaum_fountain = "Fountain",
                    thaum_tower = "Tower",
                    thaum_avanpost = "Outpost",
                    thaum_portal = "Portal",
                    thaum_altar = "Altar of Restoration",
                    thaum_sanctum = "Sanctum",
                    ent_book_dota_speedpad = "Speed Pad",
                    ent_book_dota_jumppad = "Jump Pad",
                    ent_book_dota_pusher = "Pusher Pad"
                })[class])
            }
        end
    end

    -- Roshan's marker is tied to his configured spawn node, not to the
    -- boss entity, so it remains visible while Roshan is dead/respawning.
    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if not IsValid(node) or not node.GetSpawnClass then continue end

        local spawnClass = node:GetSpawnClass()

        if spawnClass == "book_dota_creep_roshan" then
            result[#result + 1] = {
                type = MARKER.ROSHAN,
                team = 0,
                pos = node:GetPos(),
                angle = 0,
                entityIndex = node:EntIndex(),
                name = "Roshan"
            }
        elseif NEUTRAL_CAMP_CLASSES[spawnClass] then
            result[#result + 1] = {
                type = MARKER.NEUTRAL_CAMP,
                team = 0,
                pos = node:GetPos(),
                angle = 0,
                entityIndex = node:EntIndex(),
                name = "Neutral Camp",
                campID = node:EntIndex()
            }
        end
    end

    return result
end


local function BuildNatureMarkers()
    local result = {}

    -- Most map foliage/rocks are prop_* entities, but maps and addons use
    -- several different prop classes. Do not rely on a short hard-coded list.
    -- BSP baked static props are not exposed as Lua entities by GMod.
    local treeTokens = {
        "tree", "foliage", "bush", "shrub", "vegetation", "plant"
    }
    local rockTokens = {
        "rock", "boulder", "stone", "cliff", "pebble"
    }

    local function HasAnyToken(model, tokens)
        for _, token in ipairs(tokens) do
            if string.find(model, token, 1, true) then
                return true
            end
        end
        return false
    end

    for _, ent in ipairs(ents.GetAll()) do
        if not IsValid(ent) or ent:IsPlayer() then continue end

        local class = ent:GetClass() or ""
        local model = string.lower(ent:GetModel() or "")

        -- These are the gamemode's own entities, not prop_* entities.
        -- Detect them by their exact class so random model selection does
        -- not prevent them from appearing on the minimap.
        local isTree = class == "book_dota_tree"
        local isRock = class == "book_dota_rock"
        local isRockBorder = class == "book_dota_rock_border"

        -- Also support ordinary prop_* foliage/rock entities by model name.
        if not isTree and not isRock and not isRockBorder and string.sub(class, 1, 5) == "prop_" and model ~= "" then
            isTree = HasAnyToken(model, treeTokens)
            isRock = not isTree and HasAnyToken(model, rockTokens)
        end

        if not isTree and not isRock and not isRockBorder then continue end

        result[#result + 1] = {
            type = isRockBorder and MARKER.ROCK_BORDER or (isTree and MARKER.TREE or MARKER.ROCK),
            team = 0,
            pos = ent:GetPos(),
            angle = 0,
            entityIndex = ent:EntIndex(),
            name = isRockBorder and "Rock Border" or (isTree and "Tree" or "Rock")
        }
    end

    return result
end

local function GetNeutralMinuteIndex()
    local matchStart = GetGlobalFloat("bookdota_match_start", 0)
    if matchStart <= 0 then return nil end

    return math.floor(math.max(0, CurTime() - matchStart) / 60)
end

local function UpdateNeutralCampVisits()
    local minuteIndex = GetNeutralMinuteIndex()
    if minuteIndex == nil then return end

    local camps = {}
    for _, marker in ipairs(staticMarkers) do
        if marker.type == MARKER.NEUTRAL_CAMP then
            camps[#camps + 1] = marker
        end
    end
    if #camps == 0 then return end

    local visitRadiusSqr = NEUTRAL_VISIT_RADIUS * NEUTRAL_VISIT_RADIUS

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        local team = ply:Team()
        if (team ~= 2 and team ~= 3) or ply:GetNWBool("InLobby", false) then continue end

        local state = neutralVisits[ply]
        if not state or state.minute ~= minuteIndex then
            state = {
                minute = minuteIndex,
                camps = {}
            }
            neutralVisits[ply] = state
        end

        local playerPos = ply:GetPos()
        for _, camp in ipairs(camps) do
            local campID = camp.campID
            if campID and not state.camps[campID]
                and playerPos:DistToSqr(camp.pos) <= visitRadiusSqr then
                state.camps[campID] = true
            end
        end
    end
end

local function CollectDynamicMarkers()
    local result = {}

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end

        local team = ply:Team()
        if team ~= 2 and team ~= 3 then continue end
        if ply:GetNWBool("InLobby", false) then continue end

        result[#result + 1] = {
            type = MARKER.PLAYER,
            team = team,
            pos = ply:GetPos(),
            angle = ply:EyeAngles().y,
            entityIndex = ply:EntIndex(),
            name = ply:Nick(),
            player = ply
        }
    end

    for _, class in ipairs(CREEP_CLASSES) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if not IsValid(ent) or ent:Health() <= 0 then continue end

            local team = GetEntityTeam(ent)
            if team ~= 2 and team ~= 3 then continue end

            result[#result + 1] = {
                type = MARKER.CREEP,
                team = team,
                pos = ent:GetPos(),
                angle = 0,
                entityIndex = ent:EntIndex(),
                name = GetMarkerName(ent, "Lane Creep")
            }
        end
    end

    for _, ward in ipairs(ents.FindByClass("thaum_ward")) do
        if not IsValid(ward) then continue end

        local team = GetEntityTeam(ward)
        if team ~= 2 and team ~= 3 then continue end

        result[#result + 1] = {
            type = MARKER.WARD,
            team = team,
            pos = ward:GetPos(),
            angle = 0,
            entityIndex = ward:EntIndex(),
            name = GetMarkerName(ward, "Ward")
        }
    end

    -- Watchers are visible to both teams: friendly ownership is green on
    -- the minimap, while enemy and neutral watchers remain gray.
    for _, watcher in ipairs(ents.FindByClass("thaum_observer")) do
        if not IsValid(watcher) then continue end

        result[#result + 1] = {
            type = MARKER.WATCHER,
            team = GetEntityTeam(watcher),
            pos = watcher:GetPos(),
            angle = 0,
            entityIndex = watcher:EntIndex(),
            name = "Watcher"
        }
    end

    return result
end

local function SendMapToPlayer(ply, dynamicMarkers)
    if not IsValid(ply) then return end

    local ownTeam = ply:Team()
    if (ownTeam ~= 2 and ownTeam ~= 3) or ply:GetNWBool("InLobby", false) then return end
    if not mapBounds then return end

    local markers = {}
    local natureMarkers = {}

    local visitState = neutralVisits[ply]
    for _, marker in ipairs(staticMarkers) do
        if marker.type == MARKER.TREE or marker.type == MARKER.ROCK then
            natureMarkers[#natureMarkers + 1] = marker
        elseif marker.type == MARKER.NEUTRAL_CAMP then
            markers[#markers + 1] = {
                type = marker.type,
                team = marker.team,
                pos = marker.pos,
                angle = marker.angle,
                entityIndex = marker.entityIndex,
                name = marker.name,
                visited = visitState and visitState.camps[marker.campID] == true
            }
        else
            markers[#markers + 1] = marker
        end
    end

    for _, marker in ipairs(dynamicMarkers) do
        if marker.type == MARKER.PLAYER then
            local other = marker.player
            if not IsValid(other) then continue end
            if other ~= ply and not other:Alive() then continue end

            -- Enemy heroes are only revealed on this player's minimap
            -- while they are inside the same visibility radius shown by the fog circle.
            if other ~= ply and marker.team ~= ownTeam then
                local visibilityRadius = tonumber(BOOK_DOTA.FogVisibilityRadius) or 1800
                if ply:GetPos():DistToSqr(marker.pos) > visibilityRadius * visibilityRadius then
                    continue
                end
            end

            markers[#markers + 1] = marker
        elseif marker.type == MARKER.WATCHER then
            -- Unlike ordinary wards, watchers are visible to both teams.
            markers[#markers + 1] = marker
        elseif marker.team == ownTeam then
            -- Allied lane creeps and allied wards only.
            markers[#markers + 1] = marker
        end
    end

    -- Nature props are decorative; append them last so they can never
    -- crowd out player and allied-creep markers used by teleport targeting.
    for _, marker in ipairs(natureMarkers) do
        markers[#markers + 1] = marker
    end

    local count = math.min(#markers, 1023)

    net.Start(NET_NAME)
        net.WriteFloat(mapBounds.minX)
        net.WriteFloat(mapBounds.maxX)
        net.WriteFloat(mapBounds.minY)
        net.WriteFloat(mapBounds.maxY)
        net.WriteUInt(count, 10)

        for i = 1, count do
            local marker = markers[i]
            net.WriteUInt(marker.type, 5)
            net.WriteUInt(marker.team or 0, 2)
            net.WriteVector(marker.pos)
            net.WriteFloat(marker.angle or 0)
            net.WriteBool(marker.player == ply or marker.visited == true)
            net.WriteUInt(marker.entityIndex or 0, 16)
            net.WriteString(marker.name or "Unknown")
        end
    net.Send(ply)
end

timer.Create("BookDota_Minimap_ServerSync", SEND_INTERVAL, 0, function()
    local now = CurTime()

    if now >= nextStaticRefresh then
        nextStaticRefresh = now + STATIC_REFRESH
        -- Refresh core map data first so a problem while scanning optional
        -- nature props can never prevent the minimap from receiving its bounds.
        staticMarkers = BuildStaticMarkers()
        mapBounds = BuildMapBounds()

        local ok, natureMarkers = pcall(BuildNatureMarkers)
        if ok and istable(natureMarkers) then
            for _, marker in ipairs(natureMarkers) do
                staticMarkers[#staticMarkers + 1] = marker
            end
        elseif not ok then
            ErrorNoHalt("[BookDota Minimap] Nature marker scan failed: " .. tostring(natureMarkers) .. "\n")
        end
    end

    if not mapBounds then return end

    UpdateNeutralCampVisits()

    local dynamicMarkers = CollectDynamicMarkers()
    for _, ply in ipairs(player.GetAll()) do
        SendMapToPlayer(ply, dynamicMarkers)
    end
end)


-- Team-shared map pings. One active ping per player; clients replace it by SteamID.
util.AddNetworkString("BookDota_MapPing")
local mapPingCooldowns = {}

net.Receive("BookDota_MapPing", function(_, ply)
    if not IsValid(ply) or not ply:Alive() then return end
    local teamID = ply:Team()
    if (teamID ~= 2 and teamID ~= 3) or ply:GetNWBool("InLobby", false) then return end
    local phase = BOOK_DOTA and BOOK_DOTA.State and BOOK_DOTA.State.phase
    if phase ~= "prep" and phase ~= "battle" then return end

    local sid = ply:SteamID64()
    local now = CurTime()
    if now - (mapPingCooldowns[sid] or 0) < 1 then return end

    local pos = net.ReadVector()
    local kind = net.ReadUInt(1)
    if not isvector(pos) or not mapBounds then return end
    if pos.x < mapBounds.minX or pos.x > mapBounds.maxX
        or pos.y < mapBounds.minY or pos.y > mapBounds.maxY then return end
    if ply:GetPos():DistToSqr(pos) > 30000 * 30000 then return end

    mapPingCooldowns[sid] = now
    for _, teammate in ipairs(player.GetAll()) do
        if not IsValid(teammate) or teammate:Team() ~= teamID
            or teammate:GetNWBool("InLobby", false) then continue end
        net.Start("BookDota_MapPing")
            net.WriteVector(pos)
            net.WriteUInt(kind, 1)
            net.WriteString(string.sub(ply:Nick(), 1, 24))
            net.WriteString(sid)
        net.Send(teammate)
        if teammate ~= ply then
            teammate:EmitSound(kind == 1 and "dota/Ui_ping_attack_layer.ogg" or "dota/ui_ping.ogg", 65, 100)
        end
    end
end)

hook.Add("PlayerDisconnected", "BookDota_MapPingCooldownCleanup", function(ply)
    if IsValid(ply) then mapPingCooldowns[ply:SteamID64()] = nil end
end)
