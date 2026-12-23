-- =========================================================
-- ULX / ULIB INTEGRATION
-- Административные команды Library of the Banished.
-- Конфигурационные команды (prep time, настройки таймеров и т.п.)
-- намеренно не регистрируются.
-- =========================================================

-- Файл загружается на сервере и клиенте: XGUI получает описание команд
-- только если ULX-команды зарегистрированы в обоих окружениях.

local CATEGORY = "Dota"
local COMMAND_PREFIX = "ulx dota_"
local REGISTERED = false

if SERVER then
    util.AddNetworkString("BookDota_DarkMoonMusic")

    -- Dark Moon replaces every player and creep model with the Fast Zombie.
    local DARK_MOON_MODEL = "models/player/zombie_fast.mdl"
    util.PrecacheModel(DARK_MOON_MODEL)

    local function IsDarkMoonCreep(ent)
        return IsValid(ent) and ent.CreepClass ~= nil
    end

    local function ApplyDarkMoonModel(ent, refreshOriginal)
        if not IsValid(ent) then return end
        if not ent:IsPlayer() and not IsDarkMoonCreep(ent) then return end

        local currentModel = ent:GetModel()
        if not currentModel or currentModel == "" then return end

        if currentModel ~= DARK_MOON_MODEL and (refreshOriginal or not ent._BookDota_DarkMoonOriginalModel) then
            ent._BookDota_DarkMoonOriginalModel = currentModel
        end

        if currentModel ~= DARK_MOON_MODEL then
            ent:SetModel(DARK_MOON_MODEL)
        end
    end

    local function RestoreDarkMoonModel(ent)
        if not IsValid(ent) then return end

        local originalModel = ent._BookDota_DarkMoonOriginalModel
        if not originalModel or originalModel == "" then return end

        ent:SetModel(originalModel)
        ent._BookDota_DarkMoonOriginalModel = nil
    end

    local function ApplyDarkMoonModels(enabled)
        if enabled then
            for _, ent in ipairs(player.GetAll()) do
                ApplyDarkMoonModel(ent, true)
            end

            for _, ent in ipairs(ents.GetAll()) do
                if IsDarkMoonCreep(ent) then
                    ApplyDarkMoonModel(ent, false)
                end
            end
        else
            for _, ent in ipairs(player.GetAll()) do
                RestoreDarkMoonModel(ent)
            end

            for _, ent in ipairs(ents.GetAll()) do
                if IsDarkMoonCreep(ent) then
                    RestoreDarkMoonModel(ent)
                end
            end
        end
    end

    BOOK_DOTA = BOOK_DOTA or {}
    BOOK_DOTA.ApplyDarkMoonModels = ApplyDarkMoonModels

    local function SetDarkMoonState(enabled, actorName)
        enabled = enabled == true
        if GetGlobalBool("BookDota_DarkMoon", false) == enabled then return false end

        SetGlobalBool("BookDota_DarkMoon", enabled)
        ApplyDarkMoonModels(enabled)

        net.Start("BookDota_DarkMoonMusic")
            net.WriteBool(enabled)
        net.Broadcast()

        -- Dark Moon state changes are intentionally silent in chat and console.
        return true
    end

    BOOK_DOTA.SetDarkMoonState = SetDarkMoonState

    -- Re-apply after the gamemode has selected the player's normal model.
    hook.Add("PlayerSpawn", "BookDota_DarkMoon_PlayerModel", function(ply)
        if not GetGlobalBool("BookDota_DarkMoon", false) then return end

        timer.Simple(0, function()
            if IsValid(ply) and GetGlobalBool("BookDota_DarkMoon", false) then
                ApplyDarkMoonModel(ply, true)
            end
        end)
    end)

    -- Creep models are assigned during Initialize(), so wait until that has run.
    hook.Add("OnEntityCreated", "BookDota_DarkMoon_CreepModel", function(ent)
        if not GetGlobalBool("BookDota_DarkMoon", false) then return end

        timer.Simple(0.1, function()
            if IsDarkMoonCreep(ent) and GetGlobalBool("BookDota_DarkMoon", false) then
                ApplyDarkMoonModel(ent, false)
            end
        end)
    end)

    -- A player joining during Dark Moon must receive the current music state.
    hook.Add("PlayerInitialSpawn", "BookDota_DarkMoonMusic_InitialState", function(ply)
        timer.Simple(3, function()
            if not IsValid(ply) then return end
            net.Start("BookDota_DarkMoonMusic")
                net.WriteBool(GetGlobalBool("BookDota_DarkMoon", false))
            net.Send(ply)
        end)
    end)
end

local function Tell(ply, message)
    if IsValid(ply) then
        ply:ChatPrint("[Dota] " .. message)
    else
        print("[Dota] " .. message)
    end
end

local function ActorName(ply)
    return IsValid(ply) and ply:Nick() or "Console"
end

local function Broadcast(message)
    for _, target in ipairs(player.GetAll()) do
        if IsValid(target) then
            target:ChatPrint("[Dota] " .. message)
        end
    end
    print("[Dota] " .. message)
end

local function GetMatchData(ply)
    if not IsValid(ply) or not BOOK_DOTA or not BOOK_DOTA.State then return nil end
    local players = BOOK_DOTA.State.players
    return players and players[ply:SteamID64()] or nil
end

local function TeleportToMerchant(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false, "Invalid player." end

    local merchant = LOTB_GEM_MERCHANT and LOTB_GEM_MERCHANT.Merchant
    if not IsValid(merchant) then
        return false, "The Gem Merchant is not currently on the map."
    end

    if not ply:Alive() then
        return false, "The player must be alive to teleport."
    end

    local center = merchant:GetPos()
    local tree = LOTB_GEM_MERCHANT.CurrentTree
    local candidates = {
        Vector(1, 0, 0), Vector(-1, 0, 0),
        Vector(0, 1, 0), Vector(0, -1, 0),
        Vector(0.7, 0.7, 0), Vector(-0.7, 0.7, 0),
        Vector(0.7, -0.7, 0), Vector(-0.7, -0.7, 0),
    }

    local filter = { ply, merchant }
    if IsValid(tree) then filter[#filter + 1] = tree end

    for _, direction in ipairs(candidates) do
        local startPos = center + direction * 100 + Vector(0, 0, 96)
        local tr = util.TraceHull({
            start = startPos,
            endpos = startPos - Vector(0, 0, 512),
            mins = Vector(-16, -16, 0),
            maxs = Vector(16, 16, 72),
            mask = MASK_PLAYERSOLID,
            filter = filter,
        })

        if not tr.Hit or tr.StartSolid then continue end

        local destination = tr.HitPos + Vector(0, 0, 2)
        local check = util.TraceHull({
            start = destination,
            endpos = destination,
            mins = Vector(-16, -16, 0),
            maxs = Vector(16, 16, 72),
            mask = MASK_PLAYERSOLID,
            filter = filter,
        })

        if check.StartSolid then continue end

        ply:SetPos(destination)
        ply:SetEyeAngles(Angle(0, (center - destination):Angle().y, 0))
        ply:ChatPrint("[Dota] Teleported to the Gem Merchant.")
        return true
    end

    return false, "Could not find a safe position near the Gem Merchant."
end

local function TryRegisterULX()
    if REGISTERED then return true end
    if not ulx or not ULib or not ULib.cmds then return false end
    if not ulx.command then return false end

    local access = ULib.ACCESS_SUPERADMIN

    local function AddCommand(name, callback, help, params)
        local command = ulx.command(CATEGORY, COMMAND_PREFIX .. name, callback, "!dota_" .. name)
        command:defaultAccess(access)
        if params then
            for _, param in ipairs(params) do
                command:addParam(param)
            end
        end
        command:help(help)
        return command
    end

    -- Начать фазу подготовки.
    AddCommand("start", function(calling_ply)
        if not BOOK_DOTA or not BOOK_DOTA.StartPrep then
            Tell(calling_ply, "Gamemode is not ready.")
            return
        end

        if BOOK_DOTA.State.phase ~= "waiting" then
            Tell(calling_ply, "The match can only be started from the waiting phase.")
            return
        end

        BOOK_DOTA:StartPrep()
        Broadcast(ActorName(calling_ply) .. " started the match preparation.")
    end, "Starts the match preparation phase.")

    -- Немедленно начать бой, минуя оставшееся время подготовки.
    AddCommand("startbattle", function(calling_ply)
        if not BOOK_DOTA or not BOOK_DOTA.StartBattle then
            Tell(calling_ply, "Gamemode is not ready.")
            return
        end

        local phase = BOOK_DOTA.State.phase
        if phase ~= "waiting" and phase ~= "prep" then
            Tell(calling_ply, "Battle can only be forced from waiting or prep.")
            return
        end

        -- StartPrep performs the waiting-phase setup, most importantly
        -- unfreezing players held at their spawn points.
        if phase == "waiting" then
            BOOK_DOTA:StartPrep()

            if BOOK_DOTA.State.phase ~= "prep" then
                Tell(calling_ply, "Could not start preparation phase.")
                return
            end
        end

        timer.Remove("BookDota_PrepSiren")
        timer.Remove("BookDota_PrepEnd")
        BOOK_DOTA:StartBattle()
        Broadcast(ActorName(calling_ply) .. " forced the battle to begin.")
    end, "Immediately starts the battle.")

    -- Завершить матч, победитель определяется штатной логикой режима.
    AddCommand("stop", function(calling_ply)
        if not BOOK_DOTA or not BOOK_DOTA.EndMatch then
            Tell(calling_ply, "Gamemode is not ready.")
            return
        end

        if BOOK_DOTA.State.phase == "ended" then
            Tell(calling_ply, "The match has already ended.")
            return
        end

        BOOK_DOTA:EndMatch(nil)
        Broadcast(ActorName(calling_ply) .. " ended the match.")
    end, "Ends the current match.")

    -- Перезапустить текущий раунд.
    AddCommand("restart", function(calling_ply)
        if not BOOK_DOTA or not BOOK_DOTA.RestartRound then
            Tell(calling_ply, "Gamemode is not ready.")
            return
        end

        BOOK_DOTA:RestartRound()
        Broadcast(ActorName(calling_ply) .. " restarted the round.")
    end, "Restarts the current round and resets round progress.")

    -- Сменить карту на случайную из MAP_POOL.
    AddCommand("randommap", function(calling_ply)
        if not BOOK_DOTA or not BOOK_DOTA.ChangeToRandomMap then
            Tell(calling_ply, "Gamemode is not ready.")
            return
        end

        local pool = BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.MAP_POOL or {}
        if #pool == 0 then
            Tell(calling_ply, "MAP_POOL is empty.")
            return
        end

        Broadcast(ActorName(calling_ply) .. " is changing the map.")
        BOOK_DOTA:ChangeToRandomMap()
    end, "Changes to a random map from the gamemode map pool.")

    -- Принудительно открыть или перезапустить голосование за карту.
    local voteMapCommand = AddCommand("votemap", function(calling_ply)
        if not BOOK_DOTA or not BOOK_DOTA.StartMapVote then
            Tell(calling_ply, "Map vote system is not ready.")
            return
        end

        local ok, err = BOOK_DOTA.StartMapVote(true)
        if not ok then
            Tell(calling_ply, err == "no_maps" and "No allowed maps are installed." or "Could not start map voting.")
        end
    end, "Forces or restarts the player map vote.")
    voteMapCommand:defaultAccess(ULib.ACCESS_ADMIN)

    -- Выдать или снять золото у игрока.
    AddCommand("givegold", function(calling_ply, target, amount)
        local data = GetMatchData(target)
        amount = math.floor(tonumber(amount) or 0)

        if not data then
            Tell(calling_ply, "Target has no match data.")
            return
        end
        if amount == 0 then
            Tell(calling_ply, "Amount must not be zero.")
            return
        end

        local balance = BOOK_DOTA:AddPlayerGold(target, amount)
        if amount > 0 and BOOK_DOTA.NotifyGoldGain then
            BOOK_DOTA:NotifyGoldGain(target, amount)
        end
        if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
        if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end
        if BOOK_DOTA.OpenShop then BOOK_DOTA:OpenShop(target) end

        local sign = amount > 0 and "+" or ""
        local msg = string.format("%s: %s%d gold (team balance: %d).", target:Nick(), sign, amount, balance)
        Tell(calling_ply, msg)
        if target ~= calling_ply then Tell(target, msg) end
    end, "Adds or removes gold from a player's match balance.", {
        { type = ULib.cmds.PlayerArg, hint = "player" },
        { type = ULib.cmds.NumArg, hint = "amount" },
    })

    -- Выдать золото всем игрокам с записью в матче.
    AddCommand("givegoldall", function(calling_ply, amount)
        amount = math.floor(tonumber(amount) or 0)
        if amount == 0 then
            Tell(calling_ply, "Amount must not be zero.")
            return
        end

        local affected = 0
        local processedTeams = {}
        for _, target in ipairs(player.GetAll()) do
            local data = GetMatchData(target)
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
                balance = BOOK_DOTA:AddPlayerGold(target, amount)
            end

            if amount > 0 and BOOK_DOTA.NotifyGoldGain then
                BOOK_DOTA:NotifyGoldGain(target, amount)
            end
            affected = affected + 1
            Tell(target, string.format("Gold %s%d. Current balance: %d.", amount > 0 and "+" or "", amount, balance))
        end

        if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
        if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end
        Tell(calling_ply, "Updated gold for " .. affected .. " player(s).")
    end, "Adds or removes gold for all players in the match.", {
        { type = ULib.cmds.NumArg, hint = "amount" },
    })

    -- Выдать игроку самоцветы заданного цвета, редкости и количества.
    AddCommand("givegem", function(calling_ply, target, amount, rarity, color)
        if not IsValid(target) or not target:IsPlayer() then
            Tell(calling_ply, "Invalid target player.")
            return
        end

        amount = math.floor(tonumber(amount) or 0)
        rarity = string.lower(string.Trim(tostring(rarity or "")))
        color = string.lower(string.Trim(tostring(color or "")))

        if amount < 1 or amount > 1000 then
            Tell(calling_ply, "Amount must be between 1 and 1000.")
            return
        end

        local rarityAliases = {
            common = "common",
            uncommon = "uncommon",
            rare = "rare",
            epic = "epic",
            legendary = "legendary",
        }
        rarity = rarityAliases[rarity]

        local colorAliases = {
            red = "red", ruby = "red",
            blue = "blue", sapphire = "blue",
            green = "green", emerald = "green",
            yellow = "yellow", topaz = "yellow",
            purple = "purple", amethyst = "purple",
            orange = "orange", citrine = "orange",
            brown = "brown", jasper = "brown",
            lime = "lime", peridot = "lime",
            turquoise = "turquoise",
            cyan = "cyan", aquamarine = "cyan",
        }
        color = colorAliases[color]

        if not rarity then
            Tell(calling_ply, "Invalid rarity. Use: common, uncommon, rare, epic or legendary.")
            return
        end
        if not color then
            Tell(calling_ply, "Invalid gem color. Use red, blue, green, yellow, purple or orange.")
            return
        end
        if not LOTB_GEMS or not LOTB_GEMS.GiveGems then
            Tell(calling_ply, "Gem system is not ready.")
            return
        end

        local success, given = LOTB_GEMS.GiveGems(target, color, rarity, amount)
        if not success then
            Tell(calling_ply, "Could not give gems. Check the target and gem parameters.")
            return
        end

        local colorName = (LOTB_GEMS.Colors[color] and LOTB_GEMS.Colors[color].name) or color
        local rarityName = (LOTB_GEMS.Rarities[rarity] and LOTB_GEMS.Rarities[rarity].name) or rarity
        local message = string.format("Gave %s %d %s %s gem(s).", target:Nick(), given, rarityName, colorName)
        Tell(calling_ply, message)
        if target ~= calling_ply then
            Tell(target, string.format("You received %d %s %s gem(s) from an administrator.", given, rarityName, colorName))
        end
    end, "Gives a player gems with the specified amount, rarity and color.", {
        { type = ULib.cmds.PlayerArg, hint = "player" },
        { type = ULib.cmds.NumArg, min = 1, max = 1000, hint = "amount" },
        {
            type = ULib.cmds.StringArg,
            hint = "rarity",
            completes = { "common", "uncommon", "rare", "epic", "legendary" },
            error = "Invalid rarity: %s",
            ULib.cmds.restrictToCompletes,
        },
        {
            type = ULib.cmds.StringArg,
            hint = "gem color",
            completes = {
                "ruby", "sapphire", "emerald", "topaz",
                "amethyst", "citrine", "jasper", "peridot",
                "turquoise", "aquamarine",
            },
            error = "Invalid gem color: %s",
            ULib.cmds.restrictToCompletes,
        },
    })

    -- Give equipment to a selected player's inventory, or give and equip it.
    local equipmentCompletions = {}
    if EQUIPMENT and EQUIPMENT.Definitions then
        for classname in pairs(EQUIPMENT.Definitions) do
            equipmentCompletions[#equipmentCompletions + 1] = classname
        end
        table.sort(equipmentCompletions)
    end

    local function GiveEquipment(calling_ply, target, classname, equipNow)
        if not IsValid(target) or not target:IsPlayer() then
            Tell(calling_ply, "Invalid target player.")
            return
        end
        if not EQUIPMENT or not EQUIPMENT.Definitions or not EQUIPMENT.Definitions[classname] then
            Tell(calling_ply, "Unknown equipment item: " .. tostring(classname))
            return
        end
        if not EQUIPMENT.GiveItem or not EQUIPMENT.GiveItem(target, classname) then
            Tell(calling_ply, "Could not give " .. classname .. " to " .. target:Nick() .. ".")
            return
        end

        if equipNow then
            if EQUIPMENT.Equip and EQUIPMENT.Equip(target, classname) then
                local message = "Gave and equipped " .. classname .. " on " .. target:Nick() .. "."
                Tell(calling_ply, message)
                if target ~= calling_ply then Tell(target, "An administrator gave and equipped " .. classname .. " on you.") end
            else
                local message = "Gave " .. classname .. " to " .. target:Nick() .. "'s inventory, but it could not be equipped."
                Tell(calling_ply, message)
                if target ~= calling_ply then Tell(target, "You received " .. classname .. " in your equipment inventory, but it could not be equipped.") end
            end
        else
            local message = "Gave " .. classname .. " to " .. target:Nick() .. "'s equipment inventory."
            Tell(calling_ply, message)
            if target ~= calling_ply then Tell(target, "You received " .. classname .. " in your equipment inventory.") end
        end
    end

    AddCommand("equipgive", function(calling_ply, target, classname)
        GiveEquipment(calling_ply, target, classname, false)
    end, "Gives equipment to a player's equipment inventory.", {
        { type = ULib.cmds.PlayerArg, hint = "player" },
        {
            type = ULib.cmds.StringArg,
            hint = "equipment",
            completes = equipmentCompletions,
            error = "Unknown equipment: %s",
            ULib.cmds.restrictToCompletes,
        },
    })

    AddCommand("equipequip", function(calling_ply, target, classname)
        GiveEquipment(calling_ply, target, classname, true)
    end, "Gives equipment to a player and immediately equips it.", {
        { type = ULib.cmds.PlayerArg, hint = "player" },
        {
            type = ULib.cmds.StringArg,
            hint = "equipment",
            completes = equipmentCompletions,
            error = "Unknown equipment: %s",
            ULib.cmds.restrictToCompletes,
        },
    })

    -- Принудительно возродить игрока.
    AddCommand("respawn", function(calling_ply, target)
        if not IsValid(target) then
            Tell(calling_ply, "Invalid target.")
            return
        end

        if target:Alive() then
            Tell(calling_ply, target:Nick() .. " is already alive.")
            return
        end

        target:Spawn()
        Tell(calling_ply, "Respawned " .. target:Nick() .. ".")
        if target ~= calling_ply then Tell(target, "An administrator has respawned you.") end
    end, "Forces a player to respawn.", {
        { type = ULib.cmds.PlayerArg, hint = "player" },
    })

    -- Телепортировать вызывающего к текущему торговцу самоцветами.
    AddCommand("merchant", function(calling_ply)
        if not IsValid(calling_ply) then
            Tell(calling_ply, "This command can only be used in-game.")
            return
        end

        local ok, err = TeleportToMerchant(calling_ply)
        if not ok then Tell(calling_ply, err) end
    end, "Teleports you to the current Gem Merchant.")

    -- Включить существующий режим редактирования нод (dota_edit).
    AddCommand("edit", function(calling_ply)
        if not IsValid(calling_ply) or not calling_ply:IsPlayer() then
            Tell(calling_ply, "This command can only be used in-game.")
            return
        end

        -- Вызываем существующую консольную команду от имени игрока,
        -- чтобы сохранились все её действия: noclip, god, spawner, prep и бот.
        calling_ply:ConCommand("dota_edit")
    end, "Enables the existing node editing mode.")


    -- =========================================================
    -- Emergency direct lane-wave spawner.
    -- Does NOT call BOOK_DOTA.SpawnFromNode or any automatic spawn routine.
    -- =========================================================
    AddCommand("spawnwave", function(calling_ply)
        if not BOOK_DOTA or not BOOK_DOTA.CREEPS then
            Tell(calling_ply, "Creep configuration is not ready.")
            return
        end

        local laneClasses = {
            ["book_dota_creep_lane_melee"] = true,
            ["book_dota_creep_lane_ranged"] = true,
            ["book_dota_creep_lane_catapult"] = true,
        }

        local nodes = {}
        for _, node in ipairs(ents.FindByClass("ent_book_dota_ent_spawn")) do
            if not IsValid(node) then continue end

            local class = node:GetSpawnClass() or ""
            if laneClasses[class] and BOOK_DOTA.CREEPS[class] then
                nodes[#nodes + 1] = node
            end
        end

        if #nodes == 0 then
            Tell(calling_ply, "No lane creep spawn nodes found.")
            return
        end

        local totalCreated = 0
        local totalFailed = 0

        for _, node in ipairs(nodes) do
            if not IsValid(node) then continue end

            local class = node:GetSpawnClass()
            local baseCfg = BOOK_DOTA.CREEPS[class]
            local count = (baseCfg.solo and 1) or tonumber(baseCfg.waveCount) or 3
            count = math.Clamp(math.floor(count), 1, 32)

            local radius = math.max(tonumber(node:GetSpawnRadius()) or 32, 16)
            local teamId = tonumber(node:GetTeamId()) or 0
            local laneId = node:GetNWString("BookDota_Lane", "")

            if laneId == "" and node.GetSpawnLane then
                local rawLane = node:GetSpawnLane() or ""
                if rawLane ~= "" then
                    laneId = rawLane:match("^([^:]+)") or rawLane
                end
            end

            local createdAtNode = 0
            for i = 1, count do
                local ent = ents.Create(class)
                if not IsValid(ent) then
                    totalFailed = totalFailed + 1
                    print("[Dota] !spawnwave: ents.Create failed for " .. tostring(class))
                    continue
                end

                local angle = math.Rand(0, math.pi * 2)
                local distance = radius * math.sqrt(math.Rand(0, 1))
                local candidate = node:GetPos() + Vector(math.cos(angle) * distance, math.sin(angle) * distance, 0)

                local trace = util.TraceHull({
                    start = candidate + Vector(0, 0, 128),
                    endpos = candidate - Vector(0, 0, 512),
                    mins = Vector(-16, -16, 0),
                    maxs = Vector(16, 16, 72),
                    mask = MASK_PLAYERSOLID,
                    filter = { node, ent },
                })

                local spawnPos
                if trace.Hit and not trace.StartSolid then
                    spawnPos = trace.HitPos + Vector(0, 0, 4)
                else
                    -- Fallback: use node position so a bad ground trace does not
                    -- silently prevent the admin command from creating the creep.
                    spawnPos = node:GetPos() + Vector(0, 0, 16 + (i - 1) * 4)
                end

                ent:SetPos(spawnPos)
                ent:SetAngles(Angle(0, math.random(0, 359), 0))

                -- These fields must be set BEFORE Spawn(), because the creep's
                -- Initialize() reads team/lane assignment during initialization.
                ent.TeamIdAssign = teamId
                ent.HomeNodeIndex = node:EntIndex()
                if laneId ~= "" then ent.LaneId = laneId end

                ent:Spawn()
                if not IsValid(ent) then
                    totalFailed = totalFailed + 1
                    print("[Dota] !spawnwave: " .. tostring(class) .. " removed during Spawn()")
                    continue
                end

                ent:Activate()
                if ent.SetTeamId then
                    ent:SetTeamId(teamId)
                end
                if ent.SetHomeNode then
                    ent:SetHomeNode(node:EntIndex())
                end

                -- Keep node bookkeeping for compatibility with the rest of the mode.
                node._spawnedEnts = node._spawnedEnts or {}
                node._spawnedEnts[#node._spawnedEnts + 1] = ent

                timer.Simple(0.05, function()
                    if IsValid(ent) and not ent._dying and ent.SnapToGround then
                        ent:SnapToGround()
                    end
                end)

                createdAtNode = createdAtNode + 1
                totalCreated = totalCreated + 1
            end

            print(string.format(
                "[Dota] !spawnwave: node=%d class=%s team=%d created=%d/%d",
                node:EntIndex(), tostring(class), teamId, createdAtNode, count
            ))
        end

        Tell(calling_ply, string.format(
            "Direct spawn finished: created %d creep(s), failed %d. Nodes: %d.",
            totalCreated, totalFailed, #nodes
        ))
    end, "Directly creates configured lane creeps at every lane spawn node.")

    -- =========================================================
    -- Create bots using the existing ForceJoinTeam flow.
    -- ULX StringArg completions provide dropdowns in XGUI.
    -- =========================================================
    AddCommand("bot", function(calling_ply, teamArg, role, count)
        local teamId = tonumber(teamArg)
        count = math.Clamp(math.floor(tonumber(count) or 1), 1, 10)

        if teamId ~= 2 and teamId ~= 3 then
            Tell(calling_ply, "Invalid team. Choose 2 or 3.")
            return
        end
        if not BOOK_DOTA or not BOOK_DOTA.ROLES or not BOOK_DOTA.ForceJoinTeam then
            Tell(calling_ply, "Bot/team system is not ready.")
            return
        end
        if not BOOK_DOTA.ROLES[role] then
            Tell(calling_ply, "Invalid role.")
            return
        end

        local created = 0
        for i = 1, count do
            local botName = string.format("DotaBot_%d_%s_ULX_%d", teamId, role, i)
            local bot = player.CreateNextBot(botName)
            if not IsValid(bot) then
                Tell(calling_ply, "Could not create bot " .. botName .. ".")
                continue
            end

            created = created + 1
            timer.Simple(0.2 * i, function()
                if not IsValid(bot) then return end
                local ok, err = BOOK_DOTA:ForceJoinTeam(bot, teamId, role)
                if not ok then
                    local msg = string.format("Bot %s failed to join team %d / %s: %s",
                        botName, teamId, role, tostring(err))
                    Tell(calling_ply, msg)
                    print("[Dota] " .. msg)
                end
            end)
        end

        Tell(calling_ply, string.format("Creating %d bot(s): team %d / %s.", created, teamId, role))
    end, "Creates bots on the selected team and role.", {
        {
            type = ULib.cmds.StringArg,
            hint = "team",
            completes = { "2", "3" },
            error = "Invalid team: %s",
            ULib.cmds.restrictToCompletes,
        },
        {
            type = ULib.cmds.StringArg,
            hint = "role",
            completes = { "carry", "mid", "support", "hardlane" },
            error = "Invalid role: %s",
            ULib.cmds.restrictToCompletes,
        },
        { type = ULib.cmds.NumArg, min = 1, max = 10, hint = "count" },
    })

    -- Open the in-game configuration and autogen editor.
    local gameEditorCommand = AddCommand("editor", function(calling_ply)
        if not IsValid(calling_ply) then return end
        net.Start("BookDota_OpenGameEditor")
        net.Send(calling_ply)
    end, "Opens the game configuration and map autogeneration editor.")
    gameEditorCommand:defaultAccess(ULib.ACCESS_ADMIN)


    -- Toggle WTF mode for one player: infinite mana and no active-item cooldowns.
    AddCommand("wtf", function(calling_ply, target, state)
        if not IsValid(target) or not target:IsPlayer() then
            Tell(calling_ply, "Invalid target player.")
            return
        end

        state = string.lower(string.Trim(tostring(state or "")))
        local enabled = state == "on"
        if not enabled and state ~= "off" then
            Tell(calling_ply, "Use: ulx dota_wtf <player> <on/off>.")
            return
        end

        target._BookDotaWTF = enabled
        target:SetNWBool("BookDota_WTF", enabled)

        if enabled then
            local maxMana = target:GetNWInt("BookDota_MaxMana", 0)
            target:SetAmmo(math.max(maxMana, target:GetAmmoCount("book_mana")), "book_mana")
        end

        local status = enabled and "enabled" or "disabled"
        Tell(calling_ply, "WTF mode " .. status .. " for " .. target:Nick() .. ".")
        if target ~= calling_ply then
            Tell(target, "WTF mode has been " .. status .. " by an administrator.")
        end
    end, "Toggles infinite mana and removes active-item cooldowns for a player.", {
        { type = ULib.cmds.PlayerArg, hint = "player" },
        {
            type = ULib.cmds.StringArg,
            hint = "on/off",
            completes = { "on", "off" },
            error = "Use on or off.",
            ULib.cmds.restrictToCompletes,
        },
    })

    -- Toggle the global Dark Moon environment.
    local darkMoonCommand = ulx.command(CATEGORY, "ulx darkmoon", function(calling_ply)
        local enabled = not GetGlobalBool("BookDota_DarkMoon", false)
        if BOOK_DOTA and BOOK_DOTA.SetDarkMoonState then
            BOOK_DOTA.SetDarkMoonState(enabled, ActorName(calling_ply))
        end
    end, "!darkmoon")
    darkMoonCommand:defaultAccess(access)
    darkMoonCommand:help("Toggles pitch darkness, 400-unit visibility and the moon.")

    REGISTERED = true

    -- XGUI builds its command list once during initialization and refreshes
    -- it on UCLChanged. ULX can become available after that initial refresh,
    -- so notify the client after registering this gamemode's commands.
    if CLIENT then
        hook.Run("UCLChanged")
    end

    print("[Dota] ULX commands registered under category: " .. CATEGORY)
    return true
end

-- ULX may initialize after the gamemode files, so wait for it safely.
timer.Create("BookDota_ULX_Register", 1, 0, function()
    if TryRegisterULX() then
        timer.Remove("BookDota_ULX_Register")
    end
end)

hook.Add("ShutDown", "BookDota_ULX_Cleanup", function()
    timer.Remove("BookDota_ULX_Register")
end)
