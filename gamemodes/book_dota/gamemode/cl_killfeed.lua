BOOK_DOTA = BOOK_DOTA or {}

local DEBUG = false

surface.CreateFont("BookDota_KF_Name",  { font = "Segoe UI", size = 16, weight = 800 })
surface.CreateFont("BookDota_KF_Small", { font = "Segoe UI", size = 12, weight = 600 })
surface.CreateFont("BookDota_KF_Gold",  { font = "Segoe UI", size = 14, weight = 900 })

local KF_LIFETIME = 6
local KF_MAX      = 5
local entries     = {}

local THEME = {
    shadow     = Color(0, 0, 0, 180),
    frameOuter = Color(45, 50, 55, 255),
    frameInner = Color(12, 14, 16, 240),
    cornerTop  = Color(110, 120, 130, 220),
    teamRed    = Color(200, 40, 40),
    teamGreen  = Color(60, 200, 80),
    gold       = Color(255, 220, 120),
    dim        = Color(255, 255, 255),
}

local function TeamColor(team)
    if team == 2 then return THEME.teamRed end
    if team == 3 then return THEME.teamGreen end
    return Color(200, 200, 200)
end

-- =========================================================
-- KILLFEED: обычные убийства
-- =========================================================
net.Receive("BookDota_KillFeed", function()
    local killerTeam  = net.ReadUInt(8)
    local victimTeam  = net.ReadUInt(8)
    local killerNick  = net.ReadString()
    local victimNick  = net.ReadString()
    local gold        = net.ReadUInt(16)
    local assistCount = net.ReadUInt(8)

    local assists = {}
    for i = 1, assistCount do
        assists[i] = {
            nick = net.ReadString(),
            gold = net.ReadUInt(16),
        }
    end

    if DEBUG then
        print(string.format("[KillFeed] %q just pwned %q's head for %d gold, assists=%d",
            tostring(killerNick), tostring(victimNick), gold, #assists))
    end

    local kCol = TeamColor(killerTeam)
    local vCol = TeamColor(victimTeam)

    local chatArgs = {
        THEME.dim,   "",
        kCol,        killerNick .. " ",
        THEME.dim,   "  just pwned ",
        vCol,        victimNick,
        THEME.dim,   "'s head ",
    }

    if gold > 0 then
        chatArgs[#chatArgs + 1] = THEME.dim
        chatArgs[#chatArgs + 1] = "  for "
        chatArgs[#chatArgs + 1] = THEME.gold
        chatArgs[#chatArgs + 1] = tostring(gold) .. " gold"
        chatArgs[#chatArgs + 1] = THEME.dim
        chatArgs[#chatArgs + 1] = "!"
    else
        chatArgs[#chatArgs + 1] = THEME.dim
        chatArgs[#chatArgs + 1] = "!"
    end

    if #assists > 0 then
        local names = {}
        for _, a in ipairs(assists) do
            names[#names + 1] = a.nick
        end
        chatArgs[#chatArgs + 1] = THEME.dim
        chatArgs[#chatArgs + 1] = " (" .. table.concat(names, ", ") .. ")"
    end

    chat.AddText(unpack(chatArgs))

    table.insert(entries, 1, {
        isBuilding = false,
        killerTeam = killerTeam,
        victimTeam = victimTeam,
        killerNick = killerNick,
        victimNick = victimNick,
        gold       = gold,
        assists    = assists,
        addedAt    = CurTime(),
    })

    while #entries > KF_MAX do
        table.remove(entries)
    end
end)

-- =========================================================
-- KILLFEED: события зданий
-- =========================================================
net.Receive("BookDota_BuildingEvent", function()
    local eventType  = net.ReadString()
    local newTeam    = net.ReadUInt(8)
    local oldTeam    = net.ReadUInt(8)
    local playerNick = net.ReadString()
    local goldTeam   = net.ReadUInt(16)
    local goldPlayer = net.ReadUInt(16)

    local chatArgs = {}

    if eventType == "tower_destroyed" then
        local winnerCol = TeamColor(newTeam)
        local victimCol = TeamColor(oldTeam)

        chatArgs[1] = THEME.dim
        chatArgs[2] = ""

        if playerNick ~= "" then
            chatArgs[#chatArgs + 1] = winnerCol
            chatArgs[#chatArgs + 1] = playerNick
            chatArgs[#chatArgs + 1] = THEME.dim
            chatArgs[#chatArgs + 1] = " destroyed "
        else
            chatArgs[#chatArgs + 1] = winnerCol
            chatArgs[#chatArgs + 1] = (newTeam == 2 and "Dire" or newTeam == 3 and "Radiant" or "Someone")
            chatArgs[#chatArgs + 1] = THEME.dim
            chatArgs[#chatArgs + 1] = " destroyed "
        end

        chatArgs[#chatArgs + 1] = victimCol
        chatArgs[#chatArgs + 1] = (oldTeam == 2 and "Dire" or oldTeam == 3 and "Radiant" or "unknown")
        chatArgs[#chatArgs + 1] = THEME.dim
        chatArgs[#chatArgs + 1] = "'s tower!"

        if goldPlayer > 0 then
            chatArgs[#chatArgs + 1] = THEME.gold
            chatArgs[#chatArgs + 1] = "  +" .. goldTeam .. "g to team, +" .. goldPlayer .. "g to killer."
        elseif goldTeam > 0 then
            chatArgs[#chatArgs + 1] = THEME.gold
            chatArgs[#chatArgs + 1] = "  +" .. goldTeam .. "g to team."
        end

    elseif eventType == "outpost_captured" then
        local winnerCol = TeamColor(newTeam)
        local victimCol = TeamColor(oldTeam)

        chatArgs[1] = THEME.dim
        chatArgs[2] = ""

        if oldTeam == 0 then
            chatArgs[#chatArgs + 1] = winnerCol
            chatArgs[#chatArgs + 1] = (newTeam == 2 and "Dire" or newTeam == 3 and "Radiant" or "Someone")
            chatArgs[#chatArgs + 1] = THEME.dim
            chatArgs[#chatArgs + 1] = " captured a neutral outpost!"
        else
            chatArgs[#chatArgs + 1] = winnerCol
            chatArgs[#chatArgs + 1] = (newTeam == 2 and "Dire" or newTeam == 3 and "Radiant" or "Someone")
            chatArgs[#chatArgs + 1] = THEME.dim
            chatArgs[#chatArgs + 1] = " stole an outpost from "
            chatArgs[#chatArgs + 1] = victimCol
            chatArgs[#chatArgs + 1] = (oldTeam == 2 and "Dire" or oldTeam == 3 and "Radiant" or "enemy")
            chatArgs[#chatArgs + 1] = THEME.dim
            chatArgs[#chatArgs + 1] = "!"
        end
    else
        return
    end

    chat.AddText(unpack(chatArgs))

    table.insert(entries, 1, {
        isBuilding   = true,
        eventType    = eventType,
        newTeam      = newTeam,
        oldTeam      = oldTeam,
        playerNick   = playerNick,
        goldTeam     = goldTeam,
        goldPlayer   = goldPlayer,
        assists      = {},
        addedAt      = CurTime(),
    })

    while #entries > KF_MAX do
        table.remove(entries)
    end
end)

-- =========================================================
-- HUD killfeed
-- =========================================================
hook.Add("HUDPaint", "BookDota_KillFeedPaint", function()
    if #entries == 0 then return end

    local now = CurTime()

    for i = #entries, 1, -1 do
        if now - entries[i].addedAt > KF_LIFETIME then
            table.remove(entries, i)
        end
    end
    if #entries == 0 then return end

    local scrW   = ScrW()
    local panelW = 320
    local rowH   = 42
    local gap    = 4
    local baseX  = scrW - panelW - 20
    local baseY  = 90

    for i, entry in ipairs(entries) do
        local extraH = (#entry.assists > 0) and 16 or 0
        local y      = baseY + (i - 1) * (rowH + gap + extraH)
        local age    = now - entry.addedAt
        local alpha  = 255
        if age > KF_LIFETIME - 1.5 then
            alpha = math.floor(255 * (KF_LIFETIME - age) / 1.5)
        end
        alpha = math.Clamp(alpha, 0, 255)

        draw.RoundedBox(3, baseX - 3, y - 3, panelW + 6, rowH + 6,
            Color(0, 0, 0, math.floor(alpha * 0.7)))
        draw.RoundedBox(2, baseX - 1, y - 1, panelW + 2, rowH + 2,
            Color(THEME.frameOuter.r, THEME.frameOuter.g, THEME.frameOuter.b, alpha))
        draw.RoundedBox(1, baseX + 2, y + 2, panelW - 4, rowH - 4,
            Color(THEME.frameInner.r, THEME.frameInner.g, THEME.frameInner.b, math.min(245, alpha)))

        surface.SetDrawColor(THEME.cornerTop.r, THEME.cornerTop.g, THEME.cornerTop.b, alpha)
        surface.DrawRect(baseX, y, panelW, 1)

        if entry.isBuilding then
            local winnerCol = (entry.newTeam == 2 and THEME.teamRed)
                           or (entry.newTeam == 3 and THEME.teamGreen)
                           or Color(200, 200, 200)
            local victimCol = (entry.oldTeam == 2 and THEME.teamRed)
                           or (entry.oldTeam == 3 and THEME.teamGreen)
                           or Color(200, 200, 200)

            if entry.eventType == "tower_destroyed" then
                local leftText = (entry.playerNick ~= "" and entry.playerNick)
                              or (entry.newTeam == 2 and "Dire" or entry.newTeam == 3 and "Radiant" or "Team")

                draw.SimpleText(leftText, "BookDota_KF_Name",
                    baseX + 10, y + rowH / 2 - 2,
                    Color(winnerCol.r, winnerCol.g, winnerCol.b, alpha),
                    TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                draw.SimpleText("TOWER", "BookDota_KF_Small",
                    baseX + panelW / 2, y + rowH / 2 - 2,
                    Color(THEME.dim.r, THEME.dim.g, THEME.dim.b, alpha),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                local rightText = (entry.oldTeam == 2 and "Dire" or entry.oldTeam == 3 and "Radiant" or "?")
                draw.SimpleText(rightText, "BookDota_KF_Name",
                    baseX + panelW - 10, y + rowH / 2 - 2,
                    Color(victimCol.r, victimCol.g, victimCol.b, alpha),
                    TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

                if entry.goldTeam > 0 or entry.goldPlayer > 0 then
                    local parts = {}
                    if entry.goldTeam > 0 then
                        parts[#parts + 1] = "+" .. entry.goldTeam .. "g team"
                    end
                    if entry.goldPlayer > 0 then
                        parts[#parts + 1] = "+" .. entry.goldPlayer .. "g killer"
                    end
                    draw.SimpleText(table.concat(parts, "  ·  "),
                        "BookDota_KF_Small",
                        baseX + panelW - 8, y + 4,
                        Color(THEME.gold.r, THEME.gold.g, THEME.gold.b, alpha),
                        TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
                end

            elseif entry.eventType == "outpost_captured" then
                local leftText = (entry.newTeam == 2 and "Dire" or entry.newTeam == 3 and "Radiant" or "Team")

                draw.SimpleText(leftText, "BookDota_KF_Name",
                    baseX + 10, y + rowH / 2 - 2,
                    Color(winnerCol.r, winnerCol.g, winnerCol.b, alpha),
                    TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                draw.SimpleText("OUTPOST", "BookDota_KF_Small",
                    baseX + panelW / 2, y + rowH / 2 - 2,
                    Color(THEME.dim.r, THEME.dim.g, THEME.dim.b, alpha),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                local rightText
                if entry.oldTeam == 0 then
                    rightText = "neutral"
                else
                    rightText = (entry.oldTeam == 2 and "Dire" or entry.oldTeam == 3 and "Radiant" or "?")
                end
                draw.SimpleText(rightText, "BookDota_KF_Name",
                    baseX + panelW - 10, y + rowH / 2 - 2,
                    Color(victimCol.r, victimCol.g, victimCol.b, alpha),
                    TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end

        else
            local killerCol = (entry.killerTeam == 2 and THEME.teamRed) or THEME.teamGreen
            local victimCol = (entry.victimTeam == 2 and THEME.teamRed) or THEME.teamGreen

            draw.SimpleText(entry.killerNick, "BookDota_KF_Name",
                baseX + 10, y + rowH / 2 - 2,
                Color(killerCol.r, killerCol.g, killerCol.b, alpha),
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            draw.SimpleText("✕", "BookDota_KF_Small",
                baseX + panelW / 2, y + rowH / 2 - 2,
                Color(200, 200, 200, alpha),
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            draw.SimpleText(entry.victimNick, "BookDota_KF_Name",
                baseX + panelW - 10, y + rowH / 2 - 2,
                Color(victimCol.r, victimCol.g, victimCol.b, alpha),
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            if entry.gold > 0 then
                draw.SimpleText("+" .. entry.gold .. "g", "BookDota_KF_Gold",
                    baseX + panelW - 8, y + 4,
                    Color(THEME.gold.r, THEME.gold.g, THEME.gold.b, alpha),
                    TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            end

            if #entry.assists > 0 then
                local names = {}
                for _, a in ipairs(entry.assists) do
                    names[#names + 1] = a.nick
                end
                draw.SimpleText("assists: " .. table.concat(names, ", "),
                    "BookDota_KF_Small",
                    baseX + 10, y + rowH + 8,
                    Color(THEME.dim.r, THEME.dim.g, THEME.dim.b, alpha),
                    TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end
end)

-- =========================================================
-- KILL ANNOUNCEMENT OVERLAY
--   Крупный текст по центру экрана с fade-in, drop-анимацией
--   и размытой тенью без обводки.
-- =========================================================
surface.CreateFont("BookDota_Ann_Main",     { font = "Segoe UI", size = 38, weight = 900, antialias = true })
surface.CreateFont("BookDota_Ann_MainBig",  { font = "Segoe UI", size = 56, weight = 900, antialias = true })
surface.CreateFont("BookDota_Ann_MainHuge", { font = "Segoe UI", size = 82, weight = 900, antialias = true })
surface.CreateFont("BookDota_Ann_Suffix",   { font = "Segoe UI", size = 28, weight = 800, antialias = true })

local ANN_FADE_IN      = 0.25
local ANN_FADE_OUT     = 0.5
local ANN_QUEUE_MAX    = 3
local ANN_DROP_TIME    = 0.35
local ANN_SHADOW_ALPHA = 0.85     -- потемнее

-- Названия и цвета стриков (3..10)
local STREAK_DATA = {
    [3]  = { name = "Killing Spree",       color = Color( 80, 255, 120) },
    [4]  = { name = "Dominating",          color = Color(180, 100, 255) },
    [5]  = { name = "Mega Kill streak",    color = Color(220,  40,  40) },
    [6]  = { name = "Unstoppable",         color = Color(255, 220, 120) },
    [7]  = { name = "Wicked Sick",         color = Color(180, 120,  70) },
    [8]  = { name = "Monster Kill streak", color = Color(255, 130, 200) },
    [9]  = { name = "GODLIKE",             color = Color(255,  30,  30) },
    [10] = { name = "BEYOND GODLIKE",      color = Color(255, 200,  50) },
}

local MULTI_DATA = {
    [2] = { text = "Double Kill",   color = Color(255, 200, 100) },
    [3] = { text = "TRIPLE kill!",  color = Color(255, 150,  50) },
    [4] = { text = "ULTRA KILL!",   color = Color(255,  80,  40) },
    [5] = { text = "RAMPAGE!!!",    color = Color(255,  30,  30) },
}

local MULTI_SUFFIX = {
    [2] = { text = "with a double kill",    color = Color(255, 200, 100) },
    [3] = { text = "with a TRIPLE kill!",   color = Color(255, 150,  50) },
    [4] = { text = "with an ULTRA KILL!",   color = Color(255,  80,  40) },
    [5] = { text = "RAMPAGE!!!",            color = Color(255,  30,  30) },
}

local announceQueue   = {}
local currentAnnounce = nil

local function EaseOutCubic(t)
    return 1 - (1 - t) ^ 3
end

-- Тень: смещение и alpha зависят от размера текста
local function DrawShadowedText(text, font, x, y, col, alignX, alignY, shadowOffset)
    shadowOffset = shadowOffset or 3
    draw.SimpleText(text, font, x, y + shadowOffset,
        Color(0, 0, 0, math.floor(col.a * ANN_SHADOW_ALPHA)),
        alignX, alignY)
    draw.SimpleText(text, font, x, y, col, alignX, alignY)
end

-- Параметры по «уровню» сообщения
local function GetFontFor(ann)
    if ann.isHuge then return "BookDota_Ann_MainHuge" end
    if ann.isBig  then return "BookDota_Ann_MainBig"  end
    return "BookDota_Ann_Main"
end

local function GetShadowOffsetFor(ann)
    if ann.isHuge then return 5 end
    if ann.isBig  then return 4 end
    return 3
end

local function GetSuffixOffsetFor(ann)
    if ann.isHuge then return 78 end
    if ann.isBig  then return 62 end
    return 52
end

local function GetPulseAmpFor(ann)
    if ann.isHuge then return 6 end
    if ann.isBig  then return 3 end
    return 0
end

local function GetDropHeightFor(ann)
    if ann.isHuge then return 110 end
    if ann.isBig  then return 85  end
    return 70
end

-- =========================================================
-- ВЫБОР ЗВУКОВ (стингер + голос)
-- =========================================================
local function GetStingerSound(annType, level)
    if annType == "firstblood" then
        return "dota/Music_stingers_stinger03.ogg"
    elseif annType == "multikill" then
        if level >= 5 then return "dota/Music_stingers_versus_top.ogg" end
        if level >= 4 then return "dota/Music_stingers_dota2_music_stinger_007.ogg" end
        return "dota/Music_stingers_dota2_music_stinger_004.ogg"
    else
        if level >= 10 then return "dota/Music_stingers_dota2_music_stinger_009.ogg" end
        if level >= 8  then return "dota/Music_stingers_dota2_music_stinger_008.ogg" end
        if level >= 6  then return "dota/Music_stingers_dota2_music_stinger_007.ogg" end
        return "dota/Music_stingers_dota2_music_stinger_006.ogg"
    end
end

local function GetVoiceSound(annType, level)
    if annType == "firstblood" then
        return "dota_killing_spree/announcer_1stblood_01.mp3"
    elseif annType == "multikill" then
        if level >= 5 then return "dota_killing_spree/announcer_kill_rampage_01.mp3" end
        if level >= 4 then return "dota_killing_spree/announcer_kill_ultra_01.mp3" end
        if level >= 3 then return "dota_killing_spree/announcer_kill_triple_01.mp3" end
        return "dota_killing_spree/announcer_kill_double_01.mp3"
    else
        if level >= 10 then return "dota_killing_spree/announcer_ownage_01.mp3" end
        if level == 9  then return "dota_killing_spree/announcer_kill_godlike_01.mp3" end
        if level == 8  then return "dota_killing_spree/announcer_kill_monster_01.mp3" end
        if level == 7  then return "dota_killing_spree/announcer_kill_wicked_01.mp3" end
        if level == 6  then return "dota_killing_spree/announcer_kill_unstop_01.mp3" end
        if level == 5  then return "dota_killing_spree/announcer_kill_mega_01.mp3" end
        if level == 4  then return "dota_killing_spree/announcer_kill_dominate_01.mp3" end
        return "dota_killing_spree/announcer_kill_spree_01.mp3"
    end
end

-- =========================================================
-- СБОРКА СООБЩЕНИЯ
-- =========================================================
local function BuildAnnounce(annType, killerNick, victimNick, killerTeam, level, withMulti, multiLevel)
    local ann = {
        annType   = annType,
        level     = level,
        isBig     = false,
        isHuge    = false,
        segments  = {},
        suffix    = {},
        duration  = 2.8,
        stinger   = GetStingerSound(annType, level),
        voice     = GetVoiceSound(annType, level),
    }

    local teamCol = TeamColor(killerTeam)

    if annType == "firstblood" then
        ann.segments = {
            { teamCol,               killerNick },
            { Color(255, 255, 255),  " drew first blood" },
            { Color(200, 200, 200),  " by killing " },
            { Color(255, 100, 100),  victimNick },
        }
        ann.duration = 3.0

    elseif annType == "multikill" then
        if level >= 5 then
            ann.segments = { { Color(255, 30, 30), "RAMPAGE!!!" } }
            ann.isHuge   = true
            ann.duration = 3.8
        else
            local md = MULTI_DATA[math.min(level, 4)] or MULTI_DATA[4]
            ann.segments = {
                { teamCol,              killerNick },
                { Color(255, 255, 255), " got a " },
                { md.color,             md.text },
            }
            ann.duration = (level >= 4) and 2.8 or 2.4
        end

    elseif annType == "streak" then
        if level >= 10 then
            ann.segments = {
                { teamCol,               killerNick },
                { Color(255, 255, 255),  " is " },
                { STREAK_DATA[10].color, "BEYOND GODLIKE, someone kill them!!" },
            }
            ann.isBig    = true
            ann.duration = 3.5
        else
            local sd = STREAK_DATA[level] or STREAK_DATA[3]
            ann.segments = {
                { teamCol,              killerNick },
                { Color(255, 255, 255), " is on a " },
                { sd.color,             sd.name },
            }
            ann.duration = 2.8
            if level == 9 then
                ann.segments[3][2] = " " .. sd.name
                ann.segments[2][2] = " is "
                ann.isBig    = true
                ann.duration = 3.2
            end
        end

        if withMulti and multiLevel >= 2 then
            local ms = MULTI_SUFFIX[math.min(multiLevel, 5)]
            if ms then
                ann.suffix = { { ms.color, ms.text } }
                if multiLevel >= 5 then
                    ann.hugeSuffix = true
                    ann.duration   = math.max(ann.duration, 3.8)
                end
            end
        end
   end

    return ann
end

local function EnqueueAnnounce(ann)
    if #announceQueue >= ANN_QUEUE_MAX then
        table.remove(announceQueue, 1)
    end
    table.insert(announceQueue, ann)
end

net.Receive("BookDota_KillAnnounce", function()
    local annType    = net.ReadString()
    local killerNick = net.ReadString()
    local victimNick = net.ReadString()
    local killerTeam = net.ReadUInt(8)
    local level      = net.ReadUInt(8)
    local withMulti  = net.ReadBool()
    local multiLevel = net.ReadUInt(8)

    EnqueueAnnounce(BuildAnnounce(annType, killerNick, victimNick, killerTeam, level, withMulti, multiLevel))
end)

-- =========================================================
-- Отрисовка
-- =========================================================
hook.Add("HUDPaint", "BookDota_KillAnnouncePaint", function()
    local now = CurTime()

    if not currentAnnounce and #announceQueue > 0 then
        currentAnnounce = table.remove(announceQueue, 1)
        currentAnnounce.startTime = now
        
        -- Играем стингер (стерео, чистый звук интерфейса)
        if currentAnnounce.stinger then
            surface.PlaySound(currentAnnounce.stinger)
        end
        
        -- Играем голос (через EmitSound на игроке, чтобы работал канал 3D)
        if currentAnnounce.voice then
            LocalPlayer():EmitSound(currentAnnounce.voice, 100, 100)
        end
    end

    if not currentAnnounce then return end

    local elapsed  = now - currentAnnounce.startTime
    local duration = currentAnnounce.duration
    if elapsed > duration then
        currentAnnounce = nil
        return
    end

    -- Fade in / out
    local alpha = 255
    if elapsed < ANN_FADE_IN then
        alpha = math.floor(255 * (elapsed / ANN_FADE_IN))
    elseif elapsed > duration - ANN_FADE_OUT then
        alpha = math.floor(255 * ((duration - elapsed) / ANN_FADE_OUT))
    end
    alpha = math.Clamp(alpha, 0, 255)

    -- Падение сверху вниз
    local dropHeight = GetDropHeightFor(currentAnnounce)
    local dropOffset = 0
    if elapsed < ANN_DROP_TIME then
        local t = elapsed / ANN_DROP_TIME
        dropOffset = -dropHeight * (1 - EaseOutCubic(t))
    end

    -- Пульс
    local pulseOffset = 0
    local pulseAmp = GetPulseAmpFor(currentAnnounce)
    if pulseAmp > 0 and elapsed > ANN_DROP_TIME then
        pulseOffset = math.sin((elapsed - ANN_DROP_TIME) * 5) * pulseAmp
    end

    local scrW, scrH = ScrW(), ScrH()
    local cx = scrW / 2
    local cy = scrH * 0.22 + dropOffset + pulseOffset

    local mainFont     = GetFontFor(currentAnnounce)
    local suffixFont   = "BookDota_Ann_Suffix"
    local shadowOffset = GetShadowOffsetFor(currentAnnounce)

    -- Основная строка
    surface.SetFont(mainFont)
    local widths, totalW = {}, 0
    for i, seg in ipairs(currentAnnounce.segments) do
        local w = surface.GetTextSize(seg[2])
        widths[i] = w
        totalW = totalW + w
    end

    local x = cx - totalW / 2
    for i, seg in ipairs(currentAnnounce.segments) do
        DrawShadowedText(
            seg[2], mainFont, x, cy,
            Color(seg[1].r, seg[1].g, seg[1].b, alpha),
            TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER,
            shadowOffset
        )
        x = x + widths[i]
    end

    -- Суффикс (без тире)
    if #currentAnnounce.suffix > 0 then
        local isHuge     = currentAnnounce.hugeSuffix
        local realFont   = isHuge and "BookDota_Ann_MainHuge" or suffixFont
        local realShadow = isHuge and 5 or math.max(shadowOffset - 1, 2)
        local realY      = cy + (isHuge and 120 or GetSuffixOffsetFor(currentAnnounce))

        surface.SetFont(realFont)
        local sWidths, sTotal = {}, 0
        for i, seg in ipairs(currentAnnounce.suffix) do
            local w = surface.GetTextSize(seg[2])
            sWidths[i] = w
            sTotal = sTotal + w
        end
        local sx = cx - sTotal / 2
        for i, seg in ipairs(currentAnnounce.suffix) do
            DrawShadowedText(
                seg[2], realFont, sx, realY,
                Color(seg[1].r, seg[1].g, seg[1].b, alpha),
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER,
                realShadow
            )
            sx = sx + sWidths[i]
        end
    end
end)

hook.Add("InitPostEntity", "BookDota_KillAnnounce_Reset", function()
    announceQueue   = {}
    currentAnnounce = nil
end)