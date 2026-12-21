AddCSLuaFile("sh_config.lua")
AddCSLuaFile("sh_roles.lua")
AddCSLuaFile("cl_scoreboard.lua")
AddCSLuaFile("cl_shop.lua")
AddCSLuaFile("cl_phasehud.lua")

include("sh_config.lua")
include("sh_roles.lua")
include("sv_shop.lua")
include("sv_runes.lua")
include("sv_stats.lua")
BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- СОСТОЯНИЕ МАТЧА
-- =========================================================
BOOK_DOTA.State = BOOK_DOTA.State or {
    phase = "waiting",
    phaseEnd = 0,
    matchStart = 0,
    roundNumber = 1,
    teamKills = {},
    players = {},
}

local S = BOOK_DOTA.State
S.teamGold = S.teamGold or { [2] = 0, [3] = 0 }

-- =========================================================
-- ОБЩАЯ ЭКОНОМИКА ДЛЯ РЕЖИМА 5
-- =========================================================
function BOOK_DOTA:IsSharedGoldMode()
    return self.GAME_MODE == 5
end

function BOOK_DOTA:GetTeamGold(team)
    if not team then return 0 end
    S.teamGold = S.teamGold or { [2] = 0, [3] = 0 }
    return math.max(0, tonumber(S.teamGold[team]) or 0)
end

function BOOK_DOTA:SetTeamGold(team, amount)
    if team ~= 2 and team ~= 3 then return 0 end
    S.teamGold = S.teamGold or { [2] = 0, [3] = 0 }
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    S.teamGold[team] = amount

    -- data.gold остаётся зеркалом общего счёта для старых HUD/таблиц.
    for _, data in pairs(S.players or {}) do
        if data and data.team == team then
            data.gold = amount
        end
    end

    return amount
end

function BOOK_DOTA:GetPlayerGold(ply)
    if not IsValid(ply) then return 0 end
    local data = S.players[ply:SteamID64()]
    if not data then return 0 end

    if self:IsSharedGoldMode() and data.team then
        return self:GetTeamGold(data.team)
    end

    return math.max(0, tonumber(data.gold) or 0)
end

function BOOK_DOTA:AddTeamGold(team, amount)
    if team ~= 2 and team ~= 3 then return 0 end
    return self:SetTeamGold(team, self:GetTeamGold(team) + (tonumber(amount) or 0))
end

function BOOK_DOTA:AddPlayerGold(ply, amount)
    if not IsValid(ply) then return 0 end
    local data = S.players[ply:SteamID64()]
    if not data then return 0 end

    amount = math.floor(tonumber(amount) or 0)
    if self:IsSharedGoldMode() and data.team then
        return self:AddTeamGold(data.team, amount)
    end

    data.gold = math.max(0, (tonumber(data.gold) or 0) + amount)
    return data.gold
end

function BOOK_DOTA:SpendPlayerGold(ply, amount)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    local balance = self:GetPlayerGold(ply)
    if balance < amount then return false, balance end

    self:AddPlayerGold(ply, -amount)
    return true, self:GetPlayerGold(ply)
end

function BOOK_DOTA:GetTeamPlayerCount(team)
    local count = 0
    for _, data in pairs(S.players or {}) do
        if data and data.team == team and data.role then
            count = count + 1
        end
    end
    return count
end

local function CountPlayersInGoldTeam(team)
    return BOOK_DOTA:GetTeamPlayerCount(team)
end

-- =========================================================
-- ЛОББИ
-- =========================================================
function BOOK_DOTA:SendToLobby(ply)
    if not IsValid(ply) then return end

    local pos = BOOK_DOTA.CONFIG.LOBBY_POS or Vector(0, 0, 10000)
    local ang = BOOK_DOTA.CONFIG.LOBBY_ANGLE or Angle(0, 0, 0)

    ply:SetPos(pos)
    ply:SetEyeAngles(ang)
    ply:Freeze(true)
    ply:GodEnable()
    ply:SetNoDraw(true)
    ply:SetNotSolid(true)
    ply:SetNoTarget(true)
    ply:SetMoveType(MOVETYPE_NONE)
    ply:SetCustomCollisionCheck(true)

    ply:SetNWBool("InLobby", true)
end

function BOOK_DOTA:RemoveFromLobby(ply)
    if not IsValid(ply) then return end

    ply:Freeze(false)
    ply:GodDisable()
    ply:SetNoDraw(false)
    ply:SetNotSolid(false)
    ply:SetNoTarget(false)
    ply:SetMoveType(MOVETYPE_WALK)

    ply:SetNWBool("InLobby", false)
end
-- =========================================================
-- ФАЗА ОЖИДАНИЯ: ЗАМОРОЗКА НА СПАВНЕ
-- =========================================================
function BOOK_DOTA:FreezeAtSpawn(ply)
    if not IsValid(ply) then return end

    local data = S.players[ply:SteamID64()]
    if not data or not data.team or not data.role then return end
    if ply:GetNWBool("InLobby", false) then return end

    -- Телепорт на точку спавна
    local spawnEnt = self:FindPlayerSpawn(ply)
    if IsValid(spawnEnt) then
        local pos = spawnEnt:GetPos()
        local ang = spawnEnt:GetAngles()
        pos = pos + Vector(math.random(-32, 32), math.random(-32, 32), 0)

        ply:SetPos(pos)
        ply:SetEyeAngles(Angle(0, ang.y, 0))

        timer.Simple(0.05, function()
            if not IsValid(ply) then return end
            local tr = util.TraceHull({
                start  = ply:GetPos() + Vector(0, 0, 32),
                endpos = ply:GetPos() + Vector(0, 0, -32),
                mins   = Vector(-16, -16, 0),
                maxs   = Vector(16, 16, 72),
                filter = ply,
            })
            if tr.Hit then
                ply:SetPos(tr.HitPos + Vector(0, 0, 16))
            end
        end)
    end

    ply:Freeze(true)
    ply:SetNWBool("BookDota_FrozenAtSpawn", true)
end

function BOOK_DOTA:UnfreezeFromSpawn(ply)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_FrozenAtSpawn", false) then return end

    ply:Freeze(false)
    ply:SetNWBool("BookDota_FrozenAtSpawn", false)
end

function BOOK_DOTA:UnfreezeAllFromSpawn()
    for _, ply in ipairs(self:GetPlayersInMatch()) do
        self:UnfreezeFromSpawn(ply)
    end
end
-- =========================================================
-- СЕТЬ
-- =========================================================
util.AddNetworkString("BookDota_PickRole")
util.AddNetworkString("BookDota_PickTeam")
util.AddNetworkString("BookDota_StateSync")
util.AddNetworkString("BookDota_RequestStats")
util.AddNetworkString("BookDota_TeamStats")
util.AddNetworkString("BookDota_RoleStats")
util.AddNetworkString("BookDota_KillFeed")
util.AddNetworkString("BookDota_Scoreboard")
util.AddNetworkString("BookDota_DeathSound")  -- если хочешь, чтобы сервер зарегистрировал
util.AddNetworkString("BookDota_BuildingEvent")
util.AddNetworkString("BookDota_KillAnnounce")
util.AddNetworkString("BookDota_GameMode_Sync")
util.AddNetworkString("BookDota_GoldGain")
util.AddNetworkString("BookDota_MatchEndOverlay")
util.AddNetworkString("BookDota_MainMenu_Open")
util.AddNetworkString("BookDota_RequestMainMenu")
util.AddNetworkString("BookDota_UIFlow")
-- =========================================================
-- Флоутер золота: отправляем клиенту, если пришло >= 10g
-- =========================================================
local GOLD_FLOATER_MIN = 10

function BOOK_DOTA:NotifyGoldGain(ply, amount)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    amount = math.floor(tonumber(amount) or 0)
    if amount < GOLD_FLOATER_MIN then return end

    net.Start("BookDota_GoldGain")
        net.WriteUInt(math.min(amount, 65535), 16)
    net.Send(ply)
end

net.Receive("BookDota_RequestStats", function(_, ply)
    if not IsValid(ply) then return end

    -- Считаем по командам отдельно
    local countA = 0
    local countD = 0
    for _, p in ipairs(player.GetAll()) do
        local d = S.players[p:SteamID64()]
        if d and d.team == 2 then countA = countA + 1 end
        if d and d.team == 3 then countD = countD + 1 end
    end

    net.Start("BookDota_TeamStats")
        net.WriteUInt(countA, 8)
        net.WriteUInt(countD, 8)
    net.Send(ply)

    -- Слоты — глобальные (от онлайна), но счётчики ролей — по каждой команде отдельно
    local slots = BOOK_DOTA.GetRoleSlots(#player.GetAll())

    local roleCountByTeam = { [2] = {}, [3] = {} }
    for teamId, _ in pairs(roleCountByTeam) do
        for roleId, _ in pairs(BOOK_DOTA.ROLES) do
            roleCountByTeam[teamId][roleId] = 0
        end
    end

    for _, p in ipairs(player.GetAll()) do
        local d = S.players[p:SteamID64()]
        if d and d.role and (d.team == 2 or d.team == 3) then
            roleCountByTeam[d.team][d.role] = (roleCountByTeam[d.team][d.role] or 0) + 1
        end
    end

    net.Start("BookDota_RoleStats")
        -- Пишем количество ролей
        net.WriteUInt(table.Count(BOOK_DOTA.ROLES), 8)

        -- Для каждой роли: id, затем для команды 2 (count, limit), для команды 3 (count, limit)
        for roleId, _ in pairs(BOOK_DOTA.ROLES) do
            net.WriteString(roleId)
            net.WriteUInt(roleCountByTeam[2][roleId] or 0, 8)
            net.WriteUInt(slots[roleId] or 0, 8)
            net.WriteUInt(roleCountByTeam[3][roleId] or 0, 8)
            net.WriteUInt(slots[roleId] or 0, 8)
        end
    net.Send(ply)
end)
-- =========================================================
-- СИНХРОНИЗАЦИЯ
-- =========================================================
function BOOK_DOTA:SyncStateToAll()
    net.Start("BookDota_StateSync")
        net.WriteString(S.phase or "waiting")
        net.WriteFloat(S.phaseEnd or 0)
        net.WriteUInt((S.teamKills and S.teamKills[BOOK_DOTA.CONFIG.TEAM_ATTACKER]) or 0, 16)
        net.WriteUInt((S.teamKills and S.teamKills[BOOK_DOTA.CONFIG.TEAM_DEFENDER]) or 0, 16)
        net.WriteUInt(S.roundNumber or 1, 8)
    net.Broadcast()
end
function BOOK_DOTA:SyncGameMode(ply)
    local target = ply or player.GetAll()
    net.Start("BookDota_GameMode_Sync")
        net.WriteUInt(BOOK_DOTA.GAME_MODE, 8)
    if IsValid(ply) then
        net.Send(ply)
    else
        net.Broadcast()
    end
end
-- =========================================================
-- ИНИЦИАЛИЗАЦИЯ
-- =========================================================
hook.Add("Initialize", "BookDota_Init", function()
    S.teamKills[BOOK_DOTA.CONFIG.TEAM_ATTACKER] = 0
    S.teamKills[BOOK_DOTA.CONFIG.TEAM_DEFENDER] = 0
    S.roundNumber = 1
end)

hook.Add("InitPostEntity", "BookDota_StartWaiting", function()
    if S.phase == "waiting" then
        S.phase = "waiting"
    end
end)

-- =========================================================
-- ИГРОК ЗАШЁЛ
-- =========================================================
hook.Add("PlayerInitialSpawn", "BookDota_PlayerInit", function(ply)
    local sid = ply:SteamID64()
S.players[sid] = S.players[sid] or {
    role = nil,
    team = nil,
    gold = 0,
    kills = 0,
    deaths = 0,
    assists = 0,
    lifeKills = 0,
    ready = false,
    savedWeapons = {},

    round_damage_dealt    = 0,
    round_damage_taken    = 0,
    round_creep_kills     = 0,
    round_building_damage = 0,

    -- NEW:
    lostStructure = false,
	   level    = 1,
    xp       = 0,
    xpTotal  = 0,
}

    ply:SetTeam(1)

    -- NEW: сразу синхронизируем режим
    BOOK_DOTA:SyncGameMode(ply)

timer.Simple(0.1, function()
    if not IsValid(ply) then return end
    BOOK_DOTA:SendToLobby(ply)
    BOOK_DOTA:PushUIFlow(ply, "main")   -- явный старт UI
end)

    timer.Simple(1, function()
        if IsValid(ply) then
            BOOK_DOTA:SyncStateToAll()
			 BOOK_DOTA:SyncGameMode(ply)
        end
    end)

    timer.Simple(1.5, function()
        if not IsValid(ply) then return end

        local music = BOOK_DOTA.CONFIG.MUSIC
        if not music then return end

        -- Берём текущий играющий трек (если есть) или
        -- генерируем новый через PlayMusicForPhase
        local track = BOOK_DOTA._currentMusicTrack

        -- Если трек ещё не выбран — вызываем принудительно
        if not track then
            BOOK_DOTA:PlayMusicForPhase(S.phase)
            track = BOOK_DOTA._currentMusicTrack
        end

        if track then
            net.Start("BookDota_PlayMusic")
                net.WriteString(track)
                net.WriteFloat(music.volume or 0.5)
            net.Send(ply)
        end
    end)
end)
function BOOK_DOTA:PushUIFlow(ply, flow)
    if not IsValid(ply) then return end
    net.Start("BookDota_UIFlow")
        net.WriteString(flow)
    net.Send(ply)
end
hook.Add("PlayerDisconnected", "BookDota_PlayerLeave", function(ply)
    local sid = ply:SteamID64()
    if not sid then return end

    S.players[sid] = nil

    -- Сброс персистентных данных оружий
    ply.FrostmourneSouls       = nil
    ply.FrostmourneBonusDamage = nil
    ply.BountyOwnedUpgrades    = nil
end)

-- =========================================================
-- ВЫБОР РОЛИ И КОМАНДЫ
-- =========================================================
function BOOK_DOTA:OpenRoleSelect(ply)
    if not IsValid(ply) then return end



    local models = {}
    if BOOK_DOTA.ROLE_MODELS then
        for team, roles in pairs(BOOK_DOTA.ROLE_MODELS) do
            for role, modelPath in pairs(roles) do
                if modelPath and modelPath ~= "" then
                    models[#models + 1] = modelPath
                end
            end
        end
    end

    net.Start("BookDota_MainMenu_Open")
        net.WriteTable(models)
    net.Send(ply)
end
net.Receive("BookDota_RequestMainMenu", function(_, ply)
    if not IsValid(ply) then return end
    if BOOK_DOTA.State.phase ~= "waiting" then return end
    if not ply:GetNWBool("InLobby", false) then return end
    local d = BOOK_DOTA.State.players[ply:SteamID64()]
    if d and d.team then return end   -- уже в команде — нечего показывать
    BOOK_DOTA:PushUIFlow(ply, "main")
end)
local function CountRoleInTeam(role, team)
    local n = 0
    for _, p in ipairs(player.GetAll()) do
        local data = S.players[p:SteamID64()]
        if data and data.role == role and data.team == team then
            n = n + 1
        end
    end
    return n
end

net.Receive("BookDota_PickRole", function(_, ply)
    local role = net.ReadString()
    if not BOOK_DOTA.ROLES[role] then
        BOOK_DOTA:OpenRoleSelect(ply)
        return
    end

    local data = S.players[ply:SteamID64()]
    if not data then
        BOOK_DOTA:OpenRoleSelect(ply)
        return
    end

    if data.role then
        ply:ChatPrint("You already have a role.")
        return
    end

    data.role = role
    ply:ChatPrint("Role selected: " .. BOOK_DOTA.ROLES[role].name)
end)

net.Receive("BookDota_PickTeam", function(_, ply)
    local team = net.ReadUInt(8)

    -- =========================================================
    -- DEFENSE: всегда Radiant (team 3)
    -- =========================================================
    if BOOK_DOTA.GAME_MODE == 4 then
        team = BOOK_DOTA.CONFIG.TEAM_DEFENDER
    end
    if team ~= BOOK_DOTA.CONFIG.TEAM_ATTACKER
        and team ~= BOOK_DOTA.CONFIG.TEAM_DEFENDER then
        BOOK_DOTA:OpenRoleSelect(ply)
        return
    end

    local data = S.players[ply:SteamID64()]
    if not data then
        BOOK_DOTA:OpenRoleSelect(ply)
        return
    end
    if data.team then
        -- Уже в команде — просто игнорируем
        return
    end
    if not data.role then
        -- Роль не выбрана — сначала роль
        ply:ChatPrint("Pick a role first.")
        BOOK_DOTA:OpenRoleSelect(ply)
        return
    end

    -- Проверка лимита роли В ЭТОЙ команде
    local slots = BOOK_DOTA.GetRoleSlots(#player.GetAll())
    local used = CountRoleInTeam(data.role, team)
    if used >= (slots[data.role] or 0) then
        ply:ChatPrint("Role slot is full in this team.")
        BOOK_DOTA:OpenRoleSelect(ply)
        return
    end

    -- Автобаланс команд
    local maxDiff = BOOK_DOTA.CONFIG.TEAM_BALANCE_MAX_DIFF or 1

    local countA = 0
    local countD = 0
    for _, p in ipairs(player.GetAll()) do
        local pd = S.players[p:SteamID64()]
        if pd and pd.team == BOOK_DOTA.CONFIG.TEAM_ATTACKER then countA = countA + 1 end
        if pd and pd.team == BOOK_DOTA.CONFIG.TEAM_DEFENDER then countD = countD + 1 end
    end

    local afterA = countA + (team == BOOK_DOTA.CONFIG.TEAM_ATTACKER and 1 or 0)
    local afterD = countD + (team == BOOK_DOTA.CONFIG.TEAM_DEFENDER and 1 or 0)

    if math.abs(afterA - afterD) > maxDiff then
        ply:ChatPrint("Teams are not balanced. Try joining the other team.")
        BOOK_DOTA:OpenRoleSelect(ply)
        return
    end
    data.team = team
    ply:SetTeam(team)

    if BOOK_DOTA.RefreshAllRelationships then
        BOOK_DOTA:RefreshAllRelationships()
    end

    BOOK_DOTA:RemoveFromLobby(ply)
-- в конце PickTeam, после RemoveFromLobby и спавна:
BOOK_DOTA:PushUIFlow(ply, "game")
    local baseGold
    if BOOK_DOTA:IsSharedGoldMode() then
        -- Каждый вступивший игрок добавляет 100 золота в командную казну.
        baseGold = BOOK_DOTA:AddTeamGold(team, 100)
    else
        baseGold = BOOK_DOTA.CONFIG.START_GOLD_BASE + (BOOK_DOTA.ROLE_GOLD[data.role] or 0)

        -- Если включен режим "Богатый", умножаем на 5.
        if BOOK_DOTA.GAME_MODE == 3 then
            baseGold = baseGold * 5
        end

        data.gold = baseGold
    end
	data._hadFirstSpawn = false
    local model = BOOK_DOTA.GetRoleModel(team, data.role)
    if model then
        ply:SetModel(model)
    end

    ply:Spawn()
    ply:ChatPrint("You joined " .. team .. " as " .. BOOK_DOTA.ROLES[data.role].name)
	ply:EmitSound("dota/ui_hero_picked.ogg", 75, 100)
    ply:ChatPrint(BOOK_DOTA:IsSharedGoldMode()
        and ("Team starting gold: " .. BOOK_DOTA:GetPlayerGold(ply))
        or ("Starting gold: " .. data.gold))
	 BOOK_DOTA:FreezeAtSpawn(ply)
    timer.Simple(1, function()
        if IsValid(ply) then
            BOOK_DOTA:OpenShop(ply)
        end
    end)

    BOOK_DOTA:SyncStateToAll()
    BOOK_DOTA:TryStartPrep()
end)

-- =========================================================
-- ФАЗЫ МАТЧА
-- =========================================================
function BOOK_DOTA:GetPlayersInMatch()
    local list = {}
    for _, ply in ipairs(player.GetAll()) do
        local data = S.players[ply:SteamID64()]
        if data and data.team and data.role then
            list[#list + 1] = ply
        end
    end
    return list
end

function BOOK_DOTA:TryStartPrep()
    if S.phase ~= "waiting" then return end

    -- =========================================================
    -- DEFENSE: достаточно одного игрока в team 3
    -- =========================================================
    if BOOK_DOTA.GAME_MODE == 4 then
        local hasDefender = false
        for _, ply in ipairs(self:GetPlayersInMatch()) do
            local data = S.players[ply:SteamID64()]
            if data and data.team == BOOK_DOTA.CONFIG.TEAM_DEFENDER then
                hasDefender = true
                break
            end
        end
        if hasDefender then self:StartPrep() end
        return
    end

    -- обычная логика
    local hasAttacker = false
    local hasDefender = false
    for _, ply in ipairs(self:GetPlayersInMatch()) do
        local data = S.players[ply:SteamID64()]
        if data.team == BOOK_DOTA.CONFIG.TEAM_ATTACKER then hasAttacker = true end
        if data.team == BOOK_DOTA.CONFIG.TEAM_DEFENDER then hasDefender = true end
    end

    if hasAttacker and hasDefender then
        self:StartPrep()
    end
end
function BOOK_DOTA:StartPrep()
    if S.phase ~= "waiting" then return end

    S.phase = "prep"
    S.phaseEnd = CurTime() + BOOK_DOTA.CONFIG.PREP_TIME

    BOOK_DOTA:SyncStateToAll()

    print("[Dota] Preparation phase started")
    self:UnfreezeAllFromSpawn()
    for _, ply in ipairs(self:GetPlayersInMatch()) do
        ply:ChatPrint("Quick Gamemode Guide and Game Settings/Binds are located in F4 Menu!")
        ply:ChatPrint("Preparation phase: " .. math.floor(BOOK_DOTA.CONFIG.PREP_TIME)
            .. "s. Buy your items and take positions!")
    end

    self:RefreshPrepTimers()
end

-- =========================================================
-- Именованные таймеры подготовки: дают возможность менять
-- оставшееся время через dota_time.
-- =========================================================
function BOOK_DOTA:RefreshPrepTimers()
    timer.Remove("BookDota_PrepSiren")
    timer.Remove("BookDota_PrepEnd")

    local now  = CurTime()
    local left = math.max(0, (S.phaseEnd or now) - now)

    -- Сирена за 5 секунд до боя (если времени меньше — не играем,
    -- иначе она мгновенно «выстрелит» при правке dota_time)
    local sirenDelay = left - 5
    if sirenDelay > 0.05 then
        timer.Create("BookDota_PrepSiren", sirenDelay, 1, function()
            if S.phase ~= "prep" then return end
            for _, p in ipairs(player.GetAll()) do
                if IsValid(p) then
                    p:EmitSound("dota/ui_siren.ogg", 100, 100)
                end
            end
        end)
    end

    timer.Create("BookDota_PrepEnd", math.max(left, 0.01), 1, function()
        if S.phase == "prep" then
            BOOK_DOTA:StartBattle()
        end
    end)
end

-- =========================================================
-- Изменение оставшегося времени текущей фазы
--   delta < 0 — убавить, delta > 0 — прибавить (в секундах)
--   Возвращает: ok, extraSecondsLeft (или сообщение об ошибке)
-- =========================================================
function BOOK_DOTA:ModifyPhaseTime(delta)
    if type(delta) ~= "number" then
        return false, "Amount must be a number."
    end

    local phase = S.phase
    if phase ~= "prep" and phase ~= "battle" then
        return false, "Time can only be changed during prep or battle (now: " .. tostring(phase) .. ")."
    end

    local now    = CurTime()
    local oldEnd = S.phaseEnd or now
    local newEnd = oldEnd + delta

    -- Не позволяем уйти в глубокое прошлое: минимум 0.1с.
    -- Этого хватит, чтобы штатный Think / PrepEnd-таймер
    -- корректно завершил фазу, а не завис.
    if newEnd < now + 0.1 then
        newEnd = now + 0.1
    end

    S.phaseEnd = newEnd

    -- Battle завершается через hook "BookDota_Think" по S.phaseEnd
    -- Prep — через именованный таймер, поэтому его надо пересоздать
    if phase == "prep" then
        self:RefreshPrepTimers()
    end

    self:SyncStateToAll()
    return true, newEnd - now
end

-- =========================================================
-- Команда: dota_time <секунды>
--   Положительное — прибавить, отрицательное — убавить.
--   Пример: dota_time -30   |   dota_time +60   |   dota_time 45
-- =========================================================
local function CmdTime(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only.")
        return
    end

    local amount = tonumber(args[1])
    if not amount then
        local msg = "[Dota] Usage: dota_time <seconds>   (+ add / - subtract). Example: dota_time -30"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end
    amount = math.floor(amount)

    local ok, extra = BOOK_DOTA:ModifyPhaseTime(amount)
    if not ok then
        local msg = "[Dota] " .. tostring(extra or "Failed.")
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local sign = amount >= 0 and "+" or ""
    local msg = string.format(
        "[Dota] Phase time %s%ds → %ds left (phase: %s)",
        sign, amount, math.floor(extra), BOOK_DOTA.State.phase
    )

    if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
end

concommand.Add("dota_time", CmdTime)
concommand.Add("bookdota_time", CmdTime)

function BOOK_DOTA:StartBattle()
    S.phase = "battle"
    S.phaseEnd = CurTime() + BOOK_DOTA.CONFIG.MATCH_TIME
    S.matchStart = CurTime()
	    SetGlobalFloat("bookdota_match_start", S.matchStart)
    if BOOK_DOTA.GAME_MODE == 4 then
        S.phaseEnd = 0     -- нет конца по времени
        if BOOK_DOTA.DefenseResetWaves then BOOK_DOTA:DefenseResetWaves() end
        if BOOK_DOTA.DefenseStart then BOOK_DOTA:DefenseStart() end
    end
    -- Чистим всех крипов, оставшихся с прошлых фаз
    for _, class in ipairs({
        "book_dota_creep_melee",
        "book_dota_creep_ranged",
        "book_dota_creep_roshan",
        "book_dota_creep_lane_melee",
        "book_dota_creep_lane_ranged",
        "book_dota_creep_miniboss",
        "book_dota_creep_boss",
		        "book_dota_creep_lane_catapult",
    }) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if IsValid(ent) then ent:Remove() end
        end
    end

    -- Сбрасываем _spawnedEnts ТОЛЬКО у крип-нод
    -- (у построек оставляем, чтобы не спавнить второй комплект)
    local CREEP_CLASSES = {
        ["book_dota_creep_melee"]       = true,
        ["book_dota_creep_ranged"]      = true,
        ["book_dota_creep_roshan"]      = true,
		        ["book_dota_creep_miniboss"]      = true,
        ["book_dota_creep_boss"]  = true,
        ["book_dota_creep_lane_melee"]  = true,
        ["book_dota_creep_lane_ranged"] = true,
		        ["book_dota_creep_lane_catapult"] = true,

    }

    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if IsValid(node) then
            local cls = node:GetSpawnClass()
            if CREEP_CLASSES[cls] then
                node._spawnedEnts = {}
            end
        end
    end
    -- =========================================================
    -- КАТАПУЛЬТА: спавн раз в 5 минут с начала боя
    --   Первый спавн — на 5:00, затем 10:00, 15:00 ...
    --   В первой волне (t=0) её НЕТ.
    -- =========================================================
    timer.Remove("BookDota_CatapultSpawn")
    if BOOK_DOTA.GAME_MODE ~= 4 then
        timer.Create("BookDota_CatapultSpawn", 300, 0, function()
            if BOOK_DOTA.State.phase ~= "battle" then return end
            if BOOK_DOTA.SpawnLaneCatapults then
                BOOK_DOTA:SpawnLaneCatapults()
            end
        end)
    end
    -- SpawnFromNode вручную НЕ вызываем.
    -- Крипы заспавнятся из retry-таймера (SpawnFromNode → phase ~= battle → timer 1s),
    -- который уже крутится с начала игры.

    BOOK_DOTA:SyncStateToAll()

    print("[Dota] Battle started")

    for _, ply in ipairs(self:GetPlayersInMatch()) do
        ply:ChatPrint("Battle begins!")
        BOOK_DOTA:CloseShop(ply)
    end

    -- Сброс цикла дня/ночи на «день»
    if BOOK_DOTA.DayNight then
        BOOK_DOTA.DayNight.m_IsBattle = false
        BOOK_DOTA.DayNight.m_BattleStartedAt = 0
    end

end
function BOOK_DOTA:EndMatch(winnerTeam)
    if S.phase == "ended" then return end

    -- Если победитель не передан (bookdota_stop, время вышло, ничья и т.п.) —
    -- определяем по фрагам автоматически.
    if winnerTeam == nil then
        local a = (S.teamKills and S.teamKills[BOOK_DOTA.CONFIG.TEAM_ATTACKER]) or 0
        local d = (S.teamKills and S.teamKills[BOOK_DOTA.CONFIG.TEAM_DEFENDER]) or 0

        if a > d then
            winnerTeam = BOOK_DOTA.CONFIG.TEAM_ATTACKER
        elseif d > a then
            winnerTeam = BOOK_DOTA.CONFIG.TEAM_DEFENDER
        else
            winnerTeam = nil -- настоящая ничья
        end
    end

    S.phase = "ended"
    S.phaseEnd = 0
    SetGlobalFloat("bookdota_match_start", 0)

    if BOOK_DOTA.DayNight then
        BOOK_DOTA.DayNight.m_IsBattle = false
        BOOK_DOTA.DayNight.m_BattleStartedAt = 0
    end

    self:UnfreezeAllFromSpawn()

    timer.Simple(1.5, function()
        if BOOK_DOTA.SendRoundSummary then
            BOOK_DOTA:SendRoundSummary()
        end
    end)
if BOOK_DOTA.CommitRoundStats then BOOK_DOTA:CommitRoundStats(winnerTeam) end
    BOOK_DOTA:SyncStateToAll()

    local teamName = winnerTeam == BOOK_DOTA.CONFIG.TEAM_ATTACKER and "Dire"
        or winnerTeam == BOOK_DOTA.CONFIG.TEAM_DEFENDER and "Radiant"
        or "Draw"

    print("[Dota] Match ended. Winner:", teamName)

    for _, ply in ipairs(player.GetAll()) do
        ply:ChatPrint("Match ended. Winner: " .. teamName)
    end

    -- =========================================================
    -- ОВЕРЛЕЙ ПОБЕДИТЕЛЯ (клиентский)
    -- =========================================================
    net.Start("BookDota_MatchEndOverlay")
        net.WriteUInt(winnerTeam or 0, 8)
    net.Broadcast()

    -- =========================================================
    -- ПРОВЕРКА АЧИВОК ПРИ КОНЦЕ МАТЧА
    -- =========================================================
    if BOOK_DOTA.UnlockAchievement then
        local teamKills = BOOK_DOTA.State.teamKills or {}
        local direKills = teamKills[BOOK_DOTA.CONFIG.TEAM_ATTACKER] or 0
        local radiantKills = teamKills[BOOK_DOTA.CONFIG.TEAM_DEFENDER] or 0

        local isTimeout = (S.matchStart and S.phaseEnd and CurTime() >= S.phaseEnd)

        local playersInTeam = { [BOOK_DOTA.CONFIG.TEAM_ATTACKER] = 0, [BOOK_DOTA.CONFIG.TEAM_DEFENDER] = 0 }
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) and not p:IsBot() then
                local d = BOOK_DOTA.State.players[p:SteamID64()]
                if d and d.team then
                    playersInTeam[d.team] = playersInTeam[d.team] + 1
                end
            end
        end

        local enemyTeam = (winnerTeam == BOOK_DOTA.CONFIG.TEAM_ATTACKER)
            and BOOK_DOTA.CONFIG.TEAM_DEFENDER
            or BOOK_DOTA.CONFIG.TEAM_ATTACKER

        local myTeamCount = playersInTeam[winnerTeam] or 0
        local enemyTeamCount = playersInTeam[enemyTeam] or 0

        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) or ply:IsBot() then continue end
            local data = BOOK_DOTA.State.players[ply:SteamID64()]
            if not data or not data.team then continue end

            if data.team == winnerTeam then
                if isTimeout and enemyTeamCount >= 1 then
                    BOOK_DOTA:UnlockAchievement(ply, "warriors_endurance")
                end
                if isTimeout and enemyTeamCount >= 1 and not data.lostStructure then
                    BOOK_DOTA:UnlockAchievement(ply, "untouchable")
                end
                if (data.deaths or 0) == 0 and enemyTeamCount >= 1 then
                    BOOK_DOTA:UnlockAchievement(ply, "immortal")
                end
                if (data.kills or 0) == 0 and (data.assists or 0) >= 10 then
                    BOOK_DOTA:UnlockAchievement(ply, "pacifist")
                end

                if BOOK_DOTA.AwardTycoonAchievement then
                    BOOK_DOTA:AwardTycoonAchievement()
                end

                if myTeamCount >= 2 and enemyTeamCount >= 2 then
                    local myKills = data.kills or 0

                    local myTeamKillsWithoutMe = 0
                    for _, p2 in ipairs(player.GetAll()) do
                        if IsValid(p2) and p2 ~= ply then
                            local d2 = BOOK_DOTA.State.players[p2:SteamID64()]
                            if d2 and d2.team == data.team then
                                myTeamKillsWithoutMe = myTeamKillsWithoutMe + (d2.kills or 0)
                            end
                        end
                    end

                    local enemyTeamKills = (winnerTeam == BOOK_DOTA.CONFIG.TEAM_ATTACKER)
                        and radiantKills or direKills

                    if myKills > myTeamKillsWithoutMe and myKills > enemyTeamKills then
                        BOOK_DOTA:UnlockAchievement(ply, "overlord")
                    end
                end
            end
        end
    end

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        local t = ply:Team()
        if t == 2 or t == 3 then
            if t == winnerTeam then
                if t == 2 then ply:EmitSound("dota/Music_valve_dota_001_stingers_dire_win.ogg", 100, 100)
                else ply:EmitSound("dota/Music_valve_dota_001_stingers_radiant_win.ogg", 100, 100) end
            else
                if t == 2 then ply:EmitSound("dota/Music_valve_dota_001_stingers_dire_lose.ogg", 100, 100)
                else ply:EmitSound("dota/Music_valve_dota_001_stingers_radiant_lose.ogg", 100, 100) end
            end
        end
    end

    local slowmoTime = BOOK_DOTA.CONFIG.END_SLOWMO_TIME or 3
    local slowmoScale = BOOK_DOTA.CONFIG.END_SLOWMO_SCALE or 0.2

    game.SetTimeScale(slowmoScale)

    timer.Simple(slowmoTime, function()
        game.SetTimeScale(1)
    end)

    timer.Simple(BOOK_DOTA.CONFIG.END_DELAY or 15, function()
        BOOK_DOTA:NextRoundOrMap()
    end)
end
function BOOK_DOTA:NextRoundOrMap()
    local action = BOOK_DOTA.CONFIG.END_ACTION or "next_round"
    local maxRounds = BOOK_DOTA.CONFIG.ROUNDS_PER_MAP or 3

    if action == "next_round" then
        if S.roundNumber < maxRounds then
            S.roundNumber = S.roundNumber + 1
            BOOK_DOTA:RestartRound()
        else
            BOOK_DOTA:ChangeToRandomMap()
        end

    elseif action == "random_map" then
        BOOK_DOTA:ChangeToRandomMap()

    elseif action == "vote" then
        if S.roundNumber < maxRounds then
            S.roundNumber = S.roundNumber + 1
            BOOK_DOTA:RestartRound()
        elseif BOOK_DOTA.StartMapVote then
            BOOK_DOTA.StartMapVote(false)
        else
            print("[Dota] END_ACTION = 'vote', но BOOK_DOTA.StartMapVote не определён.")
        end
    end
end
-- =========================================================
-- ПЕРЕСПАВН ВСЕХ СТРОЕНИЙ И КРИПОВ
-- Удаляет всё, что было заспавнено нодами, чистит
-- _spawnedEnts у каждой ноды и спавнит заново.
-- =========================================================
function BOOK_DOTA:RespawnAllMapEntities()
    -- 0) Снимаем все старые цепочки респавна нод
    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if IsValid(node) then
            timer.Remove("BookDota_NodeRespawn_" .. node:EntIndex())
        end
    end

    -- 1. Удаляем всё, что относится к нодам
    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if not IsValid(node) then continue end

        if node._spawnedEnts then
            for _, ent in ipairs(node._spawnedEnts) do
                if IsValid(ent) then
                    ent:Remove()
                end
            end
        end
        node._spawnedEnts = {}
    end

    -- 2. На всякий случай удаляем «осиротевшие» постройки
    -- (например, если ноды пересоздали, а старые ентити остались)
    -- ДОБАВЛЕНЫ НОВЫЕ ПОСТРОЙКИ
    for _, class in ipairs({ 
        "thaum_tower", 
        "thaum_fountain", 
        "thaum_avanpost", 
        "thaum_forge",
        "thaum_sanctum",
        "thaum_altar",
        "thaum_portal",
        "thaum_observer"
    }) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if IsValid(ent) then
                ent:Remove()
            end
        end
    end

    -- 3. Удаляем всех крипов (они привязаны к нодам и не должны
    -- переживать раунд)
    for _, class in ipairs({
        "book_dota_creep_melee",
        "book_dota_creep_ranged",
        "book_dota_creep_roshan",
        "book_dota_creep_miniboss",
        "book_dota_creep_boss",
		"book_dota_creep_lane_melee",
		"book_dota_creep_lane_ranged",
		"book_dota_creep_lane_catapult",
    }) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if IsValid(ent) then
                ent:Remove()
            end
        end
    end

    -- 4. Спавним всё заново
    for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
        if IsValid(node) then
            if BOOK_DOTA.SpawnFromNode then
                BOOK_DOTA.SpawnFromNode(node)
            end
        end
    end
end
function BOOK_DOTA:RestartRound()
    print("[Dota] Restarting round", S.roundNumber)

    S.phase = "waiting"
    S.phaseEnd = 0
    S.matchStart = 0
    S.teamGold = { [2] = 0, [3] = 0 }
    S.teamKills[BOOK_DOTA.CONFIG.TEAM_ATTACKER] = 0
    S.teamKills[BOOK_DOTA.CONFIG.TEAM_DEFENDER] = 0
    S.firstBlood = nil
	if BOOK_DOTA.DefenseResetWaves then BOOK_DOTA:DefenseResetWaves() end
    -- =========================================================
    -- Переспавн всех построек и крипов
    -- =========================================================
    BOOK_DOTA:RespawnAllMapEntities()
SetGlobalFloat("bookdota_match_start", 0)
    for _, ply in ipairs(player.GetAll()) do
        local data = S.players[ply:SteamID64()]
        if data then
            data.role = nil
            data.team = nil
            data.gold = 0
            data.kills = 0
            data.deaths = 0
            data.assists = 0
            data.savedWeapons = {}
            data.lifeKills = 0
            data._hadFirstSpawn = false
            data._receivedFirstGem = false

            data.round_damage_dealt    = 0
            data.round_damage_taken    = 0
            data.round_creep_kills     = 0
            data.round_building_damage = 0
data.level   = 1
data.xp      = 0
data.xpTotal = 0
            data.lostStructure = false -- NEW
        end

        if IsValid(ply) then
            -- =========================================================
            -- ОЧИСТКА ЭКИПИРОВКИ
            -- =========================================================
            ply.EquipInventory = {}
            ply.Equipped = {}
            ply.EquipSnapshot = {}
            ply.EquipActiveSlot = nil
            ply.EquipActiveCdEnd = 0
            ply.EquipManaBonusApplied = 0
            ply.EquipBuffs = { health = 0, armor = 0, speed = 0, damage = 0, mana = 0 }
            ply._EquipTimedBuffs = nil

            -- Синхронизация с клиентом (чтобы UI очистился, если открыт)
            net.Start("Equip_SyncFull")
                net.WriteTable({
                    inventory = {},
                    equipped  = {},
                    buffs     = { health = 0, armor = 0, speed = 0, damage = 0, mana = 0 },
                    activeSlot = "",
                    activeCdEnd = 0,
                })
            net.Send(ply)
  -- =========================================================
    -- СБРОС FROSTMOURNE (души)
    -- =========================================================
    ply.FrostmourneSouls       = 0
    ply.FrostmourneBonusDamage = 0
    ply:SetNWInt("FrostmourneSouls", 0)

    -- Останавливаем снежную бурю, если была
    timer.Remove("SnowstormTimer_" .. ply:EntIndex())

    -- =========================================================
    -- СБРОС NEXTGEN (улучшения bounty)
    -- =========================================================
    ply.BountyOwnedUpgrades = {}

    -- Если сейчас в руках nextgen — сбрасываем и его NW-поля
    local activeWep = ply:GetActiveWeapon()
    if IsValid(activeWep) and activeWep:GetClass() == "weapon_book_nextgen" then
        activeWep.BountyProgress = 0
        activeWep.BountyTokens = 0
        activeWep.BountyNextMilestone = activeWep.FirstBountyMilestone or 250
        activeWep.BountyUpgradePending = false
        activeWep.BountyCurrentChoices = {}
        activeWep.BountyOwnedUpgrades = ply.BountyOwnedUpgrades

        for i = 1, 10 do
            local setter = "SetBountyUpgrade" .. i
            if activeWep[setter] then activeWep[setter](activeWep, 0) end
        end

        activeWep:SetNWInt("BountyProgress", 0)
        activeWep:SetNWInt("BountyTokens", 0)
        activeWep:SetNWInt("BountyMilestone", activeWep.FirstBountyMilestone or 250)
        activeWep:SetNWInt("BountyUpgradeCount", 0)
    end

    -- Также чистим все nextgen-оружия в инвентаре (мало ли)
    for _, w in ipairs(ply:GetWeapons()) do
        if IsValid(w) and w:GetClass() == "weapon_book_nextgen" then
            w.BountyOwnedUpgrades = ply.BountyOwnedUpgrades
            w.BountyProgress = 0
            w.BountyTokens = 0
            w.BountyNextMilestone = w.FirstBountyMilestone or 250
            w.BountyUpgradePending = false
            w.BountyCurrentChoices = {}
            for i = 1, 10 do
                local setter = "SetBountyUpgrade" .. i
                if w[setter] then w[setter](w, 0) end
            end
            w:SetNWInt("BountyProgress", 0)
            w:SetNWInt("BountyTokens", 0)
            w:SetNWInt("BountyMilestone", w.FirstBountyMilestone or 250)
            w:SetNWInt("BountyUpgradeCount", 0)
        end
    end

    -- Существующий код ниже
    ply:StripWeapons()

    -- Самоцветы и сокеты не переносятся между раундами.
    if LOTB_GEMS and LOTB_GEMS.ResetRound then
        LOTB_GEMS.ResetRound(ply)
    end

    ply:SetTeam(1)
    BOOK_DOTA:SendToLobby(ply)
    BOOK_DOTA:UnfreezeFromSpawn(ply)
    BOOK_DOTA:PushUIFlow(ply, "main")
end
    end

    BOOK_DOTA:SyncStateToAll()

    for _, ply in ipairs(player.GetAll()) do
        ply:ChatPrint("Round " .. S.roundNumber .. " / " .. (BOOK_DOTA.CONFIG.ROUNDS_PER_MAP or 3) .. " starting. Choose your role!")
    end
end
function BOOK_DOTA:ChangeToRandomMap()
    local pool = BOOK_DOTA.CONFIG.MAP_POOL or {}
    if #pool == 0 then
        print("[Dota] MAP_POOL empty.")
        return
    end

    local map = pool[math.random(#pool)]
    print("[Dota] Changing map to", map)

    RunConsoleCommand("changelevel", map)
end
-- =========================================================
-- KILL ANNOUNCEMENTS
--   Стрик = lifeKills (сбрасывается при респавне игрока)
--   Мультикилл = серия килов за 30с (сбрасывается при респавне)
--   First Blood = 1 раз за раунд
-- =========================================================
local MULTIKILL_WINDOW = 30

function BOOK_DOTA:ProcessKillAnnouncement(killer, victim)
    if not IsValid(killer) or not killer:IsPlayer() then return end
    if not IsValid(victim) or not victim:IsPlayer() then return end
    if BOOK_DOTA.State.phase ~= "battle" then return end

    local killerData = BOOK_DOTA.State.players[killer:SteamID64()]
    if not killerData then return end

    local now = CurTime()

    -- ==== Мультикилл ====
    local lastKill = killerData._lastKillAt or 0
    if lastKill > 0 and (now - lastKill) <= MULTIKILL_WINDOW then
        killerData._multikillCount = (killerData._multikillCount or 0) + 1
    else
        killerData._multikillCount = 1
    end
    killerData._lastKillAt = now
    local multiLevel = killerData._multikillCount

    -- ==== First Blood ====
    local isFirstBlood = false
    if not BOOK_DOTA.State.firstBlood then
        BOOK_DOTA.State.firstBlood = true
        isFirstBlood = true
    end

    -- ==== Стрик (только на новых майлстоунах 3..10) ====
    local streakLevel   = killerData.lifeKills or 0
    local lastMilestone = killerData._lastAnnouncedMilestone or 0
    local streakMilestone = false
    if streakLevel >= 3 and streakLevel <= 10 and streakLevel > lastMilestone then
        streakMilestone = true
        killerData._lastAnnouncedMilestone = streakLevel
    end

    -- ==== Отправка ====
    if isFirstBlood then
        self:SendKillAnnounce("firstblood", killer, victim, 0, false, 0)
    end

    if streakMilestone then
        local hasSuffix = (multiLevel >= 2)
        self:SendKillAnnounce("streak", killer, victim, streakLevel,
            hasSuffix, hasSuffix and multiLevel or 0)
    elseif multiLevel >= 5 then
        -- Rampage вне майлстоуна стрика — всё равно показываем
        self:SendKillAnnounce("multikill", killer, victim, 5, false, 0)
    elseif multiLevel >= 2 then
        self:SendKillAnnounce("multikill", killer, victim, multiLevel, false, 0)
    end
end

function BOOK_DOTA:SendKillAnnounce(annType, killer, victim, level, withMulti, multiLevel)
    net.Start("BookDota_KillAnnounce")
        net.WriteString(annType)
        net.WriteString(killer:Nick())
        net.WriteString(victim:Nick())
        net.WriteUInt(killer:Team() or 0, 8)
        net.WriteUInt(math.min(level, 255), 8)
        net.WriteBool(withMulti and true or false)
        net.WriteUInt(math.min(multiLevel or 0, 255), 8)
    net.Broadcast()
end
-- =========================================================
-- THINK: проверка конца матча
-- =========================================================
hook.Add("Think", "BookDota_Think", function()
    if S.phase ~= "battle" then return end

    -- =========================================================
    -- DEFENSE: матч не заканчивается по времени
    -- =========================================================
    if BOOK_DOTA.GAME_MODE == 4 then return end


    if CurTime() >= S.phaseEnd then
        local a = S.teamKills[BOOK_DOTA.CONFIG.TEAM_ATTACKER] or 0
        local d = S.teamKills[BOOK_DOTA.CONFIG.TEAM_DEFENDER] or 0

        if a > d then
            BOOK_DOTA:EndMatch(BOOK_DOTA.CONFIG.TEAM_ATTACKER)
        elseif d > a then
            BOOK_DOTA:EndMatch(BOOK_DOTA.CONFIG.TEAM_DEFENDER)
        else
            BOOK_DOTA:EndMatch(nil)
        end
    end
end)
-- =========================================================
-- СКРИНБОРД: рассылка статистики
-- =========================================================
local nextScoreboardSync = 0

function BOOK_DOTA:SyncScoreboard()
    -- Собираем минимальный массив
    local rows = {}
    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) then continue end

        local data = S.players[p:SteamID64()]
        if not data then continue end

        rows[#rows + 1] = {
            sid       = p:SteamID64(),
            nick      = p:Nick(),
            team      = data.team or 0,
            role      = data.role or "",
            kills     = data.kills or 0,
            deaths    = data.deaths or 0,
            assists   = data.assists or 0,
            gold      = data.gold or 0,
            lifeKills = data.lifeKills or 0,
            alive     = p:Alive() and 1 or 0,
            inLobby   = p:GetNWBool("InLobby", false) and 1 or 0,
            isBot     = p:IsBot() and 1 or 0,
        }
    end

    -- Пустой сервер/лобби: не рассылаем пустой scoreboard.
    if #rows == 0 then return end

    net.Start("BookDota_Scoreboard")
        net.WriteTable(rows)
    net.Broadcast()
end

hook.Add("Think", "BookDota_ScoreboardThink", function()
    local now = CurTime()
    if now < nextScoreboardSync then return end
    nextScoreboardSync = now + 1.5

    -- SyncScoreboard сам проверяет наличие игроков и делает только один проход.
    BOOK_DOTA:SyncScoreboard()
end)
-- =========================================================
-- УБИЙСТВА / СМЕРТИ
--
-- ТУТ ВАЖНО: этот хук начисляет килл ТОЛЬКО когда:
--   - attacker — валидный игрок,
--   - attacker != victim,
--   - attacker из другой команды.
--
-- ВСЕ ОСТАЛЬНЫЕ СЛУЧАИ (attacker = турель, NPC, nil, союзник)
-- обрабатывает sv_killcredit.lua, который тоже слушает PlayerDeath.
--
-- deaths +1 считается ТОЛЬКО ЗДЕСЬ (чтобы не задвоить).
-- =========================================================
hook.Add("PlayerDeath", "BookDota_Death", function(ply, inflictor, attacker)
    -- Звук смерти — ВСЕГДА, независимо от фазы.
    -- Отправляем первым делом, ещё до любых проверок.
    if IsValid(ply) then
        net.Start("BookDota_DeathSound")
        net.Send(ply)
    end

    -- Вне фазы боя киллы/deaths/gold не начисляем.
    if S.phase ~= "battle" then return end

    local victimData = S.players[ply:SteamID64()]
    if not victimData then return end

    -- Учитываем смерть (один раз)
    victimData.deaths = (victimData.deaths or 0) + 1

    -- Начисляем килл только если attacker — игрок-враг
    if not (IsValid(attacker) and attacker:IsPlayer() and attacker ~= ply) then
        return
    end
	
    local killerData = S.players[attacker:SteamID64()]
    if not killerData then return end

    if killerData.team == victimData.team then
        -- Союзник убил союзника — не начисляем килл.
        -- sv_killcredit тоже не начислит (он проверит это).
        return
    end
	    -- Ачивка: Kill Steal (Фатальный удар, а до этого нанёс < 10% урона)
    -- =========================================================
    -- АЧИВКА: Kill Steal
    -- =========================================================
    if BOOK_DOTA.UnlockAchievement and attacker:IsPlayer() then
        local killerSid = attacker:SteamID64()
        local maxHp = math.max(ply:GetMaxHealth(), 1)
        
        -- Берём урон, который был нанесён ДО фатального удара
        local damageBefore = ply._DamageBeforeHit and ply._DamageBeforeHit[killerSid] or 0
        
        -- Считаем процент
        local percent = damageBefore / maxHp
        
        -- Если до фатального удара нанёс менее 10% от максимального HP
        -- (и это точно не суицид)
        if percent < 0.08 then
            BOOK_DOTA:UnlockAchievement(attacker, "kill_steal")
        end
    end
    -- Ачивка: Last Stand (убийство на 10% HP или меньше)
    if BOOK_DOTA.UnlockAchievement and attacker:Health() > 0 then
        local hpPercent = attacker:Health() / attacker:GetMaxHealth()
        if hpPercent <= 0.10 then
            BOOK_DOTA:UnlockAchievement(attacker, "last_stand")
        end
    end
	    -- Ачивка: Six Feet Under (убить под станом/рутом)
    if BOOK_DOTA.UnlockAchievement then
        -- Проверяем, что жертва была застанена или зарутена
        if ply:GetNWBool("BookDota_Stunned", false) 
           or (ply._StunEnd and ply._StunEnd > CurTime()) then
            BOOK_DOTA:UnlockAchievement(attacker, "six_feet_under")
        end
    end
    -- =========================================================
    -- НОВАЯ ФОРМУЛА: 25 + kills victim за жизнь × 5 + role bounty
    -- =========================================================
    local cfg       = BOOK_DOTA.KILL_GOLD or {}
    local baseGold  = cfg.BASE or 25
    local perKill   = cfg.PER_KILL or 5
    local roleBonus = (cfg.ROLE_BOUNTY and cfg.ROLE_BOUNTY[victimData.role]) or 0

    local victimLifeKills = victimData.lifeKills or 0
    local gold = baseGold + victimLifeKills * perKill + roleBonus

    -- =========================================================
    -- КРАЖА ЗОЛОТА (GOLD STEAL)
    -- =========================================================
    local victimGold = BOOK_DOTA:GetPlayerGold(ply)
    local stealAmount = 0

    if victimGold > 0 then
        -- Забираем 10% баланса жертвы, но не более 50 монет.
        stealAmount = math.min(math.floor(victimGold * 0.10), 50)
        if BOOK_DOTA:IsSharedGoldMode() then
            BOOK_DOTA:SpendPlayerGold(ply, stealAmount)
        else
            victimData.gold = math.max(0, victimGold - stealAmount)
        end
        gold = gold + stealAmount
    end

    killerData.kills     = (killerData.kills or 0) + 1
    killerData.lifeKills = (killerData.lifeKills or 0) + 1
    BOOK_DOTA:AddPlayerGold(attacker, gold)
	    BOOK_DOTA:NotifyGoldGain(attacker, gold)
    -- Анонс вызываем ОДИН раз (он же инкрементит _multikillCount)
    if BOOK_DOTA.ProcessKillAnnouncement then
        BOOK_DOTA:ProcessKillAnnouncement(attacker, ply)
    end

    if BOOK_DOTA.UnlockAchievement then
        BOOK_DOTA:UnlockAchievement(attacker, "first_blood")
    end

    -- Проверяем _multikillCount (он обновляется в ProcessKillAnnouncement)
    if BOOK_DOTA.UnlockAchievement and killerData._multikillCount and killerData._multikillCount >= 5 then
        BOOK_DOTA:UnlockAchievement(attacker, "soulseeker")
    end
    S.teamKills[killerData.team] = (S.teamKills[killerData.team] or 0) + 1

    -- =========================================================
    -- Ассисты
    -- =========================================================
    local assistList = {}
    if BOOK_DOTA.AwardAssists then
        assistList = BOOK_DOTA:AwardAssists(ply, attacker, gold) or {}
    end

    BOOK_DOTA:SyncStateToAll()
	-- Звук смерти союзника
    for _, p in ipairs(player.GetAll()) do
        if p:Team() == victimData.team then
            p:EmitSound("dota/ui_notification_team_death.ogg", 75, 100)
        end
    end

    if not (IsValid(attacker) and attacker:IsPlayer() and attacker ~= ply) then
        return
    end
    -- ... (существующий код) ...

    -- Звук килла союзника (убийцы)
    for _, p in ipairs(player.GetAll()) do
        if p:Team() == killerData.team then
            p:EmitSound("dota/ui_notification_team_kill.ogg", 75, 100)
        end
    end
		    print(string.format("[Dota] Send killfeed: killer=%s (%s) victim=%s (%s)",
        attacker:Nick(), tostring(killerData.team),
        ply:Nick(), tostring(victimData.team)))
    -- Звук монет для убийцы
    attacker:EmitSound("dota/ui_coins.ogg", 75, 100)
    net.Start("BookDota_KillFeed")
        net.WriteUInt(killerData.team or 0, 8)
        net.WriteUInt(victimData.team or 0, 8)
        net.WriteString(attacker:Nick())
        net.WriteString(ply:Nick())
        net.WriteUInt(math.min(gold, 65535), 16)
        -- Ассисты
        net.WriteUInt(#assistList, 8)
        for _, a in ipairs(assistList) do
            net.WriteString(a.nick)
            net.WriteUInt(math.min(a.gold, 65535), 16)
        end
    net.Broadcast()

    local teamKills = S.teamKills[killerData.team] or 0
    if teamKills >= BOOK_DOTA.CONFIG.KILLS_TO_WIN then
        BOOK_DOTA:EndMatch(killerData.team)
    end
end)

-- Сохраняем инвентарь при смерти
hook.Add("PlayerDeath", "BookDota_SaveInventory", function(ply)
    local data = S.players[ply:SteamID64()]
    if not data then return end

    local saved = {}
    for _, wep in ipairs(ply:GetWeapons()) do
        local class = wep:GetClass()
        if class ~= "weapon_book_throwing_kniver"
            and class ~= "weapon_book_arcane_sword" then
            saved[#saved + 1] = {
                class = class,
                clip = (wep.Clip1 and wep:Clip1()) or 0,
            }
        end
    end
    data.savedWeapons = saved
end)

-- =========================================================
-- РЕСПАВН
-- =========================================================
hook.Add("PlayerDeath", "BookDota_Respawn", function(ply)
    local data = S.players[ply:SteamID64()]
    if not data then return end

    -- Если в лобби — своя логика через BookDota_LobbyDeathTime
    if ply:GetNWBool("InLobby", false) then
        return
    end

    -- Базовое время респавна
    local respawnTime = BOOK_DOTA.CONFIG.RESPAWN_TIME
    
    -- Вне фазы боя (например, в waiting) штраф не нужен
    if S.phase ~= "battle" then
        ply:SetNWFloat("BookDota_DeathTime", CurTime() + respawnTime)
        return
    end

    -- =========================================================
    -- 1. ШТРАФ ЗА ЗОЛОТО (+1 сек за каждые 500g, макс +5 сек)
    -- =========================================================
    local gold = BOOK_DOTA:GetPlayerGold(ply)
    local goldPenalty = math.min(math.floor(gold / 500), 5)
    
    -- =========================================================
    -- 2. ШТРАФ ЗА K/D/A (Нагиб)
    -- =========================================================
    local k = data.kills or 0
    local d = data.deaths or 0
    local a = data.assists or 0
    
    -- Считаем коэффициент полезности (K+A) / (D+1)
    -- +1 в знаменателе защищает от деления на ноль и смягчает первых смертей
    local kda = (k + a) / (d + 1)
    
    local kdaPenalty = 0
    if kda > 2.0 then
        -- За каждые 0.5 очка свыше 2.0 даем +1 секунду (макс +5)
        kdaPenalty = math.min(math.floor((kda - 2.0) / 0.5), 5)
    end

    -- Итоговое время
    local finalRespawn = respawnTime + goldPenalty + kdaPenalty

    ply:SetNWFloat("BookDota_DeathTime", CurTime() + finalRespawn)
    
    -- Уведомляем игрока в чат, чтобы он знал, почему так долго
    if goldPenalty > 0 or kdaPenalty > 0 then
        ply:ChatPrint(string.format("Respawn penalty: +%ds (Gold) +%ds (KDA). Total: %ds", 
            goldPenalty, kdaPenalty, finalRespawn))
    end
end)
-- =========================================================
-- СПАВН ИГРОКА
-- =========================================================
hook.Add("PlayerSpawn", "BookDota_Spawn", function(ply)
    local data = S.players[ply:SteamID64()]
    if not data then return end
    if not data.team or not data.role then return end

    if ply:GetNWBool("InLobby", false) then
        BOOK_DOTA:SendToLobby(ply)
        return
    end

    local model = BOOK_DOTA.GetRoleModel(data.team, data.role)
    if model then
        ply:SetModel(model)
    end

    local spawnEnt = BOOK_DOTA:FindPlayerSpawn(ply)
    if IsValid(spawnEnt) then
        local pos = spawnEnt:GetPos()
        local ang = spawnEnt:GetAngles()
        pos = pos + Vector(math.random(-32, 32), math.random(-32, 32), 0)
        ply:SetPos(pos)
        ply:SetEyeAngles(Angle(0, ang.y, 0))

        timer.Simple(0.05, function()
            if IsValid(ply) then
                local tr = util.TraceHull({
                    start = ply:GetPos() + Vector(0, 0, 32),
                    endpos = ply:GetPos() + Vector(0, 0, -32),
                    mins = Vector(-16, -16, 0),
                    maxs = Vector(16, 16, 72),
                    filter = ply,
                })
                if tr.Hit then
                    ply:SetPos(tr.HitPos + Vector(0, 0, 16))
                end
            end
        end)
    end

    local stats = BOOK_DOTA.GetRoleStats(data.role)

    ply:SetMaxHealth(stats.health or 100)
    ply:SetHealth(stats.health or 100)
    if not data._receivedFirstGem then
        data._receivedFirstGem = true
        if LOTB_GEMS and LOTB_GEMS.GiveGem then
            local basicColors = { "red", "blue", "green", "yellow" }
            local color = basicColors[math.random(#basicColors)]
            LOTB_GEMS.GiveGem(ply, color, "common")
        end
    end

    if data._hadFirstSpawn then
        ply:EmitSound("dota/respawn.ogg", 100, 100)
    else
        data._hadFirstSpawn = true
    end
    ply:SetArmor(stats.armor or 0)
    if stats.maxArmor then
        ply:SetMaxArmor(stats.maxArmor)
    end

    local speedMult = stats.speed or 1.0
    local moveSpeed = 400 * speedMult
    -- No separate walk/sprint speeds: Shift no longer changes movement speed.
    ply:SetWalkSpeed(moveSpeed)
    ply:SetRunSpeed(moveSpeed)

    ply:StripWeapons()
    ply:Give("weapon_book_throwing_kniver")

    if data.savedWeapons then
        for _, entry in ipairs(data.savedWeapons) do
            local class = entry.class or entry
            local clip = entry.clip or 0

            if not ply:HasWeapon(class) then
                ply:Give(class)
                local w = ply:GetWeapon(class)
                if IsValid(w) and w.SetClip1 and clip > 0 then
                    w:SetClip1(clip)
                end
            end
        end
    end

    if stats.manaAmmo and stats.manaAmmo > 0 then
        ply:SetAmmo(stats.manaAmmo, "book_mana")
    end
    if stats.manaAmmo and stats.manaAmmo > 0 then
        ply:SetAmmo(stats.manaAmmo, "book_mana")
        -- Публикуем базовый максимум (роль). Дальше ApplyBuffs пересчитает
        -- с учётом экипировки/уровня и обновит это значение.
        ply:SetNWInt("BookDota_MaxMana", stats.manaAmmo)
    end
    -- Сброс стрика «за эту жизнь»
    data.lifeKills = 0
    data._lastAnnouncedMilestone = 0
    data._multikillCount = 0
    data._lastKillAt = 0
	    -- Пересчёт баффов экипировки поверх статов роли
    if EQUIPMENT and EQUIPMENT.ReapplyAfterRoleSpawn then
        timer.Simple(0.35, function()
            if IsValid(ply) then
                EQUIPMENT.ReapplyAfterRoleSpawn(ply)
            end
        end)
    end
	if S.phase == "waiting" then
        BOOK_DOTA:FreezeAtSpawn(ply)
    end
end)

-- =========================================================
-- ПОИСК ТОЧКИ СПАВНА
-- =========================================================
-- =========================================================
-- ПОИСК ТОЧКИ СПАВНА
-- =========================================================
function BOOK_DOTA:FindPlayerSpawn(ply)
    local data = S.players[ply:SteamID64()]
    if not data or not data.team or not data.role then return nil end

    local candidates = {}
    for _, ent in ipairs(ents.FindByClass("ent_book_dota_spawn")) do
        if not IsValid(ent) then continue end
        if ent:GetTeamId() ~= data.team then continue end

        local role = ent:GetRoleId()
        if role ~= "any" and role ~= data.role then continue end

        candidates[#candidates + 1] = ent
    end

    -- Если есть точки спавна — возвращаем их
    if #candidates > 0 then
        table.sort(candidates, function(a, b)
            return (a:GetPriority() or 0) > (b:GetPriority() or 0)
        end)

        local best = {}
        local bestPriority = candidates[1]:GetPriority() or 0
        for _, ent in ipairs(candidates) do
            if (ent:GetPriority() or 0) == bestPriority then
                best[#best + 1] = ent
            end
        end

        local chosen = best[math.random(#best)]
        
        -- Если это ЕДИНСТВЕННАЯ точка у команды, смещаем позицию по кругу,
        -- чтобы игроки не спавнились друг в друге и не застревали в стенах.
        local allTeamSpawns = 0
        for _, ent in ipairs(ents.FindByClass("ent_book_dota_spawn")) do
            if IsValid(ent) and ent:GetTeamId() == data.team then
                allTeamSpawns = allTeamSpawns + 1
            end
        end

        if allTeamSpawns <= 1 then
            -- Генерируем случайный угол и радиус для разброса
            local ang = math.random() * math.pi * 2
            local rad = math.random(32, 96) -- от 32 до 96 юнитов от центра
            
            -- Ищем точку под ногами (TraceHull вниз)
            local startPos = chosen:GetPos() + Vector(math.cos(ang) * rad, math.sin(ang) * rad, 64)
            local tr = util.TraceHull({
                start  = startPos,
                endpos = startPos + Vector(0, 0, -256),
                mins   = Vector(-16, -16, 0),
                maxs   = Vector(16, 16, 72),
                filter = ply,
                mask   = MASK_PLAYERSOLID,
            })
            
            -- Если нашли пол — возвращаем этот "эрзац-спавн"
            if tr.Hit and not tr.StartSolid then
                local fakeSpawn = ents.Create("info_target")
                if IsValid(fakeSpawn) then
                    fakeSpawn:SetPos(tr.HitPos + Vector(0, 0, 1))
                    fakeSpawn:SetAngles(chosen:GetAngles())
                    fakeSpawn:Spawn()
                    fakeSpawn:SetNoDraw(true)
                    fakeSpawn:SetNotSolid(true)
                    fakeSpawn:DrawShadow(false)
                    -- Удаляем через секунду, чтобы не засорять карту
                    timer.Simple(1, function()
                        if IsValid(fakeSpawn) then fakeSpawn:Remove() end
                    end)
                    return fakeSpawn
                end
            end
        end

        -- Обычный возврат, если не сработал разброс
        return chosen
    end

    -- =========================================================
    -- ФОЛЛБЭК: Нет точек спавна — ищем место у фонтана
    -- =========================================================
    local fountain = nil
    for _, ent in ipairs(ents.FindByClass("thaum_fountain")) do
        if IsValid(ent) and ent.GetTeamId and ent:GetTeamId() == data.team then
            if not ent.Health or ent:Health() > 0 then
                fountain = ent
                break
            end
        end
    end

    if IsValid(fountain) then
        local center = fountain:GetPos()
        
        -- Радиус фонтана (по умолчанию 128)
        local r = 128
        if fountain.OBBMaxs and fountain.OBBMins then
            local maxs = fountain:OBBMaxs()
            local mins = fountain:OBBMins()
            local rx = math.max(math.abs(maxs.x), math.abs(mins.x))
            local ry = math.max(math.abs(maxs.y), math.abs(mins.y))
            r = math.max(rx, ry)
        end
        r = math.max(r, 64)

        local offset = r + 32 + 16

        -- Функция поиска точки рядом с фонтаном (как в sv_teleport.lua)
        local function TrySpot(dir)
            local p = center + dir * offset
            local startPos = p + Vector(0, 0, 32)
            local tr = util.TraceHull({
                start  = startPos,
                endpos = startPos + Vector(0, 0, -512),
                mins   = Vector(-16, -16, 0),
                maxs   = Vector(16, 16, 72),
                mask   = MASK_PLAYERSOLID,
                filter = ply,
            })
            if not tr.Hit then return nil end

            -- Проверяем, что не застряли в стене
            local check = util.TraceHull({
                start  = tr.HitPos + Vector(0, 0, 1),
                endpos = tr.HitPos + Vector(0, 0, 1),
                mins   = Vector(-16, -16, 0),
                maxs   = Vector(16, 16, 72),
                mask   = MASK_PLAYERSOLID,
                filter = ply,
            })
            if check.StartSolid then return nil end

            return tr.HitPos + Vector(0, 0, 1)
        end

        local candidates_dirs = {}
        for i = 0, 7 do
            local ang = (i / 8) * math.pi * 2
            candidates_dirs[#candidates_dirs + 1] = Vector(math.cos(ang), math.sin(ang), 0)
        end
        
        -- Перемешивание Фишера-Йетса (без sort, чтобы не ловить "invalid order function")
        for i = #candidates_dirs, 2, -1 do
            local j = math.random(i)
            candidates_dirs[i], candidates_dirs[j] = candidates_dirs[j], candidates_dirs[i]
        end

        for _, dir in ipairs(candidates_dirs) do
            local spot = TrySpot(dir)
            if spot then
                -- Создаём невидимую сущность для возврата
                local fakeSpawn = ents.Create("info_target")
                if IsValid(fakeSpawn) then
                    fakeSpawn:SetPos(spot)
                    fakeSpawn:SetAngles(Angle(0, dir:Angle().y + 180, 0))
                    fakeSpawn:Spawn()
                    fakeSpawn:SetNoDraw(true)
                    fakeSpawn:SetNotSolid(true)
                    fakeSpawn:DrawShadow(false)
                    timer.Simple(1, function()
                        if IsValid(fakeSpawn) then fakeSpawn:Remove() end
                    end)
                    return fakeSpawn
                end
            end
        end
    end

    print("[Dota] FindPlayerSpawn: no candidates and no fountain for team", data.team, "role", data.role)
    return nil
end
-- СПАВН ЭНТИТИ ИЗ НОД
-- =========================================================
local function IsEntityAvailable(ent)
    if not IsValid(ent) then return false end
    if ent:GetNoDraw() then return false end
    if ent.Health and ent:Health() <= 0 then return false end
    return true
end

-- Проверка: жива ли ХОТЯ БЫ ОДНА сущность из ранее заспавненных на этой ноде
local function NodeHasAliveSpawns(node, class)
    if not IsValid(node) then return false end
    node._spawnedEnts = node._spawnedEnts or {}

    local anyAlive = false
    local cleaned = {}

    for _, ent in ipairs(node._spawnedEnts) do
        if IsValid(ent) then
            -- Аптечку могли подобрать — IsValid останется true, но Health/GetNoDraw покажут
            if IsEntityAvailable(ent) then
                anyAlive = true
            end
            cleaned[#cleaned + 1] = ent
        end
    end

    node._spawnedEnts = cleaned
    return anyAlive
end

-- =========================================================
-- Обёртка с защитой от параллельного спавна.
-- _spawning ставится на входе и снимается на выходе,
-- чтобы два таймера не создали по две копии одной ноды.
-- =========================================================
local RawSpawnFromNode

-- Лейновые крипы спавнятся всегда по таймеру (даже если предыдущая волна жива).
-- Нейтралы и всё остальное — только после смерти предыдущих.
local LANE_CREEP_CLASSES = {
    ["book_dota_creep_lane_melee"]  = true,
    ["book_dota_creep_lane_ranged"] = true,
	 ["book_dota_creep_lane_catapult"] = true,
}

local function SpawnFromNode(node, forceSpawn)
    if not IsValid(node) then return 0, "invalid node" end
    if node._spawning then return 0, "node is already spawning" end

    node._spawning = true
    local ok, result, reason = pcall(RawSpawnFromNode, node, forceSpawn == true)
    node._spawning = nil

    if not ok then
        print("[Dota] SpawnFromNode error:", tostring(result))
        return 0, "Lua error: " .. tostring(result)
    end

    return tonumber(result) or 0, reason
end

-- Publish the node-spawn function as soon as the gamemode file is loaded.
BOOK_DOTA.SpawnFromNode = SpawnFromNode

RawSpawnFromNode = function(node, forceSpawn)
    local class = node:GetSpawnClass()
    if not class or class == "" then return end

    local timerName = "BookDota_NodeRespawn_" .. node:EntIndex()

    local function ScheduleNext(delay)
        if not delay or delay <= 0 then return end
        timer.Create(timerName, delay, 1, function()
            if IsValid(node) then
                SpawnFromNode(node)
            end
        end)
    end

    -- =========================================================
    -- ЕСЛИ ХОТЯ БЫ ОДНА СУЩНОСТЬ ЖИВА — НЕ СПАВНИМ
    -- (исключение: лейновые крипы)
    -- =========================================================
    local isLaneCreep = LANE_CREEP_CLASSES[class] == true
    local anyAlive    = NodeHasAliveSpawns(node, class)

    if not isLaneCreep and anyAlive then
        ScheduleNext(node:GetRespawnTime())
        return
    end

    -- Rune: спавн только в фазе battle
    if class == "ent_book_dota_rune" then
        local phase = BOOK_DOTA.State and BOOK_DOTA.State.phase
        if phase ~= "battle" then
            ScheduleNext(1)
            return
        end
    end

    -- =========================================================
    -- КРИПЫ
    -- =========================================================
    if BOOK_DOTA.CREEPS and BOOK_DOTA.CREEPS[class] then
        local phase = BOOK_DOTA.State and BOOK_DOTA.State.phase
        if phase ~= "battle" and not forceSpawn then
            ScheduleNext(1)
            return
        end

        local cfg = BOOK_DOTA.CREEPS[class]
        local count
        if cfg.solo then
            count = 1
        else
            count = cfg.waveCount
                or (BOOK_DOTA.CREEP_WAVE and BOOK_DOTA.CREEP_WAVE.defaultCount)
                or 3
        end

        local radius = node:GetSpawnRadius() or 32
        node._spawnedEnts = node._spawnedEnts or {}

        -- Собираем уже занятые позиции
        local occupied = {}
        for _, other in ipairs(node._spawnedEnts) do
            if IsValid(other) and not other._dying then
                occupied[#occupied + 1] = other:GetPos()
            end
        end

        local startAngle = math.random() * math.pi * 2

        -- Поиск свободной точки: кольца + MASK_PLAYERSOLID (видит дисплейсмент)
        local function FindFreeSpawnPos(basePos)
            for ring = 0, 5 do
                local r = (ring == 0) and radius or (radius + ring * 24)
                local subSteps = (ring == 0) and count or (count + 2)
                for k = 0, subSteps - 1 do
                    local a = startAngle + k * (math.pi * 2 / subSteps)
                    local p = basePos + Vector(math.cos(a) * r, math.sin(a) * r, 0)

                    local free = true
                    for _, occ in ipairs(occupied) do
                        if p:DistToSqr(occ) < 40 * 40 then
                            free = false
                            break
                        end
                    end

                    if free then
                        local tr = util.TraceHull({
                            start  = p + Vector(0, 0, 64),
                            endpos = p + Vector(0, 0, -256),
                            mins   = Vector(-16, -16, 0),
                            maxs   = Vector(16, 16, 72),
                            mask   = MASK_PLAYERSOLID,
                        })
                        if tr.Hit and not tr.StartSolid then
                            return tr.HitPos + Vector(0, 0, 4)
                        end
                    end
                end
            end
            return nil
        end

        local spawnedCount = 0
        local failedCount = 0

        for i = 1, count do
            local ent = ents.Create(class)
            if not IsValid(ent) then
                failedCount = failedCount + 1
                print("[Dota] SpawnFromNode: ents.Create failed for", class, "at node", node:EntIndex())
                continue
            end

            local pos = FindFreeSpawnPos(node:GetPos())

            if not pos then
                -- Fallback: расширенный поиск по кольцам
                local basePos = node:GetPos()
                for ring = 1, 6 do
                    local a = math.random() * math.pi * 2
                    local r = radius + ring * 32
                    local p = basePos + Vector(math.cos(a) * r, math.sin(a) * r, 0)
                    local tr = util.TraceHull({
                        start  = p + Vector(0, 0, 64),
                        endpos = p + Vector(0, 0, -256),
                        mins   = Vector(-16, -16, 0),
                        maxs   = Vector(16, 16, 72),
                        mask   = MASK_PLAYERSOLID,
                    })
                    if tr.Hit and not tr.StartSolid then
                        pos = tr.HitPos + Vector(0, 0, 4)
                        break
                    end
                end
            end

            if not pos then
                -- Совсем нет места — на ноду, SnapToGround вылечит
                pos = node:GetPos() + Vector(0, 0, 16)
            end

            ent:SetPos(pos)
            occupied[#occupied + 1] = pos
            ent:SetAngles(Angle(0, math.random(0, 360), 0))

            local laneId = node:GetNWString("BookDota_Lane", "")
            if laneId == "" and node.GetSpawnLane then
                local raw = node:GetSpawnLane() or ""
                if raw ~= "" then
                    laneId = raw:match("^([^:]+)") or raw
                end
            end
            if laneId ~= "" then
                ent.LaneId = laneId
            end

            ent.HomeNodeIndex = node:EntIndex()
            ent.TeamIdAssign  = node:GetTeamId() or 0

            ent:Spawn()
            if not IsValid(ent) then
                failedCount = failedCount + 1
                print("[Dota] SpawnFromNode: entity removed during Spawn for", class, "at node", node:EntIndex())
                continue
            end
            ent:Activate()
            spawnedCount = spawnedCount + 1

            -- Прижать к полу через 0.05с (после инициализации физики)
            timer.Simple(0.05, function()
                if IsValid(ent) and not ent._dying and ent.SnapToGround then
                    ent:SnapToGround()
                end
            end)

            -- Short grace: не солид 0.3с
            if not cfg.solo then
                ent:SetNotSolid(true)
                local eid = ent:EntIndex()
                timer.Simple(0.3, function()
                    local e = Entity(eid)
                    if IsValid(e) and not e._dying then
                        e:SetNotSolid(false)
                    end
                end)
            end

            if ent.SetTeamId then
                ent:SetTeamId(node:GetTeamId() or 0)
            end
            if ent.SetHomeNode then
                ent:SetHomeNode(node:EntIndex())
            end

            node._spawnedEnts[#node._spawnedEnts + 1] = ent
        end

        ScheduleNext(node:GetRespawnTime())
        return spawnedCount, failedCount > 0 and (tostring(failedCount) .. " entity creation(s) failed") or nil
    end

    -- =========================================================
    -- ОБЫЧНЫЕ ЭНТИТИ
    -- =========================================================
    local phase = BOOK_DOTA.State and BOOK_DOTA.State.phase
    if phase == "ended" then
        return
    end

    -- =========================================================
    -- ЗАЩИТА ОТ ДУБЛИКАТОВ ПАДОВ
    --   Пад "помнит" свою ноду через HomeNodeIndex.
    --   Если пад от этой ноды уже существует — только обновляем
    --   его параметры и не создаём новый.
    -- =========================================================
    local PAD_CLASSES = {
        ["ent_book_dota_jumppad"]  = true,
        ["ent_book_dota_pusher"]   = true,
        ["ent_book_dota_speedpad"] = true,
    }

    if PAD_CLASSES[class] then
        local existing = nil
        for _, e in ipairs(ents.FindByClass(class)) do
            if IsValid(e) and e.HomeNodeIndex == node:EntIndex() then
                existing = e
                break
            end
        end

        if IsValid(existing) then
            -- Обновляем параметры существующего пада
            if existing.SetJumpPower         and node.GetPadJumpPower     then existing:SetJumpPower(node:GetPadJumpPower()) end
            if existing.SetHorizBoost        and node.GetPadHorizBoost    then existing:SetHorizBoost(node:GetPadHorizBoost()) end
            if existing.SetPushForce         and node.GetPadPushForce     then existing:SetPushForce(node:GetPadPushForce()) end
            if existing.SetUpBoost           and node.GetPadUpBoost       then existing:SetUpBoost(node:GetPadUpBoost()) end
            if existing.SetSpeedBonusPercent and node.GetPadSpeedPercent  then existing:SetSpeedBonusPercent(node:GetPadSpeedPercent()) end
            if existing.SetDuration          and node.GetPadDuration      then existing:SetDuration(node:GetPadDuration()) end
            if existing.SetCooldown          and node.GetPadCooldown      then existing:SetCooldown(node:GetPadCooldown()) end
            if existing.SetTriggerRadius     and node.GetPadTriggerRadius then existing:SetTriggerRadius(node:GetPadTriggerRadius()) end

            -- Подстраховка: если пад не в _spawnedEnts — добавим
            node._spawnedEnts = node._spawnedEnts or {}
            local found = false
            for _, e in ipairs(node._spawnedEnts) do
                if e == existing then found = true; break end
            end
            if not found then
                node._spawnedEnts[#node._spawnedEnts + 1] = existing
            end

            ScheduleNext(node:GetRespawnTime())
            return
        end
    end

    local radius = node:GetSpawnRadius() or 32
    local zOffset = 0
    if class == "thaum_fountain" then zOffset = 75
    elseif class == "thaum_tower" then zOffset = 10
    elseif class == "thaum_avanpost" then zOffset = -32
    elseif class == "thaum_forge" then zOffset = 0
    elseif class == "thaum_sanctum" then zOffset = 13
    elseif class == "thaum_altar" then zOffset = 5
    elseif class == "thaum_portal" then zOffset = 0
    elseif class == "thaum_observer" then zOffset = -20
    elseif class == "book_dota_tree" then zOffset = -35
    elseif class == "book_dota_rock" then zOffset = -10
    elseif class == "book_dota_rock_border" then zOffset = 80
    elseif class == "ent_book_dota_speedpad" then zOffset = -30
    elseif class == "ent_book_dota_jumppad" then zOffset = -30
    elseif class == "ent_book_dota_pusher" then zOffset = -30
    elseif class == "ent_book_dota_rune" then zOffset = 35
    end

    local pos
    if PAD_CLASSES[class] then
        -- Пады ставим ТОЧНО в центр ноды (без рандома),
        -- чтобы при пересохранении позиция не съезжала.
        pos = node:GetPos() + Vector(0, 0, zOffset)
    else
        pos = node:GetPos() + Vector(
            math.random(-radius, radius),
            math.random(-radius, radius),
            zOffset
        )
    end

    local ent = ents.Create(class)
	
    if not IsValid(ent) then
        print("[Dota] Failed to create entity:", class)
        return
    end

    ent:SetPos(pos)
    ent:SetAngles(node:GetAngles())
    if ent.SetTeamId and node.GetTeamId then
        ent:SetTeamId(node:GetTeamId())
    end

    -- =========================================================
    -- Пад "помнит" свою ноду — по этому полю ищем дубликаты
    -- =========================================================
    if PAD_CLASSES[class] then
        ent.HomeNodeIndex = node:EntIndex()
        ent.TeamIdAssign  = node:GetTeamId() or 0
    end

    -- =========================================================
    -- ПАДЫ: прокидываем параметры из ноды в пад ДО Spawn
    -- =========================================================
    if PAD_CLASSES[class] then
        local padFields = {
            { nw = "GetPadJumpPower",     set = "SetJumpPower" },
            { nw = "GetPadHorizBoost",    set = "SetHorizBoost" },
            { nw = "GetPadPushForce",     set = "SetPushForce" },
            { nw = "GetPadUpBoost",       set = "SetUpBoost" },
            { nw = "GetPadSpeedPercent",  set = "SetSpeedBonusPercent" },
            { nw = "GetPadDuration",      set = "SetDuration" },
            { nw = "GetPadCooldown",      set = "SetCooldown" },
            { nw = "GetPadTriggerRadius", set = "SetTriggerRadius" },
        }
        for _, f in ipairs(padFields) do
            if node[f.nw] and ent[f.set] then
                ent[f.set](ent, node[f.nw](node))
            end
        end
    end

    ent:Spawn()
    ent:Activate()

    -- Прочие параметры падов (на случай, если у пада нет SetXxx, но есть NW)
    if PAD_CLASSES[class] then
        if ent.SetJumpPower         and node.GetPadJumpPower         then ent:SetJumpPower(node:GetPadJumpPower()) end
        if ent.SetHorizBoost        and node.GetPadHorizBoost        then ent:SetHorizBoost(node:GetPadHorizBoost()) end
        if ent.SetPushForce         and node.GetPadPushForce         then ent:SetPushForce(node:GetPadPushForce()) end
        if ent.SetUpBoost           and node.GetPadUpBoost           then ent:SetUpBoost(node:GetPadUpBoost()) end
        if ent.SetSpeedBonusPercent and node.GetPadSpeedPercent      then ent:SetSpeedBonusPercent(node:GetPadSpeedPercent()) end
        if ent.SetDuration          and node.GetPadDuration          then ent:SetDuration(node:GetPadDuration()) end
        if ent.SetCooldown          and node.GetPadCooldown          then ent:SetCooldown(node:GetPadCooldown()) end
        if ent.SetTriggerRadius     and node.GetPadTriggerRadius     then ent:SetTriggerRadius(node:GetPadTriggerRadius()) end
    end

    -- =========================================================
    -- ТАУЭРЫ / ФОНТАН / АВАНПОСТ: lane + tier + пересчёт + метка
    -- =========================================================
    if class == "thaum_tower" or class == "thaum_fountain" or class == "thaum_avanpost" then
        if class == "thaum_tower" and node.GetSpawnLane then
            local rawLane = node:GetSpawnLane() or ""
            if rawLane ~= "" and rawLane ~= "any" then
                local laneName, tierStr = rawLane:match("^([^:]+):?(%d*)$")
                if laneName and laneName ~= "" then
                    if ent.SetLaneId then ent:SetLaneId(laneName) end
                    if ent.SetTowerTier then
                        local tier = tonumber(tierStr)
                        ent:SetTowerTier((tier and tier > 0) and tier or 1)
                    end
                    if ent.RecalculateStats then
                        ent:RecalculateStats()
                    end
                end
            end
        end

        local myTeam = ent.GetTeamId and (ent:GetTeamId() or 0) or 0
        local cnt = 0
        for _, e in ipairs(ents.FindByClass(class)) do
            if IsValid(e) and e ~= ent and (e.GetTeamId and (e:GetTeamId() or 0) or 0) == myTeam then
                cnt = cnt + 1
            end
        end

        local label
        if class == "thaum_tower" then
            label = "Tower " .. string.char(string.byte("A") + cnt)
        elseif class == "thaum_fountain" then
            label = "Ancient"
        elseif class == "thaum_avanpost" then
            label = "Outpost " .. string.char(string.byte("A") + cnt)
        end

        if label then
            ent:SetNWString("BookDota_Label", label)
            ent:SetNWInt("BookDota_Order", cnt)
        end
    end

    node._spawnedEnts = node._spawnedEnts or {}
    node._spawnedEnts[#node._spawnedEnts + 1] = ent

    ScheduleNext(node:GetRespawnTime())
end
-- Спавн лейновых катапульт
--
--   Для каждого лейна (у каждой команды) ищем ноду в порядке:
--     1) book_dota_creep_lane_catapult (отдельная нода)
--     2) book_dota_creep_lane_ranged   (стрелки — основной fallback)
--     3) book_dota_creep_lane_melee    (милишники — последний fallback)
--
--   Если ни одной ноды нет — лейн пропускаем.
--   Спавним РОВНО ОДНУ катапульту на лейн.
--
--   Так админ может вообще не ставить catapult-ноды, и всё равно
--   катапульта вылезет из ноды стрелков. А если хочет точную
--   позицию — ставит отдельную ноду.
-- =========================================================
function BOOK_DOTA:SpawnLaneCatapults()
    local CATAPULT_CLASS = "book_dota_creep_lane_catapult"

    -- Приоритет классов нод, от лучшего к худшему
    local PRIORITY = {
        "book_dota_creep_lane_catapult",
        "book_dota_creep_lane_ranged",
        "book_dota_creep_lane_melee",
    }

    -- Собираем всех кандидатов: [lane] = { team = <2|3>, node = <ent> }
    -- Алгоритм: проходим приоритеты от лучшего к худшему,
    -- пишем только если для (lane, team) ещё нет записи.
    local best = {}   -- ["team:lane"] = { team, lane, node }

    for _, wantClass in ipairs(PRIORITY) do
        for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
            if not IsValid(node) then continue end

            local cls = node.GetSpawnClass and node:GetSpawnClass() or ""
            if cls ~= wantClass then continue end

            local team = node.GetTeamId and node:GetTeamId() or 0
            if team ~= 2 and team ~= 3 then continue end

            local lane = node.GetSpawnLane and node:GetSpawnLane() or ""
            if lane == "" then continue end
            -- Для катапульты lane не должен содержать :tier (это для тауэров)
            lane = lane:match("^([^:]+)") or lane

            local key = team .. ":" .. lane
            if not best[key] then
                best[key] = {
                    team = team,
                    lane = lane,
                    node = node,
                }
            end
        end
    end

    -- Спавним по одной катапульте на каждый найденный (team, lane)
    for _, info in pairs(best) do
        local spawnNode = info.node
        local team      = info.team
        local lane      = info.lane

        local basePos = spawnNode:GetPos()
        local spawnRadius = spawnNode.GetSpawnRadius
            and spawnNode:GetSpawnRadius() or 60

        -- Позиция: небольшой разброс от ноды. Катапульта медленная
        -- (speed=70), так что отставание от основной волны — это
        -- нормально, она «догоняет».
        local angle = math.random() * math.pi * 2
        local r     = math.random(0, math.max(20, spawnRadius))
        local pos   = basePos + Vector(
            math.cos(angle) * r,
            math.sin(angle) * r,
            20
        )

        local ent = ents.Create(CATAPULT_CLASS)
        if not IsValid(ent) then continue end

        ent:SetPos(pos)
        ent:SetAngles(Angle(0, math.random(0, 360), 0))
        ent.LaneId        = lane
        ent.HomeNodeIndex = spawnNode:EntIndex()
        ent.TeamIdAssign  = team

        ent:Spawn()
        ent:Activate()

        if ent.SetTeamId  then ent:SetTeamId(team) end
        if ent.SetHomeNode then ent:SetHomeNode(spawnNode:EntIndex()) end

        -- Короткий grace, чтобы не застряла в союзных крипах
-- в SpawnLaneCatapults:
ent:SetNotSolid(true)
timer.Simple(2.0, function()   -- было 0.3
    if IsValid(ent) and not ent._dying then
        ent:SetNotSolid(false)
    end
end)

        -- Регистрируем в ноде, чтобы чистка карты её тоже убрала
        spawnNode._spawnedEnts = spawnNode._spawnedEnts or {}
        spawnNode._spawnedEnts[#spawnNode._spawnedEnts + 1] = ent


    end
end
hook.Add("InitPostEntity", "BookDota_SpawnMapEntities", function()
    timer.Simple(1, function()
        for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
            if IsValid(node) then
                SpawnFromNode(node)
            end
        end
    end)
end)

-- =========================================================
-- КОМАНДЫ
-- =========================================================
concommand.Add("dota_start", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    BOOK_DOTA:StartPrep()
end)

concommand.Add("dota_stop", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    BOOK_DOTA:EndMatch(nil)
end)

concommand.Add("dota_force_prep", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    BOOK_DOTA:StartPrep()
end)
concommand.Add("bookdota_start", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    BOOK_DOTA:StartPrep()
end)

concommand.Add("bookdota_stop", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    BOOK_DOTA:EndMatch(nil)
end)

concommand.Add("bookdota_force_prep", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    BOOK_DOTA:StartPrep()
end)
concommand.Add("bookdota_shop", function()
    net.Start("BookDota_RequestShop")
    net.SendToServer()
end)
concommand.Add("dota_shop", function()
    net.Start("BookDota_RequestShop")
    net.SendToServer()
end)

concommand.Add("dota_listspawns", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end

    local playerNodes = ents.FindByClass("ent_book_dota_spawn")
    local entityNodes = ents.FindByClass("ent_book_dota_ent_spawn")

    local msg = "Player spawns: " .. #playerNodes .. ", Entity spawns: " .. #entityNodes
    if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end

    for _, ent in ipairs(playerNodes) do
        local info = string.format("  [%d] team=%d role=%s priority=%d pos=%s",
            ent:EntIndex(),
            ent:GetTeamId(),
            ent:GetRoleId(),
            ent:GetPriority(),
            tostring(ent:GetPos())
        )
        if IsValid(ply) then ply:ChatPrint(info) else print(info) end
    end
end)

-- =========================================================
-- ПЕРЕОПРЕДЕЛЕНИЕ РЕСПАВНА
-- =========================================================
function GM:PlayerDeathThink(ply)
    local data = BOOK_DOTA.State.players[ply:SteamID64()]
    if not data then return false end

    -- В лобби — своя логика (не спавним через DeathThink)
    if ply:GetNWBool("InLobby", false) then
        if CurTime() >= (ply:GetNWFloat("BookDota_LobbyDeathTime", 0)) then
            ply:SetNWFloat("BookDota_LobbyDeathTime", CurTime() + 1)
        end
        return false
    end

    -- Матч закончился — не спавним
    if BOOK_DOTA.State.phase == "ended" then
        return false
    end

    -- Нет таймера респавна — ждём (например, смерть до инициализации)
    local deathTime = ply:GetNWFloat("BookDota_DeathTime", 0)
    if deathTime == 0 then return false end

    -- Таймер истёк — респавним (независимо от фазы: waiting/prep/battle)
       -- Таймер истёк — респавним (независимо от фазы: waiting/prep/battle)
    if CurTime() >= deathTime then
        ply:SetNWFloat("BookDota_DeathTime", 0)
        if data.team then
            ply:SetTeam(data.team)
            ply:Spawn()
            -- В фазе ожидания снова держим на спавне
            if BOOK_DOTA.State.phase == "waiting" then
                BOOK_DOTA:FreezeAtSpawn(ply)
            end
        end
        return true
    end

    return false
end
-- =========================================================
-- МУЗЫКА
-- =========================================================
util.AddNetworkString("BookDota_PlayMusic")

local currentMusicPhase = nil
local currentBattleVariation = 0
local battleVariationEndTime = 0

-- Кешируем текущий трек, чтобы новые игроки слышали то же,
-- что и остальные (а не случайный при заходе)
BOOK_DOTA._currentMusicTrack = nil

function BOOK_DOTA:PlayMusicForPhase(phase)
    if currentMusicPhase == phase then return end
    currentMusicPhase = phase

    local music = BOOK_DOTA.CONFIG.MUSIC
    if not music then return end

    local track

    if phase == "waiting" then
        track = music.select and music.select[math.random(#music.select)]
    elseif phase == "prep" then
        track = music.prep and music.prep[math.random(#music.prep)]
    elseif phase == "battle" then
        currentBattleVariation = 1
        track = music.battle and music.battle[1]
        battleVariationEndTime = CurTime() + (music.battle_variation_time or 90)
    elseif phase == "ended" then
        track = nil
    end

    BOOK_DOTA._currentMusicTrack = track

    if track then
        net.Start("BookDota_PlayMusic")
            net.WriteString(track)
            net.WriteFloat(music.volume or 0.5)
        net.Broadcast()
    else
        net.Start("BookDota_PlayMusic")
            net.WriteString("")
            net.WriteFloat(0)
        net.Broadcast()
    end
end


hook.Add("Think", "BookDota_MusicThink", function()
    local phase = S.phase

    if phase ~= currentMusicPhase then
        BOOK_DOTA:PlayMusicForPhase(phase)
    end

    if phase == "battle" then
        local music = BOOK_DOTA.CONFIG.MUSIC
        if music and music.battle and #music.battle > 1 then
            if CurTime() >= battleVariationEndTime then
                local newIdx = currentBattleVariation
while newIdx == currentBattleVariation and #music.battle > 1 do
    newIdx = math.random(#music.battle)
end
currentBattleVariation = newIdx

                local track = music.battle[currentBattleVariation]
                battleVariationEndTime = CurTime() + (music.battle_variation_time or 90)

                BOOK_DOTA._currentMusicTrack = track

                net.Start("BookDota_PlayMusic")
                    net.WriteString(track)
                    net.WriteFloat(music.volume or 0.5)
                net.Broadcast()
            end
        end
    end
end)

concommand.Add("dota_gold", function(ply, cmd, args)
    -- Только суперадмин из игры (серверная консоль — без ограничений)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only.")
        return
    end

    local amount = tonumber(args[1])
    if not amount then
        local msg = "[Dota] Usage: dota_gold <amount> [nick]"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end
    amount = math.floor(amount)

    -- Определяем цель
    local target = nil

    if args[2] and args[2] ~= "" then
        local wanted = string.lower(args[2])
        local matches = {}
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) and string.find(string.lower(p:Nick()), wanted, 1, true) then
                matches[#matches + 1] = p
            end
        end

        if #matches == 0 then
            local msg = "[Dota] No player matches: " .. args[2]
            if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
            return
        end
        if #matches > 1 then
            local names = {}
            for _, p in ipairs(matches) do names[#names + 1] = p:Nick() end
            local msg = "[Dota] Ambiguous: " .. table.concat(names, ", ")
            if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
            return
        end
        target = matches[1]
    else
        -- Без ника — себе (если из игры) или всем (если из консоли сервера)
        if IsValid(ply) then
            target = ply
        else
            local msg = "[Dota] From server console, specify a nick or use dota_gold_all."
            print(msg)
            return
        end
    end

    if not IsValid(target) then
        local msg = "[Dota] Invalid target."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local data = BOOK_DOTA.State.players[target:SteamID64()]
    if not data then
        local msg = "[Dota] Player has no data (not in match)."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local newBalance = BOOK_DOTA:AddPlayerGold(target, amount)
    if amount > 0 then
        BOOK_DOTA:NotifyGoldGain(target, amount)
    end
    if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
    if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end

    local sign = amount >= 0 and "+" or ""
    local line = string.format("[Dota] %s gold %s%d → %d",
        target:Nick(), sign, amount, newBalance)

    if IsValid(ply) then ply:ChatPrint(line) else print(line) end
    target:ChatPrint(line)

    -- Обновляем магазин, если открыт
    if BOOK_DOTA.OpenShop then
        BOOK_DOTA:OpenShop(target)
    end
end)

concommand.Add("dota_gold_all", function(ply, cmd, args)
    -- Только суперадмин из игры (серверная консоль — без ограничений)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only.")
        return
    end

    local amount = tonumber(args[1])
    if not amount then
        local msg = "[Dota] Usage: dota_gold_all <amount>"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end
    amount = math.floor(amount)

    local sign = amount >= 0 and "+" or ""
    local affected = 0

    -- В режиме 5 зачисляем сумму один раз на команду, а не каждому игроку отдельно.
    local processedTeams = {}
    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) then continue end
        local data = BOOK_DOTA.State.players[p:SteamID64()]
        if not data then continue end

        local balance
        if BOOK_DOTA:IsSharedGoldMode() and data.team then
            if not processedTeams[data.team] then
                balance = BOOK_DOTA:AddTeamGold(data.team, amount * BOOK_DOTA:GetTeamPlayerCount(data.team))
                processedTeams[data.team] = true
            else
                balance = BOOK_DOTA:GetTeamGold(data.team)
            end
        else
            balance = BOOK_DOTA:AddPlayerGold(p, amount)
        end

        affected = affected + 1
        if amount > 0 then BOOK_DOTA:NotifyGoldGain(p, amount) end
        p:ChatPrint(string.format("[Dota] Gold %s%d → %d", sign, amount, balance))

        if IsValid(ply) and ply ~= p then
            print(string.format("[Dota] %s: gold %s%d → %d", p:Nick(), sign, amount, balance))
        end
    end

    if affected == 0 then
        local msg = "[Dota] No players to affect."
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local summary = string.format("[Dota] Gold %s%d to %d player(s).",
        sign, amount, affected)
    if IsValid(ply) then ply:ChatPrint(summary) else print(summary) end

    -- 2) Синхронизация HUD/скоринга
    if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
    if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end

    -- 3) Обновляем магазин у тех, у кого он мог быть открыт
    --    (только у игроков с командой и ролью — иначе OpenShop
    --    построит пустой список и это бессмысленно)
    if BOOK_DOTA.OpenShop then
        for _, p in ipairs(player.GetAll()) do
            if not IsValid(p) then continue end
            local data = BOOK_DOTA.State.players[p:SteamID64()]
            if data and data.team and data.role then
                BOOK_DOTA:OpenShop(p)
            end
        end
    end
end)

-- =========================================================
-- ПАССИВНЫЙ ДОХОД: 1 золото/сек каждому игроку в матче
-- работает только в фазе battle
-- =========================================================
timer.Create("BookDota_PassiveGold", 3, 0, function()
    if not BOOK_DOTA.State then return end
    if BOOK_DOTA.State.phase ~= "battle" then return end

    if BOOK_DOTA:IsSharedGoldMode() then
        for _, team in ipairs({ 2, 3 }) do
            local playerCount = CountPlayersInGoldTeam(team)
            if playerCount <= 0 then continue end

            -- 1 золото за каждого игрока команды за один трёхсекундный тик.
            local balance = BOOK_DOTA:AddTeamGold(team, playerCount)
            if balance >= 5000 and BOOK_DOTA.UnlockAchievement then
                for _, ply in ipairs(player.GetAll()) do
                    local data = BOOK_DOTA.State.players[ply:SteamID64()]
                    if IsValid(ply) and data and data.team == team and data.role then
                        BOOK_DOTA:UnlockAchievement(ply, "hoarder")
                    end
                end
            end
        end
        return
    end

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        local data = BOOK_DOTA.State.players[ply:SteamID64()]
        if not data or not data.team or not data.role then continue end

        data.gold = (data.gold or 0) + 1
        if data.gold >= 5000 and BOOK_DOTA.UnlockAchievement then
            BOOK_DOTA:UnlockAchievement(ply, "hoarder")
        end
    end
end)

concommand.Add("dota_mode", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    
    local mode = tonumber(args[1])
    if not mode or not BOOK_DOTA.GAME_MODES[mode] then
        local msg = "[Dota] Usage: dota_mode <1-5> (1=Default, 2=Thirdperson, 3=Rich, 4=Defense, 5=Shared Gold)"
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
        return
    end

    local oldMode = BOOK_DOTA.GAME_MODE
    if oldMode ~= mode then
        if mode == 5 and oldMode ~= 5 then
            -- При переключении в Shared Gold объединяем текущие личные балансы.
            S.teamGold = { [2] = 0, [3] = 0 }
            for _, data in pairs(S.players) do
                if data and data.team then
                    S.teamGold[data.team] = (S.teamGold[data.team] or 0) + (data.gold or 0)
                end
            end
            for team, balance in pairs(S.teamGold) do
                BOOK_DOTA:SetTeamGold(team, balance)
            end
        elseif oldMode == 5 and mode ~= 5 then
            -- При выходе из режима делим командную казну поровну между игроками.
            for _, team in ipairs({ 2, 3 }) do
                local members = {}
                for _, p in ipairs(player.GetAll()) do
                    local data = S.players[p:SteamID64()]
                    if IsValid(p) and data and data.team == team then
                        members[#members + 1] = data
                    end
                end
                local balance = BOOK_DOTA:GetTeamGold(team)
                local share = #members > 0 and math.floor(balance / #members) or 0
                local remainder = #members > 0 and (balance - share * #members) or 0
                for i, data in ipairs(members) do
                    data.gold = share + (i <= remainder and 1 or 0)
                end
            end
            S.teamGold = { [2] = 0, [3] = 0 }
        end
    end

    BOOK_DOTA.GAME_MODE = mode
    BOOK_DOTA:SyncGameMode()
    
    local msg = "[Dota] Game Mode changed to: " .. BOOK_DOTA.GAME_MODES[mode].name
    for _, p in ipairs(player.GetAll()) do
        p:ChatPrint(msg)
    end
    print(msg)
end)

-- =========================================================
-- Трекер урона для ачивки Kill Steal
-- =========================================================
-- =========================================================
-- Трекер урона для ачивки Kill Steal
-- =========================================================
-- Постройки получают только физический урон.
-- DamageCustom: младшие 2 бита = тип LOTB (1 physical, 2 magical, 3 pure).
-- Нулевой тип считается обычным физическим уроном для совместимости.
hook.Add("EntityTakeDamage", "BookDota_BuildingsPhysicalOnly", function(target, dmg)
    if not IsValid(target) or target.IsBuilding ~= true then return end

    local damageType = bit.band(dmg:GetDamageCustom() or 0, 3)
    if damageType == 2 or damageType == 3 then
        dmg:SetDamage(0)
    end
end)

hook.Add("EntityTakeDamage", "BookDota_KillStealTracker", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if BOOK_DOTA.State.phase ~= "battle" then return end

    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) or not attacker:IsPlayer() then return end
    if attacker == target then return end

    local amount = dmg:GetDamage()
    if amount <= 0 then return end

    local sid = attacker:SteamID64()

    -- Сохраняем сумму урона ДО этого удара
    target._DamageBeforeHit = target._DamageBeforeHit or {}
    target._DamageBeforeHit[sid] = target._DamageTakenFrom and target._DamageTakenFrom[sid] or 0

    -- Теперь добавляем текущий урон в общую копилку
    target._DamageTakenFrom = target._DamageTakenFrom or {}
    target._DamageTakenFrom[sid] = (target._DamageTakenFrom[sid] or 0) + amount
end)

hook.Add("PlayerSpawn", "BookDota_KillStealTracker_Reset", function(ply)
    ply._DamageTakenFrom = {}
    ply._DamageBeforeHit = {}
end)



hook.Add("ShouldCollide", "BookDota_CatapultNoCreepCollide", function(a, b)
    if not IsValid(a) or not IsValid(b) then return end

    local aCat = a.IsSiegeUnit == true
    local bCat = b.IsSiegeUnit == true
    if not aCat and not bCat then return end

    -- катапульта vs катапульта: пусть сталкиваются (иначе накопятся в точке)
    if aCat and bCat then return end

    local other = aCat and b or a
    -- с игроками катапульта сталкивается (чтобы не проходить сквозь)
    if other:IsPlayer() then return end

    -- с крипами — НЕ сталкиваемся
    if other.CreepClass then
        return false
    end

    -- со всем остальным (мир, постройки) — пусть решает движок
    return nil
end)