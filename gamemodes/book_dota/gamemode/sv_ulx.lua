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

        data.gold = math.max(0, (data.gold or 0) + amount)
        if amount > 0 and BOOK_DOTA.NotifyGoldGain then
            BOOK_DOTA:NotifyGoldGain(target, amount)
        end
        if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
        if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end
        if BOOK_DOTA.OpenShop then BOOK_DOTA:OpenShop(target) end

        local sign = amount > 0 and "+" or ""
        local msg = string.format("%s: %s%d gold (total: %d).", target:Nick(), sign, amount, data.gold)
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
        for _, target in ipairs(player.GetAll()) do
            local data = GetMatchData(target)
            if not data then continue end

            data.gold = math.max(0, (data.gold or 0) + amount)
            if amount > 0 and BOOK_DOTA.NotifyGoldGain then
                BOOK_DOTA:NotifyGoldGain(target, amount)
            end
            affected = affected + 1
            Tell(target, string.format("Gold %s%d. Current balance: %d.", amount > 0 and "+" or "", amount, data.gold))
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
    -- Spawn the normal configured wave from every lane-creep node.
    -- Uses the exact same SpawnFromNode routine as automatic waves,
    -- including the count, placement, team/lane setup and node tracking.
    -- =========================================================
    AddCommand("spawnwave", function(calling_ply)
        if not BOOK_DOTA or not BOOK_DOTA.CREEPS then
            Tell(calling_ply, "Creep configuration is not ready.")
            return
        end

        if not isfunction(BOOK_DOTA.SpawnFromNode) then
            Tell(calling_ply, "The spawn-node system is not ready yet.")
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
            if not laneClasses[class] then continue end
            if not BOOK_DOTA.CREEPS[class] then continue end

            nodes[#nodes + 1] = node
        end

        if #nodes == 0 then
            Tell(calling_ply, "No valid lane-creep spawn nodes found. Check the node classes and creep configuration.")
            return
        end

        local totalSpawned = 0
        local successfulNodes = 0
        local diagnostics = {}

        for _, node in ipairs(nodes) do
            if not IsValid(node) then continue end

            -- Force only bypasses the battle-phase gate; wave size and placement
            -- remain controlled by the spawn node and creep configuration.
            local spawned, reason = BOOK_DOTA.SpawnFromNode(node, true)
            spawned = tonumber(spawned) or 0
            totalSpawned = totalSpawned + spawned

            if spawned > 0 then
                successfulNodes = successfulNodes + 1
            else
                local class = node:GetSpawnClass() or "unknown"
                local detail = string.format("node %d (%s): 0 created", node:EntIndex(), class)
                if reason then detail = detail .. " [" .. tostring(reason) .. "]" end
                diagnostics[#diagnostics + 1] = detail
                print("[Dota] Spawnwave diagnostic: " .. detail)
            end
        end

        if totalSpawned > 0 then
            Tell(calling_ply, string.format(
                "Created %d creep(s) from %d/%d spawn node(s).",
                totalSpawned,
                successfulNodes,
                #nodes
            ))
        else
            Tell(calling_ply, string.format(
                "Created 0 creeps from %d lane node(s). Check server console for Spawnwave diagnostics.",
                #nodes
            ))
            for _, detail in ipairs(diagnostics) do
                print("[Dota] " .. detail)
            end
        end
    end, "Spawns the configured lane-creep wave from every lane spawn node, regardless of match phase.")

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

    REGISTERED = true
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
