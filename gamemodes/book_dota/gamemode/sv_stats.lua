BOOK_DOTA = BOOK_DOTA or {}

local STATS_FILE = "book_dota/global_stats.txt"
local GlobalStats = {}

local SID_PREFIX = "p_"

util.AddNetworkString("BookDota_Achievement_Popup")
util.AddNetworkString("BookDota_SetChatTag")

-- =========================================================
-- ЗАГРУЗКА
-- =========================================================
hook.Add("Initialize", "BookDota_LoadStats", function()
    if not file.Exists(STATS_FILE, "DATA") then return end

    local raw = file.Read(STATS_FILE, "DATA") or ""
    local data = util.JSONToTable(raw)

    if not data then
        print("[Dota] ERROR: Failed to parse global_stats.txt. Creating backup.")
        file.Write("book_dota/global_stats_broken.txt", raw)
        GlobalStats = {}
        return
    end

    local clean = {}
    for k, v in pairs(data) do
        local key = tostring(k)

        if key:sub(1, #SID_PREFIX) == SID_PREFIX then
            key = key:sub(#SID_PREFIX + 1)
        end

        if #key == 17 and key:sub(1, 4) == "7656" and key:match("^%d+$") then
            -- Миграция: добавляем недостающие поля для старых записей
            v.wins = v.wins or 0
            v.losses = v.losses or 0
            v.draws = v.draws or 0
            clean[key] = v
        else
            print("[Dota] Skipping invalid stats key: " .. key)
        end
    end

    GlobalStats = clean
    print("[Dota] Loaded stats for " .. table.Count(GlobalStats) .. " players.")
end)

-- =========================================================
-- СЕРИАЛИЗАЦИЯ
-- =========================================================
local function SerializeStats()
    local lines = {}
    lines[#lines + 1] = "{"

    local first = true
    for sid, data in pairs(GlobalStats) do
        if type(sid) == "string" and #sid == 17 and sid:sub(1, 4) == "7656" then
            if not first then lines[#lines + 1] = "," end
            first = false

            lines[#lines + 1] = string.format('"%s%s": {', SID_PREFIX, sid)

            local fields = {}
            for k, v in pairs(data) do
                if k == "nick" then continue end

                if k == "achievements" then
                    local achLines = {}
                    for ak, av in pairs(v or {}) do
                        achLines[#achLines + 1] = string.format('"%s": %s',
                            ak, tostring(av))
                    end
                    fields[#fields + 1] = string.format('"achievements": {%s}',
                        table.concat(achLines, ","))
                elseif isstring(v) then
                    local escaped = string.gsub(v, '\\', '\\\\')
                    escaped = string.gsub(escaped, '"', '\\"')
                    fields[#fields + 1] = string.format('"%s": "%s"', k, escaped)
                elseif isnumber(v) or isbool(v) then
                    fields[#fields + 1] = string.format('"%s": %s', k, tostring(v))
                end
            end

            lines[#lines + 1] = table.concat(fields, ",")
            lines[#lines + 1] = "}"
        end
    end

    lines[#lines + 1] = "}"
    return table.concat(lines, "\n")
end

local function SaveStats()
    if not file.IsDir("book_dota", "DATA") then file.CreateDir("book_dota") end
    file.Write(STATS_FILE, SerializeStats())
end

-- =========================================================
-- АВТОСОХРАНЕНИЕ
-- =========================================================
timer.Create("BookDota_SaveStats", 30, 0, function()
    SaveStats()
end)

-- =========================================================
-- ПОЛУЧЕНИЕ / СОЗДАНИЕ ЗАПИСИ ИГРОКА
-- =========================================================
local function GetPlayerStats(ply)
    if not IsValid(ply) then return nil end
    if ply:IsBot() then return nil end

    local sid = ply:SteamID64()
    if not sid or sid == "" or sid == "BOT" then return nil end

    GlobalStats[sid] = GlobalStats[sid] or {
        totalKills = 0,
        totalDeaths = 0,
        totalAssists = 0,
        totalCreepKills = 0,
        totalBuildingDmg = 0,
        totalDamageDealt = 0,
        totalDamageTaken = 0,
        maxKillsInRound = 0,
        maxDefenseWave = 0,
        totalPlaytime = 0,
        matchesPlayed = 0,
        wins = 0,
        losses = 0,
        draws = 0,
        achievements = {},
        chatTag = nil,
    }

    GlobalStats[sid].achievements = GlobalStats[sid].achievements or {}
    GlobalStats[sid].wins   = GlobalStats[sid].wins   or 0
    GlobalStats[sid].losses = GlobalStats[sid].losses or 0
    GlobalStats[sid].draws  = GlobalStats[sid].draws  or 0

    return GlobalStats[sid]
end

-- =========================================================
-- ВЫДАЧА АЧИВКИ
-- =========================================================
function BOOK_DOTA:UnlockAchievement(ply, achId)
    if not IsValid(ply) or ply:IsBot() then return end
    local gs = GetPlayerStats(ply)
    if not gs then return end

    if gs.achievements[achId] then return end

    gs.achievements[achId] = true

    net.Start("BookDota_Achievement_Popup")
        net.WriteString(achId)
    net.Send(ply)

    ply:EmitSound("dota/Music_stingers_dota2_music_stinger_004.ogg", 100, 100)

    if BOOK_DOTA.SendStatsToPlayer then
        BOOK_DOTA:SendStatsToPlayer(ply)
    end
end

-- =========================================================
-- КОММИТ РАУНДА
-- =========================================================
function BOOK_DOTA:CommitRoundStats(winnerTeam)
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or ply:IsBot() then continue end

        local data = BOOK_DOTA.State.players[ply:SteamID64()]
        if not data or not data.team then continue end

        local gs = GetPlayerStats(ply)
        if not gs then continue end

        gs.totalKills = gs.totalKills + (data.kills or 0)
        gs.totalDeaths = gs.totalDeaths + (data.deaths or 0)
        gs.totalAssists = gs.totalAssists + (data.assists or 0)
        gs.totalCreepKills = gs.totalCreepKills + (data.round_creep_kills or 0)
        gs.totalBuildingDmg = gs.totalBuildingDmg + (data.round_building_damage or 0)
        gs.totalDamageDealt = gs.totalDamageDealt + (data.round_damage_dealt or 0)
        gs.totalDamageTaken = gs.totalDamageTaken + (data.round_damage_taken or 0)

        if (data.kills or 0) > gs.maxKillsInRound then
            gs.maxKillsInRound = data.kills
        end

        gs.matchesPlayed = gs.matchesPlayed + 1

        if winnerTeam then
            if data.team == winnerTeam then
                gs.wins = gs.wins + 1
            else
                gs.losses = gs.losses + 1
            end
        else
            gs.draws = gs.draws + 1
        end
    end
end
timer.Create("BookDota_PlaytimeTracker", 60, 0, function()
    if BOOK_DOTA.State and BOOK_DOTA.State.phase == "battle" then
        for _, ply in ipairs(player.GetAll()) do
            if IsValid(ply) and not ply:IsBot() then
                local gs = GetPlayerStats(ply)
                if gs then gs.totalPlaytime = gs.totalPlaytime + 1 end
            end
        end
    end
end)

hook.Add("BookDota_DefenseWaveSpawned", "TrackWaveRecord", function(waveNum)
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and not ply:IsBot() then
            local gs = GetPlayerStats(ply)
            if gs and waveNum > gs.maxDefenseWave then
                gs.maxDefenseWave = waveNum
            end
        end
    end
end)

-- =========================================================
-- СЕТЬ
-- =========================================================
util.AddNetworkString("BookDota_RequestGlobalStats")
util.AddNetworkString("BookDota_GlobalStats_Data")
util.AddNetworkString("BookDota_ResetStats")

local LEADERBOARD_FIELDS = {
    totalKills = true,
    totalDamageDealt = true,
    totalCreepKills = true,
    totalBuildingDmg = true,
    maxKillsInRound = true,
    maxDefenseWave = true,
    matchesPlayed = true,
    totalDeaths = true,
    totalAssists = true,
    wins = true,
}

local function SendStatsToPlayer(ply)
    local personal = GetPlayerStats(ply)
    local leaderboard = {}

    for field, _ in pairs(LEADERBOARD_FIELDS) do
        local topPlayers = {}
        for sid, stats in pairs(GlobalStats) do
            local val = stats[field] or 0
            if val > 0 then
                topPlayers[#topPlayers + 1] = {
                    nick = stats.nick or ("Player " .. string.sub(sid, -4)),
                    value = val,
                }
            end
        end
        table.sort(topPlayers, function(a, b) return a.value > b.value end)

        local top10 = {}
        for i = 1, math.min(10, #topPlayers) do top10[i] = topPlayers[i] end
        leaderboard[field] = top10
    end

    net.Start("BookDota_GlobalStats_Data")
        net.WriteTable(personal or {})
        net.WriteTable(leaderboard)
    net.Send(ply)
end

function BOOK_DOTA:SendStatsToPlayer(ply)
    SendStatsToPlayer(ply)
end

net.Receive("BookDota_RequestGlobalStats", function(_, ply)
    if not IsValid(ply) then return end
    SendStatsToPlayer(ply)
end)

-- =========================================================
-- СБРОС СТАТИСТИКИ
-- =========================================================
net.Receive("BookDota_ResetStats", function(_, ply)
    if not IsValid(ply) then return end
    local gs = GetPlayerStats(ply)

    if gs then
        gs.totalKills = 0
        gs.totalDeaths = 0
        gs.totalAssists = 0
        gs.totalCreepKills = 0
        gs.totalBuildingDmg = 0
        gs.totalDamageDealt = 0
        gs.totalDamageTaken = 0
        gs.maxKillsInRound = 0
        gs.maxDefenseWave = 0
        gs.totalPlaytime = 0
        gs.matchesPlayed = 0
        gs.wins = 0
        gs.losses = 0
        gs.draws = 0
        gs.achievements = {}

        ply:ChatPrint("[Stats] Your global stats and achievements have been reset.")
        ply:EmitSound("dota/ui_deny_cooldown.ogg", 75, 100)

        SendStatsToPlayer(ply)
    end
end)

-- =========================================================
-- АЧИВКА "TYCOON"
-- =========================================================
function BOOK_DOTA:AwardTycoonAchievement()
    if not EQUIPMENT or not EQUIPMENT.GetPlayerNetworth then return end
    if not BOOK_DOTA.State or not BOOK_DOTA.State.players then return end

    local entries = {}
    local countByTeam = { [2] = 0, [3] = 0 }

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or ply:IsBot() then continue end

        local data = BOOK_DOTA.State.players[ply:SteamID64()]
        if not data or not data.team then continue end
        if data.team ~= 2 and data.team ~= 3 then continue end

        countByTeam[data.team] = countByTeam[data.team] + 1

        local nw = EQUIPMENT.GetPlayerNetworth(ply)
        if nw > 0 then
            entries[#entries + 1] = {
                ply      = ply,
                team     = data.team,
                networth = nw,
            }
        end
    end

    local totalPlayers = countByTeam[2] + countByTeam[3]
    if totalPlayers < 4 then return end
    if countByTeam[2] < 2 or countByTeam[3] < 2 then return end
    if #entries < 4 then return end

    local sumByTeam = { [2] = 0, [3] = 0 }
    for _, e in ipairs(entries) do
        sumByTeam[e.team] = sumByTeam[e.team] + e.networth
    end

    for _, e in ipairs(entries) do
        local oppTeam = (e.team == 2) and 3 or 2
        local ownSumWithoutMe = sumByTeam[e.team] - e.networth
        local oppSum = sumByTeam[oppTeam] or 0

        if e.networth > ownSumWithoutMe and e.networth > oppSum then
            BOOK_DOTA:UnlockAchievement(e.ply, "tycoon")
        end
    end
end

function BOOK_DOTA:GetStatsForPlayer(ply)
    if not IsValid(ply) then return nil end
    return GlobalStats[ply:SteamID64()]
end

-- =========================================================
-- ВЫБОР АЧИВКИ ДЛЯ ЧАТА
-- =========================================================
net.Receive("BookDota_SetChatTag", function(_, ply)
    if not IsValid(ply) then return end
    local tagId = net.ReadString()

    if tagId == "" then tagId = nil end

    local gs = GetPlayerStats(ply)
    if not gs then return end

    if tagId and not gs.achievements[tagId] then
        return
    end

    gs.chatTag = tagId
    ply:ChatPrint("[Stats] Chat badge updated.")

    SendStatsToPlayer(ply)
end)

-- =========================================================
-- ВОССТАНОВЛЕНИЕ НИКА ПРИ ЗАХОДЕ
-- =========================================================
hook.Add("PlayerInitialSpawn", "BookDota_RestoreNick", function(ply)
    timer.Simple(1, function()
        if not IsValid(ply) or ply:IsBot() then return end
        local gs = GetPlayerStats(ply)
        if gs then gs.nick = ply:Nick() end
    end)
end)

-- =========================================================
-- СОХРАНЕНИЕ ПРИ ВЫХОДЕ / ВЫКЛЮЧЕНИИ
-- =========================================================
hook.Add("PlayerDisconnected", "BookDota_SaveStatsOnDisconnect", function(ply)
    if not IsValid(ply) then return end
    SaveStats()
end)

hook.Add("ShutDown", "BookDota_SaveStatsOnShutdown", function()
    SaveStats()
    print("[Dota] Stats saved on shutdown.")
end)

concommand.Add("dota_save_stats", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    SaveStats()
    print("[Dota] Stats saved manually.")
end)