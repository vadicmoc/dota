BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_Teleport_Status")
util.AddNetworkString("BookDota_Teleport_Select")
util.AddNetworkString("BookDota_Teleport_Fountain")
util.AddNetworkString("BookDota_Teleport_Ghost")

local TELEPORT_CAST_TIME = 3
local TELEPORT_COOLDOWN = 60
local TELEPORT_REQUEST_DEBOUNCE = 0.12

local TELEPORT = {}

local CREEP_CLASSES = {
    book_dota_creep_lane_melee = true,
    book_dota_creep_lane_ranged = true,
    book_dota_creep_lane_catapult = true
}

local function GetData(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end
    if not BOOK_DOTA.State or not BOOK_DOTA.State.players then return nil end
    return BOOK_DOTA.State.players[ply:SteamID64()]
end

local function GetTeleport(ply)
    if not IsValid(ply) then return nil end
    local sid = ply:SteamID64()
    TELEPORT[sid] = TELEPORT[sid] or {
        state = "idle",
        castEnd = 0,
        castStart = 0,
        cdEnd = 0,
        target = nil,
        targetPos = nil,
        targetMode = nil,
        lastRequestAt = 0
    }
    return TELEPORT[sid]
end

local function GetTravelTier(ply)
    if not IsValid(ply) or not ply.Equipped then return 0 end
    local tier = 0
    for _, classname in pairs(ply.Equipped) do
        local def = EQUIPMENT and EQUIPMENT.Definitions and EQUIPMENT.Definitions[classname]
        if def and def.teleport_target_players then
            return 2
        elseif def and def.teleport_target_creeps then
            tier = math.max(tier, 1)
        end
    end
    return tier
end

local function GetCdFor(ply)
    local base = TELEPORT_COOLDOWN
    if EQUIPMENT and EQUIPMENT.GetTeleportCdReduction then
        local reduce = EQUIPMENT.GetTeleportCdReduction(ply) or 0
        base = math.max(base - reduce, 5)
    end
    if EQUIPMENT and EQUIPMENT.GetTeleportCooldownPercentReduction then
        local percent = EQUIPMENT.GetTeleportCooldownPercentReduction(ply) or 0
        base = math.max(base * (1 - math.Clamp(percent, 0, 0.75)), 5)
    end
    return base
end

local function SendStatus(ply)
    if not IsValid(ply) then return end
    local tp = GetTeleport(ply)
    if not tp then return end

    net.Start("BookDota_Teleport_Status")
        net.WriteString(tp.state)
        net.WriteFloat(tp.castEnd or 0)
        net.WriteFloat(tp.cdEnd or 0)
    net.Send(ply)
end

local function CanTeleport(ply, allowTeleportFreeze)
    if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return false end
    if ply:Team() ~= 2 and ply:Team() ~= 3 then return false end
    if ply:GetNWBool("InLobby", false) then return false end

    -- Freeze(true) используется самим телепортом на время каста.
    -- Игнорируем только эту собственную блокировку, но не сторонние
    -- состояния контроля, которые имеют отдельные NW-флаги.
    local ownTeleportFreeze = allowTeleportFreeze
        and ply:GetNWBool("BookDota_CastingTeleport", false)
    if ((ply.IsFrozen and ply:IsFrozen()) and not ownTeleportFreeze)
        or ply:GetMoveType() == MOVETYPE_NONE
        or ply:GetNWBool("BookDota_ControlDisabled", false)
        or ply:GetNWBool("BookDota_Stunned", false)
        or ply:GetNWBool("BookDota_Frozen", false)
        or ply:GetNWBool("BookDota_EulCycloned", false)
        or ply:InVehicle()
    then
        return false
    end

    local data = GetData(ply)
    if not data or not data.team or not data.role then return false end
    if not BOOK_DOTA.State or BOOK_DOTA.State.phase == "ended" then return false end
    return true
end

local function BroadcastTeleportGhost(ply, tp, enabled)
    if not IsValid(ply) then return end

    net.Start("BookDota_Teleport_Ghost")
        net.WriteBool(enabled)
        net.WriteUInt(ply:EntIndex(), 16)

        if enabled then
            local target = IsValid(tp.target) and tp.target or NULL
            net.WriteUInt(IsValid(target) and target:EntIndex() or 0, 16)
            net.WriteVector(tp.targetPos or vector_origin)
        end
    net.Broadcast()
end

local function CancelCast(ply, reason)
    if not IsValid(ply) then return end
    local tp = GetTeleport(ply)
    if not tp or tp.state ~= "casting" then return end

    BroadcastTeleportGhost(ply, tp, false)

    tp.state = "cooldown"
    tp.castEnd = 0
    tp.cdEnd = CurTime() + GetCdFor(ply)
    tp.target = nil
    tp.targetPos = nil
    tp.targetMode = nil

    ply:Freeze(false)
    ply:SetNWBool("BookDota_CastingTeleport", false)
    ply:StopSound("dota/ui_portal_loop_alt.ogg")
    SendStatus(ply)

    if reason then
        ply:ChatPrint("Teleport cancelled: " .. reason)
    end
end

local function StartTeleportCast(ply, targetMode, targetEnt, targetPos)
    if not CanTeleport(ply) then return false end

    local tp = GetTeleport(ply)
    if not tp then return false end

    local now = CurTime()
    if (tp.lastRequestAt or 0) > 0
        and now - tp.lastRequestAt < TELEPORT_REQUEST_DEBOUNCE then return false end
    tp.lastRequestAt = now

    if tp.state == "cooldown" then
        local left = math.max(0, tp.cdEnd - now)
        ply:ChatPrint(string.format("Teleport on cooldown: %.0fs", left))
        ply:EmitSound("dota/ui_deny_cooldown.ogg", 70, 100)
        return false
    end
    if tp.state ~= "idle" then return false end

    tp.state = "casting"
    tp.castStart = now
    tp.castEnd = now + TELEPORT_CAST_TIME
    tp.cdEnd = 0
    tp.target = targetEnt
    tp.targetPos = targetPos
    tp.targetMode = targetMode

    BroadcastTeleportGhost(ply, tp, true)

    ply:Freeze(true)
    ply:SetNWBool("BookDota_CastingTeleport", true)
    ply:EmitSound("dota/ui_portal_loop_alt.ogg", 75, 100)
    ply:ConCommand("-attack")
    ply:ConCommand("-attack2")

    SendStatus(ply)
    ply:ChatPrint(string.format("Teleporting in %.0fs...", TELEPORT_CAST_TIME))
    return true
end

local function IsValidUnitTarget(ply, target, targetMode)
    if not IsValid(target) then return false end
    if targetMode == "player" then
        return target:IsPlayer()
            and target ~= ply
            and target:Alive()
            and not target:GetNWBool("InLobby", false)
            and target:Team() == ply:Team()
    end

    if targetMode == "creep" then
        if CREEP_CLASSES[target:GetClass()] ~= true then return false end
        if target:Health() <= 0 then return false end
        local team = target.GetTeamId and (tonumber(target:GetTeamId()) or 0) or 0
        if team ~= 2 and team ~= 3 then
            team = tonumber(target.TeamIdAssign) or team
        end
        return team == ply:Team()
    end

    return false
end

local function IsValidBuildingTarget(ply, target)
    if not IsValid(target) then return false end
    local class = string.lower(target:GetClass() or "")
    local isTower = class == "thaum_tower"
    local isThrone = string.find(class, "throne", 1, true) ~= nil
        or string.find(class, "ancient", 1, true) ~= nil
    if not isTower and not isThrone then return false end

    local team = target.GetTeamId and (tonumber(target:GetTeamId()) or 0) or 0
    if team ~= 2 and team ~= 3 then
        team = tonumber(target.TeamIdAssign) or team
    end
    return team == ply:Team()
end

local PLAYER_HULL_MINS = Vector(-16, -16, 0)
local PLAYER_HULL_MAXS = Vector(16, 16, 72)

local function IsSafeTeleportSpot(ply, pos)
    if not isvector(pos) then return false end

    local check = util.TraceHull({
        start = pos + Vector(0, 0, 1),
        endpos = pos + Vector(0, 0, 1),
        mins = PLAYER_HULL_MINS,
        maxs = PLAYER_HULL_MAXS,
        mask = MASK_PLAYERSOLID,
        filter = ply
    })

    return not check.StartSolid and not check.AllSolid
end

local function TraceTeleportGround(ply, candidate, avoidEnt)
    local filter = { ply }
    if IsValid(avoidEnt) then
        filter[#filter + 1] = avoidEnt
    end

    local tr = util.TraceHull({
        start = candidate + Vector(0, 0, 256),
        endpos = candidate - Vector(0, 0, 2048),
        mins = PLAYER_HULL_MINS,
        maxs = PLAYER_HULL_MAXS,
        mask = MASK_PLAYERSOLID,
        filter = filter
    })

    if not tr.Hit or tr.HitSky or tr.StartSolid or tr.AllSolid then return nil end
    if tr.HitNormal and tr.HitNormal.z < 0.65 then return nil end

    local spot = tr.HitPos + Vector(0, 0, 2)
    if not IsSafeTeleportSpot(ply, spot) then return nil end

    return spot
end

local function GetEntityTeleportRadius(target)
    if not IsValid(target) or not target.OBBMaxs or not target.OBBMins then
        return 48
    end

    local maxs = target:OBBMaxs()
    local mins = target:OBBMins()
    local radius = math.max(
        math.abs(maxs.x), math.abs(mins.x),
        math.abs(maxs.y), math.abs(mins.y)
    )

    -- Добавляем радиус игрока и небольшой зазор, чтобы не появляться
    -- вплотную к коллизии башни, фонтана или крипа.
    return math.max(radius, 24) + 16 + 24
end

local function FindSafePositionNearPoint(ply, center, avoidEnt, baseRadius, allowCenter)
    if not IsValid(ply) or not isvector(center) then return nil, nil end

    local candidates = {}
    local toPlayer = ply:GetPos() - center
    toPlayer.z = 0

    if toPlayer:LengthSqr() > 1 then
        toPlayer:Normalize()
        candidates[#candidates + 1] = toPlayer
    end

    for i = 0, 15 do
        local angle = (i / 16) * math.pi * 2
        candidates[#candidates + 1] = Vector(math.cos(angle), math.sin(angle), 0)
    end

    if allowCenter then
        local exactSpot = TraceTeleportGround(ply, center, avoidEnt)
        if exactSpot then
            return exactSpot, Angle(0, ply:EyeAngles().y, 0)
        end
    end

    local firstRadius = math.max(tonumber(baseRadius) or 0, 48)
    local rings = { firstRadius, firstRadius + 40, firstRadius + 80, firstRadius + 120 }

    for _, radius in ipairs(rings) do
        for _, dir in ipairs(candidates) do
            local candidate = center + dir * radius
            local spot = TraceTeleportGround(ply, candidate, avoidEnt)

            if spot then
                return spot, Angle(0, dir:Angle().y + 180, 0)
            end
        end
    end

    return nil, nil
end

local function ResolveGroundPosition(ply, pos)
    if not isvector(pos) then return nil end

    -- Мини-карта передаёт X/Y; сначала проверяем выбранную точку,
    -- а если там постройка/существо/проп — ищем свободное место рядом.
    local centerTrace = util.TraceLine({
        start = Vector(pos.x, pos.y, 8192),
        endpos = Vector(pos.x, pos.y, -8192),
        mask = MASK_SOLID_BRUSHONLY
    })

    if not centerTrace.Hit or centerTrace.HitSky then return nil end

    local center = Vector(pos.x, pos.y, centerTrace.HitPos.z)
    return FindSafePositionNearPoint(ply, center, nil, 0, true)
end

local function FindSafePositionNear(ply, target)
    if not IsValid(target) then return nil, nil end

    local radius = GetEntityTeleportRadius(target)
    return FindSafePositionNearPoint(ply, target:GetPos(), target, radius, false)
end

local function FindOwnFountain(ply)
    for _, fountain in ipairs(ents.FindByClass("thaum_fountain")) do
        if IsValid(fountain) and fountain.GetTeamId
            and fountain:GetTeamId() == ply:Team() then
            return fountain
        end
    end
    return nil
end

local function FinishTeleport(ply, tp, now)
    local finalPos, finalAng
    local mode = tp.targetMode

    if mode == "position" then
        finalPos = tp.targetPos
        finalAng = Angle(0, ply:EyeAngles().y, 0)
    elseif mode == "fountain" then
        local fountain = FindOwnFountain(ply)
        if IsValid(fountain) then
            finalPos, finalAng = FindSafePositionNear(ply, fountain)
        else
            local spawnEnt = BOOK_DOTA:FindPlayerSpawn(ply)
            if IsValid(spawnEnt) then
                finalPos, finalAng = FindSafePositionNear(ply, spawnEnt)
            end
        end
    elseif IsValid(tp.target) then
        finalPos, finalAng = FindSafePositionNear(ply, tp.target)
    end

    BroadcastTeleportGhost(ply, tp, false)

    ply:Freeze(false)
    ply:SetNWBool("BookDota_CastingTeleport", false)
    ply:StopSound("dota/ui_portal_loop_alt.ogg")

    if finalPos then
        local oldPos = ply:GetPos()
        sound.Play("dota/ui_portal_disappear.ogg", oldPos, 75, 100)
        ply:SetPos(finalPos)
        ply:SetEyeAngles(Angle(0, (finalAng and finalAng.y) or ply:EyeAngles().y, 0))

        timer.Simple(0.05, function()
            if not IsValid(ply) or not ply:Alive() then return end
            local tr = util.TraceHull({
                start = ply:GetPos() + Vector(0, 0, 32),
                endpos = ply:GetPos() + Vector(0, 0, -32),
                mins = Vector(-16, -16, 0),
                maxs = Vector(16, 16, 72),
                filter = ply
            })
            if tr.Hit and not tr.HitSky then
                ply:SetPos(tr.HitPos + Vector(0, 0, 1))
            end
        end)

        if BOOK_DOTA.FreezeAtSpawn and BOOK_DOTA.State.phase == "waiting" then
            BOOK_DOTA:FreezeAtSpawn(ply)
        end
    else
        ply:ChatPrint("Teleport failed: destination unavailable.")
    end

    tp.state = "cooldown"
    tp.castEnd = 0
    tp.cdEnd = now + GetCdFor(ply)
    tp.target = nil
    tp.targetPos = nil
    tp.targetMode = nil
    SendStatus(ply)
end

hook.Add("PlayerDeath", "BookDota_Teleport_DeathCancel", function(ply)
    CancelCast(ply, "you died")
end)

hook.Add("PlayerSpawn", "BookDota_Teleport_SpawnIdle", function(ply)
    local tp = GetTeleport(ply)
    if not tp then return end
    if tp.state == "casting" then
        tp.state = "idle"
        tp.castEnd = 0
        tp.target = nil
        tp.targetPos = nil
        tp.targetMode = nil
        ply:Freeze(false)
    end
    ply:SetNWBool("BookDota_CastingTeleport", false)
    SendStatus(ply)
end)

hook.Add("Think", "BookDota_Teleport_Think", function()
    local now = CurTime()

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        local tp = GetTeleport(ply)
        if not tp then continue end

        if tp.state == "casting" then
            if not CanTeleport(ply, true) then
                CancelCast(ply, "conditions changed")
                continue
            end

            if (tp.targetMode == "creep" or tp.targetMode == "player")
                and not IsValidUnitTarget(ply, tp.target, tp.targetMode) then
                CancelCast(ply, "target died or is no longer available")
                continue
            end

            if now >= tp.castEnd then
                FinishTeleport(ply, tp, now)
            end
        elseif tp.state == "cooldown" and now >= tp.cdEnd then
            tp.state = "idle"
            tp.cdEnd = 0
            SendStatus(ply)
        end
    end
end)

net.Receive("BookDota_Teleport_Select", function(_, ply)
    if not IsValid(ply) then return end

    local mode = net.ReadUInt(2)
    if mode == 0 then
        local pos = net.ReadVector()
        local groundPos = ResolveGroundPosition(ply, pos)
        if not groundPos then
            ply:ChatPrint("Invalid teleport destination.")
            return
        end
        StartTeleportCast(ply, "position", nil, groundPos)
        return
    end

    local targetIndex = net.ReadUInt(16)
    local target = Entity(targetIndex)
    local tier = GetTravelTier(ply)

    if mode == 1 then
        if tier < 1 or not IsValidUnitTarget(ply, target, "creep") then
            ply:ChatPrint("Boots of Travel are required to teleport to allied creeps.")
            return
        end
        StartTeleportCast(ply, "creep", target)
    elseif mode == 2 then
        if tier < 2 or not IsValidUnitTarget(ply, target, "player") then
            ply:ChatPrint("Boots of Travel II are required to teleport to allied players.")
            return
        end
        StartTeleportCast(ply, "player", target)
    elseif mode == 3 then
        if not IsValidBuildingTarget(ply, target) then
            ply:ChatPrint("You can only teleport to allied towers or the throne.")
            return
        end
        StartTeleportCast(ply, "building", target)
    end
end)

net.Receive("BookDota_Teleport_Fountain", function(_, ply)
    if not IsValid(ply) then return end
    StartTeleportCast(ply, "fountain")
end)

hook.Add("PlayerDisconnected", "BookDota_Teleport_Cleanup", function(ply)
    if not IsValid(ply) then return end
    TELEPORT[ply:SteamID64()] = nil
end)

hook.Add("Initialize", "BookDota_Teleport_Reset", function()
    TELEPORT = {}
end)

hook.Add("PlayerBindPress", "BookDota_Teleport_BlockAttack", function(ply, bind)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_CastingTeleport", false) then return end
    if bind == "+attack" or bind == "+attack2" then return true end
end)

hook.Add("PlayerSwitchWeapon", "BookDota_Teleport_BlockSwitch", function(ply)
    if not IsValid(ply) then return end
    if ply:GetNWBool("BookDota_CastingTeleport", false) then return true end
end)

function BOOK_DOTA:StartTeleportTo(ply, targetEnt)
    if not IsValid(ply) or not IsValid(targetEnt) then return false end
    if not CanTeleport(ply) then return false end

    if not IsValidBuildingTarget(ply, targetEnt)
        and targetEnt:GetClass() ~= "thaum_fountain" then
        return false
    end

    if targetEnt:GetClass() == "thaum_fountain"
        and (not targetEnt.GetTeamId or targetEnt:GetTeamId() ~= ply:Team()) then
        return false
    end

    return StartTeleportCast(ply, "building", targetEnt)
end
