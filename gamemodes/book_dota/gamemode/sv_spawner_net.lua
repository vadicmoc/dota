local function GetSpawner(ply)
    local wep = ply:GetActiveWeapon()
    if IsValid(wep) and wep:GetClass() == "weapon_book_dota_spawner" then
        return wep
    end
    return nil
end

local function Guard(ply)
    if not IsValid(ply) then return false end
    if not ply:IsAdmin() and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Admin only.")
        return false
    end
    return true
end

util.AddNetworkString("DotaSpawner_SetMode")
util.AddNetworkString("DotaSpawner_SetTeam")
util.AddNetworkString("DotaSpawner_SetRole")
util.AddNetworkString("DotaSpawner_SetPriority")
util.AddNetworkString("DotaSpawner_SetClass")
util.AddNetworkString("DotaSpawner_SetRespawn")
util.AddNetworkString("DotaSpawner_SetRadius")
util.AddNetworkString("DotaSpawner_Save")
util.AddNetworkString("DotaSpawner_Clear")
util.AddNetworkString("DotaSpawner_SetEntityTeam")
util.AddNetworkString("DotaSpawner_SetWaypointLane")
util.AddNetworkString("DotaSpawner_SetWaypointOrder")
util.AddNetworkString("DotaSpawner_SetSpawnLane")
util.AddNetworkString("DotaSpawner_ClearWaypoints")
util.AddNetworkString("DotaSpawner_SetPadParams")
-- Guard-specific
util.AddNetworkString("DotaSpawner_SetGuardTeam")
util.AddNetworkString("DotaSpawner_SetGuardClass")
util.AddNetworkString("DotaSpawner_SetGuardCount")
util.AddNetworkString("DotaSpawner_SetGuardRadius")

net.Receive("DotaSpawner_SetSpawnLane", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.SpawnLane = net.ReadString()
end)
net.Receive("DotaSpawner_SetWaypointLane", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.WaypointLane = net.ReadString()
end)
net.Receive("DotaSpawner_SetWaypointOrder", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.WaypointOrder = net.ReadInt(16)
end)
net.Receive("DotaSpawner_SetEntityTeam", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.EntityTeamId = net.ReadInt(8)
end)
net.Receive("DotaSpawner_SetMode", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.CurrentMode = net.ReadString()
end)
net.Receive("DotaSpawner_SetTeam", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.TeamId = net.ReadInt(8)
end)
net.Receive("DotaSpawner_SetRole", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.RoleId = net.ReadString()
end)
net.Receive("DotaSpawner_SetPriority", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.Priority = net.ReadInt(8)
end)
net.Receive("DotaSpawner_SetClass", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.SpawnClass = net.ReadString()
end)
net.Receive("DotaSpawner_SetRespawn", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.RespawnTime = net.ReadFloat()
end)
net.Receive("DotaSpawner_SetRadius", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.SpawnRadius = net.ReadFloat()
end)

-- =========================================================
-- GUARD setters
-- =========================================================
net.Receive("DotaSpawner_SetGuardTeam", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.GuardTeamId = net.ReadInt(8)
end)
net.Receive("DotaSpawner_SetGuardClass", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.GuardClass = net.ReadString()
end)
net.Receive("DotaSpawner_SetGuardCount", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.GuardCount = net.ReadInt(8)
end)
net.Receive("DotaSpawner_SetGuardRadius", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end
    wep.GuardRadius = net.ReadFloat()
end)

-- =========================================================
-- SAVE / CLEAR
-- =========================================================
net.Receive("DotaSpawner_Save", function(_, ply)
    if not Guard(ply) then return end

    local preset = net.ReadString()
    if preset ~= "normal" and preset ~= "defense" then
        preset = nil
    end

    local n, path = BOOK_DOTA:SaveSpawns(preset)
    local label = preset and string.upper(preset) or "AUTO"
    ply:ChatPrint(string.format("[Dota] Saved %d nodes (%s) → %s", n, label, path or "?"))
    ply:EmitSound("buttons/button14.wav")
end)

net.Receive("DotaSpawner_Clear", function(_, ply)
    if not Guard(ply) then return end
    BOOK_DOTA:ClearSpawnNodes()
    ply:ChatPrint("[Dota] All spawn nodes cleared.")
end)

net.Receive("DotaSpawner_ClearWaypoints", function(_, ply)
    if not Guard(ply) then return end

    local count = 0
    for _, wp in ipairs(ents.FindByClass("ent_book_dota_waypoint")) do
        if IsValid(wp) then
            wp:Remove()
            count = count + 1
        end
    end

    local msg = "[Dota] Cleared " .. count .. " waypoints."
    ply:ChatPrint(msg)
    ply:EmitSound("buttons/button10.wav")
    print(msg)
end)

-- =========================================================
-- EDIT MODE
-- =========================================================
concommand.Add("dota_edit", function(ply, cmd, args)
    if not IsValid(ply) then return end

    if not ply:IsAdmin() and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Admin only.")
        return
    end

    ply:GodEnable()
    ply:SetMoveType(MOVETYPE_NOCLIP)
    ply:SetVelocity(Vector(0, 0, 0))

    ply:StripWeapon("weapon_book_dota_spawner")
    ply:Give("weapon_book_dota_spawner")

    timer.Simple(0.1, function()
        if not IsValid(ply) then return end
        if IsValid(ply:GetWeapon("weapon_book_dota_spawner")) then
            ply:SelectWeapon("weapon_book_dota_spawner")
        end
    end)

    -- =========================================================
    -- Старт матча (prep-фазы)
    -- =========================================================
    if BOOK_DOTA and BOOK_DOTA.StartPrep then
        BOOK_DOTA:StartPrep()
    end

    -- =========================================================
    -- Спавн бота в противоположной команде
    -- =========================================================
    timer.Simple(0.2, function()
        if not IsValid(ply) then return end

        local data = BOOK_DOTA.State
            and BOOK_DOTA.State.players
            and BOOK_DOTA.State.players[ply:SteamID64()]

        -- Определяем врага: если игрок в team 2 → бот в 3, иначе → в 2.
        -- Если игрок ещё без команды (не выбрал в лобби) — по дефолту 2.
        local botTeam = 3
        local botRole = "carry"
        if data and data.team == 3 then
            botTeam = 2
        elseif data and data.team == 2 then
            botTeam = 3
        else
            -- Игрок ещё не выбрал команду — ставим бота в Dire (2)
            botTeam = 2
        end

        -- Роль бота: если у игрока есть роль — зеркалим её,
        -- иначе carry.
        if data and data.role and BOOK_DOTA.ROLES and BOOK_DOTA.ROLES[data.role] then
            botRole = data.role
        end

        local botName = string.format("EditBot_%s_%d", botRole, botTeam)
        local bot = player.CreateNextBot(botName)
        if not IsValid(bot) then
            ply:ChatPrint("[Dota] Failed to create bot.")
            return
        end

        timer.Simple(0.3, function()
            if not IsValid(bot) then return end
            local ok, err = BOOK_DOTA:ForceJoinTeam(bot, botTeam, botRole)
            if ok then
                ply:ChatPrint(string.format(
                    "[Dota] Spawned bot %s → team %d / %s.",
                    botName, botTeam, botRole
                ))
            else
                ply:ChatPrint("[Dota] Bot spawn failed: " .. tostring(err))
            end
        end)
    end)

    ply:ChatPrint("[Dota] Edit mode ON: god + noclip + spawner.")
    ply:EmitSound("buttons/button14.wav")
end)

concommand.Add("bookdota_clearcreeps", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Admin only.")
        return
    end

    local CREEP_CLASSES = {
        "book_dota_creep_melee",
        "book_dota_creep_ranged",
        "book_dota_creep_roshan",
        "book_dota_creep_lane_melee",
        "book_dota_creep_lane_ranged",
    }

    local count = 0
    for _, class in ipairs(CREEP_CLASSES) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if IsValid(ent) then
                ent:Remove()
                count = count + 1
            end
        end
    end

    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if IsValid(node) then
            local cls = node:GetSpawnClass()
            for _, creepClass in ipairs(CREEP_CLASSES) do
                if cls == creepClass then
                    node._spawnedEnts = {}
                    break
                end
            end
        end
    end

    for _, node in ipairs(ents.FindByClass("ent_book_dota_guard_spawn")) do
        if IsValid(node) then
            node._guardEnts = {}
        end
    end

    local msg = string.format("[Dota] Cleared %d creeps.", count)
    if IsValid(ply) then
        ply:ChatPrint(msg)
        ply:EmitSound("buttons/button10.wav")
    else
        print(msg)
    end
end)

net.Receive("DotaSpawner_SetPadParams", function(_, ply)
    if not Guard(ply) then return end
    local wep = GetSpawner(ply); if not wep then return end

    wep.PadJumpPower     = net.ReadFloat()
    wep.PadHorizBoost    = net.ReadFloat()
    wep.PadPushForce     = net.ReadFloat()
    wep.PadUpBoost       = net.ReadFloat()
    wep.PadSpeedPercent  = net.ReadFloat()
    wep.PadDuration      = net.ReadFloat()
    wep.PadCooldown      = net.ReadFloat()
    wep.PadTriggerRadius = net.ReadFloat()
end)