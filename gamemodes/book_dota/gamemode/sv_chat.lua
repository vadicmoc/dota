BOOK_DOTA = BOOK_DOTA or {}

if not SERVER then return end
if not BOOK_DOTA.Chat then include("sh_chat_config.lua") end

util.AddNetworkString("BookDota_Chat_Message")
util.AddNetworkString("BookDota_Chat_Config")

-- =========================================================
-- Отправка конфига клиентам при спавне
-- =========================================================
local function SendChatConfig(ply)
    if not IsValid(ply) then return end
    net.Start("BookDota_Chat_Config")
        net.WriteBool(BOOK_DOTA.Chat.Enabled:GetBool())
        net.WriteTable(BOOK_DOTA.Chat.Tags)
    net.Send(ply)
end

hook.Add("PlayerInitialSpawn", "BookDota_Chat_SendConfig", function(ply)
    timer.Simple(1, function()
        if IsValid(ply) then SendChatConfig(ply) end
    end)
end)

cvars.AddChangeCallback("bookdota_chat_enabled", function(_, _, new)
    for _, p in ipairs(player.GetAll()) do
        SendChatConfig(p)
    end
end, "BookDota_Chat_Toggle")

-- =========================================================
-- ПЕРЕХВАТ ply:ChatPrint → дублируем в наш канал
-- ВАЖНО: не блокируем стандартный ChatPrint, чтобы 
-- совместимость с дефолтным чатом сохранилась!
-- =========================================================
local playerMeta = FindMetaTable("Player")
local oldChatPrint = playerMeta.ChatPrint

function playerMeta:ChatPrint(msg)
    -- Всегда вызываем стандартный ChatPrint (для дефолтного чата)
    oldChatPrint(self, msg)

    -- Если наш чат выключен — не дублируем
    if not BOOK_DOTA.Chat or not BOOK_DOTA.Chat.Enabled:GetBool() then return end

    -- Дублируем в наш канал
    net.Start("BookDota_Chat_Message")
        net.WriteEntity(self)
        net.WriteString("")
        net.WriteUInt(0, 8)
        net.WriteBool(false)
        net.WriteString(tostring(msg))
        net.WriteUInt(0, 8)
    net.Send(self)
end

-- =========================================================
-- Определение тэгов игрока (ачивки)
-- =========================================================
local function GetPlayerChatTags(ply)
    local tags = {}
    if not IsValid(ply) then return tags end
    if not BOOK_DOTA.Chat.ShowAchTags:GetBool() then return tags end

    local stats = nil
    if BOOK_DOTA.GetStatsForPlayer then
        stats = BOOK_DOTA:GetStatsForPlayer(ply)
    end

    -- Если игрок сам выбрал ачивку в меню — показываем ТОЛЬКО её
    if stats and stats.chatTag and stats.achievements and stats.achievements[stats.chatTag] then
        local id = stats.chatTag
        local mapId = "ach_" .. id
        local alias = {
            warriors_endurance = "ach_time",
            first_blood        = "ach_fb",
            soulseeker         = "ach_rampage",
            overpowered        = "ach_op",
            hoarder            = "ach_gol",
            immortal           = "ach_und",
            overlord           = "ach_ovl",
            untouchable        = "ach_untouch",
            last_stand         = "ach_last",
            six_feet_under     = "ach_grave",
            gravedigger        = "ach_grave",
            pacifist           = "ach_pac",
            kill_steal         = "ach_rat",
            tycoon             = "ach_tycoon",
		 defense_10         = "ach_def_10",
			defense_25         = "ach_def_25",
            defense_50         = "ach_def_50",
            defense_100        = "ach_def_100",
        }
        local tagKey = alias[id] or mapId
        if BOOK_DOTA.Chat.Tags[tagKey] then
            tags[#tags + 1] = { tag = tagKey, icon = BOOK_DOTA.Chat.Tags[tagKey] }
        end
    end

    -- ФОЛЛБЭК УДАЛЕН: если игрок не выбрал, значок не показывается.
    return tags
end
-- Перехват PlayerSay (ОБЫЧНЫЙ ЧАТ)
-- =========================================================
hook.Add("PlayerSay", "BookDota_Chat_PlayerSay", function(ply, text, teamChat)
    if not IsValid(ply) then return "" end

    -- Dark Moon phrases are handled here, before this chat hook can consume PlayerSay.
    -- This works for every player, including when the custom chat display is disabled.
    local chatCommand = string.lower(string.Trim(tostring(text or "")))
    if chatCommand == "/votemap" then
        if (BOOK_DOTA.CONFIG.END_ACTION or "next_round") ~= "vote" then
            ply:ChatPrint("[Dota] Map voting is disabled by the server configuration.")
        elseif BOOK_DOTA.StartMapVote then
            local ok, err = BOOK_DOTA.StartMapVote(false)
            if not ok and err == "already_active" then
                ply:ChatPrint("[Dota] Map voting is already active.")
            end
        end
        return ""
    end

    local darkMoonPhrase = string.lower(string.Trim(tostring(text or "")))
    if darkMoonPhrase == "this serves no purpose" then
        if BOOK_DOTA.SetDarkMoonState then
            BOOK_DOTA.SetDarkMoonState(true, ply:Nick())
        end
        return ""
    elseif darkMoonPhrase == "this serves a purpose" then
        if BOOK_DOTA.SetDarkMoonState then
            BOOK_DOTA.SetDarkMoonState(false, ply:Nick())
        end
        return ""
    end

    if not BOOK_DOTA.Chat.Enabled:GetBool() then return end

    text = string.Trim(text or "")
    if text == "" then return "" end

    ply._nextChatMsg = ply._nextChatMsg or 0
    if CurTime() < ply._nextChatMsg then return "" end
    ply._nextChatMsg = CurTime() + 0.3

    if #text > 250 then text = string.sub(text, 1, 250) end

    local tags = GetPlayerChatTags(ply)

    net.Start("BookDota_Chat_Message")
        net.WriteEntity(ply)
        net.WriteString(ply:Nick())
        net.WriteUInt(ply:Team() or 0, 8)
        net.WriteBool(teamChat == true)
        net.WriteString(text)
        net.WriteUInt(#tags, 8)
        for _, t in ipairs(tags) do
            net.WriteString(t.tag)
            net.WriteString(t.icon)
        end
    net.Broadcast()

    return ""
end)

-- =========================================================
-- КОМАНДЫ ЧАТА
-- =========================================================
hook.Add("PlayerSay", "BookDota_Chat_Commands", function(ply, text)
    if not IsValid(ply) then return end

    local cmd, args = text:match("^/(%S+)%s*(.*)$")
    if not cmd then return end
    cmd = cmd:lower()

    if cmd == "ach" then
        local achId = args
        if achId == "" then
            ply:ChatPrint("[Chat] Usage: /ach <id>")
            return ""
        end
        if BOOK_DOTA.UnlockAchievement then
            BOOK_DOTA:UnlockAchievement(ply, achId)
        end
        return ""
    elseif cmd == "stats" then
        if BOOK_DOTA.SendStatsToPlayer then
            net.Start("BookDota_RequestGlobalStats")
            net.Send(ply)
        end
        return ""
    elseif cmd == "help" then
        ply:ChatPrint("[Book Dota] Commands: /ach <id>, /stats")
        return ""
    end
end)


