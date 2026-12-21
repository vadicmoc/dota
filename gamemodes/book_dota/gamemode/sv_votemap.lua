BOOK_DOTA = BOOK_DOTA or {}
if not SERVER then return end

local VOTE = { active = false, endsAt = 0, maps = {}, votes = {}, timer = "BookDota_MapVote" }
BOOK_DOTA.MapVote = VOTE

util.AddNetworkString("BookDota_MapVote_Open")
util.AddNetworkString("BookDota_MapVote_Update")
util.AddNetworkString("BookDota_MapVote_Cast")
util.AddNetworkString("BookDota_MapVote_Admin")

local function GetAllowedMaps()
    return (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.MAP_VOTE_POOL) or {}
end

local function IsInstalledMap(map)
    if not isstring(map) or map == "" then return false end
    if string.find(map, "[^%w_%-]") then return false end
    return file.Exists("maps/" .. map .. ".bsp", "GAME")
end

local function IsAdmin(ply)
    return IsValid(ply) and ply:IsPlayer() and ply:IsAdmin()
end

local function HasPreset(map, defense)
    local suffix = defense and "_defense" or ""
    return file.Exists("book_dota/spawn_presets/" .. map .. suffix .. ".lua", "LUA")
end

local function BuildMapList()
    local out = {}
    for _, map in ipairs(GetAllowedMaps()) do
        if IsInstalledMap(map) then
            out[#out + 1] = {
                name = map,
                nav = file.Exists("maps/" .. map .. ".nav", "GAME"),
                normal = HasPreset(map, false),
                defense = HasPreset(map, true)
            }
        end
    end
    return out
end

local function GetVoteData()
    local counts, voters = {}, {}
    for _, map in ipairs(VOTE.maps) do
        counts[map.name] = 0
        voters[map.name] = {}
    end
    for sid, map in pairs(VOTE.votes) do
        if counts[map] ~= nil then
            counts[map] = counts[map] + 1
            voters[map][#voters[map] + 1] = sid
        else
            VOTE.votes[sid] = nil
        end
    end
    return counts, voters
end

local function SendState(target, preview)
    if not VOTE.active and not preview then return end
    local counts, voters = GetVoteData()
    local payload = {}
    for _, map in ipairs(VOTE.maps) do
        payload[#payload + 1] = {
            name = map.name, nav = map.nav, normal = map.normal,
            defense = map.defense, votes = counts[map.name] or 0,
            voters = voters[map.name] or {}
        }
    end
    local function SendTo(ply)
        net.Start("BookDota_MapVote_Update")
            net.WriteTable(payload)
            net.WriteFloat(VOTE.active and math.max(0, VOTE.endsAt - CurTime()) or 0)
            net.WriteBool(IsAdmin(ply))
        net.Send(ply)
    end
    if IsValid(target) then
        SendTo(target)
    else
        for _, ply in ipairs(player.GetAll()) do
            if IsValid(ply) then SendTo(ply) end
        end
    end
end

function BOOK_DOTA.OpenMapVoteMenu(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if not VOTE.active then
        VOTE.maps = BuildMapList()
        VOTE.votes = {}
    end
    if #VOTE.maps == 0 then
        ply:ChatPrint("[Dota] No allowed maps are installed.")
        return false
    end
    net.Start("BookDota_MapVote_Open")
    net.Send(ply)
    SendState(ply, true)
    return true
end

local function ChangeMap(map)
    if not IsInstalledMap(map) then return false end
    VOTE.active = false
    timer.Remove(VOTE.timer)
    net.Start("BookDota_MapVote_Update")
        net.WriteTable({})
        net.WriteFloat(0)
        net.WriteBool(false)
    net.Broadcast()
    print("[BookDota] Map vote selected: " .. map)
    timer.Simple(2, function()
        RunConsoleCommand("changelevel", map)
    end)
    return true
end

local function FinishVote()
    if not VOTE.active then return end
    local counts = GetVoteData()
    local highest, winners = -1, {}
    for _, map in ipairs(VOTE.maps) do
        local n = counts[map.name] or 0
        if n > highest then highest, winners = n, { map.name }
        elseif n == highest then winners[#winners + 1] = map.name end
    end
    if #winners == 0 then
        local map = VOTE.maps[math.random(#VOTE.maps)]
        if map then ChangeMap(map.name) end
        return
    end
    ChangeMap(winners[math.random(#winners)])
end

function BOOK_DOTA.StartMapVote(force)
    if VOTE.active and not force then return false, "already_active" end
    if not VOTE.active then VOTE.maps = BuildMapList() end
    if #VOTE.maps == 0 then
        print("[BookDota] Map vote aborted: none of the allowed maps are installed.")
        return false, "no_maps"
    end
    VOTE.active = true
    VOTE.votes = {}
    local duration = math.max(5, tonumber(BOOK_DOTA.CONFIG.MAP_VOTE_DURATION) or 30)
    VOTE.endsAt = CurTime() + duration
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) then
            net.Start("BookDota_MapVote_Open")
            net.Send(ply)
        end
    end
    SendState()
    timer.Create(VOTE.timer, duration, 1, FinishVote)
    for _, ply in ipairs(player.GetAll()) do
        ply:ChatPrint(force and "[Dota] An administrator restarted map voting." or "[Dota] Map voting has started.")
    end
    return true
end

net.Receive("BookDota_MapVote_Cast", function(_, ply)
    if not VOTE.active or not IsValid(ply) then return end
    local map = net.ReadString()
    local allowed = false
    for _, entry in ipairs(VOTE.maps) do
        if entry.name == map then allowed = true break end
    end
    if not allowed then return end
    VOTE.votes[ply:SteamID64()] = map
    SendState()
end)

net.Receive("BookDota_MapVote_Admin", function(_, ply)
    if not IsAdmin(ply) or not VOTE.active then return end
    local action = net.ReadUInt(2)
    if action == 1 then
        local map = net.ReadString()
        local allowed = false
        for _, entry in ipairs(VOTE.maps) do if entry.name == map then allowed = true break end end
        if allowed then ChangeMap(map) end
    elseif action == 2 then
        FinishVote()
    elseif action == 3 then
        BOOK_DOTA.StartMapVote(true)
    end
end)

concommand.Add("bookdota_votemap_force", function(ply)
    if IsValid(ply) and not IsAdmin(ply) then return end
    local ok = BOOK_DOTA.StartMapVote(true)
    if IsValid(ply) and not ok then ply:ChatPrint("[Dota] Could not start map voting.") end
end)

concommand.Add("bookdota_votemap", function(ply)
    if not IsValid(ply) then return end
    BOOK_DOTA.OpenMapVoteMenu(ply)
end)

hook.Add("PlayerInitialSpawn", "BookDota_MapVote_JoinSync", function(ply)
    timer.Simple(2, function()
        if IsValid(ply) and VOTE.active then
            net.Start("BookDota_MapVote_Open")
            net.Send(ply)
            SendState(ply)
        end
    end)
end)
