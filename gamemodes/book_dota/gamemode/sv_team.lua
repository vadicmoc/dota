BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ХЕЛПЕР
-- =========================================================
local function GetTeamData(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end
    if not BOOK_DOTA.State then return nil end
    if not BOOK_DOTA.State.players then return nil end
    return BOOK_DOTA.State.players[ply:SteamID64()]
end

local function SameTeam(a, b)
    local da, db = GetTeamData(a), GetTeamData(b)
    if not da or not db then return false end
    if not da.team or not db.team then return false end
    return da.team == db.team
end

-- Player не имеет AddEntityRelationship (это метод NPC/NextBot).
-- Оборачиваем и тихо пропускаем, если метода нет.
local function SafeAddRel(ent, target, disp, priority)
    if not IsValid(ent) or not IsValid(target) then return end
    if not ent.AddEntityRelationship then return end
    ent:AddEntityRelationship(target, disp, priority)
end

-- =========================================================
-- 1. БЛОКИРОВКА ДРУЖЕСТВЕННОГО УРОНА
-- =========================================================
hook.Add("EntityTakeDamage", "BookDota_NoFriendlyFire", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end

    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) or not attacker:IsPlayer() then return end
    if attacker == target then return end

    if SameTeam(target, attacker) then
        dmg:SetDamage(0)
        dmg:SetDamageForce(Vector(0, 0, 0))
    end
end)

hook.Add("PlayerShouldTakeDamage", "BookDota_NoFriendlyFire2", function(ply, attacker)
    if not IsValid(ply) or not IsValid(attacker) then return end
    if not attacker:IsPlayer() then return end
    if attacker == ply then return end

    if SameTeam(ply, attacker) then
        return false
    end
end)

-- =========================================================
-- 2. RELATIONSHIPS (только для NPC/NextBot)
-- Применяем к NPC на карте: союзники — D_LI, враги — D_HT.
-- Для самих игроков ничего не делаем (метода нет).
-- =========================================================
local function RefreshRelationships(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end

    local myData = GetTeamData(ply)
    if not myData or not myData.team then return end

    -- Проходим по всем NPC/NextBot на карте и говорим им, кто есть кто.
    -- Player — не трогаем: у него нет AddEntityRelationship.
    for _, npc in ipairs(ents.GetAll()) do
        if not IsValid(npc) then continue end
        if npc:IsPlayer() then continue end
        if not npc.AddEntityRelationship then continue end

        -- Для NPC задаём отношение к текущему игроку
        SafeAddRel(npc, ply, D_NU, 0)
    end
end

hook.Add("PlayerSpawn", "BookDota_TeamRelations", function(ply)
    timer.Simple(0.2, function()
        if IsValid(ply) then
            RefreshRelationships(ply)
        end
    end)
end)

hook.Add("PlayerInitialSpawn", "BookDota_TeamRelationsInit", function(ply)
    timer.Simple(2, function()
        if not IsValid(ply) then return end
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) then
                RefreshRelationships(p)
            end
        end
    end)
end)

-- =========================================================
-- РУЧНОЙ РЕФРЕШ
-- =========================================================
function BOOK_DOTA:RefreshAllRelationships()
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) then
            RefreshRelationships(ply)
        end
    end
end

-- =========================================================
-- FORCE JOIN (для ботов)
-- =========================================================
function BOOK_DOTA:ForceJoinTeam(ply, team, role)
    if not IsValid(ply) then return false, "invalid ply" end
    if team ~= 2 and team ~= 3 then return false, "bad team" end
    if not BOOK_DOTA.ROLES[role] then return false, "bad role" end
    -- =========================================================
    -- АВТОБАЛАНС: применяется только к реальным игрокам.
    -- Боты могут быть добавлены в любую указанную команду.
    -- =========================================================
    if not ply:IsBot() then
        local maxDiff = BOOK_DOTA.CONFIG.TEAM_BALANCE_MAX_DIFF or 1

        local countA = 0
        local countD = 0
        for _, p in ipairs(player.GetAll()) do
            -- Считаем только реальных игроков: боты не влияют
            -- на автобаланс при выборе команды человеком.
            if not IsValid(p) or p:IsBot() then continue end

            local pd = BOOK_DOTA.State.players[p:SteamID64()]
            if pd and pd.team == BOOK_DOTA.CONFIG.TEAM_ATTACKER then countA = countA + 1 end
            if pd and pd.team == BOOK_DOTA.CONFIG.TEAM_DEFENDER then countD = countD + 1 end
        end

        local afterA = countA + (team == BOOK_DOTA.CONFIG.TEAM_ATTACKER and 1 or 0)
        local afterD = countD + (team == BOOK_DOTA.CONFIG.TEAM_DEFENDER and 1 or 0)

        if math.abs(afterA - afterD) > maxDiff then
            return false, "team not balanced"
        end
    end
    local sid = ply:SteamID64()
    if not sid or sid == "" then
        print("[Dota] ForceJoinTeam: no SteamID64 for", ply:Nick(), "isBot=", ply:IsBot())
        return false, "no steamid"
    end

    BOOK_DOTA.State.players[sid] = BOOK_DOTA.State.players[sid] or {
        gold = 0, kills = 0, deaths = 0, assists = 0,
        ready = false, savedWeapons = {},
    }

    local data = BOOK_DOTA.State.players[sid]
    data.role = role
    data.team = team
    if BOOK_DOTA:IsSharedGoldMode() then
        data.gold = BOOK_DOTA:AddTeamGold(team, 100)
    else
        data.gold = BOOK_DOTA.CONFIG.START_GOLD_BASE + (BOOK_DOTA.ROLE_GOLD[role] or 0)
    end

    ply:SetTeam(team)
    BOOK_DOTA:RemoveFromLobby(ply)

    local model = BOOK_DOTA.GetRoleModel(team, role)
    if model then ply:SetModel(model) end

    ply:Spawn()

    timer.Simple(0.25, function()
        if IsValid(ply) and BOOK_DOTA.RefreshAllRelationships then
            BOOK_DOTA:RefreshAllRelationships()
        end
    end)

    BOOK_DOTA:SyncStateToAll()
    BOOK_DOTA:TryStartPrep()

    return true
end

-- =========================================================
-- КОМАНДЫ
-- =========================================================
concommand.Add("bookdota_bot", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only")
        return
    end

    local team  = tonumber(args[1])
    local role  = args[2]
    local count = math.Clamp(tonumber(args[3]) or 1, 1, 10)

    if team ~= 2 and team ~= 3 then
        local msg = "[Dota] Usage: bookdota_bot <2|3> <carry|mid|support|hardlane> [count]"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end
    if not role or not BOOK_DOTA.ROLES[role] then
        local msg = "[Dota] Invalid role. Valid: carry, mid, support, hardlane"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    for i = 1, count do
        local botName = "DotaBot_" .. team .. "_" .. role .. "_" .. i
        local bot = player.CreateNextBot(botName)
        if not IsValid(bot) then
            print("[Dota] CreateNextBot failed for", botName)
            continue
        end

        timer.Simple(0.2 * i, function()
            if not IsValid(bot) then return end
            local ok, err = BOOK_DOTA:ForceJoinTeam(bot, team, role)
            local msg = string.format(
                "[Dota] %s → team %d / %s  [%s%s]",
                botName, team, role,
                ok and "ok" or "fail",
                (not ok and err) and (": " .. err) or ""
            )
            print(msg)
            if IsValid(ply) then ply:ChatPrint(msg) end
        end)
    end
end)

concommand.Add("bookdota_botfill", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end

    local team = tonumber(args[1]) or 2
    if team ~= 2 and team ~= 3 then return end

    local roles = { "carry", "mid", "support", "support", "hardlane" }
    for i, role in ipairs(roles) do
        timer.Simple(0.25 * i, function()
            local bot = player.CreateNextBot("DotaBot_" .. team .. "_" .. role .. "_" .. i)
            if IsValid(bot) then
                BOOK_DOTA:ForceJoinTeam(bot, team, role)
            end
        end)
    end
end)

concommand.Add("bookdota_forcerelationships", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    if BOOK_DOTA.RefreshAllRelationships then
        BOOK_DOTA:RefreshAllRelationships()
    end
    if IsValid(ply) then ply:ChatPrint("[Dota] Relationships refreshed") end
end)

concommand.Add("bookdota_kickbots", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end

    local n = 0
    for _, bot in ipairs(player.GetBots()) do
        if IsValid(bot) then
            bot:Kick()
            n = n + 1
        end
    end

    local msg = "[Dota] Kicked " .. n .. " bots"
    if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
end)

concommand.Add("bookdota_forcebattle", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    BOOK_DOTA:StartBattle()
    local msg = "[Dota] Forced battle phase"
    if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
end)


-- =========================================================
-- Состояние: [steamid] = true/false (держат ли +attack)
-- =========================================================
local BOT_ATTACKING = {}

-- =========================================================
-- Внутренние функции
-- =========================================================
local function IsBot(ply)
    return IsValid(ply) and ply:IsPlayer() and ply:IsBot()
end

local function ApplyAttack(bot)
    if not IsBot(bot) then return end
    if not bot:Alive() then return end
    if not BOT_ATTACKING[bot:SteamID64()] then return end

    -- SendLua: заставляем бота «зажать» ЛКМ.
    -- +attack идёт через ConCommand, но повторим, чтобы не «слетал».
    bot:SendLua([[ RunConsoleCommand("+attack") ]])
end

local function ReleaseAttack(bot)
    if not IsValid(bot) then return end
    bot:SendLua([[ RunConsoleCommand("-attack") ]])
end

-- =========================================================
-- Периодический пере-нажим (раз в 0.1 сек), чтобы
-- +attack не «слетал» после респавна/смены оружия
-- =========================================================
timer.Create("BookDota_BotAttackLoop", 0.1, 0, function()
    for _, bot in ipairs(player.GetBots()) do
        if IsValid(bot) and BOT_ATTACKING[bot:SteamID64()] then
            ApplyAttack(bot)
        end
    end
end)

-- =========================================================
-- Сброс при смерти/респавне
-- =========================================================
hook.Add("PlayerSpawn", "BookDota_BotAttack_OnSpawn", function(ply)
    if not IsValid(ply) or not ply:IsBot() then return end
    if BOT_ATTACKING[ply:SteamID64()] then
        -- Небольшая задержка, чтобы оружие успело выдаться
        timer.Simple(0.2, function()
            if IsValid(ply) and BOT_ATTACKING[ply:SteamID64()] then
                ApplyAttack(ply)
            end
        end)
    end
end)

hook.Add("PlayerSwitchWeapon", "BookDota_BotAttack_OnSwitch", function(ply)
    if not IsValid(ply) or not ply:IsBot() then return end
    if not BOT_ATTACKING[ply:SteamID64()] then return end
    timer.Simple(0, function()
        if IsValid(ply) and BOT_ATTACKING[ply:SteamID64()] then
            ApplyAttack(ply)
        end
    end)
end)

-- =========================================================
-- Основная команда
-- =========================================================
local function GetTargetBots(arg)
    if not arg or arg == "" or arg == "all" or arg == "*" then
        return player.GetBots()
    end

    -- Ищем бота по нику (точное совпадение или частичное)
    local targetName = string.lower(arg)
    local result = {}

    for _, bot in ipairs(player.GetBots()) do
        if IsValid(bot) and string.find(string.lower(bot:Nick()), targetName, 1, true) then
            result[#result + 1] = bot
        end
    end

    return result
end

concommand.Add("bookdota_botattack", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only")
        return
    end

    local mode = (args[1] or "on"):lower()
    local filter = args[2] or "all"

    if mode ~= "on" and mode ~= "off" and mode ~= "status" then
        local msg = "[Dota] Usage: bookdota_botattack <on|off|status> [all|<nick>]"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local bots = GetTargetBots(filter)
    if #bots == 0 then
        local msg = "[Dota] No bots match: " .. tostring(filter)
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    if mode == "status" then
        for _, bot in ipairs(bots) do
            local state = BOT_ATTACKING[bot:SteamID64()] and "ON" or "OFF"
            local line = string.format("  %-30s  %s", bot:Nick(), state)
            if IsValid(ply) then ply:ChatPrint(line) else print(line) end
        end
        return
    end

    local enable = (mode == "on")

    for _, bot in ipairs(bots) do
        local sid = bot:SteamID64()
        if enable then
            BOT_ATTACKING[sid] = true
            ApplyAttack(bot)
        else
            BOT_ATTACKING[sid] = nil
            ReleaseAttack(bot)
        end
    end

    local action = enable and "holding +attack" or "released +attack"
    local msg = string.format("[Dota] %d bot(s) now %s", #bots, action)
    if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
end)

-- =========================================================
-- Алиас: bookdota_botattack_toggle — быстрое вкл/выкл для всех
-- =========================================================
concommand.Add("bookdota_botattack_toggle", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only")
        return
    end

    local anyOn = false
    for _, bot in ipairs(player.GetBots()) do
        if IsValid(bot) and BOT_ATTACKING[bot:SteamID64()] then
            anyOn = true
            break
        end
    end

    RunConsoleCommand("bookdota_botattack", anyOn and "off" or "on", "all")
end)

-- =========================================================
-- Чистка при дисконнекте
-- =========================================================
hook.Add("PlayerDisconnected", "BookDota_BotAttack_Cleanup", function(ply)
    if not IsValid(ply) then return end
    BOT_ATTACKING[ply:SteamID64()] = nil
end)